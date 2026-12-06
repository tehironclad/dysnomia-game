extends SceneTree
## Regolith Rally, end to end (LEARNINGS §61): loads a territory headlessly, puts the player in the rover, starts a run
## at the arch and carries the rover through every checkpoint in order; prints the course, each checkpoint and the
## finish; then a second run, which must show the first as its ghost and give a split at each checkpoint. Times and
## ghosts go to scratch files, never yours.
##   godot --headless --path . -s res://tools/probe_rally.gd [-- --qing=0x…]

var _scene: Node


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var plan = load("res://scripts/world/rally/rally_plan.gd")
	plan.path = "user://probe_rally.cfg"
	var ghost = load("res://scripts/world/rally/rally_ghost.gd")
	ghost.dir = "user://probe_rally_ghost"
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
	var core: Node3D = _scene.get("core")
	var passed := await _run(rally, v, core)
	var best: int = plan.best(String(_scene.territory["address"]), kind)
	var g1: Dictionary = ghost.load_ghost(String(_scene.territory["address"]), kind, rally._course_key)
	print("run 1: %d of %d checkpoints · finished %s · best %s · ghost kept %s (%d samples)" % [passed, rally.cps.size(),
		str(not rally.running), plan.time_text(best), str(not g1.is_empty()), (g1.get("samples", PackedFloat32Array()) as PackedFloat32Array).size() / ghost.STRIDE])
	rally._begin()
	var shown: bool = rally._ghost_node != null and is_instance_valid(rally._ghost_node)
	var splits: Array = []
	var passed2 := await _run(rally, v, core, splits)
	print("run 2: %d of %d · ghost shown %s · splits %s" % [passed2, rally.cps.size(), str(shown), str(splits)])
	var ok: bool = passed == rally.cps.size() and passed2 == rally.cps.size() and best >= 0 and not g1.is_empty() and shown \
		and splits.size() >= rally.cps.size() - 1 and not rally.running
	print("PROBE %s" % ("OK" if ok else "FAIL"))
	DirAccess.remove_absolute(ghost._file(String(_scene.territory["address"]), kind))
	DirAccess.remove_absolute(ghost.dir)
	DirAccess.remove_absolute(plan.path)
	quit(0)


func _run(rally, v, core: Node3D, splits: Array = []) -> int:
	if not rally.running:
		rally._begin()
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
			if rally._last_split != "":
				splits.append(rally._last_split)
	return passed
