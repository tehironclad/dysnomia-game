class_name TowerPackages
extends Node3D
## The landmark tower as her LFBGA-2048 (WP 12.4, 2026-12-05). Her notebook: "QFN-36 / LFBGA-2048 = the 18 + 18
## packages as one IEEE 1687 chain, and an 8-layer 16 × 16 ball stack". The tower reads as that stack: eight package
## layers, and at each of the seven joints between them a moulded slab (her night ground, the Dysnomia-cyan rim, her
## ruby for a foil organism) standing proud of every mass at that height, with a row of solder balls in the territory's
## laminate under its edge, sixteen a side (her 16 × 16 grid's outer row; a round mass carries 64 in a ring). Her plate
## of THIS territory hangs on the front (toward the Core) at three quarters of the roof as the package's marking.
## Territory state only. Three MultiMeshes and one quad; no colliders (the masses keep theirs).

const LAYERS := 8
const PER_SIDE := 16
const SLAB_T := 1.6
const PROUD := 1.5
const BALL_R := 0.75

var slabs: MultiMesh
var rims: MultiMesh
var balls: MultiMesh


## Pure: the joints between her eight layers: [{y, mass}] for every mass that spans each joint's height.
static func joints(ms: Array, roof: float) -> Array:
	var out := []
	for k in range(1, LAYERS):
		var y := roof * k / float(LAYERS)
		var axes := {}  # stacked segments share an axis (and overlap a little): one slab per axis per joint
		for m in ms:
			var h: float = float(m["h"]) if m.has("cyl") else float((m["size"] as Vector3).y)
			var c: float = (m["pos"] as Vector3).y
			if y >= c - h * 0.5 and y < c + h * 0.5:  # a joint on a boundary belongs to the mass above it
				var key := "%d,%d" % [roundi((m["pos"] as Vector3).x * 10.0), roundi((m["pos"] as Vector3).z * 10.0)]
				if axes.has(key):
					continue
				axes[key] = true
				out.append({"y": y, "mass": m})
	return out


## Pure: where the balls of one joint sit (in the tower's space), under the slab's edge.
static func ball_spots(j: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	var m: Dictionary = j["mass"]
	var y: float = float(j["y"]) - SLAB_T * 0.5 - BALL_R * 0.6
	var c: Vector3 = m["pos"]
	if m.has("cyl"):
		var r: float = float(m["cyl"]) + PROUD * 0.5
		for i in PER_SIDE * 4:
			var a := TAU * i / float(PER_SIDE * 4)
			out.append(Vector3(c.x + cos(a) * r, y, c.z + sin(a) * r))
		return out
	var sz: Vector3 = m["size"]
	var b := Basis(Vector3.UP, float(m["yaw"]))
	var hx := sz.x * 0.5 + PROUD * 0.5
	var hz := sz.z * 0.5 + PROUD * 0.5
	for i in PER_SIDE:
		var t := (i + 0.5) / float(PER_SIDE)
		for p in [Vector3(lerpf(-hx, hx, t), 0, hz), Vector3(lerpf(hx, -hx, t), 0, -hz),
				Vector3(hx, 0, lerpf(hz, -hz, t)), Vector3(-hx, 0, lerpf(-hz, hz, t))]:
			var q: Vector3 = b * p
			out.append(Vector3(c.x + q.x, y, c.z + q.z))
	return out


func build(ms: Array, roof: float, record: Dictionary, front_reach: float) -> void:
	var pkg := QfnPackage.of(record) if String(record.get("entropy", "")) != "" else {}
	var lam := PlayerSpecimen.metal_color(String(pkg.get("material", ""))) if not pkg.is_empty() else Color(0.6, 0.6, 0.62)
	var foil: bool = pkg.get("pkg", {}).get("foil", false) if not pkg.is_empty() else false
	var js := joints(ms, roof)
	# The slabs (a unit box scaled per joint) and their rims (four bars each).
	var body := StandardMaterial3D.new()
	body.albedo_color = QfnPackage.BODY[0]
	body.roughness = 0.55
	body.emission_enabled = true
	body.emission = (QfnPackage.BODY[0] as Color) * 0.3
	var unit := BoxMesh.new()
	slabs = _mm(unit, body, js.size())
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = QfnPackage.RUBY if foil else QfnPackage.EDGE
	rims = _mm(unit, rim, js.size())
	var spots := PackedVector3Array()
	for i in js.size():
		var j: Dictionary = js[i]
		var m: Dictionary = j["mass"]
		var c: Vector3 = m["pos"]
		var y: float = j["y"]
		if m.has("cyl"):
			var d := (float(m["cyl"]) + PROUD) * 2.0
			slabs.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(d, SLAB_T, d)), Vector3(c.x, y, c.z)))
			rims.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(d + 0.2, 0.3, d + 0.2)), Vector3(c.x, y + SLAB_T * 0.5, c.z)))
		else:
			var sz: Vector3 = m["size"]
			var b := Basis(Vector3.UP, float(m["yaw"]))
			slabs.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(sz.x + PROUD * 2.0, SLAB_T, sz.z + PROUD * 2.0)), Vector3(c.x, y, c.z)))
			rims.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(sz.x + PROUD * 2.0 + 0.2, 0.3, sz.z + PROUD * 2.0 + 0.2)), Vector3(c.x, y + SLAB_T * 0.5, c.z)))
		spots.append_array(ball_spots(j))
	# The balls: her laminate, with a glow of its own (a mirror under a black sky reads black).
	var bm := StandardMaterial3D.new()
	bm.albedo_color = lam
	bm.metallic = 0.6
	bm.roughness = 0.25
	bm.emission_enabled = true
	bm.emission = lam * 0.3
	var s := SphereMesh.new()
	s.radius = BALL_R
	s.height = BALL_R * 2.0
	s.radial_segments = 10
	s.rings = 5
	balls = _mm(s, bm, spots.size())
	for i in spots.size():
		balls.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	# The marking: her plate of the territory on the front, three quarters up.
	var y := roof * 0.75
	var side_m := clampf(front_reach * 1.1, 6.0, 16.0)
	var shell := PackageShell.new()
	add_child(shell)
	var plate := shell.add_marking(Vector3(0, y, front_reach + 0.4), side_m, record)
	if plate:
		plate.rotation_degrees.x = 0.0  # standing, facing +Z (the Core)


func _mm(mesh: Mesh, mat: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm
