class_name AntikytheraMachine
extends Node3D
## Her Antikythera, hung in the abyss under the Void's glass (Antikythera holds the rules; 2026-12-06).
##
## Two great bronze wheels just under the platform, her Ա (224 teeth, the hub at the Kronecker Point VOID) and her Է (223,
## the Saros), nearly touching as in the original's 224 : 223, with her seven smaller wheels on their rims; under them a
## glass deck with each part's MONIAC chamber (hers: Income Y 600 mm, Consumption C 450 mm, …) on its arbor, and her three
## drives that are not on the chain (WAR, VITUS, WORLD) as uncut blanks. A crank stands on the platform over Ա's arbor;
## a glass lift at the rim goes down to the deck. The crank runs the game's cascade read (Cascade.read: nine eth_calls
## from your wallet, one block); each gear turns a full turn and on to its number's tooth, and rings her EDO-22 note when
## it settles. Ա ticks one tooth a block. A hop that fails leaves its gear still, its plate "—". Ours: the layout, the
## sizes (her module ×), the lift and deck, the fill (tooth ÷ teeth), the bells.

signal settled(part: int)

const WHEEL_Y := -2.4      ## the gear plane (the platform's glass is 0.4 m thick, its top at 0)
const DECK_Y := -5.2       ## the catwalk deck's top
const DECK_R := 12.6
const HUB_C := Vector2(-4.85, -2.0)
const SAROS_C := Vector2(4.85, -2.0)
const GAP := 0.1
## The small wheels: [part, host (0 = Ա, 6 = Է), angle around the host (deg; x = cos, z = sin)].
const SMALL := [[1, 0, 150.0], [2, 0, 180.0], [3, 0, 222.0], [4, 0, 95.0], [5, 6, 30.0], [7, 6, -40.0], [8, 6, 85.0]]
const LIFT_ANGLE := 160.0
const LIFT_R := 10.45
const LIFT_PAD_R := 1.45
const CRANK_REACH := 1.9
const BRONZE := Color("#b08d57")
const BRONZE_DARK := Color("#6e5333")
const WATER := Color(0.25, 0.75, 1.0, 0.55)
const LIT := Color("#ffd36b")

var gears: Array = []      # Node3D per part (rotates)
var centres: Array = []    # Vector2 per part
var plates: Array = []     # Label3D per part
var fills: Array = []      # MeshInstance3D per part (the water), or null
var heights: Array = []    # chamber height per part (0 = no tank)
var crank_at := Vector3.ZERO
var lift: Node3D
var lift_down := false
var reads: Array = []      # Antikythera.readings of the last crank
var block := -1
var busy := false
var _cur: Array = []       # teeth turned so far (float) per part
var _target: Array = []    # teeth to reach (float) per part; == cur when at rest
var _rings: Array = []     # bool: ring when it gets there
var _crank_arm: Node3D
var _crank_spin := 0.0
var _bells := {}           # part → AudioStreamWAV (rendered on a worker thread)
var _bell_task := -1
var _bell_detent = null
var _status: Label3D
var _hub_block := -1
var _click_acc := 0.0
var _screw_node: Node3D
var _saros_hand: Node3D
var _tank_r: Array = []
var _plate_full: Array = []   # the plate's whole text (read up close)
var _plate_far: Array = []    # its short text (from afar)
var _plate_t := 0.0
const PLATE_NEAR_M := 4.5


func build(detent = null) -> void:
	name = "Antikythera"
	for i in Antikythera.PARTS.size():
		centres.append(Vector2.ZERO)
		gears.append(null)
		plates.append(null)
		fills.append(null)
		heights.append(0.0)
		_tank_r.append(0.0)
		_cur.append(0.0)
		_target.append(0.0)
		_rings.append(false)
		reads.append({})
	centres[0] = HUB_C
	centres[6] = SAROS_C
	for s in SMALL:
		var host: Vector2 = centres[int(s[1])]
		var rh := Antikythera.radius(int(Antikythera.PARTS[int(s[1])]["teeth"]))
		var r := Antikythera.radius(int(Antikythera.PARTS[int(s[0])]["teeth"]))
		var a := deg_to_rad(float(s[2]))
		centres[int(s[0])] = host + Vector2(cos(a), sin(a)) * (rh + r + GAP)
	var bronze := _bronze(BRONZE, 0.34)
	var dark := _bronze(BRONZE_DARK, 0.5)
	for i in Antikythera.PARTS.size():
		_gear(i, bronze)
		_chamber(i, dark)
	_deck(dark)
	_blanks(dark)
	_crank(bronze, dark)
	_saros_dial(bronze)
	_lift()
	_lights()
	_moniac_valves(dark)
	render_bells(detent)


# --- Building -------------------------------------------------------------------------------------

func _gear(i: int, mat: Material) -> void:
	var p: Dictionary = Antikythera.PARTS[i]
	var teeth := int(p["teeth"])
	var big := teeth > 100
	var c: Vector2 = centres[i]
	var g := Node3D.new()
	g.name = "Gear_%s" % p["name"]
	g.position = Vector3(c.x, WHEEL_Y, c.y)
	add_child(g)
	var mi := MeshInstance3D.new()
	mi.mesh = GearMesh.make(teeth, Antikythera.MODULE, 0.16 if big else 0.12)
	mi.material_override = mat
	g.add_child(mi)
	# Tooth 0's mark: a lit notch on the rim (the index reads it against the fixed pointer).
	var rp := Antikythera.radius(teeth)
	var mark := _box(Vector3(0.1, 0.03, maxf(0.12, rp * 0.08)), Vector3(0, 0.1 if big else 0.08, rp - maxf(0.12, rp * 0.08) * 0.5 - 0.06), _glow(LIT, 2.4))
	g.add_child(mark)
	# Her letter's name on the wheel's top face, read from the platform through the glass.
	var lab := Label3D.new()
	lab.text = String(p["name"]) if not big else "%s · %d" % [p["name"], teeth]
	lab.font = DeepFieldTheme.display_font()
	lab.font_size = 96 if big else 40
	lab.pixel_size = 0.012 if big else 0.006
	lab.modulate = Color(1.0, 0.9, 0.7, 0.85)
	lab.outline_size = 0
	lab.rotation_degrees = Vector3(-90, 0, 0)
	lab.position = Vector3(0, 0.1 if big else 0.07, -rp * 0.42 if big else 0.0)
	g.add_child(lab)
	if big:
		var sub := Label3D.new()
		sub.text = "VOID · the reference hub" if i == 0 else "SAROS · Phoebe"
		sub.font = DeepFieldTheme.mono_font()
		sub.font_size = 48
		sub.pixel_size = 0.01
		sub.modulate = Color(1.0, 0.9, 0.7, 0.6)
		sub.rotation_degrees = Vector3(-90, 0, 0)
		sub.position = Vector3(0, 0.1, rp * 0.45)
		g.add_child(sub)
	# The fixed pointer at the front of each wheel (+Z): the tooth under it is the reading.
	var ptr := _box(Vector3(0.05, 0.05, 0.35), Vector3(c.x, WHEEL_Y + (0.14 if big else 0.11), c.y + rp + 0.2), _glow(Color(0.6, 0.9, 1.0), 2.0))
	add_child(ptr)
	gears[i] = g


func _chamber(i: int, dark: Material) -> void:
	var p: Dictionary = Antikythera.PARTS[i]
	var c: Vector2 = centres[i]
	var teeth := int(p["teeth"])
	var rp := Antikythera.radius(teeth)
	var top_y := WHEEL_Y - (0.08 if teeth > 100 else 0.06)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	glass.rim_enabled = true
	glass.rim = 0.8
	var h := 0.0
	var tank_r := clampf(rp * 0.55, 0.22, 0.5)
	if int(p["head_mm"]) > 0:
		h = 0.45 + float(p["head_mm"]) / 600.0 * 2.0  # her heads, scaled (600 mm → 2.45 m)
	elif i == 0:
		h = 0.4  # her Header & Sump: a wide basin under the hub
		tank_r = 2.2
	heights[i] = h
	_tank_r[i] = tank_r
	# The arbor: from the wheel down to the chamber (or the deck).
	var arbor_len := top_y - (DECK_Y + maxf(h, 0.05))
	if arbor_len > 0.05:
		var arbor := _cyl(0.05 if teeth < 100 else 0.12, arbor_len, dark)
		arbor.position = Vector3(c.x, DECK_Y + maxf(h, 0.05) + arbor_len * 0.5, c.y)
		add_child(arbor)
	if h > 0.0:
		var tank := _cyl(tank_r, h, glass)
		tank.position = Vector3(c.x, DECK_Y + h * 0.5, c.y)
		add_child(tank)
		var band := _cyl(tank_r + 0.03, 0.06, dark)
		band.position = Vector3(c.x, DECK_Y + h, c.y)
		add_child(band)
		var water := StandardMaterial3D.new()
		water.albedo_color = WATER
		water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water.emission_enabled = true
		water.emission = Color(0.2, 0.6, 1.0)
		water.emission_energy_multiplier = 0.6
		# WP 26.4: her head, a lit ring at its height on the glass (600 mm → 2 m, as the tank is sized).
		var head := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = tank_r * 1.0
		tm.outer_radius = tank_r * 1.06
		head.mesh = tm
		head.material_override = _glow(LIT, 1.4)
		head.position = Vector3(c.x, DECK_Y + float(p["head_mm"]) / 600.0 * 2.0, c.y)
		add_child(head)
		var fill := _cyl(tank_r * 0.94, 1.0, water)
		fill.position = Vector3(c.x, DECK_Y, c.y)
		fill.scale = Vector3(1, 0.001, 1)
		add_child(fill)
		fills[i] = fill
	elif i == 7:
		_throttle(c, dark)
	elif i == 8:
		_screw(c, dark)
	# The plate on a brass post beside it.
	var post_at := c + Vector2(0.0, tank_r + 0.35) if h > 0.0 and i != 0 else c + Vector2(0.0, rp * 0.5 + 0.6)
	if i == 0:
		post_at = c + Vector2(1.2, 2.9)
	var post := _cyl(0.03, 1.2, dark)
	post.position = Vector3(post_at.x, DECK_Y + 0.6, post_at.y)
	add_child(post)
	var pl := Label3D.new()
	pl.font = DeepFieldTheme.mono_font()
	pl.font_size = 28
	pl.pixel_size = 0.0042
	pl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pl.modulate = Color(1.0, 0.93, 0.8, 0.95)
	pl.outline_size = 6
	pl.outline_modulate = Color(0.08, 0.04, 0.0, 0.9)
	pl.position = Vector3(post_at.x, DECK_Y + 1.55, post_at.y)
	add_child(pl)
	plates[i] = pl
	_plate_full.append(Antikythera.plate_text(i, {}))
	_plate_far.append(Antikythera.plate_short(i, {}))
	pl.text = _plate_far[i]


## Her Ը: the liquidity and interest throttle (her 25,000 uL/s): a pipe with a hand wheel.
func _throttle(c: Vector2, dark: Material) -> void:
	var pipe := _cyl(0.09, 1.6, _glass_tint(Color(0.6, 0.85, 1.0, 0.3)))
	pipe.rotation_degrees = Vector3(0, 0, 90)
	pipe.position = Vector3(c.x, DECK_Y + 0.7, c.y)
	add_child(pipe)
	var valve := _cyl(0.18, 0.3, dark)
	valve.position = Vector3(c.x, DECK_Y + 0.7, c.y)
	add_child(valve)
	var wheel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.22
	t.outer_radius = 0.27
	wheel.mesh = t
	wheel.material_override = _glow(Color(0.85, 0.2, 0.2), 0.6)
	wheel.position = Vector3(c.x, DECK_Y + 1.05, c.y)
	add_child(wheel)
	var stem := _cyl(0.03, 0.35, dark)
	stem.position = Vector3(c.x, DECK_Y + 0.88, c.y)
	add_child(stem)


## Her Թ: the Archimedean return screw (her 300 RPM; ours turns slower): a helix in a tilted glass tube.
func _screw(c: Vector2, dark: Material) -> void:
	var root := Node3D.new()
	root.position = Vector3(c.x, DECK_Y + 0.75, c.y)
	root.rotation_degrees = Vector3(0, 0, 35)
	add_child(root)
	var tube := _cyl(0.2, 1.8, _glass_tint(Color(0.7, 0.85, 1.0, 0.18)))
	root.add_child(tube)
	_screw_node = Node3D.new()
	root.add_child(_screw_node)
	for k in 36:
		var t := float(k) / 35.0
		var b := _box(Vector3(0.3, 0.03, 0.06), Vector3(0, -0.85 + t * 1.7, 0), dark)
		b.rotation.y = t * TAU * 3.0
		_screw_node.add_child(b)


func _deck(dark: Material) -> void:
	var deck := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = DECK_R
	cm.bottom_radius = DECK_R * 0.96
	cm.height = 0.3
	cm.radial_segments = 72
	deck.mesh = cm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.09, 0.07, 0.05, 0.92)  # smoked glass, matte: no lamp glare on it
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.0
	glass.roughness = 0.75
	deck.material_override = glass
	deck.position = Vector3(0, DECK_Y - 0.15, 0)
	add_child(deck)
	var rim := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = DECK_R - 0.05
	t.outer_radius = DECK_R + 0.05
	t.rings = 96
	rim.mesh = t
	rim.material_override = _glow(BRONZE.lightened(0.2), 1.6)
	rim.position.y = DECK_Y + 0.01
	add_child(rim)
	# Her 22 detents etched round the deck (her EDO-22: the escapement's steps).
	for k in 22:
		var a := TAU * k / 22.0
		var tick := _box(Vector3(0.5, 0.012, 0.05), Vector3(cos(a) * (DECK_R - 0.5), DECK_Y + 0.006, sin(a) * (DECK_R - 0.5)), _glow(BRONZE, 0.9))
		tick.rotation.y = -a
		add_child(tick)
	# Colliders: the deck, and a low invisible rail round it.
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = DECK_R
	sh.height = 0.3
	cs.shape = sh
	cs.position = Vector3(0, DECK_Y - 0.15, 0)
	body.add_child(cs)
	for i in 44:
		var a := TAU * i / 44.0
		var w := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.9, 1.0, 0.2)
		w.shape = b
		w.position = Vector3(cos(a) * (DECK_R + 0.1), DECK_Y + 0.5, sin(a) * (DECK_R + 0.1))
		w.rotation.y = -a + PI * 0.5
		body.add_child(w)
	# The chambers are solid (you walk round them).
	for i in Antikythera.PARTS.size():
		if float(heights[i]) > 0.0:
			var tcs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = float(_tank_r[i])
			cyl.height = float(heights[i])
			tcs.shape = cyl
			var c: Vector2 = centres[i]
			tcs.position = Vector3(c.x, DECK_Y + float(heights[i]) * 0.5, c.y)
			body.add_child(tcs)


## Her drives not on the chain: three uncut bronze blanks leaning on a rack at the deck's back.
func _blanks(dark: Material) -> void:
	var blank_mat := _bronze(BRONZE.darkened(0.35), 0.7)
	for k in Antikythera.NOT_DEPLOYED.size():
		var at := Vector3(-2.2 + k * 2.2, DECK_Y + 0.95, -9.8)
		var d := MeshInstance3D.new()
		d.mesh = GearMesh.blank(0.9, 0.1)
		d.material_override = blank_mat
		d.position = at
		d.rotation_degrees = Vector3(78, 0, 0)
		add_child(d)
		var lab := Label3D.new()
		lab.text = "%s\nnot deployed: an uncut blank" % Antikythera.NOT_DEPLOYED[k]
		lab.font = DeepFieldTheme.mono_font()
		lab.font_size = 26
		lab.pixel_size = 0.0034
		lab.modulate = Color(1.0, 0.85, 0.7, 0.7)
		lab.outline_size = 6
		lab.outline_modulate = Color(0, 0, 0, 0.8)
		lab.position = at + Vector3(0, -0.75, 0.35)
		add_child(lab)
	_box(Vector3(7.0, 0.1, 0.4), Vector3(0, DECK_Y + 0.05, -10.1), dark)


## The crank on the platform, on Ա's arbor (which rises through the glass), and its brass plate.
func _crank(bronze: Material, dark: Material) -> void:
	crank_at = Vector3(HUB_C.x, 0.0, HUB_C.y)
	var shaft := _cyl(0.12, 1.0 - WHEEL_Y, dark)
	shaft.position = Vector3(HUB_C.x, (WHEEL_Y + 1.0) * 0.5, HUB_C.y)
	add_child(shaft)
	var collar := _cyl(0.45, 0.12, bronze)
	collar.position = Vector3(HUB_C.x, 0.06, HUB_C.y)
	add_child(collar)
	_crank_arm = Node3D.new()
	_crank_arm.position = Vector3(HUB_C.x, 1.02, HUB_C.y)
	add_child(_crank_arm)
	var arm := _box(Vector3(0.8, 0.07, 0.12), Vector3(0.4, 0, 0), bronze)
	_crank_arm.add_child(arm)
	var handle := _cyl(0.05, 0.38, _bronze(Color(0.35, 0.18, 0.1), 0.6))
	handle.position = Vector3(0.78, 0.19, 0)
	_crank_arm.add_child(handle)
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.2
	sh.height = 1.0
	cs.shape = sh
	cs.position = Vector3(HUB_C.x, 0.5, HUB_C.y)
	body.add_child(cs)
	_status = Label3D.new()
	_status.font = DeepFieldTheme.mono_font()
	_status.font_size = 28
	_status.pixel_size = 0.0036
	_status.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_status.modulate = Color(1.0, 0.92, 0.75)
	_status.outline_size = 8
	_status.outline_modulate = Color(0.06, 0.03, 0, 0.9)
	_status.position = Vector3(HUB_C.x, 1.85, HUB_C.y)
	_status.width = 760.0
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "ANTIKYTHERA · nine wheels under the glass\nturn the crank: your nine numbers, one block"
	add_child(_status)


## A brass dial over Է's arbor: the Saros pointer, turning with the 223 wheel.
func _saros_dial(bronze: Material) -> void:
	var at := Vector3(SAROS_C.x, 0.0, SAROS_C.y)
	var shaft := _cyl(0.1, 0.85 - WHEEL_Y, _bronze(BRONZE_DARK, 0.5))
	shaft.position = Vector3(at.x, (WHEEL_Y + 0.85) * 0.5, at.z)
	add_child(shaft)
	var face := _cyl(0.62, 0.05, _bronze(Color(0.2, 0.16, 0.1), 0.6))
	face.position = at + Vector3(0, 0.88, 0)
	add_child(face)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.6
	t.outer_radius = 0.66
	ring.mesh = t
	ring.material_override = bronze
	ring.position = at + Vector3(0, 0.9, 0)
	add_child(ring)
	# Her Saros spiral: four turns, as on the original's back dial.
	for k in 120:
		var u := float(k) / 119.0
		var a := u * TAU * 4.0
		var r := 0.15 + u * 0.4
		var dot := _box(Vector3(0.02, 0.01, 0.02), at + Vector3(cos(a) * r, 0.915, sin(a) * r), _glow(LIT, 1.2))
		add_child(dot)
	_saros_hand = Node3D.new()
	_saros_hand.position = at + Vector3(0, 0.93, 0)
	add_child(_saros_hand)
	_saros_hand.add_child(_box(Vector3(0.03, 0.02, 0.55), Vector3(0, 0, 0.27), _glow(Color(0.6, 0.9, 1.0), 2.4)))
	var lab := Label3D.new()
	lab.text = "SAROS · 223"
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 30
	lab.pixel_size = 0.004
	lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lab.modulate = Color(1.0, 0.9, 0.7, 0.85)
	lab.outline_size = 6
	lab.position = at + Vector3(0, 1.3, 0)
	add_child(lab)
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.66
	sh.height = 0.95
	cs.shape = sh
	cs.position = at + Vector3(0, 0.47, 0)
	body.add_child(cs)


func _lift() -> void:
	var a := deg_to_rad(LIFT_ANGLE)
	var c := Vector3(cos(a) * LIFT_R, 0.0, sin(a) * LIFT_R)
	# Two bronze rails from the deck up past the platform.
	for side in [-1.0, 1.0]:
		var off: Vector3 = Vector3(-sin(a), 0, cos(a)) * float(side) * (LIFT_PAD_R + 0.12)
		var rail := _cyl(0.05, 1.6 - DECK_Y, _bronze(BRONZE_DARK, 0.5))
		rail.position = c + off + Vector3(0, (DECK_Y + 1.6) * 0.5, 0)
		add_child(rail)
	lift = AnimatableBody3D.new()
	lift.name = "Lift"
	lift.position = c
	add_child(lift)
	var disc := _cyl(LIFT_PAD_R, 0.14, _glass_tint(Color(0.55, 0.75, 1.0, 0.45)))
	disc.position.y = -0.07
	lift.add_child(disc)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = LIFT_PAD_R - 0.05
	t.outer_radius = LIFT_PAD_R + 0.03
	ring.mesh = t
	ring.material_override = _glow(BRONZE.lightened(0.3), 2.0)
	lift.add_child(ring)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = LIFT_PAD_R
	sh.height = 0.14
	cs.shape = sh
	cs.position.y = -0.07
	lift.add_child(cs)
	var lab := Label3D.new()
	lab.text = "LIFT · down into the machine"
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 28
	lab.pixel_size = 0.0038
	lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lab.modulate = Color(0.8, 0.92, 1.0, 0.9)
	lab.outline_size = 6
	lab.position = c + Vector3(0, 2.0, 0)
	add_child(lab)


func lift_centre() -> Vector3:
	var a := deg_to_rad(LIFT_ANGLE)
	return Vector3(cos(a) * LIFT_R, 0.0, sin(a) * LIFT_R)


func _lights() -> void:
	for at in [Vector3(-6.0, -3.9, 1.5), Vector3(5.5, -3.9, 1.0), Vector3(-6.5, -3.9, -6.5), Vector3(6.5, -3.9, -6.0), Vector3(0, -3.6, -2.0)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 9.5
		l.light_energy = 1.6
		l.light_color = Color(1.0, 0.72, 0.42)
		add_child(l)
	# From above, a cool light grazing the wheels' tops through the glass.
	var top := OmniLight3D.new()
	top.position = Vector3(0, -1.2, -2.0)
	top.omni_range = 14.0
	top.light_energy = 0.9
	top.light_color = Color(0.7, 0.8, 1.0)
	add_child(top)


# --- Turning --------------------------------------------------------------------------------------

## The crank was turned: the arm spins while the chain is read.
func start_crank() -> void:
	busy = true
	_status.text = "Reading your nine numbers from the chain…"


## A read landed (Cascade.read): every read gear turns a full turn and on to its tooth; unread ones stay still, "—".
func turn(res: Dictionary) -> void:
	busy = false
	reads = Antikythera.readings(res)
	block = int(res.get("block", -1))
	var det = Antikythera.detent_of(res)
	if det != null and det != _bell_detent:
		render_bells(det)
	var lit := 0
	for i in reads.size():
		var r: Dictionary = reads[i]
		_plate_full[i] = Antikythera.plate_text(i, r, block)
		_plate_far[i] = Antikythera.plate_short(i, r)
		_plate_t = 0.0
		(plates[i] as Label3D).modulate = Color(1.0, 0.93, 0.8, 0.95) if r["ok"] else Color(1.0, 0.6, 0.55, 0.85)
		if not r["ok"]:
			_rings[i] = false
			continue
		lit += 1
		var teeth := int(Antikythera.PARTS[i]["teeth"])
		var from := posmod(roundi(float(_cur[i])), teeth)
		_cur[i] = float(from)
		_target[i] = float(from + Antikythera.travel(from, int(r["tooth"]), teeth))
		_rings[i] = true
	if not bool(res.get("ok", false)):
		_status.text = "The cascade: —  (%s)" % String(res.get("error", "not read"))
	else:
		_status.text = "Block %s · %d of 9 wheels turned by your numbers\nher nine notes, in the order your numbers set" % [
			TokenFormat.group(str(block)), lit]
	if bool(reads[0].get("ok", false)):
		_hub_block = block  # Ա ticks on from the block it was read at


## Nothing to read with (no wallet, no LAU): the wheels stay, and the plates say why.
func show_missing(why: String) -> void:
	busy = false
	_status.text = "The crank needs your Soul: %s" % why
	for i in plates.size():
		_plate_full[i] = Antikythera.plate_text(i, {"ok": false, "error": why})
		_plate_far[i] = Antikythera.plate_short(i, {"ok": false})
	_plate_t = 0.0


## A new head block: Ա ticks on (one tooth a block, from the block it was read at).
func set_head(head: int) -> void:
	if head < 0 or busy or float(_target[0]) != float(_cur[0]):
		return
	if _hub_block < 0:
		_hub_block = head
		_cur[0] = float(head % 224)
		_target[0] = _cur[0]
		return
	if head > _hub_block:
		_target[0] = float(_cur[0]) + float(mini(head - _hub_block, 224))
		_rings[0] = false
		_hub_block = head


func _process(delta: float) -> void:
	if busy and _crank_arm:
		_crank_spin += delta * 5.0
		_crank_arm.rotation.y = -_crank_spin
		_click_acc += delta
		if _click_acc > 0.18:
			_click_acc = 0.0
			GearBells.play(_crank_arm, GearBells.click(), -8.0)
	for i in gears.size():
		var g: Node3D = gears[i]
		if g == null:
			continue
		var cur: float = _cur[i]
		var tgt: float = _target[i]
		if cur < tgt:
			cur = minf(tgt, cur + Antikythera.TEETH_PER_S * delta)
			_cur[i] = cur
			if i == 0 and _crank_arm and not busy:
				_crank_arm.rotation.y -= delta * 3.0
			if cur >= tgt:
				if bool(_rings[i]):
					_ring(i)
				_rings[i] = false
		var teeth := float(Antikythera.PARTS[i]["teeth"])
		g.rotation.y = fposmod(cur, teeth) / teeth * TAU  # the tooth under the front pointer = the reading
		var f: MeshInstance3D = fills[i]
		if f and not moniac.is_empty():
			pass  # WP 26.4: a MONIAC run fills the chambers (below)
		elif f and i < reads.size() and not (reads[i] as Dictionary).is_empty() and bool(reads[i]["ok"]):
			var want := maxf(0.001, float(heights[i]) * 0.96 * (fposmod(cur, teeth) / teeth))
			f.scale.y = lerpf(f.scale.y, want, clampf(delta * 4.0, 0.0, 1.0))
			f.position.y = DECK_Y + f.scale.y * 0.5
	if not moniac.is_empty():
		for k in CHAMBER_PART:
			var f2: MeshInstance3D = fills[int(CHAMBER_PART[k])]
			if f2:
				var want := clampf(float(moniac.get(k, 0.0)) / 600.0 * 2.0, 0.001, float(heights[int(CHAMBER_PART[k])]) * 0.99)
				f2.scale.y = lerpf(f2.scale.y, want, clampf(delta * 8.0, 0.0, 1.0))
				f2.position.y = DECK_Y + f2.scale.y * 0.5
	if _saros_hand:
		_saros_hand.rotation.y = gears[6].rotation.y if gears[6] else 0.0
	_plate_t -= delta
	if _plate_t <= 0.0:
		_plate_t = 0.25
		_near_plates()
	if _screw_node:
		_screw_node.rotation.y += delta * 2.4


## Plates read in full only up close (several in view would talk over one another); from afar, name and tooth.
func _near_plates() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for i in plates.size():
		var pl: Label3D = plates[i]
		if pl == null:
			continue
		var near := cam != null and cam.global_position.distance_to(pl.global_position) < PLATE_NEAR_M
		pl.text = _plate_full[i] if near else _plate_far[i]


func _ring(i: int) -> void:
	settled.emit(i)
	var w: AudioStreamWAV = _bells.get(i)
	if w:
		GearBells.play(gears[i], w, 2.0 if i == 0 or i == 6 else 0.0)
	var mark := (gears[i] as Node3D)
	var tw := create_tween()
	tw.tween_property(mark, "scale", Vector3(1.04, 1.0, 1.04), 0.08)
	tw.tween_property(mark, "scale", Vector3.ONE, 0.3)


## Render her nine bells on a worker thread for this territory's detent (null = her A).
func render_bells(detent) -> void:
	_bell_detent = detent
	if DisplayServer.get_name() == "headless":
		return
	var hzs: Array = []
	for i in Antikythera.PARTS.size():
		hzs.append(Antikythera.hz(i, detent))
	_bell_task = WorkerThreadPool.add_task(func():
		var out := {}
		for i in hzs.size():
			out[i] = GearBells.bell(float(hzs[i]))
		_bells_ready.call_deferred(out, detent))


func _bells_ready(out: Dictionary, detent) -> void:
	if detent == _bell_detent:
		_bells = out


func _exit_tree() -> void:
	if _bell_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_bell_task)
		_bell_task = -1


# --- Helpers --------------------------------------------------------------------------------------

func _cyl(r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 24
	mi.mesh = cm
	mi.material_override = mat
	return mi


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	return mi


static func _bronze(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = rough
	return m


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


static func _glass_tint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.3
	return m


# --- WP 26.4: the MONIAC worked on the deck ----------------------------------------------------------------------
## Her six chambers (MoniacPuzzle.ORDER) stand on parts 1–6; four valve wheels (ours, as the puzzle's valves are) stand
## on the deck between the chambers each joins: the savings rate (Y → S), the tax rate (Y → T), the interest throttle
## (S → I), the spending tap (T → G). `show_moniac` puts a run's water in the glass and turns the wheels; {} gives the
## chambers back to the crank's readings.

const CHAMBER_PART := {"Y": 1, "C": 2, "S": 3, "I": 4, "G": 5, "T": 6}
const VALVE_PAIRS := [["Y", "S"], ["Y", "T"], ["S", "I"], ["T", "G"]]
var moniac := {}                 ## chamber → mm while a run is shown; {} = the crank's readings
var valve_nodes: Array = []      ## [{wheel: Node3D, label: Label3D, rim: MeshInstance3D}]
var _valve_on: StandardMaterial3D
var _valve_off: StandardMaterial3D


func _moniac_valves(dark: Material) -> void:
	_valve_on = _glow(LIT, 2.2)
	_valve_off = _bronze(BRONZE, 0.34)
	for i in 4:
		var a: Vector2 = centres[int(CHAMBER_PART[VALVE_PAIRS[i][0]])]
		var b: Vector2 = centres[int(CHAMBER_PART[VALVE_PAIRS[i][1]])]
		var m := a.lerp(b, 0.5)
		var post := _cyl(0.08, 1.3, dark)
		post.position = Vector3(m.x, DECK_Y + 0.65, m.y)
		add_child(post)
		var wheel := Node3D.new()
		wheel.position = Vector3(m.x, DECK_Y + 1.35, m.y)
		add_child(wheel)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.52
		tm.outer_radius = 0.62
		rim.mesh = tm
		rim.material_override = _valve_off
		wheel.add_child(rim)
		for k in 3:
			var sp := _box(Vector3(1.08, 0.06, 0.06), Vector3.ZERO, _valve_off)
			sp.rotation.y = k * PI / 3.0
			wheel.add_child(sp)
		var l := Label3D.new()
		l.text = String(MoniacPuzzle.VALVES[i][0]).to_upper()
		l.font = DeepFieldTheme.mono_font()
		l.font_size = 44
		l.pixel_size = 0.009
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 6
		l.modulate = Color(0.85, 0.9, 1.0)
		l.position = Vector3(m.x, DECK_Y + [2.65, 2.3, 1.85, 2.3][i], m.y)  # staggered: from the deck's edge two lie in one line
		add_child(l)
		valve_nodes.append({"wheel": wheel, "label": l, "rim": rim})


## A run on the deck: the chambers' levels (mm), the four valves' settings, the one selected (−1 none) and whose they are
## (`mine`: valve indexes this player turns; [] = all).
func show_moniac(lv: Dictionary, valves: Array, sel: int, mine: Array = []) -> void:
	moniac = lv.duplicate()
	for i in valve_nodes.size():
		var v: Dictionary = valve_nodes[i]
		(v["wheel"] as Node3D).rotation.y = -float(valves[i]) * 0.5
		(v["rim"] as MeshInstance3D).material_override = _valve_on if i == sel else _valve_off
		var l: Label3D = v["label"]
		l.text = "%s %d / %d%s" % [String(MoniacPuzzle.VALVES[i][0]).to_upper(), int(valves[i]), int(MoniacPuzzle.VALVES[i][1]),
			"" if mine.is_empty() or i in mine else "  (theirs)"]
		l.modulate = LIT if i == sel else (Color(0.85, 0.9, 1.0) if mine.is_empty() or i in mine else Color(0.6, 0.65, 0.75))


func clear_moniac() -> void:
	moniac = {}
	for i in valve_nodes.size():
		(valve_nodes[i]["rim"] as MeshInstance3D).material_override = _valve_off
		(valve_nodes[i]["label"] as Label3D).text = String(MoniacPuzzle.VALVES[i][0]).to_upper()


## Where the camera stands while you work the valves: off the deck's front edge, the six chambers and four wheels in view.
func deck_view() -> Transform3D:
	var eye := global_transform * Vector3(0.0, DECK_Y + 2.3, 9.0)  # under the gear plates (WHEEL_Y)
	var at := global_transform * Vector3(0.0, DECK_Y + 0.3, -2.5)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)

