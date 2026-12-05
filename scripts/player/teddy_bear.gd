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
const FUR := Color("#6a4f3f")      ## her Mocha-Umber
const WING := Color("#2b1d3f")     ## her Obsidian-Violet
const HEART := Color("#b3122e")    ## her crimson
const EYE_L := Color("#00e5ff")    ## her cyan
const EYE_R := Color("#ff2bd6")    ## her magenta
const TINT := 0.06
enum Part { BODY, FUR, PAD, SNOUT, NOSE, EYE_C, EYE_M, INNER, WING }
const BODY_LO := 0.78
const BODY_HI := 1.5
const BODY_W := 0.29
const BODY_D := 0.26
const RINGS := 30
const SEGS := 24
const HEAD_C := Vector3(0.0, 1.66, 0.02)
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
	var taper := pow(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 2.0)), 0.36)
	var belly := 1.0 + 0.16 * exp(-pow((t - 0.32) / 0.22, 2.0)) - 0.14 * smoothstep(0.62, 1.0, t)
	var curve := 1.0 if des.get("plain", false) else 0.92 + 0.16 * rho(des, t)
	return maxf(0.2, taper) * belly * curve


# --- the mesh -------------------------------------------------------------------------------------------------------------

static func mesh(skeleton: Skeleton3D, body_kind: String, des: Dictionary) -> ArrayMesh:
	ChipCreature.shift_arms(skeleton)
	var key := body_kind + "|bear|" + String(des["key"])
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := func(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var bi := func(bone: String) -> int: return skeleton.find_bone(bone)
	_body(st, skeleton, des)
	# The head (her 38), the ears (her 15 at ±30, +30), the snout (her 12, white, in front), the nose, the eyes.
	var hb: int = bi.call("Head")
	var hs := head_scale(des)
	var es := ear_scale(des)
	var hr := Vector3(0.24, 0.22, 0.22) * hs
	Tardigrade._ell(st, hb, HEAD_C, hr, Part.FUR)
	for sx in [-1.0, 1.0]:
		var ec := HEAD_C + Vector3(sx * hr.x * 0.74, hr.y * 0.78, -0.02)
		var eb := Basis(Vector3.FORWARD, -sx * 0.35)
		_oell(st, hb, ec, eb, Vector3(0.085, 0.085, 0.036) * es, Part.FUR)
		_oell(st, hb, ec + eb * Vector3(0, -0.006, 0.026) * es, eb, Vector3(0.052, 0.052, 0.014) * es, Part.INNER)
	var sn := HEAD_C + Vector3(0, -0.07 * hs, hr.z * 0.82)
	Tardigrade._ell(st, hb, sn, Vector3(0.1, 0.075, 0.08) * hs, Part.SNOUT)
	Tardigrade._ell(st, hb, sn + Vector3(0, 0.035, 0.07) * hs, Vector3(0.036, 0.026, 0.022) * hs, Part.NOSE)
	Tardigrade._ell(st, hb, HEAD_C + Vector3(-0.085, 0.035, hr.z * 0.9) * Vector3(hs, hs, 1.0), Vector3.ONE * 0.03 * hs, Part.EYE_C)
	Tardigrade._ell(st, hb, HEAD_C + Vector3(0.085, 0.035, hr.z * 0.9) * Vector3(hs, hs, 1.0), Vector3.ONE * 0.03 * hs, Part.EYE_M)
	# Arms: stubby plush capsules from the body's sides, round paws with pads.
	for s in ["_l", "_r"]:
		var ua: Transform3D = g.call("upperarm" + s)
		var la: Transform3D = g.call("lowerarm" + s)
		var hd: Transform3D = g.call("hand" + s)
		var root := Vector3(ua.origin.x * 0.7, ua.origin.y - 0.02, ua.origin.z)
		Tardigrade._tube(st, bi.call("upperarm" + s), root, la.origin, 0.105, 0.095, Part.FUR)
		Tardigrade._ell(st, bi.call("lowerarm" + s), la.origin, Vector3.ONE * 0.096, Part.FUR)
		Tardigrade._tube(st, bi.call("lowerarm" + s), la.origin, hd.origin, 0.095, 0.09, Part.FUR)
		Tardigrade._ell(st, bi.call("hand" + s), hd.origin, Vector3(0.1, 0.095, 0.1), Part.FUR)
		Tardigrade._ell(st, bi.call("hand" + s), hd.origin + Vector3(0, -0.07, 0.01), Vector3(0.062, 0.022, 0.062), Part.PAD)
	# Legs: thick, the feet long and round with their sole pads.
	for s in ["_l", "_r"]:
		var th: Transform3D = g.call("thigh" + s)
		var ca: Transform3D = g.call("calf" + s)
		var ft: Transform3D = g.call("foot" + s)
		Tardigrade._tube(st, bi.call("thigh" + s), th.origin + Vector3(0, 0.03, 0), ca.origin, 0.16, 0.135, Part.FUR)
		Tardigrade._ell(st, bi.call("calf" + s), ca.origin, Vector3.ONE * 0.135, Part.FUR)
		Tardigrade._tube(st, bi.call("calf" + s), ca.origin, ft.origin + Vector3(0, 0.02, 0.02), 0.135, 0.12, Part.FUR)
		var foot := Vector3(ft.origin.x, 0.085, ft.origin.z + 0.06)
		Tardigrade._ell(st, bi.call("foot" + s), foot, Vector3(0.12, 0.088, 0.17), Part.FUR)
		Tardigrade._ell(st, bi.call("foot" + s), foot + Vector3(0, -0.07, 0.02), Vector3(0.085, 0.022, 0.125), Part.PAD)
	# A round tail.
	Tardigrade._ell(st, bi.call("pelvis"), Vector3(0, 0.86, -BODY_D * 0.95), Vector3.ONE * 0.065, Part.FUR)
	# Her crow wings: two small obsidian-violet fans on the shoulder blades, five feathers each.
	var sb: int = bi.call("spine_03")
	for sx in [-1.0, 1.0]:
		var base := Vector3(sx * 0.07, 1.36, -BODY_D * 0.78)
		for f in 5:
			var a := deg_to_rad(lerpf(8.0, 68.0, f / 4.0))
			var d := Vector3(sx * cos(a), sin(a), -0.42).normalized()
			var length := lerpf(0.26, 0.17, f / 4.0)
			var x := d
			var z := (Vector3.BACK - x * x.dot(Vector3.BACK)).normalized()
			var y := z.cross(x).normalized()
			_oell(st, sb, base + d * length * 0.5, Basis(x, y, z), Vector3(length * 0.5, 0.042, 0.011), Part.WING)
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


## An ellipsoid round c, turned by `b`, radii `rad` along b's axes, rigid on one bone.
static func _oell(st: SurfaceTool, bone: int, c: Vector3, b: Basis, rad: Vector3, part: int) -> void:
	var rings := 6
	var segs := 10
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
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pts: Array = []
				var nrm: Array = []
				var uvs: Array = []
				var o := Vector3.ZERO
				for k in tri:
					var unit: Vector3 = q[k]
					pts.append(c + b * (unit * rad))
					nrm.append((b * (unit / rad)).normalized())
					uvs.append(Vector2(float(j) / segs, float(i) / rings))
					o += b * unit
				Tardigrade._tri(st, bone, pts, nrm, uvs, o, part)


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
	var hc := Vector2(0.375 * PRINT_W, 0.33 * PRINT_H)
	var sx := 35.0  # px per heart unit across; the print's rows are ~1.18 times shorter on the body
	var sy := sx * 1.18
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
		var box := Rect2(Vector2(0.795 * PRINT_W, 0.14 * PRINT_H), Vector2(0.16 * PRINT_W, 0.62 * PRINT_H))
		for layer in 3:
			var pts := Tardigrade.curve(des, layer, 900)
			var flat := PackedVector2Array()
			for p in pts:
				flat.append(Vector2(p.x, p.y * 0.8 + p.z * 0.35))
			Tardigrade._draw_fit(img, flat, box, her.lightened(0.45 if layer == 1 else 0.2), 1.6 if layer == 1 else 1.0, true)
		# The Shio inside the heart (white thread on crimson), the Rod on the left flank, the Cone mirrored on the right.
		var sig: Dictionary = des.get("sigils", {})
		var spots := {"shio": [0.375, 0.085, 0.24, false, Color(1, 0.96, 0.9)], "rod": [0.625, 0.16, 0.3, false, LauSigil.ROD_COLOR],
			"cone": [0.125, 0.16, 0.3, true, LauSigil.CONE_COLOR]}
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
