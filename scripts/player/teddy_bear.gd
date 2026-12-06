class_name TeddyBear
extends RefCounted
## A player with a LAU as her plush teddy bear, grown from the LAU's curve (2026-12-05, the player's choice: "teddy bears,
## not chip creatures"). Hers: the participant "Manifests Chibi Vaesen kr0wZ Plush Teddy Bear (FurMaterial Mocha-Umber,
## Obsidian-Violet Crow Wings, Cyan/Magenta eyes, Crimson Cardioid /SewnHeart)" and "newborn Teddy Bears via .dna seed
## blocks map directly to unique EDO-22 phase detents and hypotrochoid Lissajous matrices" (qfn44_canon_v5); her bear's
## build in teddy_bear_tournament_3d.html (a round head 38, round ears 15 set at ±30/+30, a white snout 12 in front, a
## capsule body 45 wide, capsule arms and legs, paws and feet); her LAU gallery's "Perfect Tardibear" at the end of the
## curve's timeline; her five "clockwork stuffed bears" of the Auncient Court.
## The design is Tardigrade.design (her formulas on the LAU's Rod SHA registers, one block; name kept): her colour tints
## the fur, the curve's radius shapes the belly (girth), R the head, r the ears; her curve is stitched down the back, the
## Shio inside the sewn heart, the Rod on the left flank and the Cone (mirrored) on the right (LauSigil's colours), so the
## owner can make out all three (her rule). A `plain(color)` bear (no LAU read: the court's bears not on PulseChain) has
## no curve and no sigils, only the heart.
## Ours: fitting her bear to the people's rig (so every clip, seat and dance works), the sizes in metres, the belly patch,
## the paw pads, which eye is which colour.

const SHADER := "res://assets/shaders/teddy_bear.gdshader"
const FUR := Color("#64473a")      ## her Mocha-Umber
const WING := Color("#2b1d3f")     ## her Obsidian-Violet
const HEART := Color("#b3122e")    ## her crimson
const EYE_L := Color("#00e5ff")    ## her cyan
const EYE_R := Color("#ff2bd6")    ## her magenta
const TINT := 0.04
enum Part { BODY, FUR, PAD, SNOUT, NOSE, EYE_C, EYE_M, INNER, WING, HEAD }
## Her "Chibi" (the kr0wZ spec): a big round head about a third of the height, a plush pear body that comes down over
## the thighs, short stubby legs, short arms with round paws. Her target reference: dense, smooth plush surfaces, never
## "sharp flat triangles" (photorealistic_teddy_bear_target.md), so every part is finely tessellated.
const BODY_LO := 0.34
const BODY_HI := 1.42
const BODY_W := 0.33
const BODY_D := 0.29
const RINGS := 48
const SEGS := 44
const HEAD_C := Vector3(0.0, 1.69, 0.03)
const HEAD_R := Vector3(0.31, 0.285, 0.285)
const SPH_RINGS := 18
const SPH_SEGS := 30
const PRINT_W := 512
const PRINT_H := 256

static var _meshes := {}
static var _prints := {}
static var _shader: Shader


## A bear with no LAU read behind it (the court's bears that are not on PulseChain): her plush, tinted `c`, nothing else.
static func plain(c: Color) -> Dictionary:
	return {"plain": true, "color": c, "key": "plain|" + c.to_html(false), "sigils": {}}


## Pure: the head's and ears' scale from her curve (R 100…179 → 0.94…1.1; r 20…59 → 0.85…1.2); 1 for a plain bear.
static func head_scale(des: Dictionary) -> float:
	return 1.0 if des.get("plain", false) else 0.94 + 0.16 * clampf((float(des["R"]) - 100.0) / 79.0, 0.0, 1.0)


static func ear_scale(des: Dictionary) -> float:
	return 1.0 if des.get("plain", false) else 0.85 + 0.35 * clampf((float(des["r"]) - 20.0) / 39.0, 0.0, 1.0)


## Pure: her curve's radius along one sweep at t (0 at the curve's inner rim, 1 at its outer), averaged over a window so a
## fast curve gives swells, not spikes (as Tardigrade.girth reads it).
static func rho(des: Dictionary, t: float) -> float:
	var k := float(des["R"]) - float(des["r"])
	var r := float(des["r"])
	var d := float(des["d"])
	var acc := 0.0
	for j in 24:
		var th := (t + (float(j) / 23.0 - 0.5) * 0.12) * 4.0 * PI
		var x := k * cos(th) + d * cos(k / r * th + float(des["phase"]))
		var y := k * sin(th) - d * sin(k / r * th)
		acc += (sqrt(x * x + y * y) - (k - d)) / maxf(2.0 * d, 1.0)
	return clampf(acc / 24.0, 0.0, 1.0)


## Pure: the body's girth at t ∈ [0, 1] (bottom to top): a plush pear (round bottom, belly low, narrower shoulders, closed
## under the head), its belly swelling with her curve's radius (0.92…1.08); a plain bear's is the plain pear.
static func girth(des: Dictionary, t: float) -> float:
	var taper := pow(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 2.0)), 0.3)
	var belly := 1.0 + 0.14 * exp(-pow((t - 0.3) / 0.24, 2.0)) - 0.2 * smoothstep(0.6, 1.0, t)
	var curve := 1.0 if des.get("plain", false) else 0.93 + 0.14 * rho(des, t)
	return maxf(0.22, taper) * belly * curve


# --- the mesh -------------------------------------------------------------------------------------------------------------

## Where the shoulders sit: on the body's upper flanks, well below the head (2026-12-06: at the chip creature's package
## edge they rose to the head's lower rim, and standing, the arms read as growing out of its cheeks).
const SHOULDER := Vector3(0.265, 1.17, 0.02)


## Pure: a shoulder's global rest position (`side` +1 left, −1 right): just inside the body's surface at SHOULDER's height.
static func shoulder_at(side: float) -> Vector3:
	return Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)


## Moves the shoulders to the bear's (the rest of upperarm_l/r on this skeleton only; idempotent; replaces the chip
## creature's if it wore one before).
static func shift_arms(skeleton: Skeleton3D) -> void:
	if String(skeleton.get_meta("arms", "")) == "bear":
		return
	skeleton.set_meta("arms", "bear")
	for pair in [["upperarm_l", 1.0], ["upperarm_r", -1.0]]:
		var b := skeleton.find_bone(pair[0])
		if b < 0:
			continue
		var parent := skeleton.get_bone_parent(b)
		var pg := skeleton.get_bone_global_rest(parent) if parent >= 0 else Transform3D()
		var rest := skeleton.get_bone_rest(b)
		rest.origin = pg.affine_inverse() * shoulder_at(pair[1])
		skeleton.set_bone_rest(b, rest)
		skeleton.set_bone_pose_position(b, rest.origin)


static func mesh(skeleton: Skeleton3D, body_kind: String, des: Dictionary) -> ArrayMesh:
	shift_arms(skeleton)
	var key := body_kind + "|chibi2|" + String(des["key"])
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := func(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var bi := func(bone: String) -> int: return skeleton.find_bone(bone)
	_body(st, skeleton, des)
	# The head (her 38: the biggest part, chibi), the ears (her 15 at ±30, +30), the snout (her 12, white, in front),
	# the nose, the two glass eyes (her cyan and magenta).
	var hb: int = bi.call("Head")
	var hs := head_scale(des)
	var es := ear_scale(des)
	var hr := HEAD_R * hs
	_sph(st, hb, HEAD_C, Basis(), hr, Part.HEAD)
	for sx in [-1.0, 1.0]:
		var ec := HEAD_C + Vector3(sx * hr.x * 0.76, hr.y * 0.8, -0.03)
		var eb := Basis(Vector3.FORWARD, -sx * 0.4)
		_sph(st, hb, ec, eb, Vector3(0.115, 0.11, 0.05) * es, Part.FUR)
		_sph(st, hb, ec + eb * (Vector3(0, -0.01, 0.034) * es), eb, Vector3(0.072, 0.07, 0.02) * es, Part.INNER)
	var sn := HEAD_C + Vector3(0, -0.105 * hs, hr.z * 0.74)
	_sph(st, hb, sn, Basis(), Vector3(0.14, 0.105, 0.11) * hs, Part.SNOUT)
	_sph(st, hb, sn + Vector3(0, 0.045, 0.095) * hs, Basis(), Vector3(0.052, 0.036, 0.03) * hs, Part.NOSE)
	for sx in [-1.0, 1.0]:
		var at := HEAD_C + Vector3(sx * 0.125 * hs, 0.025 * hs, hr.z * 0.86)
		var tilt := Basis(Vector3.UP, sx * 0.32)  # set into the face, looking out a little to the side
		_sph(st, hb, at, tilt, Vector3(0.05, 0.052, 0.034) * hs, Part.EYE_C if sx < 0.0 else Part.EYE_M)
	# Arms: short plush capsules (the paw part-way down the forearm, chibi), round paws with their pads.
	for s in ["_l", "_r"]:
		var ua: Transform3D = g.call("upperarm" + s)
		var la: Transform3D = g.call("lowerarm" + s)
		var hd: Transform3D = g.call("hand" + s)
		var root := Vector3(ua.origin.x * 0.7, ua.origin.y, ua.origin.z)  # sunk into the flank, so the arm grows out of the body
		var paw := la.origin.lerp(hd.origin, 0.38)
		_capsule(st, bi.call("upperarm" + s), root, la.origin, 0.12, 0.11, Part.FUR)
		_capsule(st, bi.call("lowerarm" + s), la.origin, paw, 0.11, 0.115, Part.FUR)
		var out := (paw - la.origin).normalized()
		_sph(st, bi.call("lowerarm" + s), paw + out * 0.02, Basis(), Vector3(0.125, 0.12, 0.125), Part.FUR)
		_sph(st, bi.call("lowerarm" + s), paw + out * 0.035 + Vector3(0, -0.095, 0.01), Basis(), Vector3(0.075, 0.025, 0.075), Part.PAD)
	# Legs: the thighs inside the body (they show when it sits), short thick calves, big round feet with sole pads.
	for s in ["_l", "_r"]:
		var th: Transform3D = g.call("thigh" + s)
		var ca: Transform3D = g.call("calf" + s)
		var ft: Transform3D = g.call("foot" + s)
		_capsule(st, bi.call("thigh" + s), th.origin + Vector3(0, 0.02, 0), ca.origin, 0.17, 0.155, Part.FUR)
		_capsule(st, bi.call("calf" + s), ca.origin, ft.origin + Vector3(0, 0.03, 0.02), 0.155, 0.14, Part.FUR)
		var foot := Vector3(ft.origin.x * 1.08, 0.095, ft.origin.z + 0.07)
		_sph(st, bi.call("foot" + s), foot, Basis(), Vector3(0.14, 0.1, 0.2), Part.FUR)
		var sole := Basis(Vector3.RIGHT, deg_to_rad(-62.0))  # the sole pad faces forward and down, as a sat teddy shows it
		_sph(st, bi.call("foot" + s), foot + Vector3(0, -0.035, 0.135), sole, Vector3(0.095, 0.13, 0.022), Part.PAD)
	# A round tail, low on the back.
	_sph(st, bi.call("pelvis"), Vector3(0, 0.6, -BODY_D * 1.02), Basis(), Vector3.ONE * 0.075, Part.FUR)
	# Her crow wings: two small obsidian-violet fans on the shoulder blades, six feathers each.
	var sb: int = bi.call("spine_03")
	for sx in [-1.0, 1.0]:
		var base := Vector3(sx * 0.08, 1.3, -BODY_D * 0.86)
		for f in 6:
			var a := deg_to_rad(lerpf(6.0, 72.0, f / 5.0))
			var d := Vector3(sx * cos(a), sin(a), -0.45).normalized()
			var length := lerpf(0.3, 0.18, f / 5.0)
			var x := d
			var z := (Vector3.BACK - x * x.dot(Vector3.BACK)).normalized()
			var y := z.cross(x).normalized()
			_sph(st, sb, base + d * length * 0.5, Basis(x, y, z), Vector3(length * 0.5, 0.045, 0.012), Part.WING, 8, 16)
	st.generate_tangents()
	var m := st.commit()
	_meshes[key] = m
	return m


## The body: a lathe round the spine (as the tardigrade's trunk), weighted between the spine bones. UV as Tardigrade's
## (x round: the chest at 0.375, left flank 0.625, back 0.875, right 0.125; y down), so the print lands the same way.
static func _body(st: SurfaceTool, skeleton: Skeleton3D, des: Dictionary) -> void:
	var names := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01"]
	var ids: Array = []
	var ys: Array = []
	for n in names:
		var i := skeleton.find_bone(n)
		ids.append(i)
		ys.append(skeleton.get_bone_global_rest(i).origin.y)
	var rings: Array = []
	for ri in RINGS + 1:
		var t := float(ri) / RINGS
		var y := lerpf(BODY_LO, BODY_HI, t)
		var gw := girth(des, t)
		var tum := 0.035 * exp(-pow((t - 0.34) / 0.2, 2.0))  # the tummy pushes forward a little
		var row: Array = []
		for si in SEGS + 1:
			var u := float(si) / SEGS
			var phi := (u - 0.375) * TAU
			var dir := Vector3(sin(phi), 0.0, cos(phi))
			var front := maxf(0.0, dir.z)
			var p := Vector3(dir.x * BODY_W * gw, y, dir.z * BODY_D * gw + 0.01 + tum * front * front)
			var nrm := Vector3(dir.x / BODY_W, 0.0, dir.z / BODY_D).normalized()
			row.append([p, nrm, Vector2(u, 1.0 - t)])
		rings.append(row)
	for ri in RINGS:
		for si in SEGS:
			var q := [rings[ri][si], rings[ri][si + 1], rings[ri + 1][si + 1], rings[ri + 1][si]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var verts := [q[tri[0]], q[tri[1]], q[tri[2]]]
				var out: Vector3 = (verts[0][1] + verts[1][1] + verts[2][1]) / 3.0
				Tardigrade._tri_w(st, verts, out, Part.BODY, ids, ys)
	for cap in [[0, -1.0], [RINGS, 1.0]]:
		var row: Array = rings[cap[0]]
		var cy: float = row[0][0].y + float(cap[1]) * 0.03
		var cc := [Vector3(0, cy, 0.01), Vector3(0, float(cap[1]), 0), Vector2(0.5, 0.0 if cap[1] > 0 else 1.0)]
		for si in SEGS:
			Tardigrade._tri_w(st, [row[si], row[si + 1], cc], Vector3(0, float(cap[1]), 0), Part.BODY, ids, ys)


## A smooth ellipsoid round c, turned by `b`, radii `rad` along b's axes, rigid on one bone. UV: x round (its +z, the
## front, at 0.25), y from the top (0) to the bottom (1); dense, her "smooth plush surfaces".
static func _sph(st: SurfaceTool, bone: int, c: Vector3, b: Basis, rad: Vector3, part: int, rings: int = SPH_RINGS, segs: int = SPH_SEGS) -> void:
	var grid: Array = []
	for i in rings + 1:
		var row: Array = []
		var th := PI * i / rings
		for j in segs + 1:
			var ph := TAU * j / segs
			row.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
		grid.append(row)
	for i in rings:
		for j in segs:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			var uvq := [Vector2(float(j) / segs, float(i) / rings), Vector2(float(j + 1) / segs, float(i) / rings),
				Vector2(float(j + 1) / segs, float(i + 1) / rings), Vector2(float(j) / segs, float(i + 1) / rings)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pts: Array = []
				var nrm: Array = []
				var uvs: Array = []
				var o := Vector3.ZERO
				for k in tri:
					var unit: Vector3 = q[k]
					pts.append(c + b * (unit * rad))
					nrm.append((b * (unit / rad)).normalized())
					uvs.append(uvq[k])
					o += b * unit
				Tardigrade._tri(st, bone, pts, nrm, uvs, o, part)


## A plush limb: a tube from a to b (radii ra → rb), its ends rounded off, rigid on one bone.
static func _capsule(st: SurfaceTool, bone: int, a: Vector3, b: Vector3, ra: float, rb: float, part: int) -> void:
	Tardigrade._tube(st, bone, a, b, ra, rb, part, SPH_SEGS)
	_sph(st, bone, a, Basis(), Vector3.ONE * ra, part, 12, SPH_SEGS)
	_sph(st, bone, b, Basis(), Vector3.ONE * rb, part, 12, SPH_SEGS)


# --- the print: her curve stitched down the back, the Shio in the sewn heart, the Rod and the Cone on the flanks -------

## Pure: is (x, y) inside her sewn heart (her "Crimson Cardioid /SewnHeart", drawn as the heart curve (x² + y² − 1)³ ≤
## x²y³: it spans x ±1.14, y −1…1.25, the lobes up)?
static func in_heart(x: float, y: float) -> bool:
	var q := x * x + y * y - 1.0
	return q * q * q - x * x * y * y * y <= 0.0


static func print_texture(des: Dictionary) -> ImageTexture:
	var key := String(des["key"])
	if _prints.has(key):
		return _prints[key]
	var img := Image.create(PRINT_W, PRINT_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var her: Color = des["color"]
	# The heart on the chest, crimson, sewn round with a light thread (alpha a hair under 1, so the Shio's thread lands on it).
	var hc := Vector2(0.375 * PRINT_W, 0.27 * PRINT_H)
	var sx := 31.0  # px per heart unit across; the print's rows and columns are nearly square on the chibi body
	var sy := sx * 1.04
	var stitch := Color(0.97, 0.9, 0.85)
	for py in range(int(hc.y - 1.4 * sy), int(hc.y + 1.15 * sy)):
		for px in range(int(hc.x - 1.3 * sx), int(hc.x + 1.3 * sx)):
			if px < 0 or py < 0 or px >= PRINT_W or py >= PRINT_H:
				continue
			var x := (px - hc.x) / sx
			var y := -(py - hc.y) / sy
			if in_heart(x, y):
				img.set_pixel(px, py, Color(HEART.r, HEART.g, HEART.b, 0.97))
			elif in_heart(x / 1.1, y / 1.1) and fmod(atan2(y - 0.1, x) + TAU, 0.26) < 0.15:
				img.set_pixel(px, py, Color(stitch.r, stitch.g, stitch.b, 1.0))  # running stitches just outside
	if not des.get("plain", false):
		# Her curve down the back, stitched in her colour, three layers.
		var box := Rect2(Vector2(0.81 * PRINT_W, 0.1 * PRINT_H), Vector2(0.13 * PRINT_W, 0.5 * PRINT_H))
		for layer in 3:
			var pts := Tardigrade.curve(des, layer, 900)
			var flat := PackedVector2Array()
			for p in pts:
				flat.append(Vector2(p.x, p.y * 0.8 + p.z * 0.35))
			Tardigrade._draw_fit(img, flat, box, her.lightened(0.45 if layer == 1 else 0.2), 1.6 if layer == 1 else 1.0, true)
		# The Shio inside the heart (white thread on crimson), the Rod on the left flank, the Cone mirrored on the right.
		var sig: Dictionary = des.get("sigils", {})
		var spots := {"shio": [0.375, 0.07, 0.2, false, Color(1, 0.96, 0.9)], "rod": [0.625, 0.13, 0.24, false, LauSigil.ROD_COLOR],
			"cone": [0.125, 0.13, 0.24, true, LauSigil.CONE_COLOR]}
		for k in spots:
			var c: Dictionary = sig.get(k, {})
			if c.is_empty():
				continue  # not read: nothing drawn, never guessed
			var sp: Array = spots[k]
			var pts := LauSigil.points(c, 1.0, 90, sp[3])
			var w := float(sp[1]) * PRINT_W
			var b := Rect2(Vector2(float(sp[0]) * PRINT_W - w * 0.5, float(sp[2]) * PRINT_H), Vector2(w, w))
			Tardigrade._draw_fit(img, pts, b, sp[4], 1.1, false)
	var tex := ImageTexture.create_from_image(img)
	_prints[key] = tex
	return tex


# --- the material -----------------------------------------------------------------------------------------------------

static func material(des: Dictionary) -> ShaderMaterial:
	if _shader == null:
		_shader = load(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	apply(m, des, false)
	return m


static func apply(m: ShaderMaterial, des: Dictionary, grey: bool) -> void:
	var her: Color = des["color"]
	m.set_shader_parameter("fur", FUR.lerp(her, TINT))
	m.set_shader_parameter("her", her)
	m.set_shader_parameter("wing", WING)
	m.set_shader_parameter("eye_l", EYE_L)
	m.set_shader_parameter("eye_r", EYE_R)
	m.set_shader_parameter("print_tex", print_texture(des))
	m.set_shader_parameter("grey", 1.0 if grey else 0.0)
