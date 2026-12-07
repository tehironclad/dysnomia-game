class_name CampKit
extends RefCounted
## A camp's pieces (WP 13.7, "build only what exists"): on a Wild territory (no bars measured) the shops are a camp in
## the territory's habitat: the arcade a canvas tent under the scaffold that will become its block (its roof deck already
## Galactic Golf's tee), the post office her booth. Ours: the camp and its look. The canvas takes the habitat's colours
## (Habitat, from her organism), so a camp on sea ice and a camp in the glowing deep differ. Territory state only.

const CANVAS := Color("#d9cfb8")


## Canvas for this habitat (hb = Habitat.of(record); {} = plain canvas): cream, washed with the habitat's tint, faintly
## lit from inside at night (the lanterns), never a flat unshaded sheet.
static func canvas(hb: Dictionary) -> StandardMaterial3D:
	var tint: Color = hb.get("habitat", {}).get("tint", CANVAS)
	var c := CANVAS.lerp(tint, 0.35).darkened(0.5)  # weathered canvas: the night palette, not a white sheet
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.92
	m.emission_enabled = true
	m.emission = c.lerp(Color(1.0, 0.75, 0.45), 0.6)
	m.emission_energy_multiplier = 0.06
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func tube_mat() -> StandardMaterial3D:
	return FairKit.paint(Color(0.55, 0.56, 0.6), 0.4, 0.8)


## Scaffold tubes as ONE mesh (one draw call): posts round a block x ±half_w, z z_back…z_front, up to `top`, ledgers at
## each lift, and cross braces on the sides and back. Returns the MeshInstance3D added to `parent`.
static func scaffold(parent: Node3D, half_w: float, z_back: float, z_front: float, top: float, mat: Material) -> MeshInstance3D:
	var segs: Array = []
	var xs := [-half_w, -half_w / 3.0, half_w / 3.0, half_w]
	var zs := [z_back, (z_back + z_front) * 0.5, z_front]
	var lifts := [top * 0.36, top * 0.7, top - 0.05]
	for x in xs:
		for z in zs:
			if absf(x) < half_w and z != z_back and z != z_front:
				continue  # no posts in the middle of the floor
			segs.append([Vector3(x, 0.0, z), Vector3(x, top, z)])
	for y in lifts:
		for i in xs.size() - 1:
			segs.append([Vector3(xs[i], y, z_front), Vector3(xs[i + 1], y, z_front)])
			segs.append([Vector3(xs[i], y, z_back), Vector3(xs[i + 1], y, z_back)])
		for i in zs.size() - 1:
			for x in [-half_w, half_w]:
				segs.append([Vector3(x, y, zs[i]), Vector3(x, y, zs[i + 1])])
	for i in zs.size() - 1:  # braces: one diagonal per side bay, each lift
		for x in [-half_w, half_w]:
			segs.append([Vector3(x, 0.0, zs[i]), Vector3(x, lifts[1], zs[i + 1])])
	for i in xs.size() - 1:
		segs.append([Vector3(xs[i], lifts[0], z_back), Vector3(xs[i + 1], lifts[2], z_back)])
	return FairKit.mesh(parent, tubes(segs, 0.055), Vector3.ZERO, mat)


## Many thin tubes in one mesh: each [a, b] a six-sided tube of radius r.
static func tubes(segs: Array, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var ax := (b - a).normalized()
		var side := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(ax).normalized()
		for k in 6:
			var t0 := TAU * k / 6.0
			var t1 := TAU * (k + 1) / 6.0
			var n0 := side * cos(t0) + up * sin(t0)
			var n1 := side * cos(t1) + up * sin(t1)
			for v in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
				st.set_normal(v[1])
				st.add_vertex(v[0] + v[1] * r)
	return st.commit()


## A ridge tent (a marquee): walls to wall_h, a roof to ridge_h, w wide, d deep, its front face at z = front_z (the
## local frame's +Z faces out). Canvas body + a darker roof band; returns the body.
static func tent(parent: Node3D, w: float, d: float, wall_h: float, ridge_h: float, front_z: float, canvas_mat: Material) -> MeshInstance3D:
	var poly := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, wall_h),
		Vector2(0.0, ridge_h), Vector2(-w * 0.5, wall_h)])
	var body := FairKit.mesh(parent, FairKit.extrude(poly, d, 0.5), Vector3(0.0, 0.0, front_z - d * 0.5), canvas_mat)
	# Guy ropes from the eaves to pegs, a hairline each (one mesh).
	var ropes: Array = []
	for sx in [-1.0, 1.0]:
		for zf in [0.15, 0.5, 0.85]:
			var z: float = front_z - d * zf
			ropes.append([Vector3(sx * w * 0.5, wall_h, z), Vector3(sx * (w * 0.5 + 1.6), 0.0, z)])
	FairKit.mesh(parent, tubes(ropes, 0.012), Vector3.ZERO, FairKit.paint(Color(0.75, 0.7, 0.6), 0.8, 0.0), Vector3.ZERO, false)
	return body


## A camp lantern on a pole: a warm lit box, a hairline pole. `light` adds one shadowless omni.
static func lantern(parent: Node3D, at: Vector3, h: float = 2.2, light: bool = false) -> void:
	FairKit.cyl(parent, 0.03, 0.04, h, at + Vector3(0.0, h * 0.5, 0.0), tube_mat(), 6)
	FairKit.box(parent, Vector3(0.22, 0.3, 0.22), at + Vector3(0.0, h + 0.1, 0.0), FairKit.glow(Color(1.0, 0.78, 0.45), 2.2))
	if light:
		FairKit.omni(parent, at + Vector3(0.0, h, 0.4), Color(1.0, 0.8, 0.55), 1.3, 8.0, 0.3)


## A plank deck (the roof deck on a scaffold, a booth's step).
static func deck(parent: Node3D, size: Vector3, at: Vector3) -> MeshInstance3D:
	return FairKit.box(parent, size, at, FairKit.pbr("metal_plate_02", Color(0.42, 0.43, 0.47), 0.5, 0.4))
