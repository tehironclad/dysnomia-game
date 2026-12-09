class_name TowerMesh
extends RefCounted
## A skyline tower's section as a mesh (2026-12-06): a unit prism (1 × 1 × 1, centred) with its four vertical corners
## chamfered, so a tower has eight faces: four curtain walls and four narrow corners the shader lights as LED strips
## (tower.gdshader tells them apart by their object-space normal). Flat-shaded, cached per chamfer.

static var _cache := {}


static func prism(chamfer: float = 0.16) -> ArrayMesh:
	var key := "%.3f" % chamfer
	if _cache.has(key):
		return _cache[key]
	var c := clampf(chamfer, 0.0, 0.45)
	var h := 0.5
	# The octagon, counter-clockwise from above (x east, z south).
	var ring: Array = [Vector2(h - c, -h), Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h),
		Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c), Vector2(-h + c, -h)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ring.size():
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % ring.size()]
		var nrm := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		if nrm.dot(Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)) < 0.0:
			nrm = -nrm
		_quad(st, Vector3(a.x, -h, a.y), Vector3(b.x, -h, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), nrm)
	for i in range(1, ring.size() - 1):
		var a: Vector2 = ring[0]
		var b: Vector2 = ring[i]
		var d: Vector2 = ring[i + 1]
		_tri(st, Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(d.x, h, d.y), Vector3.UP)
		_tri(st, Vector3(a.x, -h, a.y), Vector3(b.x, -h, b.y), Vector3(d.x, -h, d.y), Vector3.DOWN)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## A unit square frame (1 × 1 outside, `border` wide, 1 high, centred): a lit edge round a roof.
static func frame(border: float = 0.04) -> ArrayMesh:
	var key := "frame%.3f" % border
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := clampf(border, 0.005, 0.45)
	for bar in [[Vector2(-0.5, -0.5), Vector2(0.5, -0.5 + b)], [Vector2(-0.5, 0.5 - b), Vector2(0.5, 0.5)],
			[Vector2(-0.5, -0.5 + b), Vector2(-0.5 + b, 0.5 - b)], [Vector2(0.5 - b, -0.5 + b), Vector2(0.5, 0.5 - b)]]:
		_box(st, bar[0], bar[1])
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func _box(st: SurfaceTool, lo: Vector2, hi: Vector2) -> void:
	var y0 := -0.5
	var y1 := 0.5
	var c := [Vector3(lo.x, y0, lo.y), Vector3(hi.x, y0, lo.y), Vector3(hi.x, y0, hi.y), Vector3(lo.x, y0, hi.y),
		Vector3(lo.x, y1, lo.y), Vector3(hi.x, y1, lo.y), Vector3(hi.x, y1, hi.y), Vector3(lo.x, y1, hi.y)]
	_quad(st, c[4], c[5], c[6], c[7], Vector3.UP)
	_quad(st, c[0], c[1], c[2], c[3], Vector3.DOWN)
	_quad(st, c[0], c[1], c[5], c[4], Vector3.FORWARD)
	_quad(st, c[3], c[2], c[6], c[7], Vector3.BACK)
	_quad(st, c[0], c[3], c[7], c[4], Vector3.LEFT)
	_quad(st, c[1], c[2], c[6], c[5], Vector3.RIGHT)


## Pure: a tower's sections for height `h` (m) and width `w` (m): [[base y, height, width], …] from the ground up.
## Tall towers step back twice (her wedding-cake setbacks are ours: 56 % · 29 % · 15 % of the height, each narrower);
## a short one (or one not `stepped`) is one block; a tower of no floors is a slab.
static func sections(h: float, w: float, stepped: bool = true) -> Array:
	var f := roundi(h / FloorPlan.FLOOR_M)
	if f >= 1 and absf(h - f * FloorPlan.FLOOR_M) < 1e-3:
		return FloorPlan.sections(f, w, stepped)  # a tower of whole storeys steps back on its floor lines (WP 19.2)
	if h < 1.0:
		return [[0.0, maxf(h, 0.15), w]]
	if h < 10.0 or not stepped:
		return [[0.0, h, w]]
	var out: Array = []
	var y := 0.0
	for s in [[0.56, 1.0], [0.29, 0.84], [0.15, 0.66]]:
		var sh: float = h * float(s[0])
		out.append([y, sh, w * float(s[1])])
		y += sh
	return out


## A unit octagonal ring (1 × 1 outside, 1 high, centred) whose hole is `hole` of the width, the same chamfer inside
## and out: a cornice round a setback or a lip, open where the interior (WP 19.2) goes on up through it.
static func ring(chamfer: float, hole: float) -> ArrayMesh:
	var key := "ring%.3f:%.4f" % [chamfer, hole]
	if _cache.has(key):
		return _cache[key]
	var outer := FloorPlan.outline(1.0, chamfer)
	var inner := FloorPlan.outline(clampf(hole, 0.05, 0.995), chamfer)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.5
	var n := outer.size()
	for i in n:
		var a: Vector2 = outer[i]
		var b: Vector2 = outer[(i + 1) % n]
		var ia: Vector2 = inner[i]
		var ib: Vector2 = inner[(i + 1) % n]
		var on := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		if on.dot(Vector3(a.x + b.x, 0.0, a.y + b.y)) < 0.0:
			on = -on
		_quad(st, Vector3(a.x, -h, a.y), Vector3(b.x, -h, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), on)
		_quad(st, Vector3(ia.x, -h, ia.y), Vector3(ib.x, -h, ib.y), Vector3(ib.x, h, ib.y), Vector3(ia.x, h, ia.y), -on)
		_quad(st, Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(ib.x, h, ib.y), Vector3(ia.x, h, ia.y), Vector3.UP)
		_quad(st, Vector3(a.x, -h, a.y), Vector3(b.x, -h, b.y), Vector3(ib.x, -h, ib.y), Vector3(ia.x, -h, ia.y), Vector3.DOWN)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## The inside of a curtain wall: an octagonal tube `size` across and `height` tall (its foot at y 0), faces turned in,
## UV = (metres round the plate from the front's middle, metres up from `y0`): the inner glass of a tower storey band.
static func tube_in(size: float, height: float, chamfer: float, y0: float) -> ArrayMesh:
	var key := "tube%.3f:%.3f:%.3f:%.3f" % [size, height, chamfer, y0]
	if _cache.has(key):
		return _cache[key]
	var ring_pts := FloorPlan.outline(size, chamfer)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	var n := ring_pts.size()
	for i in n:
		var a: Vector2 = ring_pts[i]
		var b: Vector2 = ring_pts[(i + 1) % n]
		var len := a.distance_to(b)
		var nrm := -Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		if nrm.dot(Vector3(a.x + b.x, 0.0, a.y + b.y)) > 0.0:
			nrm = -nrm
		var p := [Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(b.x, height, b.y), Vector3(a.x, height, a.y)]
		var uv := [Vector2(u, y0), Vector2(u + len, y0), Vector2(u + len, y0 + height), Vector2(u, y0 + height)]
		_tri_uv(st, p[0], p[1], p[2], uv[0], uv[1], uv[2], nrm)
		_tri_uv(st, p[0], p[2], p[3], uv[0], uv[2], uv[3], nrm)
		u += len
	st.generate_tangents()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func _tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, nrm: Vector3) -> void:
	var v := [a, b, c]
	var t := [ua, ub, uc]
	if (b - a).cross(c - a).dot(nrm) > 0.0:
		v = [a, c, b]
		t = [ua, uc, ub]
	for k in 3:
		st.set_normal(nrm)
		st.set_uv(t[k])
		st.add_vertex(v[k])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
	_tri(st, a, b, c, nrm)
	_tri(st, a, c, d, nrm)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
	var order := [a, b, c] if (b - a).cross(c - a).dot(nrm) < 0.0 else [a, c, b]
	for v in order:
		st.set_normal(nrm)
		st.add_vertex(v)
