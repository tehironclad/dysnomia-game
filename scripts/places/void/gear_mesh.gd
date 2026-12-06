class_name GearMesh
extends RefCounted
## A spur gear as a mesh, lying flat (axis +Y), for her Antikythera (Antikythera): `teeth` trapezoid teeth on a pitch
## circle of teeth × module / 2, a rim, and either spokes (big wheels, like the bronze original's four-spoked wheels) or a
## solid web; a boss in the middle. One surface, flat-shaded faces, cached per (teeth, module, thickness).

static var _cache := {}


static func make(teeth: int, module: float, thick: float) -> ArrayMesh:
	var key := "%d|%.4f|%.3f" % [teeth, module, thick]
	if _cache.has(key):
		return _cache[key]
	var rp := teeth * module * 0.5
	var r_tip := rp + module
	var r_root := rp - 1.25 * module
	var spoked := rp > 0.9
	var r_in := r_root - maxf(0.06, rp * 0.07) if spoked else maxf(0.05, rp * 0.16)
	var pitch := TAU / teeth
	var outline := PackedVector2Array()  # (radius, angle)
	for i in teeth:
		var a := i * pitch
		outline.append(Vector2(r_root, a - 0.27 * pitch))
		outline.append(Vector2(r_tip, a - 0.12 * pitch))
		outline.append(Vector2(r_tip, a + 0.12 * pitch))
		outline.append(Vector2(r_root, a + 0.27 * pitch))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := thick * 0.5
	var n := outline.size()
	for j in n:
		var o0 := outline[j]
		var o1 := outline[(j + 1) % n]
		var p0 := Vector3(cos(o0.y) * o0.x, 0, sin(o0.y) * o0.x)
		var p1 := Vector3(cos(o1.y) * o1.x, 0, sin(o1.y) * o1.x)
		var i0 := Vector3(cos(o0.y) * r_in, 0, sin(o0.y) * r_in)
		var i1 := Vector3(cos(o1.y) * r_in, 0, sin(o1.y) * r_in)
		# Top and bottom faces (the annulus from the rim's inside to the toothed edge).
		_quad(st, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), i1 + Vector3(0, h, 0), i0 + Vector3(0, h, 0), Vector3.UP)
		_quad(st, p0 - Vector3(0, h, 0), p1 - Vector3(0, h, 0), i1 - Vector3(0, h, 0), i0 - Vector3(0, h, 0), Vector3.DOWN)
		# The toothed edge, and the rim's inner wall.
		var out := ((p0 + p1) * 0.5).normalized()
		var side := (p1 - p0).cross(Vector3.UP).normalized()
		if side.dot(out) < 0.0:
			side = -side
		_quad(st, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), p1 - Vector3(0, h, 0), p0 - Vector3(0, h, 0), side)
		_quad(st, i0 + Vector3(0, h, 0), i1 + Vector3(0, h, 0), i1 - Vector3(0, h, 0), i0 - Vector3(0, h, 0), -((i0 + i1) * 0.5).normalized())
	if spoked:
		var boss_r := maxf(0.12, rp * 0.09)
		_disc(st, boss_r, thick * 1.6, 24)
		var spokes := 4 if teeth < 120 else 6
		for s in spokes:
			var a := TAU * s / spokes
			var dir := Vector3(cos(a), 0, sin(a))
			var w := maxf(0.06, rp * 0.05)
			_bar(st, dir * boss_r * 0.8, dir * (r_in + 0.02), w, thick * 0.8)
	else:
		_disc(st, r_in, thick * 1.3, 20)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## A toothless blank (her drives not on the chain): a plain disc of `radius`.
static func blank(radius: float, thick: float) -> ArrayMesh:
	var key := "blank|%.3f|%.3f" % [radius, thick]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_disc(st, radius, thick, 64)
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func _disc(st: SurfaceTool, r: float, thick: float, seg: int) -> void:
	var h := thick * 0.5
	for k in seg:
		var a0 := TAU * k / seg
		var a1 := TAU * (k + 1) / seg
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		_tri(st, Vector3(0, h, 0), p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), Vector3.UP)
		_tri(st, Vector3(0, -h, 0), p0 - Vector3(0, h, 0), p1 - Vector3(0, h, 0), Vector3.DOWN)
		_quad(st, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), p1 - Vector3(0, h, 0), p0 - Vector3(0, h, 0), ((p0 + p1) * 0.5).normalized())


static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float, thick: float) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP).normalized() * w * 0.5
	var h := Vector3(0, thick * 0.5, 0)
	_quad(st, a + s + h, b + s + h, b - s + h, a - s + h, Vector3.UP)
	_quad(st, a + s - h, b + s - h, b - s - h, a - s - h, Vector3.DOWN)
	_quad(st, a + s + h, b + s + h, b + s - h, a + s - h, s.normalized())
	_quad(st, a - s + h, b - s + h, b - s - h, a - s - h, -s.normalized())


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
	_tri(st, a, b, c, nrm)
	_tri(st, a, c, d, nrm)


## One triangle facing `nrm` (Godot's front faces wind clockwise seen from the front: the cross product points away).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, nrm: Vector3) -> void:
	var order := [a, b, c] if (b - a).cross(c - a).dot(nrm) < 0.0 else [a, c, b]
	for v in order:
		st.set_normal(nrm)
		st.add_vertex(v)
