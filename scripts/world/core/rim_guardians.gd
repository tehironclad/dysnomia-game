class_name RimGuardians
extends Node3D
## Her eight Srung-ma on the package's rim (2026-12-06; docs/RESEARCH_UNIQUE_2026-12-06.md #4).
##
## Hers (verified): notebook kronecker_graphs…md §7, "The 8 Tibetan Srung-ma Daemon QFN Receivers", one per pin pair (1 & 2
## … 15 & 16), each with its Wylie name and its receiver (Basics; Catchment Basin, "Tesla Rotary Spark-Weir"; Meniscus
## Latch, "Tesla Valvular Conduit Diode & 1,736 ns Bifilar Latch"; "24-Disk Bladeless ReBAR"; "108-Turn Extra-Coil &
## Telluric … Wardenclyffe … Standing Wave"; "Teleautomaton Syntonic AND-Gate … QING (16) × GWAT (4)"; "Radiant-Matter
## Weyl & Apostolic Camera … Shutter"; "Isochronous Antikythera"); federal_syriac…blink10.md: each one's stroke and its
## Japanese twin (Gzhi/Sue 据 Set·Seat, Skor/Mawa 回 Turn·Orbit, Bkag/Tome 止 Latch·Detent, Gcud/Yori 縒 Ply·Braid,
## Khyil/Maki 巻 Wind·Scroll, Gul/Furi 振 Swing·Dispatch, Phye/Ake 開 Open·Expose, Khor/Megu 巡 Circulate·Loop).
## Ours: where they stand (between their two pads), the waking rule (awake only when BOTH pins are lit, her AND gate;
## an unread pin leaves it asleep, never guessed; the north bank when GWAT() is 0 is hollow), the apparatus as built here,
## the arcs to their pads, the stroke as a motion, the loop (visit all eight, ending at Khor). Territory state only: the
## pads' levels are QfnPackage.of(territory), as the pads draw them. Japanese shown by romaji (no CJK font shipped).

signal stroke_done(k: int, text: String)
signal loop_closed

const GUARDIANS := [
	{"stroke": "Gzhi", "wylie": "GZHI_RTSA_SRUNG_MA", "jp": "Sue", "gloss": "Set · Seat", "receiver": "Basics Receiver: the root Base and the 2,150 mg seed", "tesla": "the ground"},
	{"stroke": "Skor", "wylie": "CHU_TSHAD_SRUNG_MA", "jp": "Mawa", "gloss": "Turn · Orbit", "receiver": "Catchment Basin Receiver", "tesla": "Tesla Rotary Spark-Weir"},
	{"stroke": "Bkag", "wylie": "RLANGS_SHUGS_SRUNG_MA", "jp": "Tome", "gloss": "Latch · Detent", "receiver": "Meniscus Latch Receiver", "tesla": "Tesla Valvular Conduit Diode"},
	{"stroke": "Gcud", "wylie": "RTSA_THIG_SRUNG_MA", "jp": "Yori", "gloss": "Ply · Braid", "receiver": "24-Disk Bladeless ReBAR Receiver", "tesla": "Tesla bladeless turbine"},
	{"stroke": "Khyil", "wylie": "GLOG_KHYIL_SRUNG_MA", "jp": "Maki", "gloss": "Wind · Scroll", "receiver": "108-Turn Extra-Coil & Telluric Receiver", "tesla": "Wardenclyffe"},
	{"stroke": "Gul", "wylie": "RANG_GUL_SRUNG_MA", "jp": "Furi", "gloss": "Swing · Dispatch", "receiver": "Teleautomaton Syntonic AND-Gate Receiver", "tesla": "the Teleautomaton"},
	{"stroke": "Phye", "wylie": "THIG_LE_SRUNG_MA", "jp": "Ake", "gloss": "Open · Expose", "receiver": "Radiant-Matter Weyl & Apostolic Camera Receiver", "tesla": "the camera shutter"},
	{"stroke": "Khor", "wylie": "DUS_KHOR_SRUNG_MA", "jp": "Megu", "gloss": "Circulate · Loop", "receiver": "Isochronous Antikythera Receiver", "tesla": "an Antikythera wheel"},
]
const SIDES := ["north", "east", "south", "west"]
const REACH := 7.0
const SCALE := 2.2  ## a guardian and its machine, against the 14 m pads (the figure stands 3.3 m, Wardenclyffe 24 m)
const ARC := Color("#c9b6ff")
const ARC_HOT := Color("#ffffff")
const FILE := "user://guardians.cfg"

var package := {}
var qing := ""
var spots: Array = []      # Vector2 per guardian (Core-relative x, z)
var states: Array = []     # wake() per guardian
var visited: Array = []    # stroke order this territory
var closed := false
var _h: Callable
var _figures: Array = []   # HumanAvatar (null: unread, no daemon stands there)
var _roots: Array = []
var _lights: Array = []    # OmniLight3D per guardian (null asleep), flickering with the arcs
var _arcs: Array = []      # ImmediateMesh per guardian
var _arc_mat: StandardMaterial3D
var _parts: Array = []     # [k, node, kind] for the apparatus that move
var _labels: Array = []
var _t := 0.0
var _arc_t := 0.0
var _stroke_k := -1
var _stroke_t := 0.0
var _loop_t := 0.0
var _loop_mesh: ImmediateMesh
var _rng := RandomNumberGenerator.new()


# --- Pure --------------------------------------------------------------------------------------

## Guardian k's two pins (her pairs: 1 & 2 … 15 & 16) and its bank.
static func pins_of(k: int) -> Array:
	return [2 * k + 1, 2 * k + 2]


static func side_of(k: int) -> String:
	return SIDES[k / 2]


## Where guardian k stands: between its two pads (QfnBody.pad_centres), on the pad row.
static func spot_of(k: int) -> Vector2:
	var c: Array = QfnBody.pad_centres(side_of(k))
	var i := (k % 2) * 2
	return ((c[i] as Vector2) + (c[i + 1] as Vector2)) * 0.5


## Where nothing else may stand: each guardian and its apparatus ([[centre, radius]], Core-relative).
static func keep_out() -> Array:
	var out: Array = []
	for k in GUARDIANS.size():
		out.append([spot_of(k) + QfnBody.outward(side_of(k)) * 1.8 * SCALE, 9.0])
	return out


## Pure: is guardian k awake for this package? {state: awake|asleep|unread|hollow, levels: [a, b] or [], why}.
static func wake(pkg: Dictionary, k: int) -> Dictionary:
	var side := side_of(k)
	for b in pkg.get("banks", []):
		if String(b["side"]) != side:
			continue
		if b["levels"] == null:
			return {"state": "unread", "levels": [], "why": "pins %d & %d: —, the %s bank's number was not read" % [pins_of(k)[0], pins_of(k)[1], side]}
		var lv: Array = [int(b["levels"][(k % 2) * 2]), int(b["levels"][(k % 2) * 2 + 1])]
		if side == "north" and not bool(pkg.get("gwat", false)):
			return {"state": "hollow", "levels": lv, "why": "the north bank is hollow: QING.GWAT() is 0"}
		if lv[0] > 0 and lv[1] > 0:
			return {"state": "awake", "levels": lv, "why": "both pins lit (levels %d & %d)" % lv}
		return {"state": "asleep", "levels": lv, "why": "pin %d is unlit (level 0)" % (pins_of(k)[0] if lv[0] == 0 else pins_of(k)[1])}
	return {"state": "unread", "levels": [], "why": "no package read"}


## Pure: the plate over guardian k; with its package, her Doncamatic row and tube under it (WP 20.3, HerInstruments).
static func plate(k: int, st: Dictionary, pkg: Dictionary = {}) -> String:
	var g: Dictionary = GUARDIANS[k]
	var p := pins_of(k)
	var s := String(st.get("state", "unread"))
	var line := "AWAKE · " if s == "awake" else ("ASLEEP · " if s != "unread" else "— · ")
	var text := "%s · %s (%s)\n%s · pins %d & %d\n%s\n%s%s" % [String(g["stroke"]).to_upper(), g["jp"], g["gloss"], g["wylie"], p[0], p[1],
		g["receiver"], line, st.get("why", "")]
	if not pkg.is_empty():
		text += "\n" + HerInstruments.plate_line(pkg, k)
	return text


## Pure: the loop after a stroke: the order so far (no repeats), and whether it closed (all eight, ending at Khor).
static func after_stroke(order: Array, k: int) -> Dictionary:
	var o := order.duplicate()
	o.erase(k)
	o.append(k)
	return {"order": o, "closed": o.size() == GUARDIANS.size() and int(o[o.size() - 1]) == GUARDIANS.size() - 1}


# --- Building ----------------------------------------------------------------------------------

func build(territory: Dictionary, height_fn: Callable) -> void:
	name = "RimGuardians"
	_h = height_fn
	qing = String(territory.get("address", "")).to_lower()
	package = QfnPackage.of(territory)
	_rng.seed = 0x5a0
	_arc_mat = StandardMaterial3D.new()
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.albedo_color = ARC
	_arc_mat.emission_enabled = true
	_arc_mat.emission = ARC
	_arc_mat.emission_energy_multiplier = 4.0
	_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_mat.vertex_color_use_as_albedo = true
	for k in GUARDIANS.size():
		spots.append(spot_of(k))
		states.append(wake(package, k))
		_build_one(k)
	_loop_mesh = ImmediateMesh.new()
	var lm := MeshInstance3D.new()
	lm.mesh = _loop_mesh
	lm.material_override = _arc_mat
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lm)
	_load()


func _y(p: Vector2) -> float:
	return float(_h.call(p.x, p.y)) if _h.is_valid() else 0.0


func _build_one(k: int) -> void:
	var at: Vector2 = spots[k]
	var out := QfnBody.outward(side_of(k))
	var root := Node3D.new()
	root.name = "Srungma_%s" % GUARDIANS[k]["stroke"]
	root.position = Vector3(at.x, _y(at), at.y)
	root.rotation.y = atan2(-out.x, -out.y)  # +Z (the figure's front) faces the Core
	root.scale = Vector3.ONE * SCALE
	add_child(root)
	_roots.append(root)
	var st: Dictionary = states[k]
	var awake := String(st["state"]) == "awake"
	# The guardian: a daemon QFN on its pins (her chip creature), half again a player's size. Awake it stands (Gzhi,
	# Sue "Set · Seat", sits); asleep it sits on its pad; unread, nobody stands there (the plate says "—").
	var fig: HumanAvatar = null
	if String(st["state"]) != "unread":
		fig = HumanAvatar.new()
		fig.civilian = true
		root.add_child(fig)
		fig.set_specimen(PlayerSpecimen.for_npc(0x5a0 + k))
		fig.scale = Vector3.ONE * 1.5
		fig.hold_clip = "Idle" if awake and k != 0 else "Sitting_Idle"
	_figures.append(fig)
	# Its apparatus, 3.5 m behind it (outward).
	var app := Node3D.new()
	app.name = "Apparatus"
	app.position = Vector3(0, 0, -3.6)
	root.add_child(app)
	_apparatus(k, app, awake)
	# The plate.
	var lab := Label3D.new()
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 30
	lab.pixel_size = 0.0055
	lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lab.modulate = Color(0.85, 0.8, 1.0, 0.95) if awake else Color(0.7, 0.7, 0.75, 0.75)
	lab.outline_size = 8
	lab.outline_modulate = Color(0.03, 0.02, 0.06, 0.9)
	lab.position = Vector3(0, 4.3, 0)
	lab.text = plate(k, st, package)
	NearLabel.near(lab, 22.0)  # (in the guardian's 2.2× space: ~48 m)
	root.add_child(lab)
	_labels.append(lab)
	# The arcs (drawn each flicker while awake).
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = _arc_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_arcs.append(im)


func _mat(c: Color, rough := 0.5, metal := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _cyl(r: float, h: float, r2 := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0.0 else r2
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	return c


func _boxm(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _torus(ri: float, ro: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = ri
	t.outer_radius = ro
	t.rings = 32
	t.ring_segments = 10
	return t


## The apparatus, ours, after her receivers. `top` (meta "arc_from") is where the arcs leave from.
func _apparatus(k: int, app: Node3D, awake: bool) -> void:
	var copper := _mat(Color("#b8733a"), 0.35, 0.9)
	var iron := _mat(Color(0.18, 0.18, 0.2), 0.6, 0.8)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 1.0, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	var hot := _glow(ARC, 3.0 if awake else 0.4)
	var from := Vector3(0, 3.0, 0)
	match k:
		0:  # Gzhi: the ground: a stone seat, a copper earth plate and its rod (the figure sits)
			_mesh(app, _cyl(1.6, 0.08), copper, Vector3(0, 0.04, 0))
			_mesh(app, _cyl(0.06, 2.6), copper, Vector3(0, 1.3, 0))
			_mesh(app, SphereMesh.new(), hot, Vector3(0, 2.7, 0)).scale = Vector3.ONE * 0.22
			from = Vector3(0, 2.7, 0)
		1:  # Skor: the rotary spark-weir: a wheel of electrodes spinning between two fixed ones
			_mesh(app, _boxm(Vector3(0.3, 2.0, 0.3)), iron, Vector3(0, 1.0, 0))
			var wheel := Node3D.new()
			wheel.position = Vector3(0, 2.4, 0)
			app.add_child(wheel)
			_mesh(wheel, _cyl(0.9, 0.1), iron, Vector3.ZERO, Vector3(90, 0, 0))
			for e in 8:
				var a := TAU * e / 8.0
				_mesh(wheel, _cyl(0.05, 0.4), copper, Vector3(cos(a) * 1.05, sin(a) * 1.05, 0), Vector3(0, 0, rad_to_deg(a) - 90.0))
			_parts.append([k, wheel, "spin_z"])
			for s in [-1.0, 1.0]:
				_mesh(app, _cyl(0.06, 0.6), copper, Vector3(s * 1.55, 2.4, 0), Vector3(0, 0, 90))
			from = Vector3(1.3, 2.4, 0)
		2:  # Bkag: the valvular conduit: Tesla's one-way pipe of loops, a pulse running through it
			for i in 6:
				_mesh(app, _torus(0.28, 0.36), glass, Vector3(-1.5 + i * 0.6, 1.2 + (0.18 if i % 2 == 0 else -0.18), 0), Vector3(90, 0, 0))
			_mesh(app, _cyl(0.1, 3.8), glass, Vector3(0, 1.2, 0), Vector3(0, 0, 90))
			var pulse := _mesh(app, SphereMesh.new(), hot, Vector3(-1.9, 1.2, 0))
			pulse.scale = Vector3.ONE * 0.2
			_parts.append([k, pulse, "pulse_x"])
			for s in [-1.0, 1.0]:
				_mesh(app, _cyl(0.08, 1.2), iron, Vector3(s * 1.9, 0.6, 0))
			from = Vector3(1.9, 1.2, 0)
		3:  # Gcud: the bladeless turbine: her 24 discs on one shaft, spinning in their case
			var stack := Node3D.new()
			stack.position = Vector3(0, 1.6, 0)
			app.add_child(stack)
			for i in 24:
				_mesh(stack, _cyl(0.75, 0.03), copper, Vector3(-0.6 + i * 0.052, 0, 0), Vector3(0, 0, 90))
			_mesh(stack, _cyl(0.06, 1.6), iron, Vector3.ZERO, Vector3(0, 0, 90))
			_parts.append([k, stack, "spin_x"])
			_mesh(app, _torus(0.8, 0.92), iron, Vector3(-0.66, 1.6, 0), Vector3(0, 0, 90))
			_mesh(app, _torus(0.8, 0.92), iron, Vector3(0.66, 1.6, 0), Vector3(0, 0, 90))
			_mesh(app, _boxm(Vector3(1.6, 0.8, 0.8)), iron, Vector3(0, 0.4, 0))
			from = Vector3(0, 2.5, 0)
		4:  # Khyil: Wardenclyffe: a lattice tower, its dome, the extra-coil at its foot
			var h := 11.0
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var leg := _mesh(app, _cyl(0.08, h * 1.02), iron, Vector3(s[0] * 0.75, h * 0.5, s[1] * 0.75))
				leg.rotation = Vector3(deg_to_rad(-s[1] * 3.5), 0, deg_to_rad(s[0] * 3.5))
			for i in 6:
				_mesh(app, _boxm(Vector3(1.6 - i * 0.12, 0.06, 0.06)), iron, Vector3(0, 1.5 + i * 1.6, 0.75 - i * 0.05))
				_mesh(app, _boxm(Vector3(1.6 - i * 0.12, 0.06, 0.06)), iron, Vector3(0, 1.5 + i * 1.6, -0.75 + i * 0.05))
			var dome := SphereMesh.new()
			dome.radius = 1.7
			dome.height = 1.7
			dome.is_hemisphere = true
			var dome_mat := copper.duplicate() as StandardMaterial3D
			if awake:
				dome_mat.emission_enabled = true
				dome_mat.emission = ARC
				dome_mat.emission_energy_multiplier = 0.8
			_mesh(app, dome, dome_mat, Vector3(0, h, 0))
			for t in 18:  # her 108 turns, drawn as 18 rings of the coil
				_mesh(app, _torus(0.55, 0.6), copper, Vector3(0, 0.3 + t * 0.07, 0), Vector3.ZERO)
			from = Vector3(0, h + 1.6, 0)
		5:  # Gul: the Teleautomaton: Tesla's radio boat in a basin, its AND gate's two lamps
			_mesh(app, _cyl(1.5, 0.4), iron, Vector3(0, 0.2, 0))
			var water := StandardMaterial3D.new()
			water.albedo_color = Color(0.2, 0.55, 0.9, 0.7)
			water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			water.emission_enabled = true
			water.emission = Color(0.1, 0.35, 0.7)
			_mesh(app, _cyl(1.4, 0.05), water, Vector3(0, 0.42, 0))
			var boat := Node3D.new()
			boat.position = Vector3(0, 0.5, 0)
			app.add_child(boat)
			_mesh(boat, _boxm(Vector3(0.9, 0.22, 0.4)), _mat(Color(0.5, 0.4, 0.3), 0.6, 0.1), Vector3.ZERO)
			_mesh(boat, _cyl(0.02, 1.4), copper, Vector3(0, 0.7, 0))
			_parts.append([k, boat, "swing"])
			var lv: Array = states[k].get("levels", [])
			for s in 2:
				var on := lv.size() == 2 and int(lv[s]) > 0
				_mesh(app, SphereMesh.new(), _glow(Color("#7dff9a") if on else Color(0.3, 0.3, 0.32), 2.5 if on else 0.2),
					Vector3(-0.5 + s * 1.0, 1.9, 0.0)).scale = Vector3.ONE * 0.2
			from = Vector3(0, 1.9, 0)
		6:  # Phye: the camera: a box on a tripod, an iris of eight blades that opens when it wakes
			for s in 3:
				var a := TAU * s / 3.0
				var leg := _mesh(app, _cyl(0.04, 1.8), iron, Vector3(cos(a) * 0.4, 0.85, sin(a) * 0.4))
				leg.rotation = Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25)
			_mesh(app, _boxm(Vector3(0.9, 0.7, 1.0)), _mat(Color(0.12, 0.1, 0.09), 0.5, 0.2), Vector3(0, 2.0, 0))
			var iris := Node3D.new()
			iris.position = Vector3(0, 2.0, 0.52)
			app.add_child(iris)
			for b in 8:
				var blade := _mesh(iris, _boxm(Vector3(0.3, 0.1, 0.02)), iron, Vector3.ZERO)
				blade.rotation.z = TAU * b / 8.0
			_parts.append([k, iris, "iris"])
			from = Vector3(0, 2.0, 0.55)
		7:  # Khor: a small Antikythera wheel circulating on its stand (her isochronous receiver)
			_mesh(app, _cyl(0.1, 2.2), iron, Vector3(0, 1.1, 0))
			var wheel := Node3D.new()
			wheel.position = Vector3(0, 2.3, 0)
			wheel.rotation_degrees = Vector3(90, 0, 0)
			app.add_child(wheel)
			_mesh(wheel, GearMesh.make(56, 0.03, 0.05), _mat(Color("#b08d57"), 0.34, 0.85), Vector3.ZERO)
			_parts.append([k, wheel, "spin_y"])
			# The loop's eight lamps: lit as you visit the guardians.
			for i in 8:
				var a := TAU * i / 8.0
				var lamp := _mesh(app, SphereMesh.new(), _glow(Color(0.3, 0.3, 0.35), 0.2), Vector3(cos(a) * 1.3, 0.25, sin(a) * 1.3))
				lamp.scale = Vector3.ONE * 0.14
				lamp.set_meta("loop_lamp", i)
			from = Vector3(0, 3.2, 0)
	app.set_meta("arc_from", from)
	# Awake: a light at its machine that flickers with each strike.
	var light: OmniLight3D = null
	if awake:
		light = OmniLight3D.new()
		light.light_color = ARC
		light.omni_range = 9.0
		light.light_energy = 1.5
		light.position = from
		app.add_child(light)
	_lights.append(light)


# --- Live --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	for p in _parts:
		var k: int = p[0]
		var awake := String(states[k]["state"]) == "awake"
		var n: Node3D = p[1]
		var sp := 1.0 if awake else 0.08
		match String(p[2]):
			"spin_z": n.rotation.z += delta * 6.0 * sp
			"spin_x": n.rotation.x += delta * 9.0 * sp
			"spin_y": n.rotation.y += delta * 0.8 * sp
			"pulse_x": n.position.x = -1.9 + fposmod(_t * 1.3 * sp, 1.0) * 3.8
			"swing": n.rotation.y = sin(_t * 1.6) * 0.6 * sp
			"iris":
				var open := (0.5 + 0.5 * sin(_t * 0.7)) if awake else 0.0
				for i in n.get_child_count():
					var b := n.get_child(i) as Node3D
					var a := TAU * i / 8.0 + open * 0.6
					b.position = Vector3(cos(a), sin(a), 0) * (0.12 + 0.18 * open)
	_arc_t -= delta
	if _arc_t <= 0.0:
		_arc_t = 0.07
		for k in GUARDIANS.size():
			_draw_arcs(k)
		_draw_loop()
	if _stroke_k >= 0:
		_stroke_tick(delta)
	if _loop_t > 0.0:
		_loop_t -= delta


## Lightning from the apparatus to each of its two pads, re-struck every flicker, while awake.
func _draw_arcs(k: int) -> void:
	var im: ImmediateMesh = _arcs[k]
	im.clear_surfaces()
	if String(states[k]["state"]) != "awake":
		return
	var root: Node3D = _roots[k]
	var app: Node3D = root.get_node("Apparatus")
	var from := to_local(app.to_global(app.get_meta("arc_from", Vector3(0, 3, 0))))
	var lv: Array = states[k]["levels"]
	var c: Array = QfnBody.pad_centres(side_of(k))
	var i0 := (k % 2) * 2
	# Which pads it strikes this flicker (a surface with no bolt in it is an engine error, so decide first).
	var hits: Array = []
	for s in 2:
		var pad: Vector2 = c[i0 + s]
		# Strike somewhere on the pad, not always its centre.
		var to := Vector3(pad.x + _rng.randf_range(-4, 4), _y(pad) + 0.2, pad.y + _rng.randf_range(-4, 4))
		if _rng.randf() < 0.25 + 0.2 * int(lv[s]):
			hits.append([to, 0.12 + 0.06 * int(lv[s])])
	var struck := not hits.is_empty()
	if struck:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for hit in hits:
			_bolt(im, from, hit[0], hit[1], 14, true)
		im.surface_end()
	var light: OmniLight3D = _lights[k]
	if light:
		light.light_energy = 6.0 if struck else 0.8


func _bolt(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, n: int, branch := false) -> void:
	var pts: Array = [a]
	var d := b - a
	var len := d.length()
	for i in range(1, n):
		var t := float(i) / n
		var jitter := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * len * 0.06 * sin(t * PI)
		pts.append(a + d * t + jitter + Vector3(0, sin(t * PI) * len * 0.12, 0))
	pts.append(b)
	for i in range(pts.size() - 1):
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[i + 1]
		var dir := (q - p).normalized()
		for side in [Vector3.UP, dir.cross(Vector3.UP).normalized()]:
			var o: Vector3 = side * w
			var col := ARC_HOT if i % 3 == 0 else ARC
			for v in [p - o, p + o, q + o, p - o, q + o, q - o]:
				im.surface_set_color(col)
				im.surface_add_vertex(v)
	# A forked side branch or two, thinner, dying out.
	if branch:
		for f in 2:
			var j := _rng.randi_range(2, pts.size() - 3)
			var p0: Vector3 = pts[j]
			var dir2 := ((b - a).normalized() + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.4), _rng.randf_range(-1, 1))).normalized()
			_bolt(im, p0, p0 + dir2 * len * _rng.randf_range(0.12, 0.25), w * 0.5, 5, false)


## After the loop closes: for a few seconds a ring of lightning runs round the rim through all eight.
func _draw_loop() -> void:
	_loop_mesh.clear_surfaces()
	if _loop_t <= 0.0:
		return
	_loop_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in GUARDIANS.size():
		var a: Vector2 = spots[k]
		var b: Vector2 = spots[(k + 1) % GUARDIANS.size()]
		_bolt(_loop_mesh, Vector3(a.x, _y(a) + 6.0, a.y), Vector3(b.x, _y(b) + 6.0, b.y), 0.12, 18)
	_loop_mesh.surface_end()


## The guardian in reach of a Core-relative position, or −1.
func near(local: Vector3) -> int:
	var p := Vector2(local.x, local.z)
	for k in spots.size():
		if p.distance_to(spots[k]) < REACH:
			return k
	return -1


func prompt(k: int) -> String:
	var g: Dictionary = GUARDIANS[k]
	return "%s  %s's stroke: %s (%s) · pins %d & %d" % [ControlsHelp.key_of("interact"), g["stroke"], g["jp"], g["gloss"], pins_of(k)[0], pins_of(k)[1]]


## Do its stroke: the figure moves (its stroke as a motion: ours), and says its pins' levels; the loop counts it.
func do_stroke(k: int) -> String:
	_stroke_k = k
	_stroke_t = 0.0
	var st: Dictionary = states[k]
	var g: Dictionary = GUARDIANS[k]
	var lv: Array = st.get("levels", [])
	var lv_text := "levels %d & %d" % [lv[0], lv[1]] if lv.size() == 2 else "levels —"
	var r := after_stroke(visited, k)
	visited = r["order"]
	var was_closed := closed
	if r["closed"]:
		closed = true
		_loop_t = 8.0
		loop_closed.emit()
	_save()
	_light_loop_lamps()
	var text := "%s · %s (%s): pins %d & %d, %s · %s · %s bank (QfnPackage of this territory) · loop %d/8%s" % [
		String(g["stroke"]).to_upper(), g["jp"], g["gloss"], pins_of(k)[0], pins_of(k)[1], lv_text, String(st["state"]).to_upper(),
		side_of(k), visited.size(), " · THE LOOP IS CLOSED" if closed and not was_closed else ""]
	stroke_done.emit(k, text)
	return text


func _stroke_tick(delta: float) -> void:
	_stroke_t += delta
	var k := _stroke_k
	var fig: HumanAvatar = _figures[k]
	if fig == null:
		_stroke_k = -1
		return
	var u := clampf(_stroke_t / 2.4, 0.0, 1.0)
	match k:
		1, 7: fig.rotation.y = u * TAU                     # Mawa / Megu: turn round, circulate
		3: fig.rotation.y = sin(u * TAU * 2.0) * 0.8        # Yori: a twist, braided back and forth
		4: fig.rotation.y = u * TAU * 2.0                   # Maki: wind twice
		5: fig.rotation.z = sin(u * TAU * 2.0) * 0.25       # Furi: swing
		2: fig.hold_clip = "Interact"                       # Tome: a latch, held
		6: fig.scale = Vector3.ONE * (1.5 + sin(u * PI) * 0.25)  # Ake: open out
		0: fig.hold_clip = "Sitting_Idle"                   # Sue: seated
	if _stroke_t >= 2.4:
		fig.rotation = Vector3.ZERO
		fig.scale = Vector3.ONE * 1.5
		fig.hold_clip = "Idle" if k != 0 and String(states[k]["state"]) == "awake" else "Sitting_Idle"
		_stroke_k = -1


func _light_loop_lamps() -> void:
	if _roots.size() < GUARDIANS.size():
		return
	var root: Node3D = _roots[GUARDIANS.size() - 1]
	for lamp in root.get_node("Apparatus").get_children():
		if lamp.has_meta("loop_lamp"):
			var on := visited.has(int(lamp.get_meta("loop_lamp")))
			(lamp as MeshInstance3D).material_override = _glow(Color("#ffd36b") if on else Color(0.3, 0.3, 0.35), 2.6 if on else 0.2)


func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(FILE) == OK:
		var v = cf.get_value(qing, "visited", [])
		visited = v if v is Array else []
		closed = bool(cf.get_value(qing, "closed", false))
	_light_loop_lamps()


func _save() -> void:
	if Levels.tool_run() or qing == "":
		return
	var cf := ConfigFile.new()
	cf.load(FILE)
	cf.set_value(qing, "visited", visited)
	cf.set_value(qing, "closed", closed)
	cf.save(FILE)
