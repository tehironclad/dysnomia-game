extends SceneTree
## Headless climb probe (WP 19.1): the player's capsule (r 0.3, h 1.8, floor snap 0.4, gravity 3.2) walks at 2.2 m/s,
## stepping with StepUp as PlayerController does, through:
##   ledges of 0.1–1.0 m        up to StepUp.MAX_H walked onto; taller ones stop the walker at the face
##   a straight StairKit flight  3.0 m climbed at walking speed (no stall, no slow-down), standing on its top
##   a ramp of 25°               walked up
##   a spiral StairKit stair     2.8 m round a newel, steering along its walking line
##   a LiftCar                   called down, walked into through both door sets, ridden 9 m up and back down; the
##                               rider stays on the car's floor the whole way (no float going down) and the doors
##                               never close on the doorway
##   godot --headless --path . -s res://tools/probe_climb.gd
## Prints a line per check and "climb probe: N wrong"; exit 1 when any is wrong.

const HEIGHTS := [0.1, 0.2, 0.3, 0.42, 0.6, 1.0]
const SPEED := 2.2
const GRAV := 3.2

var SU
var SK
var LC
var _walkers: Array = []
var _t := 0.0
var _bad := 0
var _lift: Node3D
var _roof: Node3D
var _roof_rider: CharacterBody3D
var _stranger: CharacterBody3D
var _roof_phase := "wait"
var _tower: Node3D
var _tower_rider: CharacterBody3D
var _deck_walker: CharacterBody3D
var _tower_phase := "call"
var _tower_t := 0.0
var _tower_air := 0
var _tower_moving := 0
var _roof_t := 0.0
var _rider: CharacterBody3D
var _phase := "call"
var _phase_t := 0.0
var _airborne_frames := 0
var _ride_frames := 0
var _stair_w: Dictionary
var _spiral_w: Dictionary
var _done := false


func _initialize() -> void:
	SU = load("res://scripts/player/step_up.gd")
	SK = load("res://scripts/world/build/stair_kit.gd")
	LC = load("res://scripts/world/build/lift_car.gd")
	_build.call_deferred()


func _build() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_box(world, Vector3(0, -0.5, 0), Vector3(200, 1, 200))  # the ground, top at y 0
	for i in HEIGHTS.size():
		var z := i * 3.0 - 7.5
		var h: float = HEIGHTS[i]
		_box(world, Vector3(6.0, h * 0.5, z), Vector3(10.0, h, 2.0))
		_walkers.append(_walker(world, Vector3(-1.0, 0.0, z), {"kind": "ledge", "h": h, "dir": Vector3.RIGHT}))
	# A straight flight: from x = 20 climbing toward −Z (its local −Z) up 3 m, then a landing slab
	var stair: Node3D = SK.straight(world, 3.0, Transform3D(Basis(), Vector3(20.0, 0.0, 10.0)), {"width": 1.4})
	var p: Dictionary = stair.get_meta("plan")
	_box(world, Vector3(20.0, 1.5, 10.0 - float(p["run"]) - 2.0), Vector3(3.0, 3.0, 4.0))
	_stair_w = _walker(world, Vector3(20.0, 0.0, 11.5), {"kind": "stair", "h": 3.0, "dir": Vector3.FORWARD, "plan": p})
	_walkers.append(_stair_w)
	print("stair plan: %d steps · riser %.3f · tread %.3f · run %.2f · %.1f°" % [p["steps"], p["riser"], p["tread"], p["run"], p["slope_deg"]])
	# A 25° ramp
	var ramp := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.0, 0.2, 8.0)
	cs.shape = bx
	ramp.add_child(cs)
	world.add_child(ramp)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(25.0)), Vector3(30.0, 8.0 * 0.5 * sin(deg_to_rad(25.0)) - 0.1, 10.0 - 4.0 * cos(deg_to_rad(25.0))))
	_walkers.append(_walker(world, Vector3(30.0, 0.0, 11.0), {"kind": "ramp", "h": 8.0 * sin(deg_to_rad(25.0)) - 0.4, "dir": Vector3.FORWARD}))
	# A spiral: 2.8 m over 1.2 turns round a newel at (40, 0, 10); its first tread starts at angle 0 (+X)
	var spiral: Node3D = SK.spiral(world, 2.8, TAU * 1.2, Transform3D(Basis(), Vector3(40.0, 0.0, 10.0)), {"r_in": 0.2, "r_out": 1.3})
	var sp: Dictionary = spiral.get_meta("plan")
	print("spiral plan: %d steps · riser %.3f · going %.3f at the walking line" % [sp["steps"], sp["riser"], sp["tread"]])
	var a_start := deg_to_rad(-20.0)  # just before the first tread, where the turn overhead is high enough
	var r_walk := 0.2 + (1.3 - 0.2) * 0.66
	_spiral_w = _walker(world, Vector3(40.0 + cos(a_start) * r_walk, 0.0, 10.0 - sin(a_start) * r_walk), {"kind": "spiral", "h": 2.8, "dir": Vector3.FORWARD,
		"centre": Vector3(40.0, 0.0, 10.0), "r": 0.2 + (1.3 - 0.2) * 0.66})
	_walkers.append(_spiral_w)
	# A lift at (60, 0, 10): ground, 4.5 m, 9 m; the car starts at the top
	_lift = LC.new()
	_lift.setup(PackedFloat32Array([0.0, 4.5, 9.0]), PackedStringArray(["G", "1", "2"]), PackedInt32Array([1, 1, 1]), Vector2(2.0, 2.0),
		{"start": 2, "top_v": 3.0})
	_lift.position = Vector3(60.0, 0.0, 10.0)
	world.add_child(_lift)
	for y in [4.5, 9.0]:  # landings in front of the doors
		_box(world, Vector3(60.0, y - 0.15, 10.0 + 1.0 + 0.4 + 1.5), Vector3(4.0, 0.3, 3.0))
	_rider = _walker(world, Vector3(60.0, 0.0, 10.0 + 2.2), {"kind": "rider"})["body"]
	_lift.bind(null, _rider)
	_lift.call_to(0)
	# The arcade roof's arrangement: turned −90° (its +Z at −x), plaza doors on −Z, roof doors on +Z, a roof to walk out
	# onto; and a stranger at the plaza walking at the shaft's side while the car is up (the screens must stop them)
	_roof = LC.new()
	_roof.setup(PackedFloat32Array([0.0, 6.4]), PackedStringArray(["PLAZA", "ROOF"]), PackedInt32Array([-1, 1]), Vector2(1.6, 1.6),
		{"start": 1, "top_v": 2.4})
	_roof.position = Vector3(80.0, 0.0, 10.0)
	_roof.rotation.y = -PI * 0.5
	world.add_child(_roof)
	_box(world, Vector3(80.0 - 1.02 - 2.0, 6.4 - 0.2, 10.0), Vector3(4.0, 0.4, 4.0))  # the roof, its edge at the shaft
	_roof_rider = _walker(world, Vector3(80.0 + 2.4, 0.0, 10.0), {"kind": "rider"})["body"]
	_roof.bind(null, _roof_rider)
	_stranger = _walker(world, Vector3(80.0, 0.0, 10.0 + 3.0), {"kind": "rider"})["body"]
	# The tower's arrangement: a lobby floor 0.1 up, a mid stop, a round deck (SlabCut) the shaft rises through,
	# the deck's doors facing the deck's centre (−Z); a walker on the deck heads for the shaft from its far side
	var SC = load("res://scripts/world/build/slab_cut.gd")
	_tower = LC.new()
	_tower.setup(PackedFloat32Array([0.1, 12.0, 30.0]), PackedStringArray(["LOBBY", "MID", "DECK"]), PackedInt32Array([1, 1, -1]),
		Vector2(3.0, 3.0), {"start": 2, "top_v": 12.0, "acc": 2.4})
	_tower.position = Vector3(100.0, 0.0, 10.0)
	world.add_child(_tower)
	var deck := Node3D.new()
	deck.position = Vector3(100.0, 30.0, 6.0)  # the deck's centre 4 m behind the shaft
	world.add_child(deck)
	SC.build(deck, SC.disc_minus_rect(8.0, 48, Rect2(-2.15, 4.0 - 2.15, 4.3, 4.3)), 0.0, 0.5, StandardMaterial3D.new())
	_box(world, Vector3(100.0, 0.05, 10.0 + 3.5), Vector3(6.0, 0.1, 4.0))  # the lobby floor
	_box(world, Vector3(100.0, 12.0 - 0.15, 10.0 + 3.6), Vector3(6.0, 0.3, 3.0))  # the mid floor
	_tower_rider = _walker(world, Vector3(100.0, 0.1, 10.0 + 3.2), {"kind": "rider"})["body"]
	_tower.bind(null, _tower_rider)
	_deck_walker = _walker(world, Vector3(100.0, 30.0, 10.0 + 3.6), {"kind": "rider"})["body"]


func _walker(world: Node3D, at: Vector3, info: Dictionary) -> Dictionary:
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	b.add_child(cs)
	b.floor_snap_length = 0.4
	world.add_child(b)
	b.position = at
	info["body"] = b
	info["start"] = at
	info["lifts"] = 0
	info["min_speed"] = INF
	return info


func _box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	s.add_child(cs)
	parent.add_child(s)
	s.position = at


func _step(b: CharacterBody3D, want: Vector3, delta: float, w: Dictionary = {}) -> void:
	var v := b.velocity
	v.x = want.x
	v.z = want.z
	if not b.is_on_floor():
		v.y -= GRAV * delta
	b.velocity = v
	if b.is_on_floor():
		var lift: float = SU.rise(b, b.velocity * delta)
		if lift > 0.0:
			b.global_position.y += lift + 0.005
			if not w.is_empty():
				w["lifts"] = int(w["lifts"]) + 1
	b.move_and_slide()
	b.floor_constant_speed = SU.on_built(b)  # as PlayerController does


func _physics_process(delta: float) -> bool:
	if _lift == null or _done:
		return false
	_t += delta
	for w in _walkers:
		var b: CharacterBody3D = w["body"]
		var want := Vector3.ZERO
		match String(w["kind"]):
			"ledge":
				want = (w["dir"] as Vector3) * SPEED if _t < 3.0 else Vector3.ZERO
			"ramp":
				want = (w["dir"] as Vector3) * SPEED if b.global_position.z > 3.6 else Vector3.ZERO
			"stair":
				want = (w["dir"] as Vector3) * SPEED if b.global_position.z > 10.0 - float(w["plan"]["run"]) - 1.0 else Vector3.ZERO
				if _t > 0.6 and b.global_position.y > 0.3 and b.global_position.y < 2.7:
					w["min_speed"] = minf(float(w["min_speed"]), (b.get_position_delta() / delta).length())
			"spiral":
				# Steer along the walking line: tangent (anticlockwise from above) plus a pull back to its radius
				var c: Vector3 = w["centre"]
				var rel := b.global_position - c
				var flat := Vector2(rel.x, rel.z)
				# The helix is (cos a, −sin a)·r: its forward tangent (−sin a, −cos a) = (rel.z, −rel.x)/r
				var tangent := Vector3(rel.z, 0.0, -rel.x).normalized()
				var pull := Vector3(-rel.x, 0.0, -rel.z).normalized() * (flat.length() - float(w["r"])) * 2.0
				want = (tangent * SPEED + pull) if b.global_position.y < 2.75 and _t < 12.0 else Vector3.ZERO
		_step(b, want, delta, w)
		if String(w["kind"]) == "spiral" and OS.get_environment("CLIMB_DEBUG") != "" and int(_t * 60.0) % 15 == 0 and _t < 4.0:
			var rel := b.global_position - Vector3(40.0, 0.0, 10.0)
			var hits: PackedStringArray = []
			for k in b.get_slide_collision_count():
				var c := b.get_slide_collision(k)
				hits.append("n%s@%s" % [c.get_normal().snapped(Vector3(0.01, 0.01, 0.01)), (c.get_position() - Vector3(40, 0, 10)).snapped(Vector3(0.01, 0.01, 0.01))])
			print("t %.2f rel %s v %s floor %s wall %s · %s" % [_t, rel.snapped(Vector3(0.01, 0.01, 0.01)), b.velocity.snapped(Vector3(0.01, 0.01, 0.01)), b.is_on_floor(), b.is_on_wall(), " ".join(hits)])
	_lift_tick(delta)
	_roof_tick(delta)
	_tower_tick(delta)
	if _t >= 3.2 and not w_done_ledges:
		w_done_ledges = true
		_report_ledges()
	if _phase == "done" and _roof_phase == "done" and _tower_phase == "done" and _t > 12.5:
		_report_rest()
		_done = true
		print("climb probe: %d wrong" % _bad)
		quit(1 if _bad > 0 else 0)
	if _t > 120.0:
		print("climb probe: timed out in the lift phase %s" % _phase)
		quit(1)
	return false


var w_done_ledges := false


func _report_ledges() -> void:
	for w in _walkers:
		if String(w["kind"]) != "ledge":
			continue
		var b: CharacterBody3D = w["body"]
		var h: float = w["h"]
		var want_up: bool = h <= SU.MAX_H
		var up := b.global_position.y > h - 0.05 and b.global_position.x > 1.2
		_check(up == want_up, "ledge %.2f m · y %.3f · lifts %d · %s" % [h, b.global_position.y, int(w["lifts"]), "on top" if up else "stopped"])


func _report_rest() -> void:
	for w in _walkers:
		if String(w["kind"]) == "ramp":
			var rb: CharacterBody3D = w["body"]
			_check(rb.global_position.y > float(w["h"]) - 0.3, "ramp 25° · y %.2f of %.2f" % [rb.global_position.y, w["h"]])
	var sb: CharacterBody3D = _stair_w["body"]
	_check(sb.global_position.y > 2.95, "straight stair · y %.3f (top 3.0)" % sb.global_position.y)
	_check(float(_stair_w["min_speed"]) > SPEED * 0.85, "straight stair · slowest %.2f m/s on the flight (walk %.1f)" % [_stair_w["min_speed"], SPEED])
	var spb: CharacterBody3D = _spiral_w["body"]
	_check(spb.global_position.y > 2.6, "spiral stair · y %.3f (top 2.8) · lifts %d · at %s" % [spb.global_position.y, int(_spiral_w["lifts"]),
		(spb.global_position - Vector3(40.0, 0.0, 10.0)).snapped(Vector3(0.01, 0.01, 0.01))])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print("%s · %s" % [what, "ok" if ok else "WRONG"])


## The tower's lift: called down to the lobby, walked into over its 0.1 m floor, ridden 29.9 m up past the mid stop,
## walked out onto the deck through its hole; the deck walker never reaches the shaft from the far side.
func _tower_tick(delta: float) -> void:
	_tower_t += delta
	var b := _tower_rider
	var want := Vector3.ZERO
	var dw := Vector3(0.0, 0.0, -SPEED) if _tower_t < 3.0 else Vector3.ZERO
	match _tower_phase:
		"call":
			if _tower_t > 0.2 and int(_tower.at) != 0 and String(_tower.state) != "moving" and _tower._queue.is_empty():
				_tower.call_to(0)
			if int(_tower.at) == 0 and String(_tower.state) == "open":
				_check(_deck_walker.global_position.z > 10.0 + 1.72 and _deck_walker.global_position.y > 29.9,
					"tower lift · the deck's screen kept a walker out of the shaft (z %.2f, y %.2f)" % [_deck_walker.global_position.z, _deck_walker.global_position.y])
				_tower_phase = "in"
		"in":
			want = Vector3(0.0, 0.0, -SPEED)
			if b.global_position.z < 10.0:
				_check(_tower.rider_inside() and absf(b.global_position.y - 0.1) < 0.06, "tower lift · walked in over the lobby's 0.1 m floor (y %.3f)" % b.global_position.y)
				_tower.call_to(2)
				_tower_phase = "up"
				_tower_t = 0.0
		"up":
			if String(_tower.state) == "moving":
				_tower_moving += 1
				if not b.is_on_floor():
					_tower_air += 1
			if int(_tower.at) == 2 and String(_tower.state) == "open":
				_check(absf(b.global_position.y - 30.0) < 0.08 and _tower_air <= 2, "tower lift · rode 29.9 m in %.1f s at 2.4 m/s² · y %.2f · off the floor %d of %d frames"
					% [_tower_t, b.global_position.y, _tower_air, _tower_moving])
				_tower_phase = "out"
				_tower_t = 0.0
		"out":
			want = Vector3(0.0, 0.0, -SPEED) if b.global_position.z > 10.0 - 4.0 else Vector3.ZERO
			if _tower_t > 3.5:
				_check(b.global_position.z < 10.0 - 2.2 and absf(b.global_position.y - 30.0) < 0.08,
					"tower lift · walked out onto the deck through its hole at (z %.2f, y %.2f)" % [b.global_position.z, b.global_position.y])
				_tower_phase = "back"
				_tower.call_to(2)  # hold the doors
		"back":
			want = Vector3(0.0, 0.0, SPEED)
			if b.global_position.z > 10.0:
				_tower.call_to(0)
				_tower_phase = "down"
				_tower_air = 0
				_tower_moving = 0
				_tower_t = 0.0
		"down":
			if String(_tower.state) == "moving":
				_tower_moving += 1
				if not b.is_on_floor():
					_tower_air += 1
			if int(_tower.at) == 0 and String(_tower.state) == "open":
				_check(absf(b.global_position.y - 0.1) < 0.08 and _tower_air <= 2, "tower lift · rode down at 2.4 m/s² · y %.2f · off the floor %d of %d frames"
					% [b.global_position.y, _tower_air, _tower_moving])
				_tower_phase = "done"
	_step(b, want, delta)
	_step(_deck_walker, dw, delta)


## The roof lift: the stranger walks at the shaft's side (the car is up); the rider calls it, walks in from the plaza
## side (+x), rides up, walks out the other side (−x) onto the roof.
func _roof_tick(delta: float) -> void:
	_roof_t += delta
	var b := _roof_rider
	var want := Vector3.ZERO
	var sw := Vector3(0.0, 0.0, -SPEED) if _roof_t < 2.5 else Vector3.ZERO
	match _roof_phase:
		"wait":
			if _roof_t > 2.5:
				_check(_stranger.global_position.z > 10.0 + 1.02, "roof lift · the screen kept a walker out of the shaft at the plaza (z %.2f, shaft side 11.02)"
					% _stranger.global_position.z)
				_roof.call_to(0)
				_roof_phase = "call"
		"call":
			if int(_roof.at) == 0 and String(_roof.state) == "open":
				_roof_phase = "in"
		"in":
			want = Vector3(-SPEED, 0.0, 0.0)
			if b.global_position.x < 80.0:
				_check(_roof.rider_inside(), "roof lift · walked in from the plaza side")
				_roof.call_to(1)
				_roof_phase = "up"
		"up":
			if int(_roof.at) == 1 and String(_roof.state) == "open":
				_roof_phase = "out"
				_roof_t = 0.0
		"out":
			want = Vector3(-SPEED, 0.0, 0.0) if b.global_position.x > 80.0 - 2.4 else Vector3.ZERO
			if _roof_t > 3.0:
				_check(b.global_position.x < 80.0 - 1.3 and absf(b.global_position.y - 6.4) < 0.08,
					"roof lift · walked out onto the roof at (%.2f, %.2f)" % [b.global_position.x, b.global_position.y])
				_roof_phase = "done"
	_step(b, want, delta)
	_step(_stranger, sw, delta)


## The lift: called down from the top; when its doors are open the rider walks in; rides to the top; back down.
func _lift_tick(delta: float) -> void:
	_phase_t += delta
	var b := _rider
	var want := Vector3.ZERO
	var local: Vector3 = _lift.car.to_local(b.global_position)
	match _phase:
		"call":
			if int(_lift.at) == 0 and String(_lift.state) == "open":
				_phase = "walk_in"
				_phase_t = 0.0
		"walk_in":
			want = Vector3(0.0, 0.0, -SPEED)
			if local.z < 0.1:
				_phase = "board"
				_phase_t = 0.0
		"board":
			_check(_lift.rider_inside(), "lift · the rider walked in through both doors (car-local %s)" % local.snapped(Vector3(0.01, 0.01, 0.01)))
			_lift.call_to(2)
			_phase = "up"
			_phase_t = 0.0
		"up", "down":
			if String(_lift.state) == "moving":
				_ride_frames += 1
				if not b.is_on_floor():
					_airborne_frames += 1
			if int(_lift.at) == (2 if _phase == "up" else 0) and String(_lift.state) == "open":
				var floor_y: float = _lift.global_position.y + (_lift.stops[2] if _phase == "up" else 0.0)
				_check(absf(b.global_position.y - floor_y) < 0.08 and _lift.rider_inside(),
					"lift · rode %s · rider y %.3f, floor %.2f · off the floor %d of %d moving frames" % [_phase, b.global_position.y, floor_y,
						_airborne_frames, _ride_frames])
				_check(_airborne_frames <= 2, "lift · %s: feet stayed on the car's floor" % _phase)
				_airborne_frames = 0
				_ride_frames = 0
				if _phase == "up":
					_lift.call_to(0)
					_phase = "down"
				else:
					_phase = "done"
				_phase_t = 0.0
	_step(b, want, delta)
