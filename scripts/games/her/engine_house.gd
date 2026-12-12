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
	Solid.box(self, Vector3(20, 2.0, 16), Vector3(0, -1.0, 0))  # WP 26.3: its floor, walked on
	# Steps from the ground at the door up to the plinth (the house stands on the highest ground under it).
	var door_w := Vector2(at.x, at.y) + Vector2(sin(rotation.y), cos(rotation.y)) * 9.0
	var drop := top - float(rel_h.call(door_w.x, door_w.y))
	var n := clampi(ceili(drop / 0.3), 0, 12)
	for k in n:  # step k's top: the floor (0) falling evenly to the ground (−drop); each box reaches 0.2 m into the ground
		var top_k := -drop * float(k + 1) / float(n + 1)
		var bottom := -drop - 0.2
		var sz := Vector3(4.0, top_k - bottom, 0.8)
		var c := Vector3(0, (top_k + bottom) * 0.5, 8.4 + k * 0.8)
		NothingStations._box(self, sz, c, brick)
		Solid.box(self, sz, c)
	# WP 26.3: a hollow house you walk into (its walls solid, a doorway in the front), the engine inside.
	_walls(brick, iron)
	var roof := NothingStations._box(self, Vector3(17, 0.5, 12), Vector3(0, 7.6, 0), iron)
	roof.rotation.x = 0.0
	for k in 7:  # riveted ribs on the front and back (none across the door)
		if k != 3:
			for zf in [-1.0, 1.0]:
				NothingStations._box(self, Vector3(0.3, 7.2, 0.3), Vector3(-7.5 + k * 2.5, 3.6, zf * 5.75), iron)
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
	# The doorway (facing +z in its frame), its frame lit by the firebox within, and her engine's name over it.
	for fx in [-1.0, 1.0]:
		NothingStations._box(self, Vector3(0.08, 4.2, 0.08), Vector3(fx * 1.62, 2.1, 5.62), NothingStations.glow(Color(1.0, 0.55, 0.2), 1.2))
	NothingStations._box(self, Vector3(3.3, 0.08, 0.08), Vector3(0, 4.22, 5.62), NothingStations.glow(Color(1.0, 0.55, 0.2), 1.2))
	_build_room(iron, brick)
	var sign := Label3D.new()
	sign.text = "ENGINE HOUSE"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 56
	sign.pixel_size = 0.011
	sign.position = Vector3(0, 6.1, 5.97)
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
	plate.position = Vector3(0, 4.9, 5.97)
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
	_gauge.text = "FURNACE\nΩ —\na stoke"
	_gauge.font = DeepFieldTheme.mono_font()
	_gauge.font_size = 34
	_gauge.pixel_size = 0.006
	_gauge.position = Vector3(3.75, 2.6, 5.97)  # a plaque beside the door, between two ribs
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
		_gauge.text = "FURNACE\nΩ —\na stoke"
		return
	var om := BigInt.coerce(f.value)
	_gauge.text = "FURNACE\nΩ %s\na stoke\nblock %s" % [TokenFormat.group(BigInt.to_decimal(om)), TokenFormat.group(str(f.block))]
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
	if _trip_lamp:
		_trip_flash = maxf(0.0, _trip_flash - delta)
		_trip_lamp.light_energy = 4.0 * _trip_flash * (0.5 + 0.5 * sin(_trip_flash * 20.0))
	if _wheel:
		_wheel.rotation.x += delta * (1.4 + 9.0 * _boost)
	if _lamp:
		_lamp.light_energy = 2.0 + 6.0 * _boost
	if _smoke:
		_smoke.speed_scale = 1.0 + 2.5 * _boost


# --- WP 26.3: the house you walk into ---------------------------------------------------------------------------
## Inside: the boiler with its firebox and sight glass, the three dials of her interlocks on the back wall, the work
## board against her card, the driver's throttle stand and the stoker's inflow wheel and bypass handle. `show_sim` draws
## an EngineSim on them every frame a run is on (EngineRoomPlay); at rest they show the engine cold.

const STAND := Vector3(0.0, 0.0, 2.6)      ## where Use runs the engine (inside, between the two stations)
var _dials: Array = []                      ## [{needle: Node3D, label: Label3D}] pressure, head, condensate
var _firebox: MeshInstance3D
var _water: MeshInstance3D
var _throttle: Node3D
var _wheel_in: Node3D
var _bypass: Node3D
var _work_l: Label3D
var _work_bar: MeshInstance3D
var _trip_lamp: OmniLight3D
var _trip_l: Label3D
var _stand_l: Label3D
var _stand_r: Label3D
var _trips_seen := 0
var _trip_flash := 0.0
var _last_work := 0


func _walls(brick: Material, iron: Material) -> void:
	var walls := [[Vector3(16, 7, 0.4), Vector3(0, 3.5, -5.3)],
		[Vector3(0.4, 7, 11), Vector3(-7.8, 3.5, 0)], [Vector3(0.4, 7, 11), Vector3(7.8, 3.5, 0)],
		[Vector3(6.4, 7, 0.4), Vector3(-4.8, 3.5, 5.3)], [Vector3(6.4, 7, 0.4), Vector3(4.8, 3.5, 5.3)],
		[Vector3(3.2, 2.8, 0.4), Vector3(0, 5.6, 5.3)]]
	for w in walls:
		NothingStations._box(self, w[0], w[1], brick)
		Solid.box(self, w[0], w[1])
	var ceil := NothingStations._box(self, Vector3(15.6, 0.2, 10.6), Vector3(0, 7.25, 0), iron)
	ceil.name = "Ceiling"


func _build_room(iron: Material, brick: Material) -> void:
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.55, 0.32, 0.18)
	copper.metallic = 0.85
	copper.roughness = 0.35
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.06, 0.07)
	# The boiler, on two saddles, its firebox low in front.
	var boiler := NothingStations._cyl(self, 1.5, 1.5, 8.0, Vector3(-1.5, 2.1, -3.3), copper, 28)
	boiler.rotation.z = PI * 0.5
	for sx in [-4.2, 1.2]:
		NothingStations._box(self, Vector3(0.5, 0.9, 2.6), Vector3(sx, 0.45, -3.3), iron)
	Solid.box(self, Vector3(8.4, 3.6, 3.2), Vector3(-1.5, 1.8, -3.3))
	_firebox = NothingStations._box(self, Vector3(1.6, 1.1, 0.12), Vector3(-1.5, 1.05, -1.72), NothingStations.glow(Color(1.0, 0.45, 0.12), 0.4))
	# The sight glass: the siphon's head against her 1.1 m.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	NothingStations._cyl(self, 0.16, 0.16, 2.4, Vector3(3.6, 1.7, -2.6), glass, 14)
	_water = NothingStations._cyl(self, 0.11, 0.11, 2.2, Vector3(3.6, 0.6 + 1.1, -2.6), NothingStations.glow(Color(0.35, 0.65, 1.0), 1.4), 12)
	_label("HEAD", 26, Color(0.75, 0.85, 1.0), Vector3(3.6, 3.15, -2.6))
	# Her three interlocks' dials on the back wall, the work board beside them.
	var names := ["PRESSURE · 12 MPa", "HEAD · 1.1 m", "CONDENSATE · 2 g"]
	for i in 3:
		var at := Vector3(-4.8 + i * 3.3, 5.3, -5.05)
		var face := NothingStations._cyl(self, 0.8, 0.8, 0.08, at, dark, 32)
		face.rotation.x = PI * 0.5
		NothingStations._ring(self, 0.82, 0.05, at + Vector3(0, 0, 0.05), copper, Vector3(PI * 0.5, 0, 0))
		var pivot := Node3D.new()
		pivot.position = at + Vector3(0, 0, 0.08)
		add_child(pivot)
		NothingStations._box(pivot, Vector3(0.05, 0.68, 0.03), Vector3(0, 0.3, 0), NothingStations.glow(Color.WHITE, 1.2))
		var l := _label(names[i] + "\n—", 24, Color(0.85, 0.9, 1.0), at + Vector3(0, -1.15, 0.1))
		_dials.append({"needle": pivot, "label": l})
	_work_l = _label("WORK —\nof the card's 6,500,000 μJ", 30, Color("#ffd27a"), Vector3(5.4, 5.7, -5.0))
	NothingStations._box(self, Vector3(3.0, 0.22, 0.05), Vector3(5.4, 4.95, -5.06), dark)
	_work_bar = NothingStations._box(self, Vector3(3.0, 0.2, 0.05), Vector3(5.4, 4.95, -5.02), NothingStations.glow(Color("#ffb347"), 1.6))
	_work_bar.scale.x = 0.001
	# The driver's throttle stand and the stoker's inflow wheel and bypass handle.
	for st in [[-2.6, "THROTTLE"], [2.6, "INFLOW · BYPASS"]]:
		NothingStations._box(self, Vector3(0.7, 1.1, 0.55), Vector3(st[0], 0.55, 1.8), iron)
		Solid.box(self, Vector3(0.7, 1.1, 0.55), Vector3(st[0], 0.55, 1.8))
	_throttle = Node3D.new()
	_throttle.position = Vector3(-2.6, 1.1, 1.8)
	add_child(_throttle)
	NothingStations._box(_throttle, Vector3(0.08, 0.9, 0.08), Vector3(0, 0.45, 0), copper)
	NothingStations._box(_throttle, Vector3(0.22, 0.16, 0.16), Vector3(0, 0.92, 0), NothingStations.glow(Color("#ffb347"), 1.2))
	_wheel_in = Node3D.new()
	_wheel_in.position = Vector3(2.4, 1.45, 1.8)
	add_child(_wheel_in)
	NothingStations._ring(_wheel_in, 0.42, 0.05, Vector3.ZERO, copper, Vector3(PI * 0.5, 0, 0))
	for k in 3:
		var sp := NothingStations._box(_wheel_in, Vector3(0.84, 0.05, 0.05), Vector3.ZERO, copper)
		sp.rotation.z = k * PI / 3.0
	_bypass = Node3D.new()
	_bypass.position = Vector3(3.0, 1.15, 1.8)
	add_child(_bypass)
	NothingStations._box(_bypass, Vector3(0.6, 0.08, 0.08), Vector3(0.3, 0, 0), NothingStations.glow(Color("#ff6a5a"), 1.0))
	_stand_l = _label("THROTTLE —", 16, Color("#ffd27a"), Vector3(-2.6, 2.45, 1.8))
	_stand_r = _label("INFLOW —\nBYPASS —", 16, Color(0.75, 0.9, 1.0), Vector3(2.7, 2.45, 1.8))
	_trip_lamp = OmniLight3D.new()
	_trip_lamp.light_color = Color(1.0, 0.25, 0.15)
	_trip_lamp.light_energy = 0.0
	_trip_lamp.omni_range = 9.0
	_trip_lamp.position = Vector3(0, 6.6, -4.6)
	add_child(_trip_lamp)
	_trip_l = _label("", 26, Color("#ff9a7a"), Vector3(0, 6.75, -5.0))
	var inside := OmniLight3D.new()
	inside.light_color = Color(1.0, 0.75, 0.5)
	inside.light_energy = 3.2
	inside.omni_range = 16.0
	inside.position = Vector3(0, 6.2, 0.5)
	add_child(inside)
	for lx in [-5.0, 5.0]:  # two work lamps over the stations
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.85, 0.65)
		lamp.light_energy = 1.8
		lamp.omni_range = 9.0
		lamp.position = Vector3(lx, 5.2, 2.5)
		add_child(lamp)
		NothingStations._box(self, Vector3(0.4, 0.1, 0.4), Vector3(lx, 5.3, 2.5), NothingStations.glow(Color(1.0, 0.85, 0.65), 1.5))
	# The firebox's grate bars, so its glow reads as a fire behind iron.
	for k in 5:
		NothingStations._box(self, Vector3(0.06, 1.1, 0.06), Vector3(-2.1 + k * 0.3, 1.05, -1.62), iron)


func _label(t: String, size: int, c: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = c
	l.outline_size = 6
	l.position = at
	add_child(l)
	return l


## Draws a run on the machinery (null: the engine at rest).
func show_sim(sim) -> void:
	if sim == null:
		_firebox.material_override = NothingStations.glow(Color(1.0, 0.45, 0.12), 0.4)
		return
	var fr := [float(sim.pressure) / EngineSim.SURGE_KPA, float(sim.head) / EngineSim.OVERFILL_MM, float(sim.condensate) / EngineSim.CONDENSATE_MG]
	var vals := ["%.1f MPa" % (sim.pressure / 1000.0), "%.2f m" % (sim.head / 1000.0), "%.2f g" % (sim.condensate / 1000.0)]
	var names := ["PRESSURE · 12 MPa", "HEAD · 1.1 m", "CONDENSATE · 2 g"]
	for i in 3:
		var f := clampf(float(fr[i]), 0.0, 1.15)
		(_dials[i]["needle"] as Node3D).rotation.z = PI * 0.75 - PI * 1.5 * minf(f, 1.0)
		var l: Label3D = _dials[i]["label"]
		l.text = "%s\n%s" % [names[i], vals[i]]
		l.modulate = Color("#7dffb0") if f < 0.8 else (Color("#ffd27a") if f < 1.0 else Color("#ff6a5a"))
	var fire := 0.35 + 0.65 * clampf(float(sim.pressure) / EngineSim.SURGE_KPA, 0.0, 1.0)
	(_firebox.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.45, 0.12) * (0.4 + 1.2 * fire)
	_water.scale.y = clampf(float(sim.head) / EngineSim.OVERFILL_MM, 0.02, 1.0)
	_water.position.y = 0.6 + 1.1 * _water.scale.y
	_throttle.rotation.x = lerpf(-0.6, 0.6, float(sim.throttle) / 10.0)
	_wheel_in.rotation.z = -float(sim.inflow) * 0.6
	_bypass.rotation.z = -PI * 0.5 if (sim.bypass or sim.clamp_inflow > 0) else 0.0
	_work_l.text = "WORK %s\nof the card's 6,500,000 μJ" % TokenFormat.group(str(sim.score()))
	_work_bar.scale.x = clampf(float(sim.score()) / EngineSim.WORK_GOAL, 0.001, 1.0)
	_work_bar.position.x = 5.4 - 1.5 * (1.0 - _work_bar.scale.x)
	_stand_l.text = "THROTTLE %d%s" % [sim.throttle, " · clamped" if sim.clamp_throttle > 0 else ""]
	_stand_r.text = "INFLOW %d%s\nBYPASS %s" % [sim.inflow, " · clamped" if sim.clamp_inflow > 0 else "", "OPEN" if sim.bypass or sim.clamp_inflow > 0 else "shut"]
	if sim.trips.size() > _trips_seen:
		_trips_seen = sim.trips.size()
		_trip_flash = 1.5
		_trip_l.text = String(sim.trips[-1].what)
	var dw: int = int(sim.work) - _last_work
	_last_work = int(sim.work)
	if dw > 0:
		_boost = maxf(_boost, clampf(float(dw) / 60000.0, 0.0, 1.0))


## Where the camera stands while you run it: inside the door, the boiler, the dials and both stations in view.
func room_view() -> Transform3D:
	var eye := global_transform * Vector3(0.0, 3.3, 4.7)
	var at := global_transform * Vector3(0.0, 2.8, -4.5)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)


## The spot inside where Use runs the engine (world x, z).
func stand_spot() -> Vector2:
	var g := global_transform * STAND
	return Vector2(g.x, g.z)
