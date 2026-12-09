extends SceneTree
## The console's Go, end to end (WP 17.5; read-only, nothing is paid or signed):
##   godot --headless --path . -s res://tools/probe_console.gd [-- --only=stall,cabinet,out]
## stall:   in a territory, Go to a fair stall this QING built walks you up to it (its Use prompt is the stall's).
## cabinet: Go to an arcade game walks you to the arcade's door, in, and up to its cabinet, which opens on the game.
## out:     from inside the pub, Go to the Seven Colours goes out of its door, across to the Void, in, to the terminal.
## warp:    (WP 18.1) in the pub's QING, a hall cabinet stands elsewhere: Go warps to the QING the console names, walks to
##          its arcade's door, in, and up to the cabinet.
## kiosk:   (WP 18.1) the arcade's console lectern: Use at it opens the console.

const SUNFLOWER := "0x2b78b345880807ac9be28c1309ab55d6fa8796de"  ## City tier: the Grand Fair, and Sunny's Pub for the arcade
const TERRITORY := "res://scenes/territory/territory_v2.tscn"
const PUB := "res://scenes/places/sunny_pub.tscn"
const VOID := "res://scenes/places/void_place.tscn"
const ARCADE := "res://scenes/places/arcade_place.tscn"

var _fails := 0
var _only: PackedStringArray = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.substr(7).split(",")
	_run.call_deferred()


func _want(what: String) -> bool:
	return _only.is_empty() or _only.has(what)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _scene_is(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path


func _wait_scene(path: String, timeout_s: float = 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not _scene_is(path) and Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		await process_frame
	while _scene_is(path) and current_scene.get("is_built") == false and Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		await process_frame
	await _frames(2)
	return _scene_is(path)


## Waits until `cond` holds (or the time is up); true if it held.
func _until(cond: Callable, timeout_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		await process_frame
	return cond.call()


func _player() -> CharacterBody3D:
	return current_scene.get_node_or_null("Player") as CharacterBody3D if current_scene else null


func _go(id: String) -> String:
	var lib = load("res://scripts/games/library/game_library.gd")
	var cg = load("res://scripts/ui/console/console_go.gd")
	var ctx: Dictionary = cg.context(self)
	var e: Dictionary = lib.find(id)
	return String(cg.go(self, e, ctx["here"]))


func _to_territory() -> Node:
	if not _scene_is(TERRITORY):
		load("res://scripts/core/travel.gd").go(self, SUNFLOWER)
		await _wait_scene(TERRITORY)
		await _frames(10)
	return current_scene


## Puts the player `d` m from a world (x, z) spot, on the ground.
func _stand_near(terr: Node, at: Vector2, d: float) -> void:
	var p := _player()
	var from := Vector2(p.global_position.x, p.global_position.z)
	var dir := (from - at).normalized() if from.distance_to(at) > 0.5 else Vector2(0, 1)
	var s := at + dir * d
	p.global_position = Vector3(s.x, terr.terrain.get_height_at(s.x, s.y) + 0.4, s.y)
	p.velocity = Vector3.ZERO
	await _frames(6)


func _run() -> void:
	if _want("stall"):
		await _stall_round()
	if _want("cabinet"):
		await _cabinet_round()
	if _want("out"):
		await _out_round()
	if _want("warp"):
		await _warp_round()
	if _want("kiosk"):
		await _kiosk_round()
	print("\n%s (%d failed)" % ["ALL OK" if _fails == 0 else "FAILURES", _fails])
	quit(1 if _fails > 0 else 0)


func _stall_round() -> void:
	var terr := await _to_territory()
	var built: Dictionary = terr.fair.library_built()
	var stalls: Array = built.get("stalls", [])
	_check(not stalls.is_empty(), "the fair says which stalls it built: %s" % str(stalls))
	var ff = load("res://scripts/world/funfair/funfair.gd")
	var fs = load("res://scripts/world/funfair/fair_site.gd")
	var pure: Array = ff.stalls_for(fs.seed_of(String(terr.territory["address"]).to_lower()), terr.fair._tier)
	var a := stalls.duplicate(); a.sort()
	var b := pure.duplicate(); b.sort()
	_check(a == b, "the console's pure stall list is what it built (WP 18.1): %s" % str(pure))
	if stalls.is_empty():
		return
	var id := "fair_" + String(stalls[0])
	var spot: Vector3 = terr.fair.library_spot("stall:" + String(stalls[0]))
	var why := _go(id)
	_check(why == "", "Go to %s: on the way (%s)" % [id, why if why != "" else "walking"])
	var p := _player()
	var arrived: bool = await _until(func(): return String(terr._walk_name) == "", 75.0)
	var d := Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length()
	_check(arrived and d < 2.4, "walked up to its stall (%.1f m off)" % d)
	await _frames(4)
	_check(String(terr.fair._focus_game) == String(stalls[0]), "its Use prompt is the stall's (focus %s)" % terr.fair._focus_game)


func _cabinet_round() -> void:
	var terr := await _to_territory()
	var door: Vector2 = terr._door_front("arcade")
	await _stand_near(terr, door, 14.0)
	var why := _go("entropy_drift")
	_check(why == "", "Go to Entropy Drift from outside: on the way (%s)" % (why if why != "" else "walking to the door"))
	var inside: bool = await _wait_scene(PUB, 40.0)
	_check(inside, "in through the pub's door")
	if not inside:
		return
	var opened: bool = await _until(func(): return current_scene.dive != null and current_scene.dive.is_active(), 30.0)
	_check(opened, "walked round the room to its cabinet, which opened")
	if opened:
		var c = current_scene._cab
		_check(c != null and String(c.entry.get("id", "")) == "entropy_drift", "on Entropy Drift (%s)" % (String(c.entry.get("id", "")) if c else "none"))
		current_scene.dive.leave()
		await _frames(60)


func _out_round() -> void:
	if not _scene_is(PUB):
		var terr := await _to_territory()
		load("res://scripts/core/travel.gd").through_door(self, "arcade")
		await _wait_scene(PUB, 30.0)
	await _until(func(): return current_scene.get_node_or_null("DoorSequence") == null, 8.0)
	var why := _go("seven_colours")
	_check(why == "", "Go to the Seven Colours from the pub: out first (%s)" % (why if why != "" else "leaving"))
	var back: bool = await _wait_scene(TERRITORY, 40.0)
	_check(back, "out of the pub's door")
	var void_in: bool = await _wait_scene(VOID, 90.0)
	_check(void_in, "walked across to the Void and in")
	if not void_in:
		return
	var at_terminal: bool = await _until(func(): return bool(current_scene.get("_near_terminal")) or (current_scene._fiction != null and current_scene._fiction.visible), 25.0)
	_check(at_terminal, "walked up to the terminal")


func _warp_round() -> void:
	var terr := await _to_territory()
	var cg = load("res://scripts/ui/console/console_go.gd")
	var lib = load("res://scripts/games/library/game_library.gd")
	var ctx: Dictionary = cg.context(self)
	var bid := ""
	for r in lib.entries():
		if String(r["needs"]) == "hall" and String(r["spot"]).begins_with("cab:"):
			bid = String(r["id"])
			break
	var e: Dictionary = lib.find(bid)
	var st: Dictionary = lib.status(e, ctx["facts"])
	_check(String(st["state"]) == "elsewhere", "in the pub's QING a hall cabinet stands elsewhere (%s)" % st["why"])
	var alt: Dictionary = ctx["elsewhere"].call(e)
	_check(not alt.is_empty() and String(alt["qing"]) != SUNFLOWER, "the console names another QING: %s" % (lib.elsewhere_why(alt) if not alt.is_empty() else "none"))
	if alt.is_empty():
		return
	var why: String = ctx["go_to"].call(e, String(alt["qing"]))
	_check(why == "", "Go warps there (%s)" % (why if why != "" else "warping"))
	var gm := root.get_node("GameManager")
	var landed: bool = await _until(func(): return String(gm.territory_address).to_lower() == String(alt["qing"]) and _scene_is(TERRITORY) and current_scene.get("is_built") == true, 120.0)
	_check(landed, "landed in %s" % String(alt.get("name", alt["qing"])))
	if not landed:
		return
	var inside: bool = await _wait_scene(ARCADE, 120.0)
	_check(inside, "walked to its arcade's door and in")
	if not inside:
		return
	var opened: bool = await _until(func(): return current_scene.dive != null and current_scene.dive.is_active(), 30.0)
	_check(opened, "walked up to the cabinet, which opened")
	if opened:
		var c = current_scene._cab
		var on := String(c.entry.get("id", "")) if c else "none"
		_check(on == bid, "on %s (%s)" % [bid, on])
		current_scene.dive.leave()
		await _frames(60)


func _kiosk_round() -> void:
	if not _scene_is(ARCADE):
		_check(false, "the kiosk round runs after the warp round (in an arcade)")
		return
	var k = current_scene.console
	_check(k != null, "the arcade stands the console")
	if k == null:
		return
	var free: bool = await _until(func(): return not current_scene._any_open(), 15.0)
	_check(free, "nothing else open in the arcade")
	var p := _player()
	p.global_position = k.front + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	await _frames(8)
	var i: int = current_scene._near_spot
	_check(i >= 0 and String(current_scene._spots[i]["prompt"].call()).contains("console"), "its Use prompt is the console's")
	current_scene.use_spot(i)
	await _frames(4)
	var cp = load("res://scripts/ui/console/console_panel.gd")
	_check(cp.is_open(), "Use opened the console")
	cp.close_open()
