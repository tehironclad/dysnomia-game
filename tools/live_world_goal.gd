extends SceneTree
## Read-only (Phase 28): WORLD as a goal, from the chain. Waits for World watch to read WORLD live, then prints the land rush
## (LandRushRead: every proven take, the last per cell), the keeps (KeepRead: eGWAT's NewQing logs, each keep's own reads)
## and a wallet's loot (WorldLootRead: VITUS/H2O held, land, keeps → WorldLoot ranks). Nothing is signed or sent.
##   godot --headless --path . -s res://tools/live_world_goal.gd [-- --wallet=0x…]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wallet := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wallet="):
			wallet = a.substr(9).to_lower()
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
	quit()
