class_name StairKit
extends RefCounted
## Stairs you walk (WP 19.1, LEARNINGS §116). Until now the town had none: every upper level was a lift ride or a jump.
## A flight here is built the way a joiner sets one out, and walked the way games walk stairs:
##
##   plan(rise, run)   pure: how many steps, each riser and tread, from the old stride rule (two risers and a tread make
##                     one comfortable pace, 0.63 m), risers never over RISER_MAX; the slope stays under 33°, below the
##                     player's struggle angle (35°), so a flight is climbed at full walking speed.
##   straight(...)     a flight along local −Z from the origin (its bottom nosing line at y 0) up to `rise`: rounded
##                     treads with a nosing (BevelMesh, one MultiMesh for all of them), set-back risers (or none: an open
##                     metal stair), two sloped stringers and, on the open sides, posts with a round handrail.
##   spiral(...)       a stair winding round a newel, each tread a wedge, its rail following the helix.
##
## The collider is not the treads: one convex shape per flight (per tread for a spiral) whose top runs along the nosings
## (the line a foot actually meets), so the capsule glides instead of bumping; the first riser is climbed by StepUp.
## Colliders carry the meta "built" so a walker can tell a made floor from the land.

const RISER_MAX := 0.18
const STRIDE := 0.63           ## two risers + one tread
const TREAD_MIN := 0.26
const TREAD_MAX := 0.34
const TREAD_T := 0.05          ## a tread's thickness
const NOSING := 0.03           ## how far a tread overhangs the riser below it
const RAIL_H := 0.92           ## handrail height above the nosing line
const STRINGER_H := 0.28
const SLICES := 3              ## a spiral tread's collider in this many slices


## Pure: {steps, riser, tread, run, rise, slope_deg} for a flight that climbs `rise` m. With `run` < 0 the tread comes
## from the stride rule; with a run given, the treads share it (a stair fitted to the room it is in).
static func plan(rise: float, run: float = -1.0) -> Dictionary:
	rise = maxf(rise, 0.01)
	var steps := maxi(1, ceili(rise / RISER_MAX - 1e-6))
	var riser := rise / float(steps)
	var tread := clampf(STRIDE - 2.0 * riser, TREAD_MIN, TREAD_MAX) if run < 0.0 else run / float(steps)
	return {"steps": steps, "riser": riser, "tread": tread, "run": tread * float(steps), "rise": rise,
		"slope_deg": rad_to_deg(atan2(riser, tread))}


## Pure: the nosing profile of a flight in (z, y), local: the convex polygon the collider extrudes across the width.
## Its top runs from the first nosing (z 0, y riser) to the last (z −(n−1)·tread, y rise), then the top tread flat.
static func profile(p: Dictionary) -> PackedVector2Array:
	var n: int = p["steps"]
	var t: float = p["tread"]
	var r: float = p["riser"]
	return PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, r), Vector2(-(n - 1) * t, float(p["rise"])),
		Vector2(-n * t, float(p["rise"])), Vector2(-n * t, 0.0)])


## A straight flight under `parent` at `xform` (its origin = the bottom nosing line's middle, climbing toward −Z).
## opts: width (1.2), run (fitted; default from the stride rule), tread_mat, frame_mat, rail_mat, risers (true),
## rails ("both" | "left" | "right" | "none"), glow (a Color: a hairline under each nosing; none by default).
static func straight(parent: Node3D, rise: float, xform: Transform3D, opts: Dictionary = {}) -> Node3D:
	var p := plan(rise, float(opts.get("run", -1.0)))
	var w: float = opts.get("width", 1.2)
	var n: int = p["steps"]
	var t: float = p["tread"]
	var r: float = p["riser"]
	var root := Node3D.new()
	root.name = "Stair"
	root.transform = xform
	parent.add_child(root)
	var tread_mat: Material = opts.get("tread_mat", FairKit.paint(Color(0.30, 0.31, 0.34), 0.55, 0.6))
	var frame_mat: Material = opts.get("frame_mat", FairKit.paint(Color(0.18, 0.19, 0.22), 0.4, 0.8))
	var treads: Array = []
	var risers: Array = []
	for i in n:
		var top := (i + 1) * r
		treads.append(Transform3D(Basis(), Vector3(0.0, top - TREAD_T * 0.5, -(i + 0.5) * t + NOSING * 0.5)))
		if opts.get("risers", true):
			risers.append(Transform3D(Basis(), Vector3(0.0, i * r + (r - TREAD_T) * 0.5, -i * t - 0.012)))
	_multi(root, BevelMesh.box(Vector3(w - 0.08, TREAD_T, t + NOSING), 0.014, 2), treads, tread_mat, "Treads")
	if not risers.is_empty():
		_multi(root, BevelMesh.box(Vector3(w - 0.12, maxf(r - TREAD_T, 0.02), 0.02), 0.006, 1), risers, frame_mat, "Risers")
	# Stringers: two sloped beams along the nosing line, their tops a little over it
	var run_n := (n - 1) * t
	var slope := atan2(float(p["rise"]) - r, maxf(run_n, 0.001))
	var length := Vector2(run_n, float(p["rise"]) - r).length() + t
	var mid := Vector3(0.0, (r + float(p["rise"])) * 0.5 - STRINGER_H * 0.35, -run_n * 0.5 - t * 0.25)
	for sx in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = BevelMesh.box(Vector3(0.06, STRINGER_H, length), 0.02, 2)
		mi.material_override = frame_mat
		mi.transform = Transform3D(Basis(Vector3.RIGHT, slope), mid + Vector3(sx * (w * 0.5 - 0.03), 0.0, 0.0))
		root.add_child(mi)
	var rails := String(opts.get("rails", "both"))
	for sx in ([-1.0, 1.0] if rails == "both" else [-1.0] if rails == "left" else [1.0] if rails == "right" else []):
		_rail(root, sx * (w * 0.5 - 0.03), p, opts)
	var glow = opts.get("glow", null)
	if glow is Color:
		var strip := FairKit.glow(glow, 1.6, 0.6)
		var lines: Array = []
		for i in n:
			lines.append(Transform3D(Basis(), Vector3(0.0, (i + 1) * r - TREAD_T - 0.004, -i * t + NOSING - 0.006)))
		_multi(root, FairKit.box_mesh(Vector3(w - 0.2, 0.006, 0.01)), lines, strip, "NosingLights")
	# The collider: the nosing profile extruded across the width
	var body := StaticBody3D.new()
	body.name = "StairBody"
	body.set_meta("built", true)
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for v in profile(p):
		pts.append(Vector3(-w * 0.5, v.y, v.x))
		pts.append(Vector3(w * 0.5, v.y, v.x))
	shape.points = pts
	cs.shape = shape
	body.add_child(cs)
	root.set_meta("plan", p)
	return root


## The top of a straight flight, local to its root: where its top tread ends (for placing the landing beyond).
static func top_of(p: Dictionary) -> Vector3:
	return Vector3(0.0, float(p["rise"]), -float(p["run"]))


## Posts every ~1.1 m on the stringer and a round rail along the nosing line + RAIL_H; a ball at each end.
static func _rail(root: Node3D, x: float, p: Dictionary, opts: Dictionary) -> void:
	var rail_mat: Material = opts.get("rail_mat", FairKit.paint(Color(0.72, 0.74, 0.78), 0.25, 0.95))
	var n: int = p["steps"]
	var t: float = p["tread"]
	var r: float = p["riser"]
	var a := Vector3(x, r + RAIL_H, 0.0)
	var b := Vector3(x, float(p["rise"]) + RAIL_H, -(n - 1) * t)
	var c := b + Vector3(0.0, 0.0, -t * 0.9)
	FairKit.beam(root, a, b, 0.022, rail_mat, 12)
	FairKit.beam(root, b, c, 0.022, rail_mat, 12)
	var posts := maxi(2, int(ceil(a.distance_to(b) / 1.1)) + 1)
	for k in posts:
		var f := float(k) / float(posts - 1)
		var top := a.lerp(b, f)
		FairKit.beam(root, Vector3(x, top.y - RAIL_H, top.z), top, 0.014, rail_mat, 8)
	for end in [a, c]:
		FairKit.mesh(root, FairKit.sphere_mesh(0.035, 10), end, rail_mat)


## A spiral stair round a newel at the origin: `rise` m over `sweep` radians (positive = anticlockwise seen from above),
## starting at angle `a0` (0 = +X). opts: r_in (0.18, the newel), r_out (1.1), tread_mat, frame_mat, rail_mat.
## The walking line is at 2/3 of the width out: its going sets the treads (the stride rule there).
static func spiral(parent: Node3D, rise: float, sweep: float, xform: Transform3D, opts: Dictionary = {}) -> Node3D:
	var r_in: float = opts.get("r_in", 0.18)
	var r_out: float = opts.get("r_out", 1.1)
	var walk_r := r_in + (r_out - r_in) * 0.66
	var p := plan(rise, absf(sweep) * walk_r)
	var n: int = p["steps"]
	var r: float = p["riser"]
	var da := sweep / float(n)
	var root := Node3D.new()
	root.name = "SpiralStair"
	root.transform = xform
	parent.add_child(root)
	var tread_mat: Material = opts.get("tread_mat", FairKit.paint(Color(0.30, 0.31, 0.34), 0.55, 0.6))
	var frame_mat: Material = opts.get("frame_mat", FairKit.paint(Color(0.18, 0.19, 0.22), 0.4, 0.8))
	var rail_mat: Material = opts.get("rail_mat", FairKit.paint(Color(0.72, 0.74, 0.78), 0.25, 0.95))
	var a0: float = opts.get("a0", 0.0)
	FairKit.cyl(root, r_in, r_in, rise + RAIL_H, Vector3(0.0, (rise + RAIL_H) * 0.5, 0.0), frame_mat, 24)
	var tread_mesh := _wedge_mesh(r_in, r_out, absf(da) * 1.08, TREAD_T)
	var body := StaticBody3D.new()
	body.name = "StairBody"
	body.set_meta("built", true)
	root.add_child(body)
	var rail_pts := PackedVector3Array()
	var tread_xf: Array = []
	var post_xf: Array = []
	var nose_xf: Array = []
	var glow_c: Variant = opts.get("glow", null)
	var post_h := RAIL_H
	for i in n:
		var mid_a := a0 + (i + 0.5) * da
		var top := (i + 1) * r
		# The wedge is drawn in XY and extruded along Z: tip it flat (−90° about X: its y → −z, its depth → y), then turn
		# it to its angle (about Y: +X goes to (cos a, 0, −sin a), the helix's own convention). One MultiMesh for all of
		# them: a tower's stair is hundreds of treads.
		tread_xf.append(Transform3D(Basis(Vector3.UP, mid_a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, top - TREAD_T * 0.5, 0.0)))
		# The collider: thin sloped convex slices (SLICES a tread) whose tops climb from this nosing to the next along the
		# helix. A whole tread's top is a twisted quad, and its convex hull folds it into a facet steeper than a floor; a
		# third of a tread is planar to the eye and to the capsule. The band stops short of the newel (no one's centre
		# gets that close), where the helix itself is steeper than any floor.
		for sl in SLICES:
			var cs := CollisionShape3D.new()
			var sh := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for k in 2:
				var f := (float(sl) + float(k)) / float(SLICES)
				var a := a0 + (i + f) * da
				var y := minf(top + r * f, rise)
				for rr in [r_in + 0.15, r_out]:
					var v := Vector3(cos(a) * rr, 0.0, -sin(a) * rr)
					pts.append(v + Vector3(0.0, y, 0.0))
					pts.append(v + Vector3(0.0, maxf(y - 0.25, 0.0), 0.0))  # thin: the turn below keeps its headroom
			sh.points = pts
			cs.shape = sh
			body.add_child(cs)
		var edge := Vector3(cos(mid_a) * (r_out - 0.05), top, -sin(mid_a) * (r_out - 0.05))
		rail_pts.append(edge + Vector3(0.0, RAIL_H, 0.0))
		post_xf.append(Transform3D(Basis(), edge + Vector3(0.0, post_h * 0.5, 0.0)))
		if glow_c != null:  # a lit hairline along each nosing (her rims, ours on a stair): the treads read in the dark
			var a_n := a0 + i * da
			var rm := (r_in + r_out) * 0.5 + 0.06
			nose_xf.append(Transform3D(Basis(Vector3.UP, a_n), Vector3(cos(a_n) * rm, top + 0.003, -sin(a_n) * rm)))
	_multi(root, tread_mesh, tread_xf, tread_mat, "Treads")
	_multi(root, FairKit.cyl_mesh(0.013, 0.013, post_h, 8), post_xf, rail_mat, "Balusters")
	if glow_c != null:
		_multi(root, FairKit.box_mesh(Vector3(r_out - r_in - 0.3, 0.008, 0.02)), nose_xf, FairKit.glow(glow_c as Color, 1.8, 0.6), "Nosings")
	var rail := MeshInstance3D.new()
	rail.name = "Handrail"
	rail.mesh = sweep_tube(rail_pts, 0.022, 10)
	rail.material_override = rail_mat
	root.add_child(rail)
	for mi in root.find_children("*", "GeometryInstance3D", true, false):
		if mi.name != "Treads":  # the treads' own shadows carry the stair; posts and rail are hairlines (perf)
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta("plan", p)
	return root


## Pure-ish: one round tube along `pts` (a handrail), `radius` thick, `sides` round; smooth normals, UV.x round, UV.y
## metres along.
static func sweep_tube(pts: PackedVector3Array, radius: float, sides: int = 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if pts.size() < 2:
		return st.commit()
	var rings: Array = []
	var along := 0.0
	var prev_n := Vector3.ZERO
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector3.UP.cross(t)
		if n.length() < 1e-4:
			n = Vector3.RIGHT.cross(t)
		n = n.normalized()
		if prev_n != Vector3.ZERO and n.dot(prev_n) < 0.0:
			n = -n
		prev_n = n
		var b := t.cross(n).normalized()
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for k in sides + 1:
			var a := TAU * float(k) / float(sides)
			var d := n * cos(a) + b * sin(a)
			ring.append([pts[i] + d * radius, d, Vector2(float(k) / float(sides), along)])
		rings.append(ring)
	for i in range(rings.size() - 1):
		for k in sides:
			var q := [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var v: Array = [q[tri[0]], q[tri[1]], q[tri[2]]]
				var face_n: Vector3 = (v[0][1] + v[1][1] + v[2][1]).normalized()
				if ((v[1][0] - v[0][0]) as Vector3).cross(v[2][0] - v[0][0]).dot(face_n) > 0.0:
					v = [v[0], v[2], v[1]]  # Godot's front faces are clockwise
				for e in v:
					st.set_normal(e[1])
					st.set_uv(e[2])
					st.add_vertex(e[0])
	return st.commit()


## A wedge tread (an annulus sector of `span` radians centred on +X), `thick` deep, rounded on its nosing by a small
## bevel; UVs in metres.
static func _wedge_mesh(r_in: float, r_out: float, span: float, thick: float) -> ArrayMesh:
	var key := "wedge:%.3f:%.3f:%.4f:%.3f" % [r_in, r_out, span, thick]
	return FairKit.cached_mesh(key, func() -> Mesh:
		var poly := PackedVector2Array()
		var segs := 6
		for k in range(segs + 1):
			var a := -span * 0.5 + span * float(k) / float(segs)
			poly.append(Vector2(cos(a) * r_out, sin(a) * r_out))
		for k in range(segs, -1, -1):
			var a := -span * 0.5 + span * float(k) / float(segs)
			poly.append(Vector2(cos(a) * r_in, sin(a) * r_in))
		var m := FairKit.extrude(poly, thick)
		return m)


static func _multi(root: Node3D, mesh: Mesh, xforms: Array, mat: Material, node_name: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	root.add_child(mmi)
	return mmi
