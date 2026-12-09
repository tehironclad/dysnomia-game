class_name BevelMesh
extends RefCounted
## A box with rounded edges and corners (WP 19.1/19.7, LEARNINGS §116): what every "box" in the town should have been.
## A sharp-edged BoxMesh catches no light on its edges and reads as a grey block at any distance; a radius of a few
## centimetres puts a highlight along every edge and makes the same block read as a made thing (machined, cast, moulded).
##
## Built the classic way: a cube's faces are gridded with each axis sampled at its two faces plus `seg` arc steps either
## side of the inner box, every point p is pulled to q = clamp(p, -inner, inner) + normalize(p - clamp)·r, so the flat
## middles stay flat and the edges and corners become exact quarter-cylinders and eighth-spheres with true normals.
## UVs are box-projected in metres (1 UV = 1 m), so a tiling material keeps its scale on any size. Meshes are cached by
## (size, radius, seg): a town of identical crates shares one mesh.

static var _cache := {}


## A rounded box of `size` (m) centred on the origin; `r` is the edge radius (clamped to half the smallest side),
## `seg` the arc steps per quarter (1 = a chamfer, 3 = smooth to the eye at arm's length).
static func box(size: Vector3, r: float = 0.03, seg: int = 2) -> ArrayMesh:
	var half := size * 0.5
	r = clampf(r, 0.0, minf(half.x, minf(half.y, half.z)) - 0.0005)
	seg = clampi(seg, 1, 6)
	var key := "%.4f,%.4f,%.4f|%.4f|%d" % [size.x, size.y, size.z, r, seg]
	if _cache.has(key):
		return _cache[key]
	var m: ArrayMesh
	if r <= 0.0005:
		m = _plain(size)
	else:
		m = _rounded(half, r, seg)
	_cache[key] = m
	return m


## The axis samples along one side: the face, `seg` arc steps, the inner flat run, and the same mirrored.
static func axis_samples(half: float, r: float, seg: int) -> PackedFloat32Array:
	var inner := half - r
	var out := PackedFloat32Array()
	for k in range(seg + 1):
		out.append(-inner - r * cos(float(k) / float(seg) * PI * 0.5))
	for k in range(seg + 1):
		out.append(inner + r * sin(float(k) / float(seg) * PI * 0.5))
	return out


## Where a point on the cube's surface lands on the rounded box, and its normal.
static func round_point(p: Vector3, inner: Vector3, r: float, face_n: Vector3) -> Array:
	var q := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
	var d := p - q
	var n := face_n if d.length() < 1e-6 else d.normalized()
	return [q + n * r, n]


static func _rounded(half: Vector3, r: float, seg: int) -> ArrayMesh:
	var inner := half - Vector3(r, r, r)
	var sx := axis_samples(half.x, r, seg)
	var sy := axis_samples(half.y, r, seg)
	var sz := axis_samples(half.z, r, seg)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face: (normal, u axis, v axis, fixed coordinate), samples on u and v.
	var faces := [
		[Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP, half.x, sz, sy],
		[Vector3.LEFT, Vector3(0, 0, 1), Vector3.UP, half.x, sz, sy],
		[Vector3.UP, Vector3.RIGHT, Vector3(0, 0, -1), half.y, sx, sz],
		[Vector3.DOWN, Vector3.RIGHT, Vector3(0, 0, 1), half.y, sx, sz],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP, half.z, sx, sy],
		[Vector3.FORWARD, Vector3.LEFT, Vector3.UP, half.z, sx, sy],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var ua: Vector3 = f[1]
		var va: Vector3 = f[2]
		var fixed: float = f[3]
		var us: PackedFloat32Array = f[4]
		var vs: PackedFloat32Array = f[5]
		# The u/v samples run along |ua| and |va|; a reversed axis reads its samples from the other end.
		var nu := us.size()
		var nv := vs.size()
		var grid := []
		for j in range(nv):
			var row := []
			for i in range(nu):
				var p := n * fixed + _axis_abs(ua) * _signed(ua, us[i]) + _axis_abs(va) * _signed(va, vs[j])
				row.append(round_point(p, inner, r, n))
			grid.append(row)
		for j in range(nv - 1):
			for i in range(nu - 1):
				var a: Array = grid[j][i]
				var b: Array = grid[j][i + 1]
				var c: Array = grid[j + 1][i + 1]
				var d: Array = grid[j + 1][i]
				# Counter-clockwise seen from outside along n: a, b, c and a, c, d (u right, v up).
				for v in [a, c, b, a, d, c]:
					_vert(st, v[0], v[1], n)
	var m := st.commit()
	return m


static func _axis_abs(a: Vector3) -> Vector3:
	return Vector3(absf(a.x), absf(a.y), absf(a.z))


static func _signed(a: Vector3, s: float) -> float:
	return s if (a.x + a.y + a.z) > 0.0 else -s


## Box-projected UVs in metres: the dominant axis of the face's normal picks the plane.
static func _vert(st: SurfaceTool, p: Vector3, n: Vector3, face_n: Vector3) -> void:
	var uv: Vector2
	if absf(face_n.x) > 0.5:
		uv = Vector2(p.z * -signf(face_n.x), -p.y)
	elif absf(face_n.y) > 0.5:
		uv = Vector2(p.x, p.z * signf(face_n.y))
	else:
		uv = Vector2(p.x * signf(face_n.z), -p.y)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)


static func _plain(size: Vector3) -> ArrayMesh:
	var b := BoxMesh.new()
	b.size = size
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
	return m
