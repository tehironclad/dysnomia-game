class_name StepUp
extends RefCounted
## Stepping up a ledge without a jump (WP 19.1, LEARNINGS §116). A CharacterBody3D's capsule stops dead at any
## vertical edge taller than its rounding, so a 0.3 m stage or a stair without a ramp needed a jump. Before each
## move_and_slide, `rise` asks the physics server three questions with test_move: is the way ahead blocked by
## something steep; is there room above to lift by `max_h`; from up there, is the way ahead clear and is there a
## walkable top to land on within `max_h`? If all three, it returns how far to lift (the step's height), else 0.
## Nothing is moved here: the caller lifts the body and eases its camera and model over the lift.

const MAX_H := 0.45        ## the tallest step walked up (a stage, a kerb, a riser); higher needs a jump
const MIN_H := 0.02        ## lower than this move_and_slide's snap already handles
const PROBE := 0.14        ## how far ahead to look (m), at least: a walk covers ~4 cm a physics frame
const FLOOR_Y := 0.7       ## a normal with y above this is a floor (≈ 45°), below it a wall or a riser


## How far to lift `body` so its next horizontal `motion` (m, this frame) clears a step, or 0.0. Under a low ceiling (a
## spiral's turn overhead) the full MAX_H may not fit: a stair's riser (≤ 0.18 m) is tried again with half the room.
static func rise(body: CharacterBody3D, motion: Vector3, max_h: float = MAX_H) -> float:
	var h := _rise(body, motion, max_h)
	if h <= 0.0 and max_h > 0.3:
		h = _rise(body, motion, max_h * 0.5)
	return h


## Pure-ish: is `body`'s floor a made one (a stair, a lift car, a slab: meta "built"), not the land?
static func on_built(body: CharacterBody3D) -> bool:
	for i in body.get_slide_collision_count():
		var c := body.get_slide_collision(i)
		if c.get_normal().y > FLOOR_Y:
			var o := c.get_collider() as Node
			while o != null and not (o is PhysicsBody3D):
				o = o.get_parent()
			if o != null and o.has_meta("built"):
				return true
	return false


static func _rise(body: CharacterBody3D, motion: Vector3, max_h: float) -> float:
	var flat := Vector3(motion.x, 0.0, motion.z)
	if flat.length() < 0.0005:
		return 0.0
	var probe := flat.normalized() * maxf(flat.length(), PROBE)
	var hit := KinematicCollision3D.new()
	var from := body.global_transform
	if not body.test_move(from, probe, hit):
		return 0.0  # nothing ahead
	if hit.get_normal().y > FLOOR_Y:
		return 0.0  # a slope: move_and_slide walks it
	var up := Vector3.UP * max_h
	if body.test_move(from, up):
		return 0.0  # a ceiling over us: no room to lift
	var raised := from.translated(up)
	if body.test_move(raised, probe):
		return 0.0  # still blocked a step's height up: a wall, not a step
	var down := KinematicCollision3D.new()
	if not body.test_move(raised.translated(probe), Vector3.DOWN * (max_h + 0.05), down):
		return 0.0  # nothing to stand on beyond: an edge, not a step
	if down.get_normal().y < FLOOR_Y:
		return 0.0  # the top is too steep to stand on
	var h := max_h - down.get_travel().length()
	return h if h >= MIN_H and h <= max_h else 0.0
