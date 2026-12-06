class_name ChipCreature
extends RefCounted
## Her QFN mascots as the people of Dysnomia (WP 12.3, 2026-12-05). Her auncient repro proof (pp. 1–3, 7; "QFN
## Discharge Turtle Graphics (uwu edition)") draws chips as characters: "a peach-tan square chip, gold pins all round
## as legs and a kawaii face (closed ^ ^ eyes, pink cheeks)", each named for its organism ("Cute QFN-02 Cranchiid
## mascot"). Every character in the game is one, drawn from its wearer's QFN-16 package (PlayerSpecimen: a player's
## WALLET, an NPC's seed, the Steward's land), so it is the same on every machine:
##
##   body    the package standing up. Its top (the front, the face side) in her mascot's peach-tan mould, tinted a
##           little by the organism's class colour (OrganismClass.color); ORIGO, the bare die, is bare silicon.
##   back    its underside: her plate (qfn_plate.gdshaderinc: the night body, the sixteen pads lit by level, the die
##           paddle in the laminate with the organism's motif). The third-person camera sees this side.
##   pins    her sixteen pins in her order, in the laminate (gold, copper-rose or platinum): north 1–4 stand up off the
##           top edge, east 5–8 down the wearer's right edge, south 9–12 under the body, west 13–16 down the left
##           (the back is her drawing as she draws it, so the top is its mirror). Four pins are the limbs: pin 6 (east,
##           second from the top) is the right arm, pin 15 (west, second from the top) the left arm, pins 10 and 11 the
##           legs. Each pin's tip (a stub's end, a hand's solder ball, a foot's pad) is lit by that pin's level in its
##           bank colour; a bank with no number (a player's north: no Waat) is unlit. A bank's mean level sets the
##           length of its stubs (ours).
##   face    on the top: her closed ^ ^ eyes at rest, open eyes on the move (ours, with a blink), pink cheeks, a small
##           smile, the pin-1 dot, and the organism's die motif printed under the face like a part's marking.
##
## It rides the Universal rig the people rode (HumanAvatar), so every clip, seat, dance, stumble and flight works
## unchanged. One skinned mesh (every part rigid on one bone, built in the skeleton's rest space), one ShaderMaterial
## (chip_creature.gdshader) whose uniforms are the wearer's: one draw call a creature. Meshes are shared per (body,
## stub lengths). The shoulders move out to the package's edge (`shift_arms`: the rest of upperarm_l/r; no clip keys
## an arm bone's position, so the clips swing the arms from there).

const SHADER := "res://assets/shaders/chip_creature.gdshader"

## Her mascot's peach-tan; bare silicon for ORIGO; how much of the organism's class colour tints the mould.
const PEACH := Color("#f0a983")
const SILICON := Color("#9a97b4")
const TINT := 0.12
const CHEEK := Color("#f48cb6")
## The package: its side and thickness (m), the window of her 200-unit drawing its faces show (her pads stand 4.4
## beyond the body, so 30…170 keeps them), and so metres per unit of her drawing.
const SIDE := 0.6
const DEPTH := 0.15
const FACE0 := 30.0
const FACE1 := 170.0
const UNIT := SIDE / (FACE1 - FACE0)
## Its centre above spine_03's rest origin, and in front of it.
const RISE := 0.05
const FWD := -0.01
## The limbs: which pin (0-based, her order) each one is.
const ARM_R := 5   # pin 6
const ARM_L := 14  # pin 15
const LEG_R := 9   # pin 10
const LEG_L := 10  # pin 11
const LIMBS := [ARM_R, ARM_L, LEG_R, LEG_L]
## Pin stubs: width along the edge, thickness, the gull-wing's reach out from a side edge, the lit tip's length.
const PIN_W := 0.044
const PIN_T := 0.024
const PIN_OUT := 0.035
const TIP := 0.026
## Limb bars (width, thickness), the solder-ball hands and the pad feet.
const ARM_BAR := Vector2(0.056, 0.042)
const FORE_BAR := Vector2(0.052, 0.04)
const THIGH_BAR := Vector2(0.088, 0.054)
const CALF_BAR := Vector2(0.078, 0.05)
const HAND_R := 0.05
const FOOT := Vector3(0.11, 0.036, 0.25)

## Shader part ids (UV2.x); UV2.y carries a pin index for the lit tips.
enum Part { MOULD, TOP, UNDERSIDE, METAL, TIP_LIT }

static var _meshes := {}
static var _shader: Shader


## Pure: how a wearer's package draws as a chip creature. `spec` = PlayerSpecimen ({} = none: plain peach, unlit pins,
## no motif). Stub length per bank, north east south west: 0.045 m + 0.02 m a level; no number: 0.032 m.
static func design(spec: Dictionary) -> Dictionary:
	var on := not spec.is_empty()
	var k := int(spec.get("k", -1)) if on else -1
	var mould := PEACH
	if k == 0:
		mould = SILICON
	elif k > 0:
		mould = PEACH.lerp(OrganismClass.color(k), TINT)
	var levels := [-1, -1, -1, -1]
	var lens := []
	if on:
		var b: Dictionary = spec.bank
		levels = [b.north, b.east, b.south, b.west]
	for lv in levels:
		var r := int(round(float(lv)))
		lens.append(0.032 if r < 0 else 0.045 + 0.02 * r)
	return {
		"k": k,
		"mould": mould,
		"metal": PlayerSpecimen.metal_color(String(spec.material)) if on else Color(0.62, 0.6, 0.58),
		"levels": levels,
		"lens": lens,
		"foil_side": String(spec.get("foil_side", "")) if on else "",
		"key": "%d|%d|%d|%d" % [round(lens[0] * 1000), round(lens[1] * 1000), round(lens[2] * 1000), round(lens[3] * 1000)],
	}


## Pure: where pin `p` (0-based, her order) sits on the package, from her drawing (PlayerSpecimen.pad_layout, the
## underside as she draws it): {side, x, y} in metres from the package's centre, x to the wearer's left (+X), y up.
static func pin_at(p: int) -> Dictionary:
	for pad in PlayerSpecimen.pad_layout():
		if int(pad.pin) == p + 1:
			var at: Vector2 = pad.at
			return {"side": String(pad.side), "x": -(at.x - 100.0) * UNIT, "y": -(at.y - 100.0) * UNIT}
	return {}


## The package's centre in rest space (body space: Y up, +Z forward, the wearer's left +X).
static func centre(skeleton: Skeleton3D) -> Vector3:
	var s3 := skeleton.get_bone_global_rest(skeleton.find_bone("spine_03")).origin
	return Vector3(0.0, s3.y + RISE, FWD)


## Moves the shoulders out to the package's edges, level with the arm pins (6 and 15). Changes upperarm_l/r's rest
## and pose position on this skeleton only (each avatar instantiates its own rig). Idempotent.
static func shift_arms(skeleton: Skeleton3D) -> void:
	if String(skeleton.get_meta("arms", "")) == "chip":
		return
	skeleton.set_meta("arms", "chip")  # (TeddyBear.shift_arms sets "bear": whichever body is worn last places them)
	var c := centre(skeleton)
	for pair in [["upperarm_r", ARM_R, -1.0], ["upperarm_l", ARM_L, 1.0]]:
		var b := skeleton.find_bone(pair[0])
		if b < 0:
			continue
		var pin := pin_at(pair[1])
		var want := Vector3(pair[2] * (SIDE * 0.5 + 0.03), c.y + float(pin.y), c.z - 0.02)
		var parent := skeleton.get_bone_parent(b)
		var pg := skeleton.get_bone_global_rest(parent) if parent >= 0 else Transform3D()
		var rest := skeleton.get_bone_rest(b)
		rest.origin = pg.affine_inverse() * want
		skeleton.set_bone_rest(b, rest)
		skeleton.set_bone_pose_position(b, rest.origin)


## The creature's mesh on `skeleton` (its rest, arms shifted), shared per body and stub lengths.
static func mesh(skeleton: Skeleton3D, body_kind: String, d: Dictionary) -> ArrayMesh:
	shift_arms(skeleton)
	var key := body_kind + "|" + String(d["key"])
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := func(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var bi := func(bone: String) -> int: return skeleton.find_bone(bone)
	var c := centre(skeleton)
	var chest: int = bi.call("spine_03")
	var h := SIDE * 0.5
	# The package: its top (the face) forward, its underside (her plate) back, the mould round its edges.
	_box(st, chest, c, Basis(), Vector3(h, h, DEPTH * 0.5), Part.MOULD, 0.0, true)
	# Under it, where the legs meet: a bar of the lead frame on the pelvis.
	var pel: Transform3D = g.call("pelvis")
	_box(st, bi.call("pelvis"), Vector3(0.0, pel.origin.y + 0.075, c.z - 0.01), Basis(), Vector3(0.1, 0.05, 0.035), Part.METAL, 0.0)
	# The twelve stubs (her pins less the four limbs), in the laminate with lit tips.
	var lens: Array = d["lens"]
	for p in 16:
		if p in LIMBS:
			continue
		var pin := pin_at(p)
		var side := String(pin.side)
		var L: float = lens[PlayerSpecimen.SIDES.find(side)]
		var at := c + Vector3(float(pin.x), float(pin.y), 0.0)
		match side:
			"north":
				var base := Vector3(at.x, c.y + h, c.z)
				_pin(st, chest, base, Vector3.UP, L, p)
			"south":
				var base := Vector3(at.x, c.y - h, c.z)
				_pin(st, chest, base, Vector3.DOWN, L, p)
			_:
				var sx := -1.0 if side == "east" else 1.0
				var edge := Vector3(sx * h, at.y, c.z)
				# A gull-wing: out from the edge, then down.
				_bar(st, chest, edge, edge + Vector3(sx * (PIN_OUT + PIN_T * 0.5), 0.0, 0.0), Vector2(PIN_W, PIN_T), Part.METAL, 0.0)
				_pin(st, chest, edge + Vector3(sx * PIN_OUT, PIN_T * 0.5, 0.0), Vector3.DOWN, L + PIN_T * 0.5, p)
	# The arms: pins 6 and 15, a solder ball for a hand.
	for side in [["_r", ARM_R], ["_l", ARM_L]]:
		var s: String = side[0]
		var ua: Transform3D = g.call("upperarm" + s)
		var la: Transform3D = g.call("lowerarm" + s)
		var hd: Transform3D = g.call("hand" + s)
		_bar(st, bi.call("upperarm" + s), ua.origin, la.origin, ARM_BAR, Part.METAL, 0.0)
		_ball(st, bi.call("lowerarm" + s), la.origin, ARM_BAR.x * 0.55, Part.METAL, 0.0)
		_bar(st, bi.call("lowerarm" + s), la.origin, hd.origin, FORE_BAR, Part.METAL, 0.0)
		var along := (hd.origin - la.origin).normalized()
		_ball(st, bi.call("hand" + s), hd.origin + along * HAND_R * 0.7, HAND_R, Part.TIP_LIT, float(side[1]))
	# The legs: pins 10 and 11, a pad for a foot.
	for side in [["_r", LEG_R], ["_l", LEG_L]]:
		var s: String = side[0]
		var th: Transform3D = g.call("thigh" + s)
		var ca: Transform3D = g.call("calf" + s)
		var ft: Transform3D = g.call("foot" + s)
		var ball: Transform3D = g.call("ball" + s)
		_bar(st, bi.call("thigh" + s), th.origin + Vector3(0, 0.03, 0), ca.origin, THIGH_BAR, Part.METAL, 0.0)
		_ball(st, bi.call("calf" + s), ca.origin, THIGH_BAR.x * 0.52, Part.METAL, 0.0)
		_bar(st, bi.call("calf" + s), ca.origin, ft.origin, CALF_BAR, Part.METAL, 0.0)
		var fc := Vector3(ft.origin.x, FOOT.y * 0.5 + 0.004, (ft.origin.z + ball.origin.z) * 0.5 + 0.03)
		_box(st, bi.call("foot" + s), fc, Basis(), FOOT * 0.5, Part.TIP_LIT, float(side[1]))
	st.generate_tangents()
	var m := st.commit()
	_meshes[key] = m
	return m


## The creature's material: the shader with every uniform of the wearer's package (PlayerSpecimen.shader_params) and
## its own colours.
static func material(d: Dictionary, spec: Dictionary) -> ShaderMaterial:
	if _shader == null:
		_shader = load(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	apply(m, d, spec, false)
	return m


static func apply(m: ShaderMaterial, d: Dictionary, spec: Dictionary, grey: bool) -> void:
	var sp := PlayerSpecimen.shader_params(spec)
	sp["motif_atlas"] = SpecimenMotif.atlas()
	for k in sp:
		m.set_shader_parameter(k, sp[k])
	m.set_shader_parameter("col_mould", d["mould"])
	m.set_shader_parameter("col_metal", d["metal"])
	m.set_shader_parameter("col_cheek", CHEEK)
	m.set_shader_parameter("grey", 1.0 if grey else 0.0)
	m.set_shader_parameter("blink_phase", float(PlayerSpecimen._h(String(spec.get("id", "")) + String(d["key"])) % 997) / 997.0)


# --- geometry: every vertex weighted wholly to one bone, in the skeleton's rest space -------------------------------

static func _vert(st: SurfaceTool, bone: int, p: Vector3, n: Vector3, uv: Vector2, part: int, param: float) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(part, param))
	st.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	st.add_vertex(p)


## A quad c ± u ± v facing n (u × v = n); UV runs 0→1 along u and 1→0 along v (v is "up" on the face).
static func _quad(st: SurfaceTool, bone: int, c: Vector3, u: Vector3, v: Vector3, n: Vector3, part: int, param: float) -> void:
	var pts := [c - u - v, c + u - v, c + u + v, c - u + v]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 2, 1, 0, 3, 2]:  # clockwise seen from outside: Godot's front faces
		_vert(st, bone, pts[i], n, uvs[i], part, param)


## A box round c with axes `b` (orthonormal) and half extents `h`. With `faces`, its ±Z faces are the package's top
## and underside (the shader draws them); else every face is `part`.
static func _box(st: SurfaceTool, bone: int, c: Vector3, b: Basis, h: Vector3, part: int, param: float, faces: bool = false) -> void:
	var ax := [b.x.normalized(), b.y.normalized(), b.z.normalized()]
	for i in 3:
		for sgn in [1.0, -1.0]:
			var n: Vector3 = ax[i] * sgn
			var up: Vector3 = ax[2] if i == 1 else ax[1]
			var hv: float = h[2] if i == 1 else h[1]
			var u := up.cross(n)
			var hu: float = h[0] if i != 0 else h[2]
			var pt := part
			if faces and i == 2:
				pt = Part.TOP if sgn > 0.0 else Part.UNDERSIDE
			_quad(st, bone, c + n * h[i], u * hu, up * hv, n, pt, param)


## A bar from a to b, `wt` = (width, thickness), its width across `side_ref × dir`.
static func _bar(st: SurfaceTool, bone: int, a: Vector3, b: Vector3, wt: Vector2, part: int, param: float, fwd: Vector3 = Vector3.BACK) -> void:
	var y := (b - a)
	var length := y.length()
	if length < 0.0001:
		return
	y /= length
	var z := fwd
	if absf(y.dot(z)) > 0.95:
		z = Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := y.cross(z).normalized()
	z = x.cross(y).normalized()
	_box(st, bone, (a + b) * 0.5, Basis(x, y, z), Vector3(wt.x * 0.5, length * 0.5, wt.y * 0.5), part, param)


## A stub pin from `base` along `dir`, `length` long: the laminate, then its lit tip (pin p).
static func _pin(st: SurfaceTool, bone: int, base: Vector3, dir: Vector3, length: float, p: int) -> void:
	var tip := minf(TIP, length * 0.5)
	var mid := base + dir * (length - tip)
	_bar(st, bone, base, mid, Vector2(PIN_W, PIN_T), Part.METAL, 0.0)
	_bar(st, bone, mid, base + dir * length, Vector2(PIN_W + 0.006, PIN_T + 0.006), Part.TIP_LIT, float(p))


## A low ball (8 × 5).
static func _ball(st: SurfaceTool, bone: int, c: Vector3, r: float, part: int, param: float) -> void:
	var rings := 5
	var segs := 8
	var grid := []
	for i in rings + 1:
		var row := []
		var th := PI * i / rings
		for j in segs + 1:
			var ph := TAU * j / segs
			row.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
		grid.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i][j + 1]
			var cc: Vector3 = grid[i + 1][j + 1]
			var dd: Vector3 = grid[i + 1][j]
			for n in [a, b, cc, a, cc, dd]:
				_vert(st, bone, c + n * r, n, Vector2.ZERO, part, param)
