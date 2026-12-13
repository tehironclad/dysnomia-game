extends SceneTree
## Read-only (WP 24.1): the drive at a town: each known player's Hypobar added there since the town reached its current
## tier (TownDriveRead), the town's next rising (TownRise) and its risings book (shipped + this tool's own read).
##   godot --headless --path . -s res://tools/live_drive.gd [-- --qing=0x…[,0x…]]   (default: the towns with Ω, hottest first)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var qings: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			qings = Array(a.substr(7).to_lower().split(",", false))
	var fm = load("res://scripts/games/her/furnace_map.gd")
	var fmap: Dictionary = await fm.read()
	if not fmap.get("ok", false):
		print("furnaces: —")
		quit()
		return
	var head := int(fmap["block"])
	if qings.is_empty():
		for r in fmap["rows"]:
			if not load("res://scripts/chain/bigint.gd").is_zero(r["omega"]):
				qings.append(String(r["address"]))
		qings = qings.slice(0, 8)
	var BI = load("res://scripts/chain/bigint.gd")
	var players: Array = root.get_node("Players").all()
	print("block %d · %d known players · %d towns" % [head, players.size(), qings.size()])
	for q in qings:
		var now = await load("res://scripts/state/town_drive_read.gd").bars_at(q, players, head)
		if now == null:
			print("%s: bars at the head —" % q)
			continue
		var total := PackedInt64Array()
		for w in now:
			total = BI.add(total, now[w])
		var rise: Dictionary = load("res://scripts/state/town_rise.gd").of(total, fmap["by"].get(q))
		var R = load("res://scripts/state/risings.gd")
		var book: Dictionary = R.load_book(q, "user://drive_tool_risings.cfg")
		for k in R.shipped().get(q, {}):
			book[k] = R.shipped()[q][k]
		if int(rise["tier"]) >= 1 and not book.has(int(rise["tier"])):
			await load("res://scripts/state/rising_read.gd").fill(q, total, head, players, book, R.LOW_BLOCK, "user://drive_tool_risings.cfg")
		var t0 := Time.get_ticks_msec()
		var d: Dictionary = await load("res://scripts/state/town_drive_read.gd").read(q, rise, book, head)
		var name := String(root.get_node("Registry").get_territory(q).get("name", q))
		var TD = load("res://scripts/state/town_drive.gd")
		print("\n== %s · %s (%d ms) ==" % [name, load("res://scripts/state/town_rise.gd").line(rise, name), Time.get_ticks_msec() - t0])
		print("  ", TD.sign_line(d) if String(d["state"]) == "ok" else "drive: %s" % d["state"])
		for l in TD.board(d, func(w): return w.left(6) + "…" + w.right(4)):
			print("  ", l)
	quit()
