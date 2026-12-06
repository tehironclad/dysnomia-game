class_name EngineHouse
extends Node3D
## Her engine house, out in the east quarter (◈ her Machine kingdom): a riveted shed of dark iron with a tall stack
## smoking, a flywheel turning beside it, pipes and a pressure lamp, and her engine's name over the door (EngineSim:
## which of her seven stands here is the territory's YI # mod 7, ours). Use at its door opens the control desk.

const AT_M := 232.0
const OFF_ROAD_M := 26.0

var engine_i := 0
var door := Vector2.ZERO   ## world x, z of the door
var _wheel: Node3D


## `rel_h(x, z)`: Core-relative height; `road(x, z)`: Core-relative metres to a road.
func build(q: Dictionary, core: Node3D, rel_h: Callable, road: Callable) -> void:
	name = "EngineHouse"
	var yi = QfnPackage.of(q).get("hexagram")
	engine_i = EngineSim.engine_for(yi)
	var e: Dictionary = EngineSim.ENGINES[engine_i]
	var a := Vector2(AT_M, OFF_ROAD_M)
	var b := Vector2(AT_M, -OFF_ROAD_M)
	var at := a if float(road.call(a.x, a.y)) >= float(road.call(b.x, b.y)) else b
	var top := -INF
	for dx in [-9.0, 0.0, 9.0]:
		for dz in [-7.0, 0.0, 7.0]:
			top = maxf(top, float(rel_h.call(at.x + dx, at.y + dz)))
	position = core.global_position + Vector3(at.x, top, at.y)
	rotation.y = PI if at.y > 0 else 0.0  # its door (local +z) faces the axis road
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.14, 0.13)
	iron.metallic = 0.7
	iron.roughness = 0.5
	var brick := StandardMaterial3D.new()
	brick.albedo_color = Color(0.32, 0.17, 0.12)
	brick.roughness = 0.9
	NothingStations._box(self, Vector3(20, 2.0, 16), Vector3(0, -1.0, 0), brick)  # a plinth down into the ground
	NothingStations._box(self, Vector3(16, 7, 11), Vector3(0, 3.5, 0), brick)
	var roof := NothingStations._box(self, Vector3(17, 0.5, 12), Vector3(0, 7.6, 0), iron)
	roof.rotation.x = 0.0
	for k in 7:  # riveted ribs (none across the door)
		if k != 3:
			NothingStations._box(self, Vector3(0.3, 7.2, 11.3), Vector3(-7.5 + k * 2.5, 3.6, 0), iron)
	# The stack, smoking.
	NothingStations._cyl(self, 0.9, 1.3, 16, Vector3(5.5, 8 + 8, -3), brick, 16)
	NothingStations._ring(self, 1.0, 0.12, Vector3(5.5, 24.1, -3), NothingStations.glow(Color(1.0, 0.5, 0.2), 0.4))
	var smoke := NothingStations.particles(self, "Smoke", 40, 7.0, Vector3(5.5, 24.5, -3), 0.7, Vector2(1.0, 2.0), 12.0,
		Vector3(0.6, 0.5, 0), 3.0, [Color(0.45, 0.42, 0.4, 0.35), Color(0.3, 0.3, 0.32, 0.18), Color(0.2, 0.2, 0.22, 0.0)])
	(smoke.draw_pass_1.surface_get_material(0) as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	smoke.emitting = true
	# The door (facing +z in its frame), glowing from the firebox, and her engine's name over it.
	NothingStations._box(self, Vector3(3.2, 4.2, 0.2), Vector3(0, 2.1, 5.55), NothingStations.glow(Color(1.0, 0.55, 0.2), 0.7))
	var sign := Label3D.new()
	sign.text = "HER ENGINE HOUSE"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 56
	sign.pixel_size = 0.011
	sign.position = Vector3(0, 6.1, 5.7)
	sign.modulate = Color("#ffd27a")
	sign.outline_size = 8
	add_child(sign)
	var plate := Label3D.new()  # her engine's name and material under it, kept inside the facade
	plate.text = "%s · %s" % [String(e.name).to_upper(), String(e.material)]
	plate.font = DeepFieldTheme.display_font()
	plate.font_size = 40
	plate.pixel_size = 0.006
	plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate.width = 14.0 / 0.006
	plate.position = Vector3(0, 4.9, 5.7)
	plate.modulate = Color("#ffe6c0")
	plate.outline_size = 6
	add_child(plate)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.6, 0.3)
	lamp.light_energy = 2.0
	lamp.omni_range = 12.0
	lamp.position = Vector3(0, 2.5, 7.5)
	add_child(lamp)
	# The flywheel beside it, turning.
	_wheel = Node3D.new()
	_wheel.position = Vector3(-9.6, 4.0, 2.0)
	add_child(_wheel)
	var rim := NothingStations._ring(_wheel, 3.4, 0.35, Vector3.ZERO, iron, Vector3(0, 0, PI * 0.5))
	rim.name = "Rim"
	for k in 6:
		var spoke := NothingStations._box(_wheel, Vector3(0.18, 6.4, 0.25), Vector3.ZERO, iron)
		spoke.rotation.x = k * PI / 6.0
	NothingStations._box(self, Vector3(0.8, 4.0, 0.8), Vector3(-9.6, 2.0, 2.0), iron)
	# Pipes along the wall.
	for k in 3:
		var pipe := NothingStations._cyl(self, 0.18, 0.18, 14, Vector3(0, 1.0 + k * 0.6, -5.8), iron, 10)
		pipe.rotation.z = PI * 0.5
	door = Vector2((global_transform * Vector3(0, 0, 8.0)).x, (global_transform * Vector3(0, 0, 8.0)).z) if is_inside_tree() \
		else Vector2(position.x, position.z) + Vector2(sin(rotation.y), cos(rotation.y)) * 8.0


func _process(delta: float) -> void:
	if _wheel:
		_wheel.rotation.x += delta * 1.4
