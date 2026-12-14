extends SceneTree
## Read-only (WP 32.1): Raven against Eagle, from the chain. Reads the claims index (every proven take), each holder's side
## (SideRead: CHAN.Yan → YUE.Bar at every QING, one block), and prints the war (SideWar.tally): cells, seats and towns per side.
##   godot --headless --path . -s res://tools/live_sides.gd [-- --wallet=0x…]
## Nothing is signed or sent.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wallet := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wallet="):
			wallet = a.substr(9).to_lower()
	var world = root.get_node("World")
	await world.check()
	for i in 120:
		if world.is_live():
			break
		await create_timer(0.5).timeout
	if not world.is_live():
		print("WORLD: %s" % world.headline())
		quit()
		return
	var WCx = load("res://scripts/state/world_claims.gd")
	for i in 40:
		var ixr: Dictionary = await WCx.refresh(String(world.address_of("WORLD")), String(world.point("WORLD", "vitus")), int(world.deployed_block()))
		if not bool(ixr.get("ok", false)) or not bool(ixr.get("partial", false)):
			break
	var t0 := Time.get_ticks_msec()
	var war: Dictionary = await load("res://scripts/state/side_read.gd").read(true)
	print("read in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if not bool(war.get("ok", false)):
		print("sides: — (%s)" % String(war.get("error", "")))
		quit()
		return
	var SW = load("res://scripts/state/side_war.gd")
	var t: Dictionary = war["tally"]
	print(SW.headline(t))
	print("  sides read at block %d; index to block %d" % [int(war["block"]), int(war["head"])])
	for w in war["sides"]:
		var s = war["sides"][w]
		print("  %s  %s  %d cells" % [w, load("res://scripts/state/moiety.gd").label(s.get("side") if s is Dictionary else null),
			int(t["by_wallet"].get(w, 0))])
	for q in t["towns"]:
		var tw: Dictionary = t["towns"][q]
		print("  town %s: %s" % [q, SW.town_line(tw)])
	for c in war.get("crowns", []):
		print("  " + SW.crown_line(c))
	if wallet != "":
		print("you: " + SW.you_line(t, war["sides"].get(wallet)))
	quit()
