class_name StorefrontKit
extends RefCounted
## The pieces that make a block read as a building (2026-12-06; the storefronts were flat black boxes): her package's
## moulded walls (package_wall.gdshader), shop windows with lit rooms behind them (shop_window.gdshader, interior mapping),
## a plinth with an LED groove, an entrance canopy with downlights and a pool of light on the ground, a framed sign with a
## neon outline, wall sconces, roof plant with an aviation light. Ours. Static helpers on a parent node (front face +Z).

const WALL_SHADER := preload("res://assets/shaders/package_wall.gdshader")
const WINDOW_SHADER := preload("res://assets/shaders/shop_window.gdshader")
const POOL_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.6;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 1.8) * strength;
	ALBEDO = color * a;
}
"""
const CONE_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.85, 0.6);
uniform float strength = 0.05;
void fragment() {
	// Brightest by the lamp, gone at the ground; brightest through the beam's middle, faint at its edges.
	float down = 1.0 - UV.y;
	float facing = pow(abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = color * strength * facing * down * down;
}
"""
static var _pool_shader: Shader
static var _cone_shader: Shader


## The block's walls: her moulded body. `size` the block, `body` its colour, `accent` the lit edge (the territory's).
static func wall_material(size: Vector3, body: Color, accent: Color, seed: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WALL_SHADER
	m.set_shader_parameter("half_size", size * 0.5)
	m.set_shader_parameter("body", body)
	m.set_shader_parameter("accent", accent)
	m.set_shader_parameter("seed", seed)
	return m


## A shop window: a pane with a lit room behind it (kind 0 arcade, 1 pub, 2 post office, 3 exchange), its frame and sill.
static func window(parent: Node3D, size: Vector2, at: Vector3, kind: int, tint: Color, frame_mat: Material, seed: float = 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = WINDOW_SHADER
	m.set_shader_parameter("pane", size)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("depth", 3.4)
	mi.material_override = m
	mi.position = at + Vector3(0, 0, 0.012)
	parent.add_child(mi)
	# The frame: four bars standing proud of the wall, and a sill.
	var fw := 0.09
	box(parent, Vector3(size.x + fw * 2.0, fw, 0.14), at + Vector3(0, size.y * 0.5 + fw * 0.5, 0.04), frame_mat)
	box(parent, Vector3(size.x + 0.3, 0.07, 0.3), at + Vector3(0, -size.y * 0.5 - 0.035, 0.12), frame_mat)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(fw, size.y, 0.14), at + Vector3(sx * (size.x * 0.5 + fw * 0.5), 0, 0.04), frame_mat)
	# A mullion or two for scale.
	var panes := maxi(1, int(round(size.x / 1.6)))
	for i in range(1, panes):
		box(parent, Vector3(0.05, size.y, 0.08), at + Vector3(-size.x * 0.5 + size.x * i / panes, 0, 0.03), frame_mat)
	return mi


## A plinth under the block: a step out all round, with a lit groove along its top edge.
static func plinth(parent: Node3D, size: Vector3, centre: Vector3, accent: Color, h: float = 0.32) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.16, 0.16, 0.18)
	stone.roughness = 0.85
	box(parent, Vector3(size.x + 0.9, h, size.z + 0.9), centre + Vector3(0, h * 0.5 - 0.02, 0), stone)
	var led := glow(accent, 2.2)
	var y := centre.y + h - 0.01
	box(parent, Vector3(size.x + 0.92, 0.025, 0.03), Vector3(centre.x, y, centre.z + size.z * 0.5 + 0.45), led)
	box(parent, Vector3(size.x + 0.92, 0.025, 0.03), Vector3(centre.x, y, centre.z - size.z * 0.5 - 0.45), led)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(0.03, 0.025, size.z + 0.92), Vector3(centre.x + sx * (size.x * 0.5 + 0.45), y, centre.z), led)


## An entrance canopy at height `y` over the door: a slab with a lit front edge, downlight pucks under it, a light that
## throws a pool on the ground in front of the door.
static func canopy(parent: Node3D, width: float, depth: float, y: float, accent: Color, warm: Color = Color(1.0, 0.85, 0.62)) -> void:
	var slab := StandardMaterial3D.new()
	slab.albedo_color = Color(0.1, 0.1, 0.12)
	slab.metallic = 0.7
	slab.roughness = 0.35
	box(parent, Vector3(width, 0.16, depth), Vector3(0, y, depth * 0.5), slab)
	box(parent, Vector3(width + 0.02, 0.05, 0.05), Vector3(0, y - 0.02, depth + 0.01), glow(accent, 2.8))
	for sx in [-1.0, 1.0]:  # tie rods back to the wall
		var rod := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.025
		cm.height = Vector2(depth, 1.0).length()
		rod.mesh = cm
		rod.material_override = slab
		rod.position = Vector3(sx * width * 0.42, y + 0.5, depth * 0.5)
		rod.rotation.x = atan2(depth, 1.0)
		parent.add_child(rod)
	var puck := glow(warm, 3.0)
	var n := maxi(2, int(width / 1.1))
	for i in n:
		var x := -width * 0.5 + width * (i + 0.5) / n
		var p := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.07
		cm2.bottom_radius = 0.07
		cm2.height = 0.02
		p.mesh = cm2
		p.material_override = puck
		p.position = Vector3(x, y - 0.09, depth * 0.55)
		parent.add_child(p)
		cone(parent, Vector3(x, y - 0.1, depth * 0.55), y - 0.1, 0.55, warm, 0.06)
	var spot := SpotLight3D.new()
	spot.light_color = warm
	spot.light_energy = 3.0
	spot.spot_range = y + 2.0
	spot.spot_angle = 55.0
	spot.position = Vector3(0, y - 0.15, depth * 0.6)
	spot.rotation.x = -PI * 0.5
	parent.add_child(spot)
	light_pool(parent, Vector3(0, 0.03, depth * 0.7), Vector2(width * 1.1, depth * 1.8), warm, 0.35)


## A soft pool of light on the ground (additive, flat).
## The pool's and the cone's materials alone (for MultiMeshes of many: PlazaProps).
static func pool_material(color: Color, strength: float) -> ShaderMaterial:
	if _pool_shader == null:
		_pool_shader = Shader.new()
		_pool_shader.code = POOL_SHADER
	var m := ShaderMaterial.new()
	m.shader = _pool_shader
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	return m


static func cone_material(color: Color, strength: float) -> ShaderMaterial:
	if _cone_shader == null:
		_cone_shader = Shader.new()
		_cone_shader.code = CONE_SHADER
	var m := ShaderMaterial.new()
	m.shader = _cone_shader
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	return m


static func light_pool(parent: Node3D, at: Vector3, size: Vector2, color: Color, strength: float) -> void:
	if _pool_shader == null:
		_pool_shader = Shader.new()
		_pool_shader.code = POOL_SHADER
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _pool_shader
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	mi.material_override = m
	mi.rotation.x = -PI * 0.5
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A faint cone of light (a downlight's beam in the dust), from `top` down `h` metres, `r` wide at the foot.
static func cone(parent: Node3D, top: Vector3, h: float, r: float, color: Color, strength: float = 0.15) -> void:
	if _cone_shader == null:
		_cone_shader = Shader.new()
		_cone_shader.code = CONE_SHADER
	var c := CylinderMesh.new()
	c.top_radius = 0.06
	c.bottom_radius = r
	c.height = h
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 16
	var mi := MeshInstance3D.new()
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = _cone_shader
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("strength", strength)
	mi.material_override = m
	mi.position = top - Vector3(0, h * 0.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A sign: a dark backing box with a neon outline and brackets; the text goes on it (a Label3D the caller places).
static func sign_box(parent: Node3D, size: Vector2, at: Vector3, color: Color) -> void:
	var back := StandardMaterial3D.new()
	back.albedo_color = Color(0.04, 0.035, 0.05)
	back.metallic = 0.6
	back.roughness = 0.3
	box(parent, Vector3(size.x, size.y, 0.22), at + Vector3(0, 0, 0.11), back)
	var tube := glow(color, 3.2)
	var t := 0.045
	box(parent, Vector3(size.x - 0.12, t, t), at + Vector3(0, size.y * 0.5 - 0.08, 0.24), tube)
	box(parent, Vector3(size.x - 0.12, t, t), at + Vector3(0, -size.y * 0.5 + 0.08, 0.24), tube)
	for sx in [-1.0, 1.0]:
		box(parent, Vector3(t, size.y - 0.12, t), at + Vector3(sx * (size.x * 0.5 - 0.08), 0, 0.24), tube)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.5, 0.52, 0.55)
	steel.metallic = 0.9
	steel.roughness = 0.3
	for sx in [-0.35, 0.35]:
		box(parent, Vector3(0.06, 0.06, 0.5), at + Vector3(sx * size.x, size.y * 0.5 + 0.03, 0.2), steel)


## A wall sconce at `at` on the front face: a small lit box and its beam down the wall.
static func sconce(parent: Node3D, at: Vector3, color: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.08, 0.09)
	m.metallic = 0.8
	m.roughness = 0.3
	box(parent, Vector3(0.22, 0.32, 0.16), at + Vector3(0, 0, 0.08), m)
	box(parent, Vector3(0.16, 0.04, 0.12), at + Vector3(0, -0.17, 0.1), glow(color, 3.5))
	cone(parent, at + Vector3(0, -0.18, 0.18), at.y - 0.2, 0.9, color, 0.05)


## Roof plant over a block of `size` whose roof is at `top`: two units with fans, a vent stack, a mast with a red light.
static func roof_gear(parent: Node3D, size: Vector3, top: Vector3, rng_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.23, 0.25)
	m.metallic = 0.6
	m.roughness = 0.45
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.06)
	for i in 2:
		var at := top + Vector3(rng.randf_range(-0.3, 0.3) * size.x, 0.0, rng.randf_range(-0.3, 0.1) * size.z)
		var w := rng.randf_range(1.2, 1.8)
		box(parent, Vector3(w, 0.8, w * 0.7), at + Vector3(0, 0.4, 0), m)
		var fan := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = w * 0.25
		cm.bottom_radius = w * 0.25
		cm.height = 0.06
		fan.mesh = cm
		fan.material_override = dark
		fan.position = at + Vector3(0, 0.82, 0)
		parent.add_child(fan)
	var stack := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.12
	sm.bottom_radius = 0.12
	sm.height = 1.2
	stack.mesh = sm
	stack.material_override = m
	stack.position = top + Vector3(-size.x * 0.32, 0.6, -size.z * 0.3)
	parent.add_child(stack)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.03
	mm.bottom_radius = 0.06
	mm.height = 3.0
	mast.mesh = mm
	mast.material_override = m
	mast.position = top + Vector3(size.x * 0.36, 1.5, -size.z * 0.34)
	parent.add_child(mast)
	var beacon := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.08
	bs.height = 0.16
	beacon.mesh = bs
	beacon.material_override = glow(Color(1.0, 0.15, 0.1), 4.0)
	beacon.position = top + Vector3(size.x * 0.36, 3.05, -size.z * 0.34)
	beacon.name = "Aviation"
	parent.add_child(beacon)
	return beacon


static func box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
