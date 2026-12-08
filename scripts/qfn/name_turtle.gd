class_name NameTurtle
## Your name, drawn (WP 17.8, LEARNINGS §100): her Organic QFN blueprint's S# turtle plate. Your LAU's Username, read from
## the chain, laid out in TurtleFont's strokes, each a METAFONT path at her `tension 22/10`, placed on the plate by her
## METAFONT `transform` (six parameters t_x, t_y, t_xx, t_xy, t_yx, t_yy, with t_xy = t_yx = 0: no shear,
## tsfi2-notebook QFN.md:172). One Frenet–Serret turtle walks the whole name in 3-D: along each stroke on the plate
## (z = 0), and between strokes it leaps over the plate (pen up, z > 0), so the walk is one space curve. It walks in
## exactly 2,352 equal steps' vertices: her "6 LIVRPS Stalks × 392 Cells = 2,352 Desktop Turtle Vertices" (Vol 11 :278).
## The walk is stored as its curvature κ and torsion τ at each vertex, the step length and the first frame, and the plate
## is drawn from them (`redraw`): a curve is fixed by κ and τ up to a rigid motion (the fundamental theorem of space
## curves, her Vol 4 §16.3), the first frame fixes the motion, so the round trip is lossless (to float64 rounding).
## The discrete turtle (ours, the standard discrete Frenet frame): at vertex i it twists its frame about T by τ_i·ds,
## then bends T about the new binormal B by κ_i·ds, then steps ds. κ is signed (B kept on the side nearest the last
## one), so the letters' strokes have τ = 0 and only the leaps twist. An unread name, or none, draws nothing ({}).
## Pure; float64 throughout (positions in plate units: the plate is 2 wide).

const VERTICES := 2352
const STALKS := 6
const CELLS := 392        ## vertices a stalk
const LIVRPS := ["L", "I", "V", "R", "P", "S"]  ## her stalks' letters (her "6 LIVRPS Stalks")
const PLATE_W := 2.0
const PLATE_H := 0.7      ## the plate's height for the letters (the plate is 2 × 0.7 plus a margin)
const MARGIN := 0.12
const LEAP := 0.35        ## a leap rises this much of its span (and at least LEAP_MIN)
const LEAP_MIN := 0.05
const TAIL := 0.24        ## the lift-off after the last stroke (a quarter arc up and on)
const TAIL_STEPS := 24
const PEN_EPS := 1e-6     ## z above this: pen up (a leap)
const STRAIGHT := 1e-13   ## |T_{i-1} × T_i| under this: no binormal of its own (the frame is carried)
const MAGIC := "S#T1"     ## the stored form's tag (her data.bin)

static var _cache := {}


## The model for a name: {} when the name is unread or empty, else
## {text, source, block, transform{t_x,t_y,t_xx,t_xy,t_yx,t_yy}, n, ds, origin[3], frame[9] (T,N,B), kappa, tau,
##  missing (letters drawn as ◇), strokes}.
## `source` is where the name was read (e.g. "LAU 0x… Username"), `block` its block; both ride on the model.
static func of(text: String, source: String = "", block: int = -1) -> Dictionary:
	if text.strip_edges() == "":
		return {}
	var key := text
	if not _cache.has(key):
		_cache[key] = _build(text)
		if _cache.size() > 32:
			_cache.erase(_cache.keys()[0])
	var m: Dictionary = _cache[key]
	if m.is_empty():
		return {}
	var out := m.duplicate()
	out["source"] = source
	out["block"] = block
	return out


## The name's strokes on the plate (after her transform), each a polyline; plus the transform and the letters the
## font lacks.
static func layout(text: String) -> Dictionary:
	var curves: Array = []  # [grid offset x, curve]
	var x := 0.0
	var missing := 0
	for i in text.length():
		var ch := text[i]
		if not TurtleFont.known(ch):
			missing += 1
		var g := TurtleFont.glyph(ch)
		var w: float = g[0]
		for c in g[1]:
			curves.append([x, c])
		if w > 0.0:
			x += w + TurtleFont.GAP
	var width := maxf(x - TurtleFont.GAP, 1.0)
	var s := minf((PLATE_W - 2.0 * MARGIN) / width, PLATE_H / TurtleFont.TOP)
	var tf := {"t_x": -width * s * 0.5, "t_y": -TurtleFont.TOP * s * 0.5, "t_xx": s, "t_xy": 0.0, "t_yx": 0.0, "t_yy": s}
	var strokes: Array = []
	for cv in curves:
		var pts := MfPath.sample(cv[1], 14)
		var poly := PackedVector2Array()
		for p in pts:
			poly.append(apply(tf, p + Vector2(float(cv[0]), 0.0)))
		strokes.append(poly)
	return {"strokes": strokes, "transform": tf, "missing": missing}


## METAFONT's `transformed`: (x, y) ↦ (t_x + t_xx·x + t_xy·y, t_y + t_yx·x + t_yy·y).
static func apply(tf: Dictionary, p: Vector2) -> Vector2:
	return Vector2(float(tf["t_x"]) + float(tf["t_xx"]) * p.x + float(tf["t_xy"]) * p.y,
		float(tf["t_y"]) + float(tf["t_yx"]) * p.x + float(tf["t_yy"]) * p.y)


static func _build(text: String) -> Dictionary:
	var lay := layout(text)
	var strokes: Array = lay["strokes"]
	if strokes.is_empty():
		return {}
	var path := path3(strokes)
	var verts := walk(path, VERTICES)
	if verts.is_empty():
		return {}
	var m := measure(verts)
	m["text"] = text
	m["transform"] = lay["transform"]
	m["missing"] = lay["missing"]
	m["strokes"] = strokes.size()
	return m


## The turtle's route: every stroke on the plate, joined by leaps over it (a half sine in the vertical plane through
## the two ends). A flat PackedFloat64Array of x, y, z.
static func path3(strokes: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var prev := Vector2.INF
	for s in strokes:
		var poly: PackedVector2Array = s
		if poly.is_empty():
			continue
		if prev != Vector2.INF:
			var q := poly[0]
			var span := prev.distance_to(q)
			var h := maxf(LEAP_MIN, LEAP * span)
			var steps := 24
			for i in range(1, steps):
				var u := float(i) / steps
				var p := prev.lerp(q, u)
				_push(out, p.x, p.y, h * sin(PI * u))
		for p in poly:
			_push(out, p.x, p.y, 0.0)
		prev = poly[poly.size() - 1]
	# her turtle lifts off the plate when the name is done: the walk ends in the air (TAIL), so where exactly its last
	# step lands never shortens or lengthens a stroke
	if prev != Vector2.INF:
		for i in range(1, TAIL_STEPS + 1):
			var a := PI * 0.5 * i / TAIL_STEPS
			_push(out, prev.x + TAIL * sin(a) * 0.5, prev.y, TAIL * (1.0 - cos(a)))
	return out


static func _push(out: PackedFloat64Array, x: float, y: float, z: float) -> void:
	var n := out.size()
	if n >= 3 and absf(out[n - 3] - x) < 1e-12 and absf(out[n - 2] - y) < 1e-12 and absf(out[n - 1] - z) < 1e-12:
		return
	out.append(x)
	out.append(y)
	out.append(z)


## The turtle's vertices: `count` points along the route with every step the same length ds (each the next point
## exactly ds from the last, as a turtle steps). Each step's chord cuts a little off the route's bends, so the steps
## are chosen (bisection on ds) to end the walk half way up the lift-off (TAIL): every stroke is walked whole.
static func walk(path: PackedFloat64Array, count: int) -> PackedFloat64Array:
	var m := path.size() / 3
	if m < 2:
		return PackedFloat64Array()
	var arc := PackedFloat64Array([0.0])
	for i in range(1, m):
		arc.append(arc[i - 1] + _dist(path, i - 1, i))
	var total: float = arc[m - 1]
	if total <= 0.0:
		return PackedFloat64Array()
	var target := total - _tail_len(path) * 0.5
	var lo := total / (count - 1) * 0.5   # short steps: ends before the target
	var hi := total / (count - 1)         # chords never take less than ds of the route: ends at or past it
	var best := {}
	for _it in 40:
		var mid := (lo + hi) * 0.5
		var r := _walk(path, arc, mid, count)
		if best.is_empty() or absf(float(r["arc"]) - target) < absf(float(best["arc"]) - target):
			best = r
		if float(r["arc"]) < target:
			lo = mid
		else:
			hi = mid
		if hi - lo < hi * 1e-12:
			break
	return best["verts"]


## The lift-off's length (the route's last TAIL_STEPS pieces).
static func _tail_len(p: PackedFloat64Array) -> float:
	var m := p.size() / 3
	var l := 0.0
	for i in range(maxi(1, m - TAIL_STEPS), m):
		l += _dist(p, i - 1, i)
	return l


static func _dist(p: PackedFloat64Array, i: int, j: int) -> float:
	var dx := p[j * 3] - p[i * 3]
	var dy := p[j * 3 + 1] - p[i * 3 + 1]
	var dz := p[j * 3 + 2] - p[i * 3 + 2]
	return sqrt(dx * dx + dy * dy + dz * dz)


## One walk at step `ds`: each vertex is where the route first leaves the ball of radius ds round the last one (past
## the route's end it goes straight on along the last piece). Returns {verts, arc (how far along the route it ended)}.
static func _walk(p: PackedFloat64Array, arc: PackedFloat64Array, ds: float, count: int) -> Dictionary:
	var m := p.size() / 3
	var verts := PackedFloat64Array([p[0], p[1], p[2]])
	var cx := p[0]
	var cy := p[1]
	var cz := p[2]
	var j := 0
	var t0 := 0.0
	var beyond := 0.0  # along the extension past the end
	for _k in count - 1:
		var found := false
		while j < m - 1:
			var ax := p[j * 3]
			var ay := p[j * 3 + 1]
			var az := p[j * 3 + 2]
			var dx := p[j * 3 + 3] - ax
			var dy := p[j * 3 + 4] - ay
			var dz := p[j * 3 + 5] - az
			var fx := ax - cx
			var fy := ay - cy
			var fz := az - cz
			var qa := dx * dx + dy * dy + dz * dz
			var qb := 2.0 * (fx * dx + fy * dy + fz * dz)
			var qc := fx * fx + fy * fy + fz * fz - ds * ds
			var disc := qb * qb - 4.0 * qa * qc
			if qa > 0.0 and disc >= 0.0:
				var r2 := (-qb + sqrt(disc)) / (2.0 * qa)
				if r2 >= t0 and r2 <= 1.0:
					cx = ax + r2 * dx
					cy = ay + r2 * dy
					cz = az + r2 * dz
					t0 = r2
					found = true
					break
			j += 1
			t0 = 0.0
		if not found:
			# past the end: straight on along the last piece's direction
			j = m - 1
			var ux := p[(m - 1) * 3] - p[(m - 2) * 3]
			var uy := p[(m - 1) * 3 + 1] - p[(m - 2) * 3 + 1]
			var uz := p[(m - 1) * 3 + 2] - p[(m - 2) * 3 + 2]
			var ul := sqrt(ux * ux + uy * uy + uz * uz)
			ux /= ul
			uy /= ul
			uz /= ul
			var ex := p[(m - 1) * 3]
			var ey := p[(m - 1) * 3 + 1]
			var ez := p[(m - 1) * 3 + 2]
			var fx2 := ex - cx
			var fy2 := ey - cy
			var fz2 := ez - cz
			var qb2 := 2.0 * (fx2 * ux + fy2 * uy + fz2 * uz)
			var qc2 := fx2 * fx2 + fy2 * fy2 + fz2 * fz2 - ds * ds
			var s := (-qb2 + sqrt(maxf(0.0, qb2 * qb2 - 4.0 * qc2))) / 2.0
			beyond = s
			cx = ex + s * ux
			cy = ey + s * uy
			cz = ez + s * uz
		verts.append(cx)
		verts.append(cy)
		verts.append(cz)
	var at: float
	if j >= m - 1:
		at = arc[m - 1] + beyond
	else:
		at = arc[j] + t0 * (arc[j + 1] - arc[j])
	return {"verts": verts, "arc": at}


## κ/τ from the vertices (the discrete Frenet–Serret frame). {n, ds, origin, frame, kappa, tau}; κ[0], τ[0] and the
## last vertex's are 0 (no turn at the ends).
static func measure(v: PackedFloat64Array) -> Dictionary:
	var n := v.size() / 3
	var ds := 0.0
	for i in n - 1:
		ds += _dist(v, i, i + 1)
	ds /= n - 1
	var kappa := PackedFloat64Array()
	var tau := PackedFloat64Array()
	kappa.resize(n)
	tau.resize(n)
	var t := _unit(_sub(v, 1, 0))
	var b := _first_binormal(t, _unit(_sub(v, 2, 1)) if n > 2 else t)
	var nn := _cross(b, t)
	var frame := PackedFloat64Array([t[0], t[1], t[2], nn[0], nn[1], nn[2], b[0], b[1], b[2]])
	for i in range(1, n - 1):
		var t2 := _unit(_sub(v, i + 1, i))
		var c := _cross(t, t2)
		var cl := _len(c)
		var dot := _dot(t, t2)
		if cl < STRAIGHT:
			kappa[i] = atan2(_dot(c, b), dot) / ds
			tau[i] = 0.0
		else:
			var bh := PackedFloat64Array([c[0] / cl, c[1] / cl, c[2] / cl])
			var ang := atan2(cl, dot)
			if _dot(bh, b) < 0.0:
				bh = PackedFloat64Array([-bh[0], -bh[1], -bh[2]])
				ang = -ang
			tau[i] = atan2(_dot(_cross(b, bh), t), _dot(b, bh)) / ds
			kappa[i] = ang / ds
			b = bh
		t = t2
	return {"n": n, "ds": ds, "origin": PackedFloat64Array([v[0], v[1], v[2]]), "frame": frame, "kappa": kappa, "tau": tau}


## The vertices from κ/τ, the step and the first frame: the turtle walks them again.
static func redraw(m: Dictionary) -> PackedFloat64Array:
	var n := int(m.get("n", 0))
	if n < 2:
		return PackedFloat64Array()
	var ds: float = m["ds"]
	var fr: PackedFloat64Array = m["frame"]
	var o: PackedFloat64Array = m["origin"]
	var kappa: PackedFloat64Array = m["kappa"]
	var tau: PackedFloat64Array = m["tau"]
	var t := PackedFloat64Array([fr[0], fr[1], fr[2]])
	var b := PackedFloat64Array([fr[6], fr[7], fr[8]])
	var out := PackedFloat64Array([o[0], o[1], o[2]])
	var px := o[0] + ds * t[0]
	var py := o[1] + ds * t[1]
	var pz := o[2] + ds * t[2]
	out.append_array(PackedFloat64Array([px, py, pz]))
	for i in range(1, n - 1):
		var f := _turn(t, b, kappa[i] * ds, tau[i] * ds)
		t = f[0]
		b = f[1]
		px += ds * t[0]
		py += ds * t[1]
		pz += ds * t[2]
		out.append(px)
		out.append(py)
		out.append(pz)
	return out


## The frame at every vertex as the turtle carries it while redrawing: [T, N, B] flat (9 a vertex), for drawing her
## turtle with its frame.
static func frames(m: Dictionary) -> PackedFloat64Array:
	var n := int(m.get("n", 0))
	var out := PackedFloat64Array()
	if n < 2:
		return out
	var ds: float = m["ds"]
	var fr: PackedFloat64Array = m["frame"]
	var kappa: PackedFloat64Array = m["kappa"]
	var tau: PackedFloat64Array = m["tau"]
	var t := PackedFloat64Array([fr[0], fr[1], fr[2]])
	var b := PackedFloat64Array([fr[6], fr[7], fr[8]])
	for i in n:
		if i >= 1 and i < n - 1:
			var f := _turn(t, b, kappa[i] * ds, tau[i] * ds)
			t = f[0]
			b = f[1]
		var nn := _cross(b, t)
		out.append_array(PackedFloat64Array([t[0], t[1], t[2], nn[0], nn[1], nn[2], b[0], b[1], b[2]]))
	return out


## The largest distance between two vertex lists (the round trip's error).
static func max_error(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	if a.size() != b.size():
		return INF
	var e := 0.0
	for i in a.size() / 3:
		e = maxf(e, _dist2(a, b, i))
	return e


static func _dist2(a: PackedFloat64Array, b: PackedFloat64Array, i: int) -> float:
	var dx := a[i * 3] - b[i * 3]
	var dy := a[i * 3 + 1] - b[i * 3 + 1]
	var dz := a[i * 3 + 2] - b[i * 3 + 2]
	return sqrt(dx * dx + dy * dy + dz * dz)


## Pen down at a vertex: on the plate (z ≤ PEN_EPS).
static func pen_down(v: PackedFloat64Array, i: int) -> bool:
	return v[i * 3 + 2] <= PEN_EPS


## The pen-down runs: [[first, last], …] vertex index ranges on the plate (each a stroke as the turtle drew it).
static func runs(v: PackedFloat64Array) -> Array:
	var out: Array = []
	var start := -1
	var n := v.size() / 3
	for i in n:
		var down := pen_down(v, i)
		if down and start < 0:
			start = i
		if (not down or i == n - 1) and start >= 0:
			var last := i if down else i - 1
			if last > start:
				out.append([start, last])
			start = -1
	return out


static func stalk_of(i: int) -> int:
	return clampi(i / CELLS, 0, STALKS - 1)


## Her stored form (data.bin): MAGIC, n (u32), ds, origin (3), frame (9), κ (n), τ (n), all float64 little-endian.
static func pack(m: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	if m.is_empty():
		return out
	out.append_array(MAGIC.to_ascii_buffer())
	var n := int(m["n"])
	var head := PackedByteArray()
	head.resize(4)
	head.encode_u32(0, n)
	out.append_array(head)
	var f := PackedFloat64Array([float(m["ds"])])
	f.append_array(m["origin"])
	f.append_array(m["frame"])
	f.append_array(m["kappa"])
	f.append_array(m["tau"])
	out.append_array(f.to_byte_array())
	return out


static func unpack(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 8 or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {}
	var n := bytes.decode_u32(4)
	var f := bytes.slice(8).to_float64_array()
	if f.size() != 1 + 3 + 9 + 2 * n:
		return {}
	return {"n": n, "ds": f[0], "origin": f.slice(1, 4), "frame": f.slice(4, 13), "kappa": f.slice(13, 13 + n),
		"tau": f.slice(13 + n, 13 + 2 * n)}


static func _first_binormal(t: PackedFloat64Array, t2: PackedFloat64Array) -> PackedFloat64Array:
	# on the plate the binormal is the plate's normal (+z); off it, the first bend's own, else any perpendicular
	var z := PackedFloat64Array([0.0, 0.0, 1.0])
	var b := PackedFloat64Array([z[0] - _dot(z, t) * t[0], z[1] - _dot(z, t) * t[1], z[2] - _dot(z, t) * t[2]])
	if _len(b) > 1e-6:
		return _unit(b)
	var c := _cross(t, t2)
	if _len(c) > STRAIGHT:
		return _unit(c)
	return _unit(_cross(t, PackedFloat64Array([1.0, 0.0, 0.0])))


static func _sub(v: PackedFloat64Array, i: int, j: int) -> PackedFloat64Array:
	return PackedFloat64Array([v[i * 3] - v[j * 3], v[i * 3 + 1] - v[j * 3 + 1], v[i * 3 + 2] - v[j * 3 + 2]])


static func _dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


static func _cross(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]])


static func _len(a: PackedFloat64Array) -> float:
	return sqrt(_dot(a, a))


static func _unit(a: PackedFloat64Array) -> PackedFloat64Array:
	var l := _len(a)
	return PackedFloat64Array([a[0] / l, a[1] / l, a[2] / l]) if l > 0.0 else a


## One turn of the turtle: twist B about T by `twist`, bend T about the new B by `bend`; then the frame is made
## orthonormal again (without it rounding feeds back through the rotations and grows).
static func _turn(t: PackedFloat64Array, b: PackedFloat64Array, bend: float, twist: float) -> Array:
	if twist != 0.0:
		b = _rot(b, t, twist)
	if bend != 0.0:
		t = _rot(t, b, bend)
	t = _unit(t)
	var bt := _dot(b, t)
	b = _unit(PackedFloat64Array([b[0] - bt * t[0], b[1] - bt * t[1], b[2] - bt * t[2]]))
	return [t, b]


## Rodrigues: v turned by `ang` about the unit `axis`.
static func _rot(v: PackedFloat64Array, axis: PackedFloat64Array, ang: float) -> PackedFloat64Array:
	var c := cos(ang)
	var s := sin(ang)
	var k := _cross(axis, v)
	var d := _dot(axis, v) * (1.0 - c)
	return PackedFloat64Array([v[0] * c + k[0] * s + axis[0] * d, v[1] * c + k[1] * s + axis[1] * d,
		v[2] * c + k[2] * s + axis[2] * d])
