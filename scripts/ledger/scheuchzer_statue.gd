class_name ScheuchzerStatue
extends Node3D
## Cardinal Scheuchzer in the Post Office (the Ledger Quarter, 2026-12-06): a red salamander reared up on a stone slab,
## his four guardians' lamps on a brass bar over him, lit for the last write (Ledger; Scheuchzer holds the rules).
## Hers: his name and his four guardians in her order (The QFNs Book vol III), her threats (vol I §IV). Ours: the
## salamander (the naturalist Scheuchzer's fossil "Homo diluvii testis" was a giant salamander on a slab), his cardinal's
## red and cap, the statue. Facing +Z. Shows a record; holds no state of its own.

const RED := Color("#b3122e")
const CAP := Color("#7a0b1f")
const STONE := Color(0.42, 0.4, 0.38)
const BRASS := Color("#c9a14a")
const LIT := Color("#ffd36b")
const DIM := Color(0.2, 0.18, 0.16)
const THREAT := Color("#ff4f6d")

var _lamp_mats: Array = []  # 4 × StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _line: Label3D
var _title: Label3D


func build() -> void:
	var stone := _mat(STONE, 0.9)
	_box(Vector3(1.5, 0.9, 0.8), Vector3(0, 0.45, 0), stone)
	_box(Vector3(1.6, 0.08, 0.9), Vector3(0, 0.94, 0), _mat(STONE.darkened(0.2), 0.8))
	# The slab he is mounted on (her naturalist's fossil was a salamander on a slab).
	_box(Vector3(1.25, 2.3, 0.16), Vector3(0, 2.13, -0.26), _mat(Color(0.55, 0.5, 0.44), 0.95))
	var skin := _mat(RED, 0.42)
	skin.clearcoat_enabled = true
	skin.clearcoat = 0.4
	var belly := _mat(RED.lightened(0.22), 0.5)
	var mottle := _mat(RED.darkened(0.45), 0.5)
	# The body: a long low trunk, held upright against the slab (her naturalist's fossil), wrinkled down the flanks.
	_ellipsoid(skin, Vector3(0, 1.58, -0.08), Vector3(0.21, 0.5, 0.13))
	_ellipsoid(belly, Vector3(0, 1.55, 0.02), Vector3(0.15, 0.42, 0.05))
	for side in [-1.0, 1.0]:
		for k in 6:
			_ellipsoid(skin, Vector3(side * 0.2, 1.28 + k * 0.1, -0.06), Vector3(0.035, 0.05, 0.08))  # the skin folds
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5c4e
	for k in 14:  # the mottling of a giant salamander
		var y := rng.randf_range(1.15, 2.0)
		var x := rng.randf_range(-0.17, 0.17)
		_ellipsoid(mottle, Vector3(x, y, 0.035 + 0.02 * (1.0 - absf(x) / 0.17)), Vector3(rng.randf_range(0.02, 0.045), rng.randf_range(0.02, 0.04), 0.012))
	# The head: broad and flat, wider than long, the snout up; a wide mouth; small eyes on top at the edges; his cap.
	_ellipsoid(skin, Vector3(0, 2.04, -0.06), Vector3(0.16, 0.09, 0.11))  # the neck
	_ellipsoid(skin, Vector3(0, 2.2, -0.04), Vector3(0.3, 0.17, 0.1))
	_ellipsoid(skin, Vector3(0, 2.32, -0.03), Vector3(0.24, 0.09, 0.085))  # the snout
	_ellipsoid(_mat(Color(0.18, 0.02, 0.05), 0.6), Vector3(0, 2.14, 0.055), Vector3(0.24, 0.012, 0.01))  # the mouth
	_ellipsoid(_mat(CAP, 0.55), Vector3(0, 2.27, -0.1), Vector3(0.12, 0.08, 0.05))
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(0.1, 0.08, 0.05)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = LIT
	_eye_mat.emission_energy_multiplier = 0.6
	for sx in [-1.0, 1.0]:
		_ellipsoid(skin, Vector3(sx * 0.2, 2.27, 0.03), Vector3(0.045, 0.04, 0.04))  # the eye's bump
		_ellipsoid(_eye_mat, Vector3(sx * 0.205, 2.28, 0.06), Vector3(0.022, 0.022, 0.018))
		# Stout limbs splayed out on the slab, like the fossil: shoulder → elbow → hand; hip → knee → foot.
		var sh := Vector3(sx * 0.17, 1.9, -0.07)
		var el := Vector3(sx * 0.4, 1.8, -0.09)
		var hd := Vector3(sx * 0.47, 2.0, -0.1)
		_limb(sh, el, 0.075, skin)
		_limb(el, hd, 0.06, skin)
		_foot(hd, Vector3(sx * 0.4, 1.0, 0.0).normalized(), 4, skin)
		var hp := Vector3(sx * 0.15, 1.2, -0.07)
		var kn := Vector3(sx * 0.4, 1.2, -0.09)
		var ft := Vector3(sx * 0.45, 1.0, -0.1)
		_limb(hp, kn, 0.085, skin)
		_limb(kn, ft, 0.065, skin)
		_foot(ft, Vector3(sx * 0.3, -1.0, 0.0).normalized(), 5, skin)
	# The tail: thick at the root, flattened to a paddle, hanging down the slab and curling to one side.
	for i in 16:
		var t := float(i) / 15.0
		var q := Vector3(sin(t * 2.6) * 0.42, 1.1 - t * 0.32 + sin(t * PI) * 0.02, -0.1)
		_ellipsoid(skin, q, Vector3(lerpf(0.11, 0.02, t), lerpf(0.1, 0.035, t), lerpf(0.09, 0.02, t) * 0.7))
		if i % 3 == 1:
			_ellipsoid(mottle, q + Vector3(0, 0, lerpf(0.06, 0.015, t)), Vector3(lerpf(0.04, 0.012, t), 0.02, 0.008))
	# His four lamps on a brass bar, one per guardian in her order.
	_box(Vector3(3.2, 0.05, 0.05), Vector3(0, 3.5, -0.2), _mat(BRASS, 0.3, 0.9))
	for x in [-1.6, 1.6]:
		_box(Vector3(0.05, 1.5, 0.05), Vector3(x, 2.75, -0.2), _mat(BRASS, 0.3, 0.9))
	for i in 4:
		var x := -1.2 + i * 0.8
		var m := StandardMaterial3D.new()
		m.albedo_color = DIM
		m.emission_enabled = true
		m.emission = DIM
		m.emission_energy_multiplier = 0.2
		_lamp_mats.append(m)
		var bulb := _part(SphereMesh.new(), m, Vector3(x, 3.38, -0.18))
		(bulb.mesh as SphereMesh).radius = 0.1
		(bulb.mesh as SphereMesh).height = 0.2
		_box(Vector3(0.02, 0.1, 0.02), Vector3(x, 3.47, -0.2), _mat(BRASS, 0.3, 0.9))
		var g: Dictionary = Scheuchzer.GUARDIANS[i]
		var lab := _label("%s\n%s" % [String(g["word"]), String(g["name"])], 22, Vector3(x, 3.15, -0.16), Color(1, 0.95, 0.85, 0.85))
		lab.pixel_size = 0.0029
	_title = _label("CARDINAL SCHEUCHZER", 44, Vector3(0, 0.62, 0.42), Color("#ffd9df"))
	_title.font = DeepFieldTheme.display_font()
	var sub := _label("keeps every write: four guardians, four lamps", 26, Vector3(0, 0.4, 0.42), Color(BRASS, 1.0).lightened(0.3))
	sub.pixel_size = 0.0034
	_line = _label(Scheuchzer.line_of({}), 26, Vector3(0, 3.8, -0.16), Color(1, 1, 1, 0.9))
	_line.pixel_size = 0.0036
	_line.width = 520.0
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Light his lamps for a record (Ledger), {} = calm with no write in hand.
func show_record(rec: Dictionary) -> void:
	if _lamp_mats.is_empty():
		return
	var lit := Scheuchzer.lamps_of(rec)
	var threat := String(rec.get("threat", "")) != ""
	for i in 4:
		var m: StandardMaterial3D = _lamp_mats[i]
		var c := LIT if i < lit else DIM
		if threat and i == lit:
			c = THREAT
		m.albedo_color = c
		m.emission = c
		m.emission_energy_multiplier = 2.6 if c != DIM else 0.2
	_eye_mat.emission = THREAT if threat else LIT
	_eye_mat.emission_energy_multiplier = 3.0 if threat else (1.6 if lit >= 4 else 0.6)
	var preview := " (PREVIEW · nothing sent)" if bool(rec.get("preview", false)) else ""
	_line.text = Scheuchzer.line_of(rec) + preview
	_line.modulate = THREAT.lightened(0.3) if threat else Color(1, 1, 1, 0.9)


func _part(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	add_child(mi)
	return mi


func _limb(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = r * 0.85
	cyl.bottom_radius = r
	cyl.height = a.distance_to(b)
	var mi := _part(cyl, mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	mi.basis = Basis(side, up, side.cross(up)).orthonormalized()


func _foot(at: Vector3, out: Vector3, toes: int, mat: Material) -> void:
	_ellipsoid(mat, at, Vector3(0.06, 0.05, 0.035))
	var base := atan2(out.y, out.x)
	for k in toes:
		var a := base + deg_to_rad(-50.0 + 100.0 * float(k) / float(maxi(toes - 1, 1)))
		var d := Vector3(cos(a), sin(a), 0.0)
		_limb(at + d * 0.03, at + d * 0.11, 0.018, mat)
		_ellipsoid(mat, at + d * 0.115, Vector3(0.022, 0.022, 0.016))


func _ellipsoid(mat: Material, at: Vector3, radii: Vector3) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 12
	var mi := _part(sm, mat, at)
	mi.scale = radii
	return mi


func _box(size: Vector3, at: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_part(bm, mat, at)


func _label(text: String, size: int, at: Vector3, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = 0.0042
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.position = at
	add_child(l)
	return l


static func _mat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m
