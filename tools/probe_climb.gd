extends SceneTree
## Headless climb probe (WP 19.1): the player's capsule (r 0.3, h 1.8, floor snap 0.4, gravity 3.2) walks at 2.2 m/s
## into ledges of several heights, stepping with StepUp as PlayerController does. Prints where each walker ended.
##   godot --headless --path . -s res://tools/probe_climb.gd
## Expect: ledges up to StepUp.MAX_H are walked onto (y ≈ the ledge); taller ones stop the walker at the face.

const HEIGHTS := [0.1, 0.2, 0.3, 0.42, 0.6, 1.0]
const SPEED := 2.2
const SECONDS := 3.0

var _walkers: Array = []
var _t := 0.0
var SU


func _initialize() -> void:
	SU = load("res://scripts/player/step_up.gd")
	var world := Node3D.new()
	root.add_child(world)
	_box(world, Vector3(0, -0.5, 0), Vector3(40, 1, 40))  # the ground, top at y 0
	for i in HEIGHTS.size():
		var z := i * 3.0 - 7.5
		var h: float = HEIGHTS[i]
		_box(world, Vector3(6.0, h * 0.5, z), Vector3(10.0, h, 2.0))  # a ledge from x = 1 to 11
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
		b.position = Vector3(-1.0, 0.0, z)
		_walkers.append({"body": b, "h": h, "steps": 0})


func _box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	s.add_child(cs)
	parent.add_child(s)
	s.position = at


func _physics_process(delta: float) -> bool:
	_t += delta
	for w in _walkers:
		var b: CharacterBody3D = w["body"]
		var v := b.velocity
		v.x = SPEED
		v.z = 0.0
		if not b.is_on_floor():
			v.y -= 3.2 * delta
		b.velocity = v
		if b.is_on_floor():
			var lift: float = SU.rise(b, b.velocity * delta)
			if lift > 0.0:
				b.global_position.y += lift + 0.005
				w["steps"] += 1
		b.move_and_slide()
	if _t >= SECONDS:
		var bad := 0
		for w in _walkers:
			var b: CharacterBody3D = w["body"]
			var h: float = w["h"]
			var want_up: bool = h <= SU.MAX_H
			var up := b.global_position.y > h - 0.05 and b.global_position.x > 1.2
			var ok := up == want_up
			if not ok:
				bad += 1
			print("ledge %.2f m · x %.2f y %.3f · lifts %d · %s · %s" % [h, b.global_position.x, b.global_position.y, int(w["steps"]),
				"on top" if up else "stopped", "ok" if ok else "WRONG"])
		print("climb probe: %d wrong" % bad)
		quit(1 if bad > 0 else 0)
	return false
