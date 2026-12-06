class_name PlazaProps
extends Node3D
## The plaza furnished (2026-12-06, "top tier, not prototype": the Core stood in an empty dark disc): eight streetlamps
## round the kerb, each a steel pole, an arm and a lit head throwing warm light and a pool on the paving; four benches
## facing the Heart. Ours; decoration only, the same for every viewer. Clear of the pads (±15.5, 9), the wells, the
## Steward, the doors and the roads (CoreDressing's openings).
##
## Drawn as one MultiMesh per part (poles, feet, steel boxes, lenses, accents, cones, pools, slats): ~10 objects for the
## lot, not ~110 (perf, LEARNINGS §59). Only the poles and the bench frames cast shadows.

const LAMP_R := 23.6
const LAMP_ANGLES := [22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5]
const BENCH_R := 19.4
const BENCH_ANGLES := [0.0, 45.0, 135.0, 180.0]
const WARM := Color(1.0, 0.84, 0.62)

## part → [Transform3D] gathered while building, drawn at the end
var _parts := {}


func build(tint: Color) -> void:
	name = "PlazaProps"
	_parts.clear()
	for a_deg in LAMP_ANGLES:
		var a := deg_to_rad(a_deg)
		_lamp(Vector3(cos(a), 0.0, sin(a)) * LAMP_R, a)
	for a_deg in BENCH_ANGLES:
		var a := deg_to_rad(a_deg)
		_bench(Vector3(cos(a), 0.0, sin(a)) * BENCH_R, a)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.205, 0.22)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.1
	pole.height = 4.8
	pole.radial_segments = 12
	var foot := CylinderMesh.new()
	foot.top_radius = 0.16
	foot.bottom_radius = 0.22
	foot.height = 0.3
	foot.radial_segments = 12
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 1.6
	cone.height = 4.5
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 16
	var pool := QuadMesh.new()
	pool.size = Vector2(6.0, 6.0)
	var wood := CoreDressing.pbr("dark_wooden_planks", Color(0.55, 0.45, 0.38), 0.6, 0.0, 0.7)
	_multi("poles", pole, steel, true)
	_multi("feet", foot, steel, false)
	_multi("steel", unit, steel, true)
	_multi("lenses", unit, StorefrontKit.glow(WARM, 4.0), false)
	_multi("accents", unit, StorefrontKit.glow(tint.lerp(Color.WHITE, 0.5), 2.0), false)
	_multi("cones", cone, StorefrontKit.cone_material(WARM, 0.035), false)
	_multi("pools", pool, StorefrontKit.pool_material(WARM, 0.18), false)
	_multi("slats", unit, wood, false)


func _add(part: String, xf: Transform3D) -> void:
	if not _parts.has(part):
		_parts[part] = []
	_parts[part].append(xf)


## A unit box `size` big at `at`, in the frame `root`.
func _box(part: String, root: Transform3D, size: Vector3, at: Vector3) -> void:
	_add(part, root * Transform3D(Basis().scaled(size), at))


func _multi(part: String, mesh: Mesh, mat: Material, shadows: bool) -> void:
	var xs: Array = _parts.get(part, [])
	if xs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = part.capitalize()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A streetlamp: the pole, an arm reaching in over the paving, the lit head, its light, its beam and its pool.
func _lamp(at: Vector3, a: float) -> void:
	var root := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), at)  # its arm reaches in toward the Heart (−Z here)
	_add("poles", root * Transform3D(Basis(), Vector3(0, 2.4, 0)))
	_add("feet", root * Transform3D(Basis(), Vector3(0, 0.15, 0)))
	_box("steel", root, Vector3(0.08, 0.08, 1.3), Vector3(0, 4.7, -0.6))
	_box("steel", root, Vector3(0.36, 0.12, 0.6), Vector3(0, 4.66, -1.2))
	_box("lenses", root, Vector3(0.3, 0.02, 0.5), Vector3(0, 4.59, -1.2))
	_box("accents", root, Vector3(0.38, 0.02, 0.02), Vector3(0, 4.73, -1.2 + 0.3))
	_add("cones", root * Transform3D(Basis(), Vector3(0, 4.57 - 2.25, -1.2)))
	_add("pools", root * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.07, -1.3)))
	var light := OmniLight3D.new()
	light.light_color = WARM
	light.light_energy = 1.3
	light.omni_range = 9.0
	light.position = root * Vector3(0, 4.3, -1.2)
	add_child(light)


## A bench facing the Heart: a slatted seat and back on two steel frames.
func _bench(at: Vector3, a: float) -> void:
	var root := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), at)  # it faces in (−Z here)
	for sx in [-0.85, 0.85]:
		_box("steel", root, Vector3(0.06, 0.45, 0.5), Vector3(sx, 0.225, 0.0))
		_box("steel", root, Vector3(0.06, 0.5, 0.06), Vector3(sx, 0.7, 0.22))
	for k in 4:
		_box("slats", root, Vector3(1.9, 0.04, 0.1), Vector3(0, 0.47, -0.18 + k * 0.12))
	for k in 3:
		_box("slats", root, Vector3(1.9, 0.1, 0.035), Vector3(0, 0.62 + k * 0.13, 0.24))


## A cluster by a building's corner, in its local space at `at`: crates, barrels and a cable run (the kit's props).
static func cluster(parent: Node3D, at: Vector3, yaw: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	parent.add_child(root)
	var c1 := KitPieces.load_piece("Prop_Crate3")
	c1.position = Vector3(0, 0.5, 0)
	root.add_child(c1)
	var c2 := KitPieces.load_piece("Prop_Crate3")
	c2.position = Vector3(0.15, 1.5, 0.05)
	c2.rotation.y = 0.35
	c2.scale = Vector3.ONE * 0.8
	root.add_child(c2)
	var c3 := KitPieces.load_piece("Prop_Crate3")
	c3.position = Vector3(1.05, 0.4, -0.2)
	c3.rotation.y = -0.2
	c3.scale = Vector3.ONE * 0.8
	root.add_child(c3)
	for k in 2:
		var b := KitPieces.load_piece("Prop_Barrel_Large")
		b.position = Vector3(-0.85 - k * 0.55, 0.0, 0.2 + k * 0.15)
		root.add_child(b)
	var cable := KitPieces.load_piece("Prop_Cable_1")
	cable.position = Vector3(-0.4, 0.0, 0.9)
	cable.rotation.y = 1.2
	root.add_child(cable)
