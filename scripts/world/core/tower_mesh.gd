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


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
	_tri(st, a, b, c, nrm)
	_tri(st, a, c, d, nrm)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
	var order := [a, b, c] if (b - a).cross(c - a).dot(nrm) < 0.0 else [a, c, b]
	for v in order:
		st.set_normal(nrm)
		st.add_vertex(v)
