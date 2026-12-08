class_name MfPath
## METAFONT's path through points (Knuth, METAFONT: the Program §§255–300, after Hobby's "Smooth, easy to compute
## interpolating splines"): the directions at each point solve the mock-curvature equations, the ends are `curl 1`, and
## each piece is a cubic whose control arms come from Hobby's velocity function. Her tension is `tension 22/10` (2.2;
## METAFONT takes any tension of at least 3/4): taut, the arms d / 6.6 long. `~` in TurtleFont is METAFONT's `..`,
## `-` its `--` (a straight piece; the curve beside it starts and ends with curl 1).
## Pure, float64; a curve is a PackedVector2Array of cubics, four points each (p0, c1, c2, p1).

const TENSION := 2.2  ## her `tension 22/10`
const TENSION_TEXT := "22/10"


## A straight piece as a cubic (arms at the thirds).
static func line(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, a.lerp(b, 1.0 / 3.0), a.lerp(b, 2.0 / 3.0), b])


## The curve `z0 .. tension t .. z1 .. … .. zn` (or `.. cycle` when `cyclic`). Two points give a straight piece.
static func curve(pts: PackedVector2Array, cyclic: bool = false, t: float = TENSION) -> PackedVector2Array:
	var z := PackedVector2Array()
	for p in pts:
		if z.is_empty() or z[z.size() - 1].distance_to(p) > 1e-9:
			z.append(p)
	if cyclic and z.size() > 1 and z[0].distance_to(z[z.size() - 1]) <= 1e-9:
		z.remove_at(z.size() - 1)
	var out := PackedVector2Array()
	if z.size() < 2:
		return out
	if z.size() == 2 or (cyclic and z.size() < 3):
		out.append_array(line(z[0], z[1]))
		return out
	var m := z.size()
	var segs := m if cyclic else m - 1  # pieces
	var d := PackedFloat64Array()
	var ang := PackedFloat64Array()
	for k in segs:
		var ch := z[(k + 1) % m] - z[k]
		d.append(ch.length())
		ang.append(atan2(ch.y, ch.x))
	# psi[k]: the turn at z_k between chord k-1 and chord k (0 at an open path's ends).
	var psi := PackedFloat64Array()
	psi.resize(m)
	for k in m:
		if not cyclic and (k == 0 or k == m - 1):
			psi[k] = 0.0
			continue
		psi[k] = wrapf(ang[k % segs] - ang[(k - 1 + segs) % segs], -PI, PI)
	var theta := _solve_cyclic(d, psi, t) if cyclic else _solve_open(d, psi, t)
	for k in segs:
		var a := z[k]
		var b := z[(k + 1) % m]
		var th: float = theta[k]
		var ph: float = (-theta[(k + 1) % m] - psi[(k + 1) % m]) if (cyclic or k + 1 < m - 1) else theta[k]
		var ch := b - a
		out.append(a)
		out.append(a + ch.rotated(th) * (velocity(th, ph) / (3.0 * t)))
		out.append(b - ch.rotated(-ph) * (velocity(ph, th) / (3.0 * t)))
		out.append(b)
	return out


## Hobby's velocity (METAFONT §116, without its 1/3): 1 for a straight chord.
static func velocity(th: float, ph: float) -> float:
	var st := sin(th)
	var sf := sin(ph)
	var num := 2.0 + sqrt(2.0) * (st - sf / 16.0) * (sf - st / 16.0) * (cos(th) - cos(ph))
	var den := 1.0 + 0.5 * (sqrt(5.0) - 1.0) * cos(th) + 0.5 * (3.0 - sqrt(5.0)) * cos(ph)
	return clampf(num / maxf(den, 1e-6), 0.0, 4.0)


## Open path, curl 1 at both ends, uniform tension: unknowns theta_0..theta_{n-1} (n pieces). With curl 1 and one
## tension the end conditions are theta_0 = phi_1 and theta_{n-1} = phi_n (each end piece starts as a circular arc).
## Interior (METAFONT §276 with alpha = beta = t, times t²):
##   t·theta_{k-1}/d_{k-1} + (3-t)(theta_k + psi_k)/d_{k-1} + (3-t)·theta_k/d_k - t·phi_{k+1}/d_k = 0.
static func _solve_open(d: PackedFloat64Array, psi: PackedFloat64Array, t: float) -> PackedFloat64Array:
	var n := d.size()
	var a := []
	var rhs := PackedFloat64Array()
	for r in n:
		var row := PackedFloat64Array()
		row.resize(n)
		a.append(row)
	rhs.resize(n)
	# row 0: theta_0 - phi_1 = 0, phi_1 = -theta_1 - psi_1
	var r0: PackedFloat64Array = a[0]
	r0[0] = 1.0
	r0[1] = 1.0
	a[0] = r0
	rhs[0] = -psi[1]
	for k in range(1, n):
		var r: PackedFloat64Array = a[k]
		r[k - 1] += t / d[k - 1]
		r[k] += (3.0 - t) / d[k - 1] + (3.0 - t) / d[k]
		rhs[k] -= (3.0 - t) * psi[k] / d[k - 1]
		if k + 1 < n:
			r[k + 1] += t / d[k]
			rhs[k] -= t * psi[k + 1] / d[k]
		else:
			r[k] -= t / d[k]  # phi_n = theta_{n-1}
		a[k] = r
	return _gauss(a, rhs)


## A cycle: every point interior; indices wrap.
static func _solve_cyclic(d: PackedFloat64Array, psi: PackedFloat64Array, t: float) -> PackedFloat64Array:
	var n := d.size()
	var a := []
	var rhs := PackedFloat64Array()
	rhs.resize(n)
	for r in n:
		var row := PackedFloat64Array()
		row.resize(n)
		a.append(row)
	for k in n:
		var km := (k - 1 + n) % n
		var kp := (k + 1) % n
		var r: PackedFloat64Array = a[k]
		r[km] += t / d[km]
		r[k] += (3.0 - t) / d[km] + (3.0 - t) / d[k]
		r[kp] += t / d[k]
		rhs[k] = -(3.0 - t) * psi[k] / d[km] - t * psi[kp] / d[k]
		a[k] = r
	return _gauss(a, rhs)


## Gaussian elimination with partial pivoting (the systems are small: a glyph's run).
static func _gauss(a: Array, b: PackedFloat64Array) -> PackedFloat64Array:
	var n := b.size()
	for col in n:
		var piv := col
		for r in range(col + 1, n):
			if absf(a[r][col]) > absf(a[piv][col]):
				piv = r
		if piv != col:
			var tmp = a[piv]
			a[piv] = a[col]
			a[col] = tmp
			var tb := b[piv]
			b[piv] = b[col]
			b[col] = tb
		var p: float = a[col][col]
		if absf(p) < 1e-14:
			continue
		for r in range(col + 1, n):
			var f: float = a[r][col] / p
			if f == 0.0:
				continue
			var rr: PackedFloat64Array = a[r]
			var rc: PackedFloat64Array = a[col]
			for c in range(col, n):
				rr[c] -= f * rc[c]
			a[r] = rr
			b[r] -= f * b[col]
	var x := PackedFloat64Array()
	x.resize(n)
	for i in range(n - 1, -1, -1):
		var s := b[i]
		for c in range(i + 1, n):
			s -= a[i][c] * x[c]
		var p: float = a[i][i]
		x[i] = s / p if absf(p) > 1e-14 else 0.0
	return x


## A point on cubic piece `k` of `segs` at u ∈ [0, 1].
static func at(segs: PackedVector2Array, k: int, u: float) -> Vector2:
	var p0 := segs[k * 4]
	var p1 := segs[k * 4 + 1]
	var p2 := segs[k * 4 + 2]
	var p3 := segs[k * 4 + 3]
	var v := 1.0 - u
	return p0 * (v * v * v) + p1 * (3.0 * v * v * u) + p2 * (3.0 * v * u * u) + p3 * (u * u * u)


## The pieces as one polyline, `per` points a piece (shared ends once).
static func sample(segs: PackedVector2Array, per: int = 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pieces := segs.size() / 4
	for k in pieces:
		for i in range(0 if k == 0 else 1, per + 1):
			out.append(at(segs, k, float(i) / per))
	return out
