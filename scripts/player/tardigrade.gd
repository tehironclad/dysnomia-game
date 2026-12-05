class_name Tardigrade
extends RefCounted
## A LAU's curve, as Maria draws it (WP 12.15, 2026-12-05; the name kept from the first body grown from it). Her pages
## draw a LAU as a hypotrochoid that becomes a creature: atropa_pulsechain frontend `yi_lau_evolution_dashboard.html` ("LAU
## Hypotrochoid Alignment" → "Tardigrade Photorealization") and `lau_gallery/index.html` ("Perfect Tardibear"); her canon
## manifests a participant as a plush teddy bear. The body players wear is that bear: TeddyBear (the player's choice,
## 2026-12-05: "teddy bears, not chip creatures"); this class holds the design it grows from and the mesh helpers.
##
## Hers, exactly (her canonical formulas, "matching generate_yi_lau_evolution.py"): the curve's registers are the SHA at
## LAU.On().Mu (= SHIO.Rho().Rod) read live, View() and Dynamo(); R = 100 + Foundation % 80, r = 20 + Channel % 40,
## d = 30 + Dynamo % 60, phase = (Base % 100) / 100 · 2π; x = (R−r)cos θ + d cos((R−r)θ/r + phase), y = (R−r)sin θ −
## d sin((R−r)θ/r), z = 80 cos 5θ, θ over 4π, in three layers at d × 0.7, 1, 1.3. Her colour for an address
## (getAddressColor: a 32-bit string hash → hue, hsl(hue, 0.90, 0.55)). Her rule for any drawing of a LAU: its owner must
## be able to make out their Shio and both Sha (TeddyBear stitches all three on).
## Nothing is guessed: no read, no design (the avatar stays as it was).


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


# --- mesh helpers (TeddyBear): rings skinned along the spine, everything else rigid on one bone -------------------------

## One triangle of a body ring, wound so its front faces out along `out`, each vertex weighted between spine bones.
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


# --- print helpers (TeddyBear) ------------------------------------------------------------------------------------------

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


