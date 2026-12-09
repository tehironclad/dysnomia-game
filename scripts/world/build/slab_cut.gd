class_name SlabCut
extends RefCounted
## A floor slab with a hole you can fall through only on purpose (WP 19.1, LEARNINGS §116): a round deck that a lift
## shaft rises through. Godot's cylinder collider has no holes and a CylinderMesh none either, so the slab is made from
## its outline: the disc is split in two along a line through the hole, the hole is cut out of each half (each then a
## simple polygon with a notch), and each half is extruded for the eye and decomposed into convex prisms for the feet.
## Pure: `disc_minus_rect`, `area`. The plane is (x, z), local to the parent.


## The disc of radius `r` (`segs` sides) less the rectangle `hole` (x, z), as simple polygons. Pure.
static func disc_minus_rect(r: float, segs: int, hole: Rect2) -> Array:
	var disc := PackedVector2Array()
	for i in segs:
		var a := TAU * float(i) / float(segs)
		disc.append(Vector2(cos(a), sin(a)) * r)
	return poly_minus_rect(disc, hole)


## A rectangle (x, z) less `hole`, as simple polygons. Pure.
static func rect_minus_rect(outer: Rect2, hole: Rect2) -> Array:
	return poly_minus_rect(PackedVector2Array([outer.position, Vector2(outer.end.x, outer.position.y), outer.end,
		Vector2(outer.position.x, outer.end.y)]), hole)


## A convex outline less the rectangle `hole`: split in two along the vertical line through the hole's centre, the
## hole cut from each half, so no piece has a hole of its own (two pieces, or one when the hole misses it). Pure.
static func poly_minus_rect(outline: PackedVector2Array, hole: Rect2) -> Array:
	var cut := PackedVector2Array([hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)])
	var cx := hole.get_center().x
	var big := 1.0e4
	var out: Array = []
	for side in [-1.0, 1.0]:
		var x0 := minf(cx, cx + side * big)
		var x1 := maxf(cx, cx + side * big)
		var half_rect := PackedVector2Array([Vector2(x0, -big), Vector2(x1, -big), Vector2(x1, big), Vector2(x0, big)])
		for half in Geometry2D.intersect_polygons(outline, half_rect):
			for piece in Geometry2D.clip_polygons(half, cut):
				out.append(piece)
	return out


## An outline less a CONVEX polygon `hole` (a stair's sector), split the same way: along the vertical line through the
## hole's middle, so each piece is a simple polygon with a notch (a convex hole meets each half in one piece, on the cut).
## A hole that is not convex goes in convex parts, one call each, over the pieces. Pure.
static func poly_minus_poly(outline: PackedVector2Array, hole: PackedVector2Array) -> Array:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in hole:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var cx := (lo.x + hi.x) * 0.5
	var big := 1.0e4
	var out: Array = []
	for side in [-1.0, 1.0]:
		var x0 := minf(cx, cx + side * big)
		var x1 := maxf(cx, cx + side * big)
		var half_rect := PackedVector2Array([Vector2(x0, -big), Vector2(x1, -big), Vector2(x1, big), Vector2(x0, big)])
		for half in Geometry2D.intersect_polygons(outline, half_rect):
			for piece in Geometry2D.clip_polygons(half, hole):
				out.append(piece)
	return out


## Area of a simple polygon (shoelace), positive whatever its winding. Pure.
static func area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5


## Builds the slab under `parent`: its top at `top_y`, `thick` deep; `mat` on every face. Returns the StaticBody3D
## (meta "built": a made floor) whose convex prisms are its collider.
static func build(parent: Node3D, polys: Array, top_y: float, thick: float, mat: Material, node_name: String = "Slab") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_meta("built", true)
	parent.add_child(body)
	for poly in polys:
		var mi := MeshInstance3D.new()
		mi.mesh = FairKit.extrude(poly, thick)
		mi.material_override = mat
		# The extrusion lies in XY along ±Z: turned +90° about X, (x, y) → (x, ·, y) and its depth runs down
		mi.rotation.x = PI * 0.5
		mi.position.y = top_y - thick * 0.5
		body.add_child(mi)
		for convex in Geometry2D.decompose_polygon_in_convex(poly):
			var pts := PackedVector3Array()
			for p in convex:
				pts.append(Vector3(p.x, top_y, p.y))
				pts.append(Vector3(p.x, top_y - thick, p.y))
			var sh := ConvexPolygonShape3D.new()
			sh.points = pts
			var cs := CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
	return body
