extends SceneTree
## Read-only (Phase 28): WORLD as a goal, from the chain. Waits for World watch to read WORLD live, then prints the land rush
## (LandRushRead: every proven take, the last per cell), the keeps (KeepRead: eGWAT's NewQing logs, each keep's own reads)
## and a wallet's loot (WorldLootRead: VITUS/H2O held, land, keeps → WorldLoot ranks). Nothing is signed or sent.
##   godot --headless --path . -s res://tools/live_world_goal.gd [-- --wallet=0x… --qing=0x…[,0x…]]
## The land watch (WP 29.1): every take as news for --wallet (its kinds: first, retake, lost, won, mine, again).
## With --qing: what the war table's "Put this QING's token on your LAU…" would decide there (WP 28.6, WorldStake.token_check).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wallet := ""
	var qings: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wallet="):
			wallet = a.substr(9).to_lower()
		elif a.begins_with("--qing="):
			qings = Array(a.substr(7).to_lower().split(",", false))
	var world = root.get_node("World")
	await world.check()  # autoloads do no network on their own: a tool asks
	for i in 120:
		if world.is_live():
			break
		await create_timer(0.5).timeout
	if not world.is_live():
		print("WORLD: %s" % world.headline())
		quit()
		return
	print(world.headline())
	var LR = load("res://scripts/state/land_rush.gd")
	# Read the whole claims index first (each refresh reads at most MAX_TX_READS transactions)
	var WCx = load("res://scripts/state/world_claims.gd")
	for i in 40:
		var ixr: Dictionary = await WCx.refresh(String(world.address_of("WORLD")), String(world.point("WORLD", "vitus")), int(world.deployed_block()))
		if not bool(ixr.get("ok", false)) or not bool(ixr.get("partial", false)):
			break
	var lr: Dictionary = await load("res://scripts/state/land_rush_read.gd").read()
	if not bool(lr.get("ok", false)):
		print("land rush: — (%s)" % String(lr.get("error", "")))
	else:
		var b: Dictionary = lr["board"]
		print("land rush (index to block %d%s): %d takes, %d cells · %s" % [int(lr["head"]), ", more to read" if bool(lr["partial"]) else "",
			int(b["takes"]), int(b["cells"]), LR.season_line(b)])
		for i in b["players"].size():
			print("  " + LR.player_line(i + 1, b["players"][i], String(b["players"][i]["wallet"])))
		for t in b["towns"]:
			print("  " + LR.town_line(t, String(t["qing"])) + " · most: " + String(t["top"]))
		print(LR.closing_line(int(lr["head"])))  # WP 30.2: the land crowns of closed seasons
		for c in lr.get("crowns", []):
			print("  " + LR.crown_line(c, String(c["wallet"])) + " · %d seats · %d takes before it closed" % [int(c["seats"]), int(c["takes"])])
		# WP 29.1: the land watch, as if this wallet had last looked before the first take (every take is news)
		var LW = load("res://scripts/state/land_watch.gd")
		var WC = load("res://scripts/state/world_claims.gd")
		var al = root.get_node("Alerts")
		var got: Dictionary = LW.events(WC.rows(), {"block": 0, "index": 0}, wallet)
		print("land watch for %s: %d takes" % [wallet if wallet != "" else "(no wallet)", (got["events"] as Array).size()])
		for e in got["events"]:
			var r: Dictionary = e["row"]
			var off: Dictionary = al.land_offset(String(r["qing"]), String(r["lat"]), String(r["lon"]))
			var town := func(q: String) -> String: return String(root.get_node("Registry").get_territory(q).get("name", q))
			print("  [%s] %s" % [String(e["kind"]), LW.line(e, Callable(), town, LW.offset_text(int(off["di"]), int(off["dj"])) if not off.is_empty() else "")])
	# WP 29.6: struck raids (H2O minted in Faa transactions)
	var RL = load("res://scripts/state/raid_log.gd")
	var rix: Dictionary = await RL.refresh(String(world.address_of("WAR")), String(world.point("WAR", "h2o")), int(world.deployed_block()))
	if not bool(rix.get("ok", false)):
		print("raids: — (%s)" % String(rix.get("why", "")))
	else:
		var town2 := func(q: String) -> String: return String(root.get_node("Registry").get_territory(q).get("name", q))
		print("struck raids (to block %d): %d" % [int(rix["scanned_to"]), RL.rows().size()])
		for r in RL.rows():
			print("  " + RL.line(r, Callable(), town2, wallet))
	var kr: Dictionary = await load("res://scripts/state/keep_read.gd").read()
	if not bool(kr.get("ok", false)):
		print("keeps: — (%s)" % String(kr.get("error", "")))
	else:
		print("keeps (head %d): %d" % [int(kr["head"]), (kr["keeps"] as Array).size()])
		for k in kr["keeps"]:
			print("  %s · %s · %s · keep of %s · Waat %s · spawned by %s · block %d · at %s" % [String(k["address"]), String(k["name"]),
				String(k["symbol"]), String(k["parent"]), String(k["waat"]), String(k.get("spawner", "—")), int(k["block"]),
				("%.4f°, %.4f°" % [float(k["lat"]), float(k["lon"])]) if k.has("lat") else "—"])
	if wallet != "":
		var f: Dictionary = await load("res://scripts/state/world_loot_read.gd").read(wallet)
		var WL = load("res://scripts/state/world_loot.gd")
		print("loot %s (block %d): VITUS %s wei · H2O %s wei · cells %d in %d towns · keeps %d" % [wallet, int(f.get("block", -1)),
			str(f.get("vitus")) if f.get("vitus") == null else load("res://scripts/chain/bigint.gd").to_decimal(load("res://scripts/chain/bigint.gd").coerce(f["vitus"])),
			str(f.get("h2o")) if f.get("h2o") == null else load("res://scripts/chain/bigint.gd").to_decimal(load("res://scripts/chain/bigint.gd").coerce(f["h2o"])),
			int(f.get("cells", -1)), int(f.get("towns", -1)), int(f.get("keeps", -1))])
		print("  ranks: " + WL.line(WL.ranks(f)))
	var BI = load("res://scripts/chain/bigint.gd")
	var MC = load("res://scripts/chain/multicall.gd")
	var C = load("res://scripts/chain/contracts.gd")
	var chain = root.get_node("Chain")
	for q in qings:
		var head: int = await chain.refresh_head()
		var calls := [MC.make_call(q, "balanceOf(address)", [wallet if wallet != "" else q]), MC.make_call(C.ERIS, "balanceOf(address)", [q]),
			MC.make_call(q, "Entropy()"), MC.make_call(q, "symbol()")]
		var res: Array = await chain.multicall.run(calls, "", head)
		var vals: Array = []
		for i in 3:
			var v = MC.value(res[i], ["uint256"]) if i < res.size() and res[i] is Dictionary else null
			vals.append(BI.coerce(v[0]) if v != null else null)
		var sy = MC.value(res[3], ["string"]) if res.size() > 3 and res[3] is Dictionary else null
		var chk: Dictionary = load("res://scripts/state/world_stake.gd").token_check(vals[1], vals[2], vals[0], null, String(sy[0]) if sy != null else "—")
		print("token check %s (%s, block %d): %s · QI %s · %s" % [q, String(sy[0]) if sy != null else "—", head, "GO" if chk["ok"] else "NO",
			"—" if chk["qi"] == null else BI.to_decimal(chk["qi"]), String(chk["note"])])
	quit()
