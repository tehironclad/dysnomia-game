class_name LiftCar
extends Node3D
## A lift you stand in (WP 19.1, LEARNINGS §116). The town's lifts were rides: Use froze the player's physics and set its
## position each frame. This one is a place: the car is an AnimatableBody3D (it moves in the physics step, so whoever
## stands on its floor is carried by it, Godot's moving-platform rule), the doors slide (centre-opening leaves on the
## car and at every landing, each with its collider, opened together only where the car stands), every landing has a
## call button and the car a panel of floors. Use inside picks a floor; Use at a landing calls the car.
##
## The ride's profile is pure (`duration`, `travel`): accelerate, cruise, brake, never faster than ACC_MAX, which stays
## well under this moon's 3.2 m/s² so a rider going down keeps their feet on the floor. Doors never close on someone in
## the doorway; the car never moves with a door open.
##
## Setup (before add_child): stops (local y of each floor's top surface), names, sides (+1 = the doors on the car's +Z
## face at that stop, −1 = −Z: a car can open front at the ground and back at the roof), inner (car width x depth), opts.

signal arrived(stop: int)

const ACC_MAX := 1.5        ## m/s², a rider's feet stay on the floor (gravity here is 3.2)
const SAFE_ACC := 2.4       ## the most any car may take (a tall express): braking on the way up still leaves 0.8 m/s² of weight
const DOOR_S := 1.1         ## doors open or close (s)
const DWELL_S := 4.0        ## doors stay open (s)
const CAR_H := 2.5          ## inside height
const WALL_T := 0.08
const REACH := 1.8          ## a call button within reach (m, horizontal)
const OPENING := 1.1        ## the doorway's clear width

var stops := PackedFloat32Array([0.0, 4.0])
var names := PackedStringArray(["GROUND", "UP"])
var sides := PackedInt32Array([1, 1])
var inner := Vector2(2.0, 2.0)
var top_v := 3.0             ## cruise speed (m/s)
var acc := ACC_MAX           ## m/s² (opts "acc", never over SAFE_ACC)
var accent := Color(0.55, 0.95, 1.0)
var frame_mat: Material
var glass_mat: Material
var dwell := DWELL_S         ## how long the doors stay open (a preview holds them open)
var managed := false         ## the host decides when this lift's prompt shows (focus() + use())
var sign_y := CAR_H + 0.42   ## the floor sign over each landing (opts "sign_y": on the header, where a slab sits close above)
var landing_lamps := true    ## a lamp over every landing (opts "lamps": a host that lights its own floors turns them off)

var car: AnimatableBody3D
var at := 0                  ## the stop the car is at (or last left)
var state := "closed"        ## closed | opening | open | closing | moving
var door := 0.0              ## 0 closed … 1 open (the car's doors and the landing's where it stands)
var _target := -1
var _t := 0.0
var _from_y := 0.0
var _queue: Array = []
var _leaves := {}            ## side → [left leaf node, right leaf node] on the car
var _landing_leaves: Array = []  ## per stop: [left, right] (StaticBody3D each)
var _panel_label: Label3D
var _hall_labels: Array = []
var _hud: Node
var _player: Node3D
var _focus := ""


# --- Pure ----------------------------------------------------------------------------------------------------------

## Seconds a ride of `h` m takes at `v` m/s cruise and `a` m/s² (triangular when too short to reach `v`).
static func duration(h: float, v: float = 3.0, a: float = ACC_MAX) -> float:
	h = absf(h)
	var d_acc := v * v / (2.0 * a)
	if h <= 2.0 * d_acc:
		return 2.0 * sqrt(h / a)
	return 2.0 * v / a + (h - 2.0 * d_acc) / v


## Metres covered after `t` s of a ride of `h` m (0 → h, monotonic, smooth in speed).
static func travel(t: float, h: float, v: float = 3.0, a: float = ACC_MAX) -> float:
	h = absf(h)
	var T := duration(h, v, a)
	t = clampf(t, 0.0, T)
	var peak := minf(v, sqrt(h * a))
	var ta := peak / a
	if t < ta:
		return 0.5 * a * t * t
	if t > T - ta:
		var r := T - t
		return h - 0.5 * a * r * r
	return 0.5 * a * ta * ta + peak * (t - ta)


## Pure: is a point (car-local) inside the car's floor area, standing (0 ≤ y ≤ CAR_H)?
static func inside(local: Vector3, inner_size: Vector2) -> bool:
	return absf(local.x) <= inner_size.x * 0.5 and absf(local.z) <= inner_size.y * 0.5 and local.y > -0.3 and local.y < CAR_H


## Pure: is a point (car-local) in the doorway band of a face (side ±1), where a closing door would strike it?
static func in_doorway(local: Vector3, inner_size: Vector2, side: int) -> bool:
	var face_z := inner_size.y * 0.5 * side
	# 0.55 m either side of the door line, but in a small car (a tower's 1.3 m) never so far in that a rider standing in
	# the middle holds the doors open: a capsule (r 0.3) is struck only within 0.45 of the leaves
	var d := (local.z - face_z) * side  # > 0 outside the car, < 0 inside
	var inward := minf(0.55, inner_size.y * 0.5 - 0.2)
	return d > -inward and d < 0.55 and absf(local.x) < OPENING * 0.5 + 0.3 and local.y > -0.3 and local.y < CAR_H


# --- Build ---------------------------------------------------------------------------------------------------------

func setup(p_stops: PackedFloat32Array, p_names: PackedStringArray, p_sides: PackedInt32Array, p_inner: Vector2 = Vector2(2.0, 2.0),
		opts: Dictionary = {}) -> LiftCar:
	stops = p_stops
	names = p_names
	sides = p_sides
	inner = p_inner
	top_v = float(opts.get("top_v", 3.0))
	acc = clampf(float(opts.get("acc", ACC_MAX)), 0.3, SAFE_ACC)
	accent = opts.get("accent", accent)
	at = int(opts.get("start", 0))
	managed = bool(opts.get("managed", false))
	landing_lamps = bool(opts.get("lamps", true))
	sign_y = float(opts.get("sign_y", sign_y))
	frame_mat = opts.get("frame_mat", FairKit.paint(Color(0.3, 0.31, 0.35), 0.4, 0.6, 0.3))
	glass_mat = opts.get("glass_mat", FairKit.glass(Color(0.75, 0.9, 1.0, 0.14)))
	return self


## Who to show prompts to and whom to watch (the host's HUD and the player).
func bind(hud: Node, player: Node3D) -> void:
	_hud = hud
	_player = player


func _ready() -> void:
	_build_shaft()
	_build_car()
	for i in stops.size():
		_build_landing(i)
	car.position = Vector3(0.0, stops[at], 0.0)
	_refresh_labels()


func _faces() -> Array:
	var out: Array = []
	for s in sides:
		if not out.has(int(s)):
			out.append(int(s))
	return out


func _build_shaft() -> void:
	var top := stops[stops.size() - 1] + CAR_H + 0.5
	var hx := inner.x * 0.5 + 0.22
	var hz := inner.y * 0.5 + 0.22
	for c in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-hx, hz), Vector2(hx, hz)]:
		var post := MeshInstance3D.new()
		post.mesh = BevelMesh.box(Vector3(0.14, top - stops[0] + 0.2, 0.14), 0.03, 2)
		post.material_override = frame_mat
		post.position = Vector3(c.x, (top + stops[0]) * 0.5, c.y)
		add_child(post)
		Solid.box(self, Vector3(0.14, top - stops[0], 0.14), Vector3(c.x, (top + stops[0]) * 0.5, c.y))
	# The guide rails: hairlines of the accent up the two sides the doors don't use
	var rail := FairKit.glow(accent, 1.4, 0.5)
	for sx in [-1.0, 1.0]:
		FairKit.box(self, Vector3(0.025, top - stops[0], 0.025), Vector3(sx * (hx - 0.04), (top + stops[0]) * 0.5, 0.0), rail)
	var head := MeshInstance3D.new()
	head.mesh = BevelMesh.box(Vector3(hx * 2.0 + 0.3, 0.32, hz * 2.0 + 0.3), 0.05, 2)
	head.material_override = frame_mat
	head.position = Vector3(0.0, top + 0.16, 0.0)
	add_child(head)
	# The pit: a dark well floor and a sill so the shaft reads as one
	var pit := MeshInstance3D.new()
	pit.mesh = BevelMesh.box(Vector3(hx * 2.0, 0.1, hz * 2.0), 0.02, 1)
	pit.material_override = FairKit.paint(Color(0.06, 0.06, 0.08), 0.9, 0.2)
	pit.position = Vector3(0.0, stops[0] - 0.16, 0.0)
	add_child(pit)


func _build_car() -> void:
	car = AnimatableBody3D.new()
	car.name = "Car"
	car.sync_to_physics = true
	car.set_meta("built", true)
	add_child(car)
	var w := inner.x
	var d := inner.y
	# Floor: a slab whose top is the car's y 0 (flush with each landing), a ceiling with a light, walls
	_car_piece(BevelMesh.box(Vector3(w + 0.16, 0.14, d + 0.16), 0.04, 2), Vector3(0.0, -0.07, 0.0), frame_mat, Vector3(w + 0.16, 0.14, d + 0.16))
	_car_piece(BevelMesh.box(Vector3(w + 0.16, 0.12, d + 0.16), 0.04, 2), Vector3(0.0, CAR_H + 0.06, 0.0), frame_mat, Vector3(w + 0.16, 0.12, d + 0.16))
	var tread := MeshInstance3D.new()
	tread.mesh = BevelMesh.box(Vector3(w - 0.1, 0.012, d - 0.1), 0.004, 1)
	tread.material_override = FairKit.paint(Color(0.14, 0.15, 0.17), 0.8, 0.3)
	tread.position = Vector3(0.0, 0.006, 0.0)
	car.add_child(tread)
	var lamp := FairKit.glow(accent.lerp(Color.WHITE, 0.6), 2.2, 1.2)
	FairKit.box(car, Vector3(w * 0.7, 0.01, 0.04), Vector3(0.0, CAR_H - 0.006, -d * 0.2), lamp)
	FairKit.box(car, Vector3(w * 0.7, 0.01, 0.04), Vector3(0.0, CAR_H - 0.006, d * 0.2), lamp)
	# Its own light, soft: a small car's walls are close to it, so the energy goes with the car and the highlights stay low
	var car_light := FairKit.omni(car, Vector3(0.0, CAR_H - 0.35, 0.0), accent.lerp(Color.WHITE, 0.7), 0.9 * clampf(minf(w, d) / 2.2, 0.35, 1.0), 4.0, 0.6)
	car_light.omni_attenuation = 1.0
	car_light.light_specular = 0.12
	var faces := _faces()
	# The two sides (±X) are glass in a frame, a handrail across each
	for sx in [-1.0, 1.0]:
		_car_piece(FairKit.box_mesh(Vector3(0.02, CAR_H, d)), Vector3(sx * (w * 0.5 + 0.02), CAR_H * 0.5, 0.0), glass_mat, Vector3(WALL_T, CAR_H, d))
		_frame_edges(Vector3(sx * (w * 0.5 + 0.04), 0.0, 0.0), d, true)
		FairKit.beam(car, Vector3(sx * (w * 0.5 - 0.05), 0.95, -d * 0.4), Vector3(sx * (w * 0.5 - 0.05), 0.95, d * 0.4), 0.02, FairKit.paint(Color(0.78, 0.8, 0.84), 0.2, 0.95), 10)
	# The ends (±Z): a door set where a stop opens on that face, else glass
	for sz in [-1, 1]:
		var z: float = sz * (d * 0.5 + 0.03)
		if faces.has(sz):
			_door_set(car, z, sz, true)
		else:
			_car_piece(FairKit.box_mesh(Vector3(w, CAR_H, 0.02)), Vector3(0.0, CAR_H * 0.5, z), glass_mat, Vector3(w, CAR_H, WALL_T))
	# The panel of floors, inside by the first door
	var face0 := int(sides[0]) if sides.size() > 0 else 1
	_panel_label = FairKit.label(car, "", Vector3(w * 0.5 - 0.06, 1.35, face0 * (d * 0.5 - 0.35)), 22, accent * 1.3, -PI * 0.5, Color(0.0, 0.03, 0.04), 0.0035)
	_panel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _car_piece(mesh: Mesh, at_pos: Vector3, mat: Material, collide: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at_pos
	car.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = collide
	cs.shape = sh
	cs.position = at_pos
	car.add_child(cs)


## A frame's uprights and rails round a side panel (thin bevelled bars).
func _frame_edges(at_pos: Vector3, depth: float, along_z: bool) -> void:
	for e in [-1.0, 1.0]:
		var bar := MeshInstance3D.new()
		bar.mesh = BevelMesh.box(Vector3(0.06, CAR_H, 0.06), 0.015, 1)
		bar.material_override = frame_mat
		bar.position = at_pos + (Vector3(0.0, CAR_H * 0.5, e * depth * 0.5) if along_z else Vector3(e * depth * 0.5, CAR_H * 0.5, 0.0))
		car.add_child(bar)


## A door set at z (on `host`): fixed jamb panels either side, a header over the opening and two leaves that slide behind
## the jambs. On the car the leaves carry their own CollisionShape3D on the car body; at a landing they are bodies.
func _door_set(host: Node3D, z: float, side: int, on_car: bool) -> Array:
	var w := inner.x
	var jamb_w := (w - OPENING) * 0.5 + 0.1
	for sx in [-1.0, 1.0]:
		var jx: float = sx * (OPENING * 0.5 + jamb_w * 0.5)
		var jamb := MeshInstance3D.new()
		jamb.mesh = BevelMesh.box(Vector3(jamb_w, CAR_H, 0.07), 0.02, 2)
		jamb.material_override = frame_mat
		jamb.position = Vector3(jx, CAR_H * 0.5, z)
		host.add_child(jamb)
		_collider(host, Vector3(jamb_w, CAR_H, 0.08), Vector3(jx, CAR_H * 0.5, z), on_car)
	var header := MeshInstance3D.new()
	header.mesh = BevelMesh.box(Vector3(w + 0.12, 0.2, 0.09), 0.03, 2)
	header.material_override = frame_mat
	header.position = Vector3(0.0, CAR_H + 0.1, z)
	host.add_child(header)
	var leaves: Array = []
	var leaf_mat := FairKit.paint(Color(0.66, 0.68, 0.72), 0.36, 0.55, 0.4)  # brushed steel, half metal: a pure metal reads black under a night sky
	var strip := FairKit.glow(accent, 1.8, 0.8)
	for sx in [-1.0, 1.0]:
		var leaf: Node3D
		if on_car:
			leaf = Node3D.new()
			host.add_child(leaf)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(OPENING * 0.5 + 0.04, CAR_H - 0.04, 0.05)
			cs.shape = sh
			cs.position = Vector3(0.0, CAR_H * 0.5, z + side * 0.05)
			host.add_child(cs)
			leaf.set_meta("shape", cs)
		else:
			var body := StaticBody3D.new()
			host.add_child(body)
			var cs2 := CollisionShape3D.new()
			var sh2 := BoxShape3D.new()
			sh2.size = Vector3(OPENING * 0.5 + 0.04, CAR_H - 0.04, 0.05)
			cs2.shape = sh2
			cs2.position = Vector3(0.0, CAR_H * 0.5, 0.0)
			body.add_child(cs2)
			leaf = body
		# Car leaves run just outside the car's jambs; a landing's run just inside its own (between the car and the jambs),
		# so they slide away behind the landing's wall, as a landing door does
		leaf.position = Vector3(sx * OPENING * 0.25, 0.0, z + side * (0.05 if on_car else -0.07))
		var face := MeshInstance3D.new()
		face.mesh = BevelMesh.box(Vector3(OPENING * 0.5 + 0.02, CAR_H - 0.04, 0.045), 0.012, 2)
		face.material_override = leaf_mat
		face.position = Vector3(0.0, CAR_H * 0.5, 0.0)
		leaf.add_child(face)
		# A lit hairline down the meeting edge, a window slot at eye height
		FairKit.box(leaf, Vector3(0.012, CAR_H - 0.3, 0.05), Vector3(-sx * (OPENING * 0.25 - 0.012), CAR_H * 0.5, 0.0), strip)
		FairKit.box(leaf, Vector3(OPENING * 0.25, 0.5, 0.05), Vector3(0.0, 1.55, 0.0), glass_mat)
		leaf.set_meta("closed_x", sx * OPENING * 0.25)
		leaf.set_meta("open_x", sx * (OPENING * 0.25 + OPENING * 0.5))
		leaves.append(leaf)
	if on_car:
		_leaves[side] = leaves
	return leaves


func _collider(host: Node3D, size: Vector3, at_pos: Vector3, on_car: bool) -> void:
	if on_car:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.position = at_pos
		host.add_child(cs)
	else:
		Solid.box(host, size, at_pos)


## Landing i: its door set facing the car at that stop's face, a call button post beside it and a floor sign over it.
func _build_landing(i: int) -> void:
	var side := int(sides[i])
	var landing := Node3D.new()
	landing.name = "Landing%d" % i
	landing.position = Vector3(0.0, stops[i], 0.0)
	add_child(landing)
	var z := side * (inner.y * 0.5 + 0.2)
	_landing_leaves.append(_door_set(landing, z, side, false))
	# The sill bridges the car's floor and the landing (a plate you walk over, flush)
	var sill := MeshInstance3D.new()
	sill.mesh = BevelMesh.box(Vector3(OPENING + 0.2, 0.04, 0.32), 0.01, 1)
	sill.material_override = FairKit.paint(Color(0.55, 0.57, 0.6), 0.3, 0.9)
	sill.position = Vector3(0.0, -0.02, side * (inner.y * 0.5 + 0.27))  # clear of the passing car's slab (to d/2 + 0.08)
	landing.add_child(sill)
	Solid.box(landing, Vector3(OPENING + 0.2, 0.06, 0.32), Vector3(0.0, -0.03, side * (inner.y * 0.5 + 0.27)))
	# Call button: a post on the landing side, the button lit when called
	var bx := OPENING * 0.5 + 0.5
	var post := MeshInstance3D.new()
	post.mesh = BevelMesh.box(Vector3(0.16, 1.2, 0.1), 0.03, 2)
	post.material_override = frame_mat
	post.position = Vector3(bx, 0.6, z + side * 0.12)
	landing.add_child(post)
	var btn := FairKit.mesh(landing, FairKit.cyl_mesh(0.035, 0.035, 0.02, 16), Vector3(bx, 1.05, z + side * 0.18), FairKit.glow(accent, 2.0, 1.0),
		Vector3(PI * 0.5, 0.0, 0.0), false)
	btn.name = "CallButton"
	var sign := FairKit.label(landing, "", Vector3(0.0, sign_y, z + side * 0.07), 26, accent * 1.3, 0.0 if side > 0 else PI,
		Color(0.0, 0.03, 0.04), 0.004)
	_hall_labels.append(sign)
	# The landing is lit: a soffit strip under the header and a warm-white lamp over where you wait, so the doors read
	# as an entrance at night (and light whoever steps out)
	FairKit.box(landing, Vector3(OPENING + 0.3, 0.015, 0.05), Vector3(0.0, CAR_H + 0.005, z + side * 0.09), FairKit.glow(accent.lerp(Color.WHITE, 0.55), 2.4, 1.0))
	for sx in [-1.0, 1.0]:  # the doorway's sides: two lit hairlines up the jambs' faces
		FairKit.box(landing, Vector3(0.015, CAR_H - 0.1, 0.02), Vector3(sx * (OPENING * 0.5 + 0.03), CAR_H * 0.5, z + side * 0.05), FairKit.glow(accent, 1.6, 0.7))
	if landing_lamps:
		FairKit.omni(landing, Vector3(0.0, CAR_H + 0.1, z + side * 0.7), accent.lerp(Color(1.0, 0.95, 0.88), 0.7), 1.1, 4.5, 0.4)
	# Screens: at every floor the shaft's other three faces are glass to above head height, so nobody on that floor
	# can step into the shaft (under a car coming down) from the side; between floors the shaft stays open (posts, rails)
	var hx := inner.x * 0.5 + 0.22
	var hz := inner.y * 0.5 + 0.22
	var sh := CAR_H + 0.3
	for sx in [-1.0, 1.0]:
		_screen(landing, Vector3(0.05, sh, hz * 2.0 - 0.14), Vector3(sx * hx, sh * 0.5, 0.0))
	_screen(landing, Vector3(hx * 2.0 - 0.14, sh, 0.05), Vector3(0.0, sh * 0.5, -side * hz))


func _screen(host: Node3D, size: Vector3, at_pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BevelMesh.box(size, 0.01, 1)
	mi.material_override = glass_mat
	mi.position = at_pos
	host.add_child(mi)
	var rail := FairKit.glow(accent, 1.2, 0.4)  # a lit hairline along its top, so the glass reads
	FairKit.box(host, Vector3(maxf(size.x, 0.03), 0.02, maxf(size.z, 0.03)), at_pos + Vector3(0.0, size.y * 0.5, 0.0), rail)
	Solid.box(host, Vector3(maxf(size.x, 0.06), size.y, maxf(size.z, 0.06)), at_pos)


# --- Running -------------------------------------------------------------------------------------------------------

## Previews: the car stands at stop `i` with its doors open and holds them (no ride).
func park(i: int) -> void:
	at = clampi(i, 0, stops.size() - 1)
	_queue.clear()
	_target = -1
	dwell = 1e9
	if car:
		car.position = Vector3(0.0, stops[at], 0.0)
	door = 1.0
	_set_state("open")
	_t = 0.0
	if car:
		_place_leaves()
		_refresh_labels()


## Asks the car to stop `i` (queued if it is busy). Returns false for a bad stop.
func call_to(i: int) -> bool:
	if i < 0 or i >= stops.size():
		return false
	if i == at and state != "moving":
		if state == "closed" or state == "closing":
			_set_state("opening")
		elif state == "open":
			_t = 0.0  # hold the doors
		return true
	if not _queue.has(i) and i != _target:
		_queue.append(i)
	_refresh_labels()
	return true


func _set_state(s: String) -> void:
	state = s
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		"closed":
			if not _queue.is_empty():
				_target = int(_queue.pop_front())
				if _target == at:
					_set_state("opening")
				else:
					_from_y = stops[at]
					_set_state("moving")
					_refresh_labels()
		"opening":
			door = clampf(_t / DOOR_S, 0.0, 1.0)
			if door >= 1.0:
				_set_state("open")
		"open":
			if _t >= dwell or (not _queue.is_empty() and _t >= 1.2):
				if _someone_in_doorway():
					_t = dwell * 0.5
				else:
					_set_state("closing")
		"closing":
			door = clampf(1.0 - _t / DOOR_S, 0.0, 1.0)
			if _someone_in_doorway():
				_set_state("opening")
				_t = (door) * DOOR_S  # reopen from where the leaves are
			elif door <= 0.0:
				_set_state("closed")
		"moving":
			var h := stops[_target] - _from_y
			var T := duration(h, top_v, acc)
			var d := travel(_t, h, top_v, acc)
			car.position = Vector3(0.0, _from_y + signf(h) * d, 0.0)
			if _t >= T:
				car.position = Vector3(0.0, stops[_target], 0.0)
				at = _target
				_target = -1
				_set_state("opening")
				_refresh_labels()
				arrived.emit(at)
	_place_leaves()


func _place_leaves() -> void:
	var f := door * door * (3.0 - 2.0 * door)  # eased
	var here_side := int(sides[at]) if state != "moving" else 0
	for side in _leaves:
		var open_f := f if int(side) == here_side else 0.0
		for leaf in _leaves[side]:
			_slide(leaf, open_f)
	for i in _landing_leaves.size():
		var open_f := f if i == at and state != "moving" else 0.0
		for leaf in _landing_leaves[i]:
			_slide(leaf, open_f)


func _slide(leaf: Node3D, f: float) -> void:
	var x := lerpf(float(leaf.get_meta("closed_x")), float(leaf.get_meta("open_x")), f)
	leaf.position.x = x
	if leaf.has_meta("shape"):
		var cs := leaf.get_meta("shape") as CollisionShape3D
		cs.position.x = x


func _someone_in_doorway() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var local := car.to_local(_player.global_position)
	if in_doorway(local, inner, int(sides[at])):
		return true
	return false


## Is the player standing in the car?
func rider_inside() -> bool:
	return _player != null and is_instance_valid(_player) and inside(car.to_local(_player.global_position), inner)


## The landing the player is near (call-button reach, same floor), or −1.
func landing_near(p: Vector3) -> int:
	var local := to_local(p)
	if inside(car.to_local(p), inner):
		return -1
	for i in stops.size():
		if absf(local.y - stops[i]) < 1.6 and Vector2(local.x, local.z - _wait_z(i)).length() < REACH:
			return i
	return -1


## Where someone waits for the car at stop i (world): a host's console or tour walks you here.
func wait_point(i: int) -> Vector3:
	return to_global(Vector3(0.0, stops[clampi(i, 0, stops.size() - 1)], _wait_z(clampi(i, 0, stops.size() - 1))))


## Where someone waits for the car at stop i (local z, in front of its landing doors).
func _wait_z(i: int) -> float:
	return int(sides[i]) * (inner.y * 0.5 + 0.9)


## What Use would do for the player at `p` and how far: {d, text, act: "pick"|"call"|""}.
func focus(p: Vector3) -> Dictionary:
	if rider_inside() and state == "moving" and _target >= 0:
		# Riding: how high and how fast (no key: Use waits for the doors)
		var h := absf(stops[_target] - _from_y)
		var v := absf(travel(_t + 0.05, h, top_v, acc) - travel(_t - 0.05, h, top_v, acc)) * 10.0
		return {"d": 0.0, "text": "LIFT %s %s · %d m · %d m/s" % ["▲" if stops[_target] > _from_y else "▼", names[_target],
			int(round(car.position.y - stops[0])), int(round(v))], "act": "ride"}
	if rider_inside():
		var nxt := _other_stop()
		var text := "%s  Lift · %s" % [ControlsHelp.key_of("interact"), ("to %s" % names[nxt]) if stops.size() == 2 else "pick a floor"]
		return {"d": 0.0, "text": text, "act": "pick"}
	var i := landing_near(p)
	if i >= 0 and not (i == at and (state == "open" or state == "opening")):
		return {"d": to_local(p).distance_to(Vector3(0.0, stops[i], _wait_z(i))),
			"text": "%s  Call the lift · %s" % [ControlsHelp.key_of("interact"), names[i]], "act": "call", "stop": i}
	return {"d": INF, "text": "", "act": ""}


func _other_stop() -> int:
	return (at + 1) % stops.size() if stops.size() == 2 else at


## Does what focus() said. Several floors: a list to pick from (TicketChoice's popup: just choices, no ticket).
func use() -> void:
	if _player == null:
		return
	var f := focus(_player.global_position)
	match String(f["act"]):
		"call":
			call_to(int(f["stop"]))
		"pick":
			if stops.size() == 2:
				call_to(_other_stop())
			else:
				var opts: Array = []
				for i in stops.size():
					if i != at:
						opts.append({"text": names[i], "note": "%+.0f m" % (stops[i] - stops[at]), "do": call_to.bind(i)})
				TicketChoice.popup(self, "LIFT · %s" % names[at], "Pick a floor: the doors close, the car goes there and opens.", opts)


func _process(_delta: float) -> void:
	if managed or _player == null or _hud == null or not _player.is_physics_processing():
		return
	var f := focus(_player.global_position)
	var want := String(f["text"]) if float(f["d"]) < REACH + 0.6 else ""
	if want != _focus:
		_focus = want
		if want == "":
			_hud.hide_prompt()
		else:
			_hud.show_prompt(want)


func _unhandled_input(event: InputEvent) -> void:
	if managed or _focus == "" or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	use()


func _refresh_labels() -> void:
	var where := names[at] if state != "moving" else "%s %s" % ["▲" if stops[_target] > car.position.y else "▼", names[_target]]
	for l in _hall_labels:
		(l as Label3D).text = where
	if _panel_label:
		var rows: PackedStringArray = []
		for i in range(stops.size() - 1, -1, -1):
			rows.append(("● " if i == at and state != "moving" else "○ ") + names[i])
		_panel_label.text = "\n".join(rows)
