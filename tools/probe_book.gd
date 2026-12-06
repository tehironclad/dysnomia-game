extends SceneTree
## Her Specimen Book, end to end (LEARNINGS §60): loads a territory headlessly, puts the player out on each quarter's
## land and by each awake Srung-ma, and prints what the book recorded. Writes to a scratch book file, never yours.
##   godot --headless --path . -s res://tools/probe_book.gd [-- --qing=0x…]

var _scene: Node
var _book_script = null


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	_book_script = load("res://scripts/world/book/specimen_book.gd")
	_book_script.path = "user://probe_specimen_book.cfg"
	if FileAccess.file_exists(_book_script.path):
		DirAccess.remove_absolute(_book_script.path)
	_scene = (load("res://scenes/territory/territory_v2.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	for i in 600:
		await process_frame
		if _scene.get("book") != null:
			break
	var book = _scene.get("book")
	if book == null:
		print("PROBE FAIL: no BookWatch (run with -- --book-write)")
		quit(1)
		return
	book.preview = false
	for i in 20:
		await process_frame
	var core: Node3D = _scene.get("core")
	var player: CharacterBody3D = _scene.get("player")
	var f: Dictionary = book.get("_finds")
	print("holds: organism %s · quarters %s · awake Srung-ma %s" % [f.org, str(f.quarters), str(f.awake)])
	for side in ["north", "east", "south", "west"]:
		var d: Vector2 = {"north": Vector2(0, -200), "east": Vector2(200, 0), "south": Vector2(0, 200), "west": Vector2(-200, 0)}[side]
		await _stand(player, core, d)
	var g = _scene.get("guardians")
	for k in f.awake:
		var spot: Vector2 = g.spots[k]
		await _stand(player, core, spot * 0.97)
	var found: Dictionary = _book_script.found("")
	print("recorded: %s" % str(found.keys()))
	var want: Array = [f.org]
	for side in f.quarters:
		if f.quarters[side] != "":
			want.append(f.quarters[side])
	for k in f.awake:
		want.append("srungma:" + String(load("res://scripts/world/core/rim_guardians.gd").GUARDIANS[k].stroke))
	var missing: Array = want.filter(func(id): return not found.has(id))
	print("PROBE %s: %d of %d recorded%s" % ["OK" if missing.is_empty() else "FAIL", want.size() - missing.size(), want.size(),
		"" if missing.is_empty() else " · missing " + str(missing)])
	DirAccess.remove_absolute(_book_script.path)
	quit(0 if missing.is_empty() else 1)


func _stand(player: CharacterBody3D, core: Node3D, rel: Vector2) -> void:
	var at := core.global_position + Vector3(rel.x, 0, rel.y)
	at.y = _scene.terrain.get_height_at(at.x, at.z) + 1.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:  # past BookWatch's 0.4 s tick, however fast headless frames run
		player.global_position = at
		player.velocity = Vector3.ZERO
		await process_frame
