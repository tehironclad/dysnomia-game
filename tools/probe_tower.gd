extends SceneTree
## Headless tower probe (WP 19.2): the skyline as BarColumns builds it from a board, and the player's capsule (r 0.3,
## h 1.8, floor snap 0.4, gravity 3.2, StepUp as PlayerController steps) walking into two towers:
##   a LIFT tower   (the leader of a two-tower board: 16 storeys, 8.5 m): it opens as the walker comes up; through the
##                  lobby doors to the lift, called, ridden 45 m to the top storey (feet on the car's floor the whole
##                  way), out onto the top floor, stopped by its glass, down again, out of the doors, away 20 m: it
##                  closes (interior gone, the box collider back);
##   a WALK-UP      (the leader of a 12-tower board: 4 storeys, 6.9 m): through its doors and up its spiral past each
##                  storey's floor (a round well, a turn a storey), steering along the walking line, out onto the
##                  lookout on its roof.
## Also every storey's slab stands where FloorPlan says, and the lobby's floor is a doorstep (6 cm) over the land outside.
##   godot --headless --path . -s res://tools/probe_tower.gd
## Prints a line per check and "tower probe: N wrong"; exit 1 when any is wrong.

const SPEED := 2.2
const GRAV := 3.2

var SU
var BC
var _bad := 0
var _t := 0.0
var _cols_a: Node3D
var _cols_b: Node3D
var _lw: CharacterBody3D   ## the lift tower's walker
var _sw: CharacterBody3D   ## the stair tower's walker
var _lroot: Node3D
var _sroot: Node3D
var _lphase := "approach"
var _lt := 0.0
var _air := 0
var _ride := 0
var _sphase := "approach"
var _st := 0.0
var _done_l := false
var _done_s := false
var _in_lobby := false
var _at_door := false


func _initialize() -> void:
	SU = load("res://scripts/player/step_up.gd")
	BC = load("res://scripts/world/core/bar_columns.gd")
	_build.call_deferred()


func _row(w: String, dec: String) -> Dictionary:
	return {"wallet": w, "yue": "", "hypobar": BigInt.from_decimal(dec), "epibar": BigInt.from_decimal("1")}


func _build() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_box(world, Vector3(0, 0.0, 0), Vector3(400, 1, 400))  # the land, its top at y 0.5 (a tower's root stands 0.5 under it)
	# A: two towers; its leader is 16 storeys (1e12 Hypobar) and 7 m wide
	_cols_a = BC.new()
	world.add_child(_cols_a)
	_cols_a.setup(Color("#7fd3ff"), func(_x, _z): return 0.5)
	_cols_a.update_board([_row("0x1111111111111111111111111111111111111111", "1000000000000"),
		_row("0x2222222222222222222222222222222222222222", "100000")], 1, "")
	# B: a board of 12, far off: every tower 6.9 m, its leader a 4-storey walk-up (the rest 2 storeys)
	_cols_b = BC.new()
	world.add_child(_cols_b)
	_cols_b.position = Vector3(200.0, 0.0, 0.0)
	_cols_b.setup(Color("#ffb070"), func(_x, _z): return 0.5)
	var rows: Array = [_row("0x3333333333333333333333333333333333333333", "300")]
	for i in 11:
		rows.append(_row("0x%040x" % (0x4000 + i), "10"))
	_cols_b.update_board(rows, 1, "")
	var ta: Dictionary = _cols_a.tower_of("0x1111111111111111111111111111111111111111")
	var tb: Dictionary = _cols_b.tower_of("0x3333333333333333333333333333333333333333")
	_lroot = ta["root"]
	_sroot = tb["root"]
	print("lift tower: h %.1f w %.2f · stair tower: h %.1f w %.2f" % [ta["height"], ta["width"], tb["height"], tb["width"]])
	var pwa: float = BC.podium_for(float(ta["width"]))
	var pwb: float = BC.podium_for(float(tb["width"]))
	_lw = _walker(world, _lroot.to_global(Vector3(0.0, 0.5, -pwa * 0.5 - 14.0)))
	_sw = _walker(world, _sroot.to_global(Vector3(0.0, 0.5, -pwb * 0.5 - 6.0)))
	_cols_a.bind(null, _lw)
	_cols_b.bind(null, _sw)


func _walker(world: Node3D, at: Vector3) -> CharacterBody3D:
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
	b.global_position = at
	return b


func _box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	s.add_child(cs)
	parent.add_child(s)
	s.position = at


func _step(b: CharacterBody3D, want: Vector3, delta: float) -> void:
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
	b.move_and_slide()
	b.floor_constant_speed = SU.on_built(b)


## Walk toward a point (world, flat): true when within `tol`.
func _toward(b: CharacterBody3D, at: Vector3, delta: float, tol: float = 0.25) -> bool:
	var d := Vector3(at.x - b.global_position.x, 0.0, at.z - b.global_position.z)
	if d.length() < tol:
		_step(b, Vector3.ZERO, delta)
		return true
	_step(b, d.normalized() * SPEED, delta)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print("%s · %s" % [what, "ok" if ok else "WRONG"])


func _physics_process(delta: float) -> bool:
	if _lw == null:
		return false
	_t += delta
	if not _done_l:
		_lift_tick(delta)
	if not _done_s:
		_stair_tick(delta)
	if _done_l and _done_s:
		print("tower probe: %d wrong" % _bad)
		quit(1 if _bad > 0 else 0)
	if _t > 240.0:
		print("tower probe: timed out (lift %s, stair %s)" % [_lphase, _sphase])
		quit(1)
	return false


func _interior(r: Node3D) -> Node:
	return r.get_node_or_null("Interior")


func _lift_tick(delta: float) -> void:
	_lt += delta
	var b := _lw
	var it := _interior(_lroot)
	match _lphase:
		"approach":
			var door := _lroot.to_global(Vector3(0.0, 0.5, -float(it.plan["pw"]) * 0.5 - 0.6)) if it else _lroot.to_global(Vector3(0, 0.5, -6.0))
			if _toward(b, door, delta) and it != null:
				_check(true, "lift tower opened as the walker came up (%.1f s)" % _lt)
				_check(absf(_lroot.to_local(b.global_position).y - 0.56) < 0.03, "the threshold is a doorstep over the land · y %.3f" % _lroot.to_local(b.global_position).y)
				var p: Dictionary = it.plan
				_check(String(p["core"]) == "lift" and int(p["floors"]) == 16, "plan: %s, %d storeys, %d stops" % [p["core"], p["floors"], (p["lift"]["stops"] as PackedFloat32Array).size()])
				_lphase = "to_lift"
				_lt = 0.0
				_slabs.call_deferred(_lroot, it)
			elif _lt > 20.0:
				_check(false, "lift tower never opened")
				_done_l = true
		"to_lift":
			var lift: Node3D = it.lift
			# in through the doors (straight up the runner), then to where you wait for the car
			var inside := _lroot.to_global(Vector3(0.0, 0.5, -float(it.plan["pw"]) * 0.5 + 1.0))
			if not _in_lobby and _toward(b, inside, delta, 0.2):
				_in_lobby = true
			elif _in_lobby and _toward(b, lift.wait_point(0), delta, 0.3):
				_check(_lroot.to_local(b.global_position).y < 0.6, "walked in through the doors to the lift · y %.3f" % _lroot.to_local(b.global_position).y)
				lift.call_to(0)
				_lphase = "board"
				_lt = 0.0
			elif _lt > 25.0:
				_check(false, "never reached the lift · at %s" % _lroot.to_local(b.global_position).snapped(Vector3(0.01, 0.01, 0.01)))
				_done_l = true
		"board":
			var lift: Node3D = it.lift
			if String(lift.state) == "open" or String(lift.state) == "opening" and float(lift.door) > 0.8:
				if _toward(b, lift.car.global_position, delta, 0.15):
					_check(lift.rider_inside(), "stepped into the car")
					lift.call_to(lift.stops.size() - 1)
					_lphase = "ride"
					_lt = 0.0
			else:
				_step(b, Vector3.ZERO, delta)
			if _lt > 20.0:
				_check(false, "never boarded (lift %s)" % lift.state)
				_done_l = true
		"ride":
			var lift: Node3D = it.lift
			_step(b, Vector3.ZERO, delta)
			if String(lift.state) == "moving":
				_ride += 1
				if not b.is_on_floor():
					_air += 1
			if String(lift.state) == "open" and int(lift.at) == lift.stops.size() - 1:
				var top_y: float = lift.stops[lift.stops.size() - 1]
				_check(_air <= 2, "rode to the top on the car's floor · %d of %d frames airborne · %.1f s" % [_air, _ride, _lt])
				_check(absf(_lroot.to_local(b.global_position).y - top_y) < 0.1, "at the top stop · y %.2f (%.2f)" % [_lroot.to_local(b.global_position).y, top_y])
				_lphase = "out_top"
				_lt = 0.0
			elif _lt > 60.0:
				_check(false, "ride never ended (%s at %d)" % [lift.state, lift.at])
				_done_l = true
		"out_top":
			var lift: Node3D = it.lift
			var out: Vector3 = lift.wait_point(lift.stops.size() - 1) + (lift.wait_point(lift.stops.size() - 1) - lift.car.global_position).normalized() * 0.6
			if _toward(b, out, delta, 0.2):
				var lp: Vector3 = _lroot.to_local(b.global_position)
				_check(b.is_on_floor() and absf(lp.y - float(lift.stops[lift.stops.size() - 1])) < 0.08, "out on the top storey's floor · y %.2f" % lp.y)
				_lphase = "glass"
				_lt = 0.0
			elif _lt > 15.0:
				_check(false, "never stepped out at the top")
				_done_l = true
		"glass":
			# walk at the front glass for 3 s: the curtain wall holds
			var front := _lroot.to_global(Vector3(0.0, 0.0, -20.0))
			_toward(b, front, delta)
			if _lt > 3.0:
				var lp: Vector3 = _lroot.to_local(b.global_position)
				var top_inner: float = it.plan["top_inner"]
				_check(absf(lp.z) < top_inner * 0.5 and lp.y > 40.0, "stopped by the top storey's glass · z %.2f (inner half %.2f) · y %.1f" % [lp.z, top_inner * 0.5, lp.y])
				_lphase = "back"
				_lt = 0.0
		"back":
			var lift: Node3D = it.lift
			var top: int = lift.stops.size() - 1
			if int(lift.at) != top or String(lift.state) == "closed":
				lift.call_to(top)
			if String(lift.state) == "open" and int(lift.at) == top:
				if _toward(b, lift.car.global_position, delta, 0.15):
					lift.call_to(0)
					_lphase = "down"
					_lt = 0.0
					_air = 0
					_ride = 0
			else:
				_step(b, Vector3.ZERO, delta)
			if _lt > 30.0:
				_check(false, "never got back in the car")
				_done_l = true
		"down":
			var lift: Node3D = it.lift
			_step(b, Vector3.ZERO, delta)
			if String(lift.state) == "moving":
				_ride += 1
				if not b.is_on_floor():
					_air += 1
			if String(lift.state) == "open" and int(lift.at) == 0:
				_check(_air <= 2, "rode down on the car's floor · %d of %d frames airborne" % [_air, _ride])
				_lphase = "leave"
				_lt = 0.0
			elif _lt > 60.0:
				_check(false, "never came down")
				_done_l = true
		"leave":
			var far := _lroot.to_global(Vector3(0.0, 0.5, -float(it.plan["pw"]) * 0.5 - 24.0)) if it else b.global_position
			var lp: Vector3 = _lroot.to_local(b.global_position)
			if it and not _at_door:
				if _toward(b, _lroot.to_global(Vector3(0.0, 0.5, -float(it.plan["pw"]) * 0.5 + 0.6)), delta, 0.2):
					_at_door = true
			elif it == null or _toward(b, far, delta, 0.4):
				_lphase = "gone"
				_lt = 0.0
			elif _lt > 30.0:
				_check(false, "never left the lobby · at %s" % lp.snapped(Vector3(0.01, 0.01, 0.01)))
				_done_l = true
		"gone":
			_step(b, Vector3.ZERO, delta)
			if _lt > 1.0:
				var c: Dictionary = _cols_a.get("_cols")["0x1111111111111111111111111111111111111111"]
				var shut: bool = _interior(_lroot) == null and not ((c["solid"] as StaticBody3D).get_child(0) as CollisionShape3D).disabled
				_check(shut, "walked away: the tower closed (interior gone, its box collider back)")
				_done_l = true


func _stair_tick(delta: float) -> void:
	_st += delta
	var b := _sw
	var it := _interior(_sroot)
	match _sphase:
		"approach":
			var door := _sroot.to_global(Vector3(0.0, 0.5, -float(it.plan["pw"]) * 0.5 - 0.4)) if it else _sroot.to_global(Vector3(0, 0.5, -3.0))
			if _toward(b, door, delta) and it != null:
				var p: Dictionary = it.plan
				_check(String(p["core"]) == "stair" and int(p["floors"]) == 4 and bool(p.get("stair", {}).get("storeys", false)),
					"walk-up opened: %s, %d storeys, storeys round the well %s" % [p["core"], p["floors"], p.get("stair", {}).get("storeys", "—")])
				_sphase = "in"
				_st = 0.0
				_slabs.call_deferred(_sroot, it)
			elif _st > 20.0:
				_check(false, "stair tower never opened")
				_done_s = true
		"in":
			var S: Dictionary = it.plan["stair"]
			var lp: Vector3 = _sroot.to_local(b.global_position)
			var r_walk: float = float(S["r_in"]) + (float(S["r_out"]) - float(S["r_in"])) * 0.66
			if Vector2(lp.x, lp.z).length() < r_walk + 0.15 or lp.y > 0.8:
				_sphase = "climb"
				_st = 0.0
			else:
				_toward(b, _sroot.to_global(Vector3(0.0, 0.5, -r_walk)), delta, 0.1)
			if _st > 15.0:
				_check(false, "never reached the stair's foot · at %s" % lp.snapped(Vector3(0.01, 0.01, 0.01)))
				_done_s = true
		"climb":
			var S: Dictionary = it.plan["stair"]
			var lp: Vector3 = _sroot.to_local(b.global_position)
			var r_walk: float = float(S["r_in"]) + (float(S["r_out"]) - float(S["r_in"])) * 0.66
			var roof_y: float = it.plan["roof_y"]
			var flat := Vector2(lp.x, lp.z)
			var tangent := Vector3(lp.z, 0.0, -lp.x).normalized()
			var pull := Vector3(-lp.x, 0.0, -lp.z).normalized() * (flat.length() - r_walk) * 2.0
			var want_l := tangent * SPEED + pull
			# past the top tread: on along the deck a little, then stop
			if lp.y > roof_y - 0.05:
				_sphase = "deck"
				_st = 0.0
			var want := _sroot.global_transform.basis * want_l
			_step(b, want, delta)
			if _st > 120.0:
				_check(false, "the climb stalled · at %s" % lp.snapped(Vector3(0.01, 0.01, 0.01)))
				_done_s = true
		"deck":
			var S: Dictionary = it.plan["stair"]
			var lp: Vector3 = _sroot.to_local(b.global_position)
			var tangent := Vector3(lp.z, 0.0, -lp.x).normalized()
			_step(b, _sroot.global_transform.basis * (tangent * SPEED) if _st < 0.6 else Vector3.ZERO, delta)
			if _st > 2.0:
				var roof_y: float = it.plan["roof_y"]
				_check(b.is_on_floor() and absf(lp.y - roof_y) < 0.1, "up the spiral onto the roof's lookout · y %.2f (deck %.2f) · on floor %s" % [lp.y, roof_y, b.is_on_floor()])
				_done_s = true


## Every storey's floor where FloorPlan says: a ray down the kept-clear way in from the front glass, a metre over each.
func _slabs(r: Node3D, it: Node3D) -> void:
	await physics_frame
	await physics_frame
	var space := r.get_world_3d().direct_space_state
	var bad := PackedStringArray()
	for l in (it.plan["levels"] as Array).slice(1):
		var y := float(l["y"])
		var at := Vector3(0.37, y + 1.0, -float(l["inner"]) * 0.5 + 0.5)  # off x 0: a slab is split there (SlabCut), a ray down a seam grazes both
		var q := PhysicsRayQueryParameters3D.create(r.to_global(at), r.to_global(at - Vector3(0.0, 2.0, 0.0)))
		var hit := space.intersect_ray(q)
		if hit.is_empty() or absf(r.to_local(hit["position"]).y - y) > 0.02:
			bad.append("%s %s" % [l["name"], "none" if hit.is_empty() else "%.2f" % r.to_local(hit["position"]).y])
	_check(bad.is_empty(), "every storey's floor stands where the plan puts it (%d)%s" % [(it.plan["levels"] as Array).size() - 1,
		"" if bad.is_empty() else " · " + ", ".join(bad)])
