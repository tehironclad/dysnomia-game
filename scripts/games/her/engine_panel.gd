class_name EnginePanel
extends HerGamePanel
## Her engine house's control desk (EngineSim): her engine's gauges (pressure against her 12 MPa relief, the siphon's
## head against her 1.1 m, condensate against her 2 g), the work delivered against her card's 6,500,000 μJ, the shaft's
## load, the trips as they happen. W/S the throttle, A/D the inflow valve, Space the bypass.

var engine_i := 0
var seed := 1
var sim: EngineSim


func howto_spec() -> Dictionary:
	var e: Dictionary = EngineSim.ENGINES[engine_i]
	return {"title": "Her engine house", "tag": "%s (%s)" % [e.name, e.material], "accent": accent,
		"rules": ["Run her %s for 60 seconds and deliver her card's Work: 6,500,000 μJ." % e.name,
			"The throttle turns pressure into work, and boils the siphon down; the inflow valve feeds it.",
			"Throttling builds condensate: open the bypass to blow it down before her 2 g (it bleeds a little pressure and water).",
			"Her interlocks trip at 12 MPa (the relief clamps your throttle) and at 1.1 m of head or 2 g of condensate (the inflow clamps). Let the boiler run dry and it arcs: her Tare Breach ends the run."],
		"controls": [[ControlsHelp.key_of("move_forward") + " " + ControlsHelp.key_of("move_back"), "throttle up / down"],
			[ControlsHelp.key_of("move_left") + " " + ControlsHelp.key_of("move_right"), "inflow valve shut / open"],
			[ControlsHelp.key_of("jump"), "bypass open / shut"], [ControlsHelp.key_of("ui_cancel"), "leave"]],
		"verb": "fire it up"}


func _setup() -> void:
	game_id = "engine"
	sim = EngineSim.new(engine_i, seed)
	status.text = "%s · %s · %s" % [sim.engine.name, sim.engine.material, sim.engine.formula]


func preview_run() -> void:
	for i in 240:  # the steady hand the tests play
		sim.throttle = 7 if sim.pressure > 6000 else (5 if sim.pressure > 3000 else 3)
		sim.inflow = clampi(5 + (700 - sim.head) / 60, 0, 10)
		sim.bypass = sim.condensate > 1500
		_tick()


func _input_game(event: InputEvent) -> void:
	if event.is_action_pressed("move_forward"):
		sim.throttle = mini(10, sim.throttle + 1)
	elif event.is_action_pressed("move_back"):
		sim.throttle = maxi(0, sim.throttle - 1)
	elif event.is_action_pressed("move_right"):
		sim.inflow = mini(10, sim.inflow + 1)
	elif event.is_action_pressed("move_left"):
		sim.inflow = maxi(0, sim.inflow - 1)
	elif event.is_action_pressed("jump"):
		sim.bypass = not sim.bypass
	else:
		return
	get_viewport().set_input_as_handled()


func _tick() -> void:
	sim.step()
	var last := String(sim.trips[-1].what) if not sim.trips.is_empty() else "running"
	status.text = "%s · %d s left · %s" % [sim.engine.name, (EngineSim.TICKS - sim.t) / 10, last]
	if sim.done():
		var words := "Her %s delivered %s μJ of her card's 6,500,000 · %s" % [sim.engine.name, TokenFormat.group(str(sim.score())),
			"★".repeat(sim.stars()) + "☆".repeat(3 - sim.stars())]
		if sim.breached:
			words += " · her Tare Breach halved it"
		finish(sim.score(), words)


func _draw_view(c: Control) -> void:
	if sim == null:
		return
	var low := Color(0.7, 0.75, 0.85)
	text(c, Vector2(30, 34), "%s · %s" % [String(sim.engine.name).to_upper(), sim.engine.material], accent)
	# The boiler and its firebox (the fire follows the pressure; the water is the siphon's head).
	var boiler := Rect2(30, 58, 220, 236)
	c.draw_rect(boiler, Color(0.12, 0.09, 0.08))
	var water := clampf(float(sim.head) / EngineSim.OVERFILL_MM, 0.0, 1.0)
	c.draw_rect(Rect2(40, 68 + 160 * (1.0 - water), 200, 160 * water), Color(0.3, 0.55, 0.9, 0.35))
	var fire := 0.35 + 0.65 * clampf(float(sim.pressure) / EngineSim.SURGE_KPA, 0.0, 1.0)
	c.draw_rect(Rect2(50, 240, 180, 44), Color(1.0, 0.45 * fire + 0.2, 0.1, 0.4 + 0.5 * fire))
	c.draw_rect(boiler, Color(accent, 0.5), false, 2.0)
	# Her three gauges.
	_gauge(c, Vector2(375, 120), "PRESSURE", float(sim.pressure) / EngineSim.SURGE_KPA, "%.1f / 12 MPa" % (sim.pressure / 1000.0))
	_gauge(c, Vector2(565, 120), "HEAD", float(sim.head) / EngineSim.OVERFILL_MM, "%.2f / 1.1 m" % (sim.head / 1000.0))
	_gauge(c, Vector2(755, 120), "CONDENSATE", float(sim.condensate) / EngineSim.CONDENSATE_MG, "%.1f / 2 g" % (sim.condensate / 1000.0))
	# Work against her card.
	text(c, Vector2(290, 262), "WORK %s of her 6,500,000 μJ" % TokenFormat.group(str(sim.score())), Color.WHITE)
	c.draw_rect(Rect2(290, 272, 540, 22), Color(1, 1, 1, 0.06))
	c.draw_rect(Rect2(290, 272, 540 * clampf(float(sim.score()) / EngineSim.WORK_GOAL, 0.0, 1.0), 22), accent)
	c.draw_rect(Rect2(290, 272, 540, 22), Color(accent, 0.6), false, 1.5)
	# The controls as they stand, then the last trips.
	text(c, Vector2(30, 332), "THROTTLE %d%s · INFLOW %d%s · BYPASS %s · LOAD %d %%" % [sim.throttle,
		" clamped" if sim.clamp_throttle > 0 else "", sim.inflow, " clamped" if sim.clamp_inflow > 0 else "",
		"OPEN" if sim.bypass or sim.clamp_inflow > 0 else "shut", sim.load_now()], Color(0.85, 0.9, 1.0))
	var y := 360.0
	if sim.trips.is_empty():
		text(c, Vector2(30, y), "No interlock has tripped.", low)
	for tr in sim.trips.slice(maxi(0, sim.trips.size() - 3)):
		text(c, Vector2(30, y), "%.1f s  %s" % [int(tr.t) / 10.0, tr.what], Color("#ff9a7a"))
		y += 24.0


func _gauge(c: Control, at: Vector2, label: String, frac: float, value: String) -> void:
	var r := 56.0
	c.draw_arc(at, r, PI * 0.75, PI * 2.25, 48, Color(1, 1, 1, 0.12), 8.0)
	var f := clampf(frac, 0.0, 1.15)
	var col := Color("#7dffb0") if f < 0.8 else (Color("#ffd27a") if f < 1.0 else Color("#ff6a5a"))
	c.draw_arc(at, r, PI * 0.75, PI * 0.75 + PI * 1.5 * minf(f, 1.0), 48, col, 8.0)
	var a := PI * 0.75 + PI * 1.5 * minf(f, 1.0)
	c.draw_line(at, at + Vector2(cos(a), sin(a)) * (r - 12.0), Color.WHITE, 2.0)
	text(c, at + Vector2(-90, r + 18), label, Color(0.7, 0.75, 0.85), DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 180)
	text(c, at + Vector2(-90, r + 42), value, Color.WHITE, DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 180)
