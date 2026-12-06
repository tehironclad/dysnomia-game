extends SceneTree
## Regolith Rally, end to end (LEARNINGS §61): loads a territory headlessly, puts the player in the rover, starts a run
## at the arch and carries the rover through every checkpoint in order; prints the course, each checkpoint and the
## finish. Times go to a scratch file, never yours.
##   godot --headless --path . -s res://tools/probe_rally.gd [-- --qing=0x…]

var _scene: Node


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var plan = load("res://scripts/world/rally/rally_plan.gd")
	plan.path = "user://probe_rally.cfg"
	if FileAccess.file_exists(plan.path):
		DirAccess.remove_absolute(plan.path)
	_scene = (load("res://scenes/territory/territory_v2.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	for i in 900:
		await process_frame
		if _scene.get("rally") != null and _scene.get("garage") != null:
			break
	var rally = _scene.get("rally")
	var garage = _scene.get("garage")
	if rally == null:
		print("PROBE FAIL: no rally")
		quit(1)
		return
	for i in 30:
		await process_frame
	var kind := "rover" if garage.vehicles.has("rover") else String(garage.vehicles.keys()[0])
	garage.mount(kind)
	for i in 20:
		await process_frame
	var v = garage.driving
	if v == null:
		print("PROBE FAIL: could not get in the %s (%s)" % [kind, str(garage.status.get(kind, {}))])
		quit(1)
		return
	print("course: %s" % str(rally.cps.map(func(p): return "%s %s" % [p["name"], str(p["at"])])))
	rally._begin()
	var core: Node3D = _scene.get("core")
	var passed := 0
	for i in rally.cps.size():
		var at: Vector2 = rally.cps[i]["at"]
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 400:
			var p := core.global_position + Vector3(at.x, 0, at.y)
			p.y = _scene.terrain.get_height_at(p.x, p.z) + 1.0
			v.global_position = p
			v.velocity = Vector3.ZERO
			await process_frame
		if rally.idx > i or not rally.running:
			passed += 1
	var best: int = plan.best(String(_scene.territory["address"]), kind)
	print("PROBE %s: %d of %d checkpoints · finished %s · best %s" % ["OK" if passed == rally.cps.size() and not rally.running and best >= 0 else "FAIL",
		passed, rally.cps.size(), str(not rally.running), plan.time_text(best)])
	DirAccess.remove_absolute(plan.path)
	quit(0)
