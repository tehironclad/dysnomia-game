extends SceneTree
## Read-only: a wallet's later moves (WP 13.13, MoveLog): its first room line, Fuel and fair round from their logs, and
## (with --beat=<tx>) whether that tx is its Beat. Writes nothing kept: the move log goes to a scratch file, deleted after.
##   godot --headless --path . -s res://tools/live_move_log.gd [-- --wallet=0x… --beat=0x…]
var _w := "0xb3d08a184e4bff273f2ac451a2871a37cb3e70d0"
var _beat := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wallet="):
			_w = a.substr(9).to_lower()
		elif a.begins_with("--beat="):
			_beat = a.substr(7)
	_run.call_deferred()


func _run() -> void:
	var ml = load("res://scripts/state/move_log.gd")
	ml.path = "user://live_move_log_scratch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ml.path))
	var reg = root.get_node("Registry")
	if reg.count() == 0:
		await reg.catch_up()
	var ps = await load("res://scripts/state/player_state.gd").read(_w)
	print("wallet %s · LAU %s · YUE %s · %d QINGs known" % [_w, ps.lau if ps.lau != "" else "—", ps.yue if ps.yue != "" else "—", reg.count()])
	var qings := {}
	for t in reg.all():
		qings[String(t.get("address", "")).to_lower()] = true
	var t0 := Time.get_ticks_msec()
	var m = await ml.read(_w, ps.lau, ps.yue, qings)
	print("read to block %d in %.1f s" % [m.block, (Time.get_ticks_msec() - t0) / 1000.0])
	var names := {}
	for k in ["room", "fuel", "fair"]:
		var v = m.get(k)
		if v is Dictionary and v.has("qing"):
			names[v["qing"]] = String(reg.get_territory(v["qing"]).get("name", ""))
	for k in ["room", "fuel", "fair"]:
		var v = m.get(k)
		print("  %-5s %s  %s" % [k, {true: "✓", false: "✗ none", null: "— unread"}[ml.fact(v)], (ml.note(v, names) + "  " + String(v.get("tx", ""))) if v is Dictionary else ""])
	if _beat != "":
		var r: Dictionary = await ml.prove_beat(_w, _beat)
		print("  beat  %s" % (("✓ block %d" % r["block"]) if r["ok"] else "✗ " + String(r["why"])))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ml.path))
	quit(0)
