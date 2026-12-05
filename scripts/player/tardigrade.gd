class_name Tardigrade
extends RefCounted
## A player as a tardigrade grown from their LAU's curve (WP 12.15, 2026-12-05; the player's choice after the research in
## docs/RESEARCH_LAU_AND_GAME_2026-12-05.md). Maria's own pages draw a LAU as a hypotrochoid that becomes a tardigrade:
## atropa_pulsechain frontend `yi_lau_evolution_dashboard.html` ("YI/LAU Evolution & Tardigrade Telescopic Classifier":
## "LAU Hypotrochoid Alignment" → "Tardigrade Photorealization", its anatomy head capsule, muscular sucking pharynx,
## midgut, terminal lobopod claws, salivary glands, Malpighian tubules) and `lau_gallery/index.html` ("Perfect Tardibear").
##
## Hers, exactly (her canonical formulas, "matching generate_yi_lau_evolution.py"): the curve's registers are the SHA at
## LAU.On().Mu (= SHIO.Rho().Rod) read live, View() and Dynamo(); R = 100 + Foundation % 80, r = 20 + Channel % 40,
## d = 30 + Dynamo % 60, phase = (Base % 100) / 100 · 2π; x = (R−r)cos θ + d cos((R−r)θ/r + phase), y = (R−r)sin θ −
## d sin((R−r)θ/r), z = 80 cos 5θ, θ over 4π, in three layers at d × 0.7, 1, 1.3. Her colour for an address
## (getAddressColor: a 32-bit string hash → hue, hsl(hue, 0.90, 0.55)). Her rule for any drawing of a LAU: its owner must
## be able to make out their Shio and both Sha.
## Ours: the body. An upright tardigrade on the people's rig (so every clip, seat and dance works): a segmented trunk round
## the spine whose girth follows the curve's radius along its length (0.8…1.2), four pairs of lobopods (the arms, two short pairs on
## the trunk, the legs) ending in claws (3 to 5 a leg, from r), a head capsule with two eyespots and the buccal tube. Her
## curve's three layers are printed down its back in her colour; the LAU's Shio on its chest, the Rod on its left flank,
## the Cone (mirrored) on its right, in the sigil's colours (LauSigil), so the owner can make out all three.
## Nothing is guessed: no read, no tardigrade (the avatar stays as it was).

const SHADER := "res://assets/shaders/tardigrade.gdshader"
const CUTICLE := Color("#e9e1cf")  ## a tardigrade's pale cuticle, tinted a little with her colour
const TINT := 0.16
enum Part { TRUNK, LIMB, CLAW, EYE, SNOUT, HEAD }
## The trunk: from below the pelvis to the neck; half width and half depth at its widest.
const TRUNK_LO := 0.8
const TRUNK_HI := 1.5
const TRUNK_W := 0.27
const TRUNK_D := 0.235
const RINGS := 30
const SEGS := 22
const PRINT_W := 512
const PRINT_H := 256

static var _meshes := {}
static var _prints := {}
static var _shader: Shader


## Pure: her colour for an address (getAddressColor in her gallery): hash = c + ((hash << 5) − hash) over the string's
## characters, JavaScript's 32-bit shift; hue = |hash| % 360; hsl(hue, 0.90, 0.55).
static func her_color(address: String) -> Color:
	var h := 0
	for i in address.length():
		var s := _i32(_i32(h) << 5)
		h = address.unicode_at(i) + (s - h)
	var hue := absi(h) % 360
	return _hsl(float(hue), 0.9, 0.55)


static func _i32(x: int) -> int:
	var m := posmod(x, 4294967296)
	return m - 4294967296 if m >= 2147483648 else m


## Her hslToRgb (rounded to bytes as hers is).
static func _hsl(h: float, s: float, l: float) -> Color:
	var c := (1.0 - absf(2.0 * l - 1.0)) * s
	var x := c * (1.0 - absf(fmod(h / 60.0, 2.0) - 1.0))
	var m := l - c / 2.0
	var rgb: Array
	if h < 60.0:
		rgb = [c, x, 0.0]
	elif h < 120.0:
		rgb = [x, c, 0.0]
	elif h < 180.0:
		rgb = [0.0, c, x]
	elif h < 240.0:
		rgb = [0.0, x, c]
	elif h < 300.0:
		rgb = [x, 0.0, c]
	else:
		rgb = [c, 0.0, x]
	return Color8(roundi((rgb[0] + m) * 255.0), roundi((rgb[1] + m) * 255.0), roundi((rgb[2] + m) * 255.0))


## Pure: a word (hex string, decimal string or int) mod a small number, exactly.
static func _mod(word, m: int) -> int:
	if word is int:
		return posmod(word, m)
	var s := String(word)
	return BigInt.mod_int(BigInt.from_hex(s) if s.begins_with("0x") else BigInt.from_decimal(s), m)


## Pure: the design from a QfnReader read of the LAU ({lau, shio, rod, cone, R: 13 words in QfnReactor.FA order,
## dynamo: {rod}}); {} when the Rod's registers were not read.
static func design(read: Dictionary) -> Dictionary:
	var words = read.get("R")
	var dyn = read.get("dynamo", {}).get("rod") if read.get("dynamo") is Dictionary else null
	if not (words is Array) or (words as Array).size() < QfnReactor.FA.size() or dyn == null:
		return {}
	var fa := {}
	for i in QfnReactor.FA.size():
		fa[QfnReactor.FA[i]] = words[i]
	var big_r := 100 + _mod(fa["Foundation"], 80)
	var r := 20 + _mod(fa["Channel"], 40)
	var d := 30 + _mod(dyn, 60)
	var phase := float(_mod(fa["Base"], 100)) / 100.0 * TAU
	var lau := String(read.get("lau", ""))
	var shio := String(read.get("shio", "")) if read.get("shio") != null else ""
	var rod := String(read.get("rod", "")) if read.get("rod") != null else ""
	var cone := String(read.get("cone", "")) if read.get("cone") != null else ""
	return {
		"lau": lau, "R": big_r, "r": r, "d": d, "phase": phase, "block": int(read.get("block", -1)),
		# Her YI Lissajous before the curve (LauEvolution): x ∝ sin(fx θ + phase), y ∝ sin(fy θ), z ∝ cos(fz θ).
		"fx": 1 + _mod(fa["Channel"], 5), "fy": 1 + _mod(dyn, 5), "fz": 1 + _mod(fa["Foundation"], 5),
		"color": her_color(lau), "claws": 3 + r % 3, "sigils": LauSigil.params(shio, rod, cone),
		"key": "%s|%d|%d|%d|%d" % [lau, big_r, r, d, _mod(fa["Base"], 100)],
	}


## Pure: her LAU curve, layer 0..2 (d × 0.7, 1, 1.3), n points over θ ∈ [0, 4π): (x, y, z).
static func curve(des: Dictionary, layer: int, n: int = 600) -> PackedVector3Array:
	var out := PackedVector3Array()
	var big_r := float(des["R"])
	var r := float(des["r"])
	var d: float = float(des["d"]) * float([0.7, 1.0, 1.3][clampi(layer, 0, 2)])
	var k := big_r - r
	for i in n:
		var th := i * 4.0 * PI / n
		out.append(Vector3(k * cos(th) + d * cos(k / r * th + float(des["phase"])), k * sin(th) - d * sin(k / r * th), 80.0 * cos(5.0 * th)))
	return out


## Pure: the trunk's girth at t ∈ [0, 1] (bottom to top), as a factor: her curve's radius along one sweep (0.8…1.2),
## four segment bulges, and the barrel's taper at both ends.
static func girth(des: Dictionary, t: float) -> float:
	var big_r := float(des["R"])
	var r := float(des["r"])
	var d := float(des["d"])
	var k := big_r - r
	# Her curve's radius along one sweep (θ = 4πt), averaged over a window so a fast curve gives swells, not spikes.
	var rho := 0.0
	for j in 24:
		var th := (t + (float(j) / 23.0 - 0.5) * 0.12) * 4.0 * PI
		var x := k * cos(th) + d * cos(k / r * th + float(des["phase"]))
		var y := k * sin(th) - d * sin(k / r * th)
		rho += (sqrt(x * x + y * y) - (k - d)) / maxf(2.0 * d, 1.0)  # 0 at the curve's inner rim, 1 at its outer
	rho /= 24.0
	var taper := pow(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 2.0)), 0.42)
	var bulge := 1.0 + 0.08 * cos(TAU * 4.0 * t + float(des["phase"]) * 0.25)
	return maxf(0.18, taper) * bulge * (0.8 + 0.4 * clampf(rho, 0.0, 1.0))


# --- the mesh: the trunk skinned along the spine, everything else rigid on one bone ------------------------------------

static func mesh(skeleton: Skeleton3D, body_kind: String, des: Dictionary) -> ArrayMesh:
	ChipCreature.shift_arms(skeleton)  # the shoulders out at the trunk's sides, as for the chips
	var key := body_kind + "|" + String(des["key"])
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := func(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var bi := func(bone: String) -> int: return skeleton.find_bone(bone)
	_trunk(st, skeleton, des)
	# The head capsule on the Head bone: eyespots, the buccal tube and its stylet ring.
	var hb: int = bi.call("Head")
	var hc := Vector3(0.0, 1.615, 0.035)
	_ell(st, hb, hc, Vector3(0.175, 0.15, 0.185), Part.HEAD)
	for sx in [-1.0, 1.0]:
		_ell(st, hb, hc + Vector3(sx * 0.085, 0.055, 0.15), Vector3.ONE * 0.026, Part.EYE)
	_tube(st, hb, hc + Vector3(0, -0.04, 0.16), hc + Vector3(0, -0.06, 0.25), 0.05, 0.04, Part.SNOUT)
	_ell(st, hb, hc + Vector3(0, -0.06, 0.255), Vector3(0.042, 0.042, 0.016), Part.CLAW)
	var claws: int = des["claws"]
	# Lobopods I: the arms, out from the trunk's sides, claws at the end.
	for s in ["_l", "_r"]:
		var ua: Transform3D = g.call("upperarm" + s)
		var la: Transform3D = g.call("lowerarm" + s)
		var hd: Transform3D = g.call("hand" + s)
		var root := Vector3(ua.origin.x * 0.75, ua.origin.y, ua.origin.z)
		_tube(st, bi.call("upperarm" + s), root, la.origin, 0.095, 0.082, Part.LIMB)
		_ell(st, bi.call("lowerarm" + s), la.origin, Vector3.ONE * 0.083, Part.LIMB)
		_tube(st, bi.call("lowerarm" + s), la.origin, hd.origin, 0.082, 0.07, Part.LIMB)
		_ell(st, bi.call("hand" + s), hd.origin, Vector3.ONE * 0.072, Part.LIMB)
		var along := (hd.origin - la.origin).normalized()
		_claws(st, bi.call("hand" + s), hd.origin + along * 0.05, along, Vector3.DOWN, claws, 0.09)
	# Lobopods II and III: short legs from the trunk's sides, rigid on spine_02 and spine_01.
	for pair in [["spine_02", 0.56], ["spine_01", 0.36]]:
		var y := lerpf(TRUNK_LO, TRUNK_HI, float(pair[1]))
		var w := TRUNK_W * girth(des, float(pair[1])) * 0.92
		for sx in [-1.0, 1.0]:
			var a := Vector3(sx * w, y, 0.02)
			var b := a + Vector3(sx * 0.13, -0.12, 0.05)
			_tube(st, bi.call(pair[0]), a, b, 0.065, 0.05, Part.LIMB)
			_ell(st, bi.call(pair[0]), b, Vector3.ONE * 0.052, Part.LIMB)
			_claws(st, bi.call(pair[0]), b + Vector3(0, -0.02, 0.02), Vector3(sx * 0.3, -1.0, 0.4).normalized(), Vector3.BACK, claws, 0.07)
	# Lobopods IV: the legs, thick and short-looking, claws forward on the feet.
	for s in ["_l", "_r"]:
		var th: Transform3D = g.call("thigh" + s)
		var ca: Transform3D = g.call("calf" + s)
		var ft: Transform3D = g.call("foot" + s)
		_tube(st, bi.call("thigh" + s), th.origin + Vector3(0, 0.02, 0), ca.origin, 0.15, 0.125, Part.LIMB)
		_ell(st, bi.call("calf" + s), ca.origin, Vector3.ONE * 0.125, Part.LIMB)
		_tube(st, bi.call("calf" + s), ca.origin, ft.origin + Vector3(0, 0.02, 0.02), 0.125, 0.1, Part.LIMB)
		var foot := Vector3(ft.origin.x, 0.07, ft.origin.z + 0.06)
		_ell(st, bi.call("foot" + s), foot, Vector3(0.1, 0.07, 0.13), Part.LIMB)
		_claws(st, bi.call("foot" + s), foot + Vector3(0, -0.03, 0.1), Vector3(0, -0.25, 1.0).normalized(), Vector3.UP, claws, 0.1)
	st.generate_tangents()
	var m := st.commit()
	_meshes[key] = m
	return m


## The trunk: a lathe round the spine, its girth from her curve (girth), each ring weighted between the two spine bones
## it lies between. UV: x round the body (the chest at 0.375, the left flank 0.625, the back 0.875, the right 0.125),
## y down from the top (the print's rows).
static func _trunk(st: SurfaceTool, skeleton: Skeleton3D, des: Dictionary) -> void:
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
		var y := lerpf(TRUNK_LO, TRUNK_HI, t)
		var gw := girth(des, t)
		var row: Array = []
		for si in SEGS + 1:
			var u := float(si) / SEGS
			var phi := (u - 0.375) * TAU  # u 0.375 → φ 0: the chest (+Z)
			var dir := Vector3(sin(phi), 0.0, cos(phi))
			var p := Vector3(dir.x * TRUNK_W * gw, y, dir.z * TRUNK_D * gw + 0.01)
			var nrm := Vector3(dir.x / TRUNK_W, 0.0, dir.z / TRUNK_D).normalized()
			row.append([p, nrm, Vector2(u, 1.0 - t)])
		rings.append(row)
	for ri in RINGS:
		for si in SEGS:
			var q := [rings[ri][si], rings[ri][si + 1], rings[ri + 1][si + 1], rings[ri + 1][si]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var verts := [q[tri[0]], q[tri[1]], q[tri[2]]]
				var out: Vector3 = (verts[0][1] + verts[1][1] + verts[2][1]) / 3.0
				_tri_w(st, verts, out, Part.TRUNK, ids, ys)
	# Caps: the bottom closed round the hips, the top under the head.
	for cap in [[0, -1.0], [RINGS, 1.0]]:
		var row: Array = rings[cap[0]]
		var cy: float = row[0][0].y + float(cap[1]) * 0.03
		var cc := [Vector3(0, cy, 0.01), Vector3(0, float(cap[1]), 0), Vector2(0.5, 0.0 if cap[1] > 0 else 1.0)]
		for si in SEGS:
			_tri_w(st, [row[si], row[si + 1], cc], Vector3(0, float(cap[1]), 0), Part.TRUNK, ids, ys)


## One triangle of the trunk, wound so its front faces out along `out`, each vertex weighted between spine bones.
static func _tri_w(st: SurfaceTool, v: Array, out: Vector3, part: int, ids: Array, ys: Array) -> void:
	var a: Vector3 = v[0][0]
	var b: Vector3 = v[1][0]
	var c: Vector3 = v[2][0]
	var order := [0, 1, 2] if (b - a).cross(c - a).dot(out) < 0.0 else [0, 2, 1]  # Godot's front faces wind clockwise
	for k in order:
		var p: Vector3 = v[k][0]
		var bw := _spine_weights(p.y, ids, ys)
		st.set_normal(v[k][1])
		st.set_uv(v[k][2])
		st.set_uv2(Vector2(part, 0.0))
		st.set_bones(PackedInt32Array([bw[0], bw[1], 0, 0]))
		st.set_weights(PackedFloat32Array([bw[2], bw[3], 0.0, 0.0]))
		st.add_vertex(p)


## Pure: [bone a, bone b, weight a, weight b] for a height along the spine.
static func _spine_weights(y: float, ids: Array, ys: Array) -> Array:
	if y <= float(ys[0]):
		return [ids[0], ids[0], 1.0, 0.0]
	for i in ys.size() - 1:
		if y < float(ys[i + 1]):
			var f := (y - float(ys[i])) / (float(ys[i + 1]) - float(ys[i]))
			return [ids[i], ids[i + 1], 1.0 - f, f]
	return [ids[ids.size() - 1], ids[ids.size() - 1], 1.0, 0.0]


static func _vert(st: SurfaceTool, bone: int, p: Vector3, n: Vector3, uv: Vector2, part: int) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(part, 0.0))
	st.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	st.add_vertex(p)


## A triangle rigid on one bone, front face out along `out`.
static func _tri(st: SurfaceTool, bone: int, p: Array, n: Array, uv: Array, out: Vector3, part: int) -> void:
	var order := [0, 1, 2] if (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0.0 else [0, 2, 1]
	for k in order:
		_vert(st, bone, p[k], n[k], uv[k], part)


## A tube from a to b (radius ra → rb), rigid on one bone; UV x round, y along (the cuticle's rings).
static func _tube(st: SurfaceTool, bone: int, a: Vector3, b: Vector3, ra: float, rb: float, part: int, segs: int = 12) -> void:
	var ax := b - a
	var length := ax.length()
	if length < 0.0001:
		return
	ax /= length
	var side := ax.cross(Vector3.UP if absf(ax.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(ax).normalized()
	var ring := func(c: Vector3, rr: float, j: int) -> Vector3: return c + (side * cos(TAU * j / segs) + up * sin(TAU * j / segs)) * rr
	for j in segs:
		var n0 := (side * cos(TAU * j / segs) + up * sin(TAU * j / segs))
		var n1 := (side * cos(TAU * (j + 1) / segs) + up * sin(TAU * (j + 1) / segs))
		var p := [ring.call(a, ra, j), ring.call(a, ra, j + 1), ring.call(b, rb, j + 1), ring.call(b, rb, j)]
		var n := [n0, n1, n1, n0]
		var uv := [Vector2(float(j) / segs, 0.0), Vector2(float(j + 1) / segs, 0.0), Vector2(float(j + 1) / segs, length * 8.0), Vector2(float(j) / segs, length * 8.0)]
		_tri(st, bone, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]], n0 + n1, part)
		_tri(st, bone, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]], n0 + n1, part)


## An ellipsoid round c with radii `rad`, rigid on one bone.
static func _ell(st: SurfaceTool, bone: int, c: Vector3, rad: Vector3, part: int) -> void:
	var rings := 7
	var segs := 12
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
					pts.append(c + unit * rad)
					nrm.append((unit / rad).normalized())
					uvs.append(uvq[k])
					o += unit
				_tri(st, bone, pts, nrm, uvs, o, part)


## `count` hooked claws fanned across `fan`, each two short segments bending toward `curl`.
static func _claws(st: SurfaceTool, bone: int, base: Vector3, dir: Vector3, curl: Vector3, count: int, length: float) -> void:
	var fan := dir.cross(curl).normalized()
	if fan.length() < 0.5:
		fan = dir.cross(Vector3.RIGHT).normalized()
	for i in count:
		var off := (float(i) - (count - 1) * 0.5) * 0.034
		var a := base + fan * off
		var m := a + dir * length * 0.6
		var tip := m + (dir * 0.5 + curl * 0.8).normalized() * length * 0.45
		_tube(st, bone, a, m, 0.013, 0.009, Part.CLAW, 5)
		_tube(st, bone, m, tip, 0.009, 0.002, Part.CLAW, 5)


# --- the print: her curve down the back, the Shio on the chest, the Rod and the Cone on the flanks ----------------------

static func print_texture(des: Dictionary) -> ImageTexture:
	var key := String(des["key"])
	if _prints.has(key):
		return _prints[key]
	var img := Image.create(PRINT_W, PRINT_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# The back (u 0.875): her LAU curve, three layers, the middle one brightest; z tips it as she projects it.
	var her: Color = des["color"]
	var box := Rect2(Vector2(0.795 * PRINT_W, 0.16 * PRINT_H), Vector2(0.16 * PRINT_W, 0.7 * PRINT_H))
	for layer in 3:
		var pts := curve(des, layer, 900)
		var flat := PackedVector2Array()
		for p in pts:
			flat.append(Vector2(p.x, p.y * 0.8 + p.z * 0.35))
		_draw_fit(img, flat, box, her.lightened(0.35 if layer == 1 else 0.1), 1.6 if layer == 1 else 1.0, true)
	# The Shio on the chest, the Rod on the left flank, the Cone (its mirror) on the right: LauSigil's curves and colours.
	var sig: Dictionary = des.get("sigils", {})
	var spots := {"shio": [0.375, 0.22, false, LauSigil.SHIO_COLOR], "rod": [0.625, 0.18, false, LauSigil.ROD_COLOR],
		"cone": [0.125, 0.18, true, LauSigil.CONE_COLOR]}
	for k in spots:
		var c: Dictionary = sig.get(k, {})
		if c.is_empty():
			continue  # not read: drawn as nothing, never guessed
		var sp: Array = spots[k]
		var pts := LauSigil.points(c, 1.0, 90, sp[2])
		var w := float(sp[1]) * PRINT_W
		var b := Rect2(Vector2(float(sp[0]) * PRINT_W - w * 0.5, 0.3 * PRINT_H), Vector2(w, w))
		_draw_fit(img, pts, b, sp[3], 1.3, false)
	var tex := ImageTexture.create_from_image(img)
	_prints[key] = tex
	return tex


## Draws a closed polyline scaled to fit `box` (keeping its aspect), as stamped discs.
static func _draw_fit(img: Image, pts: PackedVector2Array, box: Rect2, col: Color, width: float, stretch: bool) -> void:
	if pts.size() < 2:
		return
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var size := hi - lo
	var sc := Vector2(box.size.x / maxf(size.x, 0.0001), box.size.y / maxf(size.y, 0.0001))
	if not stretch:
		sc = Vector2.ONE * minf(sc.x, sc.y)
	var off := box.position + (box.size - size * sc) * 0.5
	var prev := (pts[0] - lo) * sc + off
	for i in range(1, pts.size() + 1):
		var cur := (pts[i % pts.size()] - lo) * sc + off
		var steps := maxi(1, int(prev.distance_to(cur)))
		for s in steps + 1:
			_stamp(img, prev.lerp(cur, float(s) / steps), width, col)
		prev = cur


static func _stamp(img: Image, at: Vector2, rad: float, col: Color) -> void:
	var r := int(ceil(rad))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := int(at.x) + dx
			var y := int(at.y) + dy
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var a := clampf(rad + 0.5 - Vector2(dx, dy).length(), 0.0, 1.0)
			if a > img.get_pixel(x, y).a:
				img.set_pixel(x, y, Color(col.r, col.g, col.b, a))


static func material(des: Dictionary) -> ShaderMaterial:
	if _shader == null:
		_shader = load(SHADER)
	var m := ShaderMaterial.new()
	m.shader = _shader
	apply(m, des, false)
	return m


static func apply(m: ShaderMaterial, des: Dictionary, grey: bool) -> void:
	var her: Color = des["color"]
	m.set_shader_parameter("cuticle", CUTICLE.lerp(her, TINT))
	m.set_shader_parameter("her", her)
	m.set_shader_parameter("print_tex", print_texture(des))
	m.set_shader_parameter("grey", 1.0 if grey else 0.0)
