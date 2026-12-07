class_name EngineHouse
extends Node3D
## Her engine house, out in the east quarter (◈ her Machine kingdom): a riveted shed of dark iron with a tall stack
## smoking, a flywheel turning beside it, pipes and a pressure lamp, and her engine's name over the door (EngineSim:
## which of her seven stands here is the territory's YI # mod 7, ours). Use at its door opens the control desk.

const AT_M := 232.0
const OFF_ROAD_M := 26.0

var engine_i := 0
var door := Vector2.ZERO   ## world x, z of the door
var armed := false         ## a stoke or a feed was started from its desk: fire on the next measured change
var _wheel: Node3D
var _smoke: GPUParticles3D
var _sparks: GPUParticles3D
var _lamp: OmniLight3D
var _gauge: Label3D        ## her furnace's Ω here, read with its block (FurnaceDesk.omega_line's numbers)
var _mouth: MeshInstance3D
var _boost := 0.0          ## a firing, decaying (fire())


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
	smoke.amount_ratio = 0.25  # until Ω is read (set_omega)
	_smoke = smoke
	# A firing throws sparks from the stack (fire()).
	_sparks = NothingStations.particles(self, "Sparks", 90, 2.2, Vector3(5.5, 24.5, -3), 0.6, Vector2(6.0, 14.0), 30.0,
		Vector3(0, -6.0, 0), 0.35, [Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.15, 0.9), Color(0.6, 0.1, 0.05, 0.0)])
	_sparks.one_shot = true
	_sparks.explosiveness = 0.85
	_sparks.emitting = false
	# Her furnace's mouth on the side by the stack: glows by Ω, roars on a firing.
	_mouth = NothingStations._box(self, Vector3(0.2, 2.2, 2.8), Vector3(8.05, 1.3, -3.0), NothingStations.glow(Color(1.0, 0.45, 0.12), 0.5))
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
	_lamp = lamp
	_gauge = Label3D.new()  # her furnace's heat: Ω here, as read (territory state: the same for everyone)
	_gauge.text = "HER FURNACE\nΩ —\na stoke"
	_gauge.font = DeepFieldTheme.mono_font()
	_gauge.font_size = 34
	_gauge.pixel_size = 0.006
	_gauge.position = Vector3(3.75, 2.6, 5.72)  # a plaque beside the door, between two ribs
	_gauge.modulate = Color("#ffb070")
	_gauge.outline_size = 6
	add_child(_gauge)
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


## Her furnace's heat from the territory's own read (TerritoryState.omega: Fornax held by the QING ÷ its Entropy): the
## gauge over the door and how hard the stack smokes (log scale). Unread → "—" and a low idle smoke.
func set_omega(f: Fact) -> void:
	if _gauge == null:
		return
	if f == null or not f.has_value():
		_gauge.text = "HER FURNACE\nΩ —\na stoke"
		return
	var om := BigInt.coerce(f.value)
	_gauge.text = "HER FURNACE\nΩ %s\na stoke\nblock %s" % [TokenFormat.group(BigInt.to_decimal(om)), TokenFormat.group(str(f.block))]
	_smoke.amount_ratio = heat_of(om)
	var m := _mouth.material_override as StandardMaterial3D if _mouth else null
	if m:  # unshaded: its colour is its brightness
		m.albedo_color = Color(1.0, 0.45, 0.12) * (0.35 + 0.9 * heat_of(om))


## Pure: how hot her furnace looks for an Ω (0.15 cold … 1.0 at Ω ≥ 10^7), by its number of digits.
static func heat_of(om: PackedInt64Array) -> float:
	if om.is_empty() or BigInt.is_zero(om):
		return 0.15
	var digits := BigInt.to_decimal(om).length()
	return clampf(0.15 + 0.85 * float(digits) / 8.0, 0.15, 1.0)


## A firing: the flywheel spins up, the stack throws sparks, the mouth and the door roar. `strength` 0–1.
func fire(strength := 1.0) -> void:
	_boost = maxf(_boost, clampf(strength, 0.2, 1.0))
	if _sparks:
		_sparks.restart()
		_sparks.emitting = true
	Cues.play(self, "cascade")


func _process(delta: float) -> void:
	_boost = maxf(0.0, _boost - delta * 0.25)
	if _wheel:
		_wheel.rotation.x += delta * (1.4 + 9.0 * _boost)
	if _lamp:
		_lamp.light_energy = 2.0 + 6.0 * _boost
	if _smoke:
		_smoke.speed_scale = 1.0 + 2.5 * _boost
