class_name PlazaProps
extends Node3D
## The plaza furnished (2026-12-06, "top tier, not prototype": the Core stood in an empty dark disc): eight streetlamps
## round the kerb, each a steel pole, an arm and a lit head throwing warm light and a pool on the paving; four benches
## facing the Heart. Ours; decoration only, the same for every viewer. Clear of the pads (±15.5, 9), the wells, the
## Steward, the doors and the roads (CoreDressing's openings).

const LAMP_R := 23.6
const LAMP_ANGLES := [22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5]
const BENCH_R := 19.4
const BENCH_ANGLES := [0.0, 45.0, 135.0, 180.0]
const WARM := Color(1.0, 0.84, 0.62)


func build(tint: Color) -> void:
	name = "PlazaProps"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.205, 0.22)
	steel.metallic = 0.85
	steel.roughness = 0.3
	for a_deg in LAMP_ANGLES:
		var a := deg_to_rad(a_deg)
		var at := Vector3(cos(a), 0.0, sin(a)) * LAMP_R
		_lamp(at, a, steel, tint)
	var wood := CoreDressing.pbr("dark_wooden_planks", Color(0.55, 0.45, 0.38), 0.6, 0.0, 0.7)
	for a_deg in BENCH_ANGLES:
		var a := deg_to_rad(a_deg)
		_bench(Vector3(cos(a), 0.0, sin(a)) * BENCH_R, a, steel, wood)


## A streetlamp: the pole, an arm reaching in over the paving, the lit head, its light and its pool.
func _lamp(at: Vector3, a: float, steel: Material, tint: Color) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = -a + PI * 0.5  # its arm reaches in toward the Heart (−Z here)
	add_child(root)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.1
	pm.height = 4.8
	pm.radial_segments = 12
	pole.mesh = pm
	pole.material_override = steel
	pole.position.y = 2.4
	root.add_child(pole)
	var foot := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.16
	fm.bottom_radius = 0.22
	fm.height = 0.3
	fm.radial_segments = 12
	foot.mesh = fm
	foot.material_override = steel
	foot.position.y = 0.15
	root.add_child(foot)
	StorefrontKit.box(root, Vector3(0.08, 0.08, 1.3), Vector3(0, 4.7, -0.6), steel)
	StorefrontKit.box(root, Vector3(0.36, 0.12, 0.6), Vector3(0, 4.66, -1.2), steel)
	StorefrontKit.box(root, Vector3(0.3, 0.02, 0.5), Vector3(0, 4.59, -1.2), StorefrontKit.glow(WARM, 4.0))
	StorefrontKit.box(root, Vector3(0.38, 0.02, 0.02), Vector3(0, 4.73, -1.2 + 0.3), StorefrontKit.glow(tint.lerp(Color.WHITE, 0.5), 2.0))
	var light := OmniLight3D.new()
	light.light_color = WARM
	light.light_energy = 1.3
	light.omni_range = 9.0
	light.position = Vector3(0, 4.3, -1.2)
	root.add_child(light)
	StorefrontKit.cone(root, Vector3(0, 4.57, -1.2), 4.5, 1.6, WARM, 0.035)
	StorefrontKit.light_pool(root, Vector3(0, 0.07, -1.3), Vector2(6.0, 6.0), WARM, 0.18)


## A bench facing the Heart: a slatted seat and back on two steel frames.
func _bench(at: Vector3, a: float, steel: Material, wood: Material) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = -a + PI * 0.5  # it faces in (−Z here)
	add_child(root)
	for sx in [-0.85, 0.85]:
		StorefrontKit.box(root, Vector3(0.06, 0.45, 0.5), Vector3(sx, 0.225, 0.0), steel)
		StorefrontKit.box(root, Vector3(0.06, 0.5, 0.06), Vector3(sx, 0.7, 0.22), steel)
	for k in 4:
		StorefrontKit.box(root, Vector3(1.9, 0.04, 0.1), Vector3(0, 0.47, -0.18 + k * 0.12), wood)
	for k in 3:
		StorefrontKit.box(root, Vector3(1.9, 0.1, 0.035), Vector3(0, 0.62 + k * 0.13, 0.24), wood)


## A cluster by a building's corner, in its local space at `at`: crates, barrels and a cable run (the kit's props).
static func cluster(parent: Node3D, at: Vector3, yaw: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	parent.add_child(root)
	var c1 := PlaceBase.load_piece("Prop_Crate3")
	c1.position = Vector3(0, 0.5, 0)
	root.add_child(c1)
	var c2 := PlaceBase.load_piece("Prop_Crate3")
	c2.position = Vector3(0.15, 1.5, 0.05)
	c2.rotation.y = 0.35
	c2.scale = Vector3.ONE * 0.8
	root.add_child(c2)
	var c3 := PlaceBase.load_piece("Prop_Crate3")
	c3.position = Vector3(1.05, 0.4, -0.2)
	c3.rotation.y = -0.2
	c3.scale = Vector3.ONE * 0.8
	root.add_child(c3)
	for k in 2:
		var b := PlaceBase.load_piece("Prop_Barrel_Large")
		b.position = Vector3(-0.85 - k * 0.55, 0.0, 0.2 + k * 0.15)
		root.add_child(b)
	var cable := PlaceBase.load_piece("Prop_Cable_1")
	cable.position = Vector3(-0.4, 0.0, 0.9)
	cable.rotation.y = 1.2
	root.add_child(cable)
