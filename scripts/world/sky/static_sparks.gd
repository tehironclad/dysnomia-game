class_name StaticSparks
extends Node3D
## A solar storm's static (SkyWeather; 2026-12-06): with no air to carry charge away, the sun's particles charge the
## regolith and anything metal standing on it, and now and then it lets go: a jagged blue-white spark from the ground,
## a flash, a crackle. Scenery for the weather the chain decided, near whoever is watching (a few tens of metres round
## the camera); never on a place or a player, and never a fact.

const MAX_ARCS := 6
const LIFE_S := 0.16
const NEAR_M := 9.0
const FAR_M := 42.0

var intensity := 0.0       ## 0..1: how often (SkyWeather ramps it)
var height_at: Callable    ## Core-relative (x, z) → ground height (the weather node's frame)
var _mesh: ImmediateMesh
var _mi: MeshInstance3D
var _flash: OmniLight3D
var _arcs: Array = []      ## [{pts: PackedVector3Array, t: float}]
var _next := 1.0
var _rng := RandomNumberGenerator.new()
var hold := false          ## a tool's still: arcs stay lit (PREVIEW)


func setup(p_height_at: Callable) -> void:
	height_at = p_height_at
	_mesh = ImmediateMesh.new()
	_mi = MeshInstance3D.new()
	_mi.name = "Arcs"
	_mi.mesh = _mesh
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.85, 1.0)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	_mi.material_override = m
	add_child(_mi)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(0.65, 0.8, 1.0)
	_flash.omni_range = 14.0
	_flash.light_energy = 0.0
	_flash.shadow_enabled = false
	add_child(_flash)
	_rng.randomize()


func _process(delta: float) -> void:
	if _mesh == null:
		return
	_flash.light_energy = maxf(0.0, _flash.light_energy - delta * 30.0)
	for a in _arcs:
		if not hold:
			a.t += delta
	_arcs = _arcs.filter(func(a): return a.t < LIFE_S)
	if intensity > 0.02:
		_next -= delta * intensity
		if _next <= 0.0:
			_next = _rng.randf_range(0.25, 1.6)
			_spark()
	_draw()


func _spark() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _arcs.size() >= MAX_ARCS:
		return
	var ang := _rng.randf() * TAU
	var r := _rng.randf_range(NEAR_M, FAR_M)
	var g := global_transform.affine_inverse() * cam.global_position
	var x := g.x + cos(ang) * r
	var z := g.z + sin(ang) * r
	var y := float(height_at.call(x, z)) if height_at.is_valid() else 0.0
	var base := Vector3(x, y, z)
	var top := base + Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(1.6, 4.2), _rng.randf_range(-1.2, 1.2))
	var pts := PackedVector3Array([base])
	var n := 7
	for i in range(1, n):
		var f := float(i) / float(n)
		pts.append(base.lerp(top, f) + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.15, 0.15), _rng.randf_range(-0.35, 0.35)))
	pts.append(top)
	_arcs.append({"pts": pts, "t": 0.0})
	_flash.position = base + Vector3(0, 1.5, 0)
	_flash.light_energy = 2.5 * intensity
	if r < 26.0:
		Cues.play(self, "zap")


func _draw() -> void:
	_mesh.clear_surfaces()
	if _arcs.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for a in _arcs:
		var k := 1.0 - float(a.t) / LIFE_S
		var c := Color(0.75, 0.88, 1.0) * (0.6 + 1.4 * k)
		var pts: PackedVector3Array = a.pts
		for i in pts.size() - 1:
			_mesh.surface_set_color(c)
			_mesh.surface_add_vertex(pts[i])
			_mesh.surface_set_color(c)
			_mesh.surface_add_vertex(pts[i + 1])
	_mesh.surface_end()
