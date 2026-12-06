class_name BogPanel
extends HerGamePanel
## Her Cedar Bog, kept (BogKeeper): her three living levels against their health, the season's weather, your three hands.
## W/S pick a hand, A/D set it, Space lets the season run.

var seed := 1
var sim: BogKeeper
var sel := 0


func howto_spec() -> Dictionary:
	return {"title": "Her Cedar Bog", "tag": "her lake's model, by hand", "accent": accent,
		"rules": ["Her Cedar Bog Lake: the sun feeds the plants, the plants the herbivores, the herbivores the carnivores (her model, her coefficients).",
			"Your three hands: the shade over the plants, the grazing and the hunt. Set them, then let the season run. Each season brings its weather.",
			"Keep plants, herbivores and carnivores in health for three years (12 seasons). If one falls to almost nothing, the bog collapses."],
		"controls": [[ControlsHelp.key_of("move_forward") + " " + ControlsHelp.key_of("move_back"), "pick a hand"],
			[ControlsHelp.key_of("move_left") + " " + ControlsHelp.key_of("move_right"), "less / more"],
			[ControlsHelp.key_of("jump"), "let the season run"], [ControlsHelp.key_of("ui_cancel"), "leave"]],
		"verb": "begin the year"}


func _setup() -> void:
	game_id = "bog"
	sim = BogKeeper.new(seed)
	sel = 0
	status.text = "Spring of year 1. Set your hands, then %s." % ControlsHelp.key_of("jump")


func preview_run() -> void:
	for i in 5:
		sim.run_season()
	status.text = "Season %d of %d: %s." % [sim.season, BogKeeper.SEASONS, sim.event]


func _input_game(event: InputEvent) -> void:
	var hands := ["shade", "graze", "hunt"]
	if event.is_action_pressed("move_back"):
		sel = (sel + 1) % 3
	elif event.is_action_pressed("move_forward"):
		sel = (sel + 2) % 3
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		var lo := 0.7 if sel == 0 else 0.6
		var hi := 1.3 if sel == 0 else 1.4
		var v: float = sim.get(hands[sel])
		sim.set(hands[sel], clampf(snappedf(v + (0.1 if event.is_action_pressed("move_right") else -0.1), 0.1), lo, hi))
	elif event.is_action_pressed("jump"):
		sim.run_season()
		status.text = "Season %d of %d: %s. %s" % [sim.season, BogKeeper.SEASONS, sim.event,
			"Collapsed." if sim.collapsed else "%d of 3 in health." % [int(sim.healthy(0)) + int(sim.healthy(1)) + int(sim.healthy(2))]]
		if sim.done():
			finish(sim.score(), "Her bog %s after %d seasons." % ["collapsed" if sim.collapsed else "came through", sim.season])
	else:
		return
	get_viewport().set_input_as_handled()
	view.queue_redraw()


func _draw_view(c: Control) -> void:
	if sim == null:
		return
	var names := ["PLANTS", "HERBIVORES", "CARNIVORES"]
	var tops := [60.0, 2.0, 2.0]
	var cols := [Color("#10b981"), Color("#f472b6"), Color("#ef4444")]
	for j in 3:
		var r := Rect2(60 + j * 170, 40, 110, 280)
		bar(c, r, float(sim.s[j]) / tops[j], cols[j])
		var b0: float = BogKeeper.BANDS[j][0] / tops[j]
		var b1: float = BogKeeper.BANDS[j][1] / tops[j]
		c.draw_rect(Rect2(r.position.x - 8, r.position.y + r.size.y * (1.0 - b1), 6, r.size.y * (b1 - b0)), Color(accent, 0.7))
		text(c, Vector2(r.position.x - 25, 346), names[j], cols[j], DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 160)
		text(c, Vector2(r.position.x - 25, 370), "%.2f cal/cm²" % float(sim.s[j]), Color.WHITE, DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 160)
	var hands := [["SHADE (sun taken)", sim.shade], ["GRAZING", sim.graze], ["HUNT", sim.hunt]]
	for i in 3:
		var y := 40.0 + i * 78.0
		var on := i == sel
		c.draw_rect(Rect2(590, y, 250, 62), Color(accent, 0.2) if on else Color(1, 1, 1, 0.05))
		c.draw_rect(Rect2(590, y, 250, 62), accent if on else Color(1, 1, 1, 0.2), false, 2.0)
		text(c, Vector2(602, y + 25), String(hands[i][0]), Color.WHITE)
		text(c, Vector2(602, y + 50), "× %.1f" % float(hands[i][1]), accent)
	text(c, Vector2(590, 300), "SEASON %d / %d" % [sim.season, BogKeeper.SEASONS], Color.WHITE)
	text(c, Vector2(590, 326), "%d points" % sim.points, accent)
