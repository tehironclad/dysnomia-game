class_name BogCasePanel
extends HerGamePanel
## Her combined case at the Bog (WP 17.9, BogCase): her GASP IV loop at the Sun station's console. It opens on her own
## case (STOCK every 0.10 yr, SPRAY at herbivores ↑ 0.60) run by the real Gasp4; you set the time event's DT and the
## state event's threshold, run, read her COLCT/TIMST measures and her GPLOT trace with its event counts, and revise.
## W/S pick the event, A/D change it, Space runs, E puts her case back. Free; nothing is signed or posted.

const LOOP := [["PERFORMANCE", "MEASURES"], ["SYSTEM", "DESCRIPTION"], ["DESIGN", "ALTERNATIVES"], ["ASSESSMENT", "OF ALT."]]
const COLS := [Color("#10b981"), Color("#f472b6"), Color("#ef4444")]
const SCALE := [35.0, 1.0, 1.0]   ## the trace's fixed scales (cal/cm²), so runs compare
const RUN_TICKS := 25            ## the trace draws in 2.5 s

var alt := {"period": 0.10, "threshold": 0.60}
var sel := 0
var stage := 0                   ## which of her four is lit
var result := {}                 ## the last run (BogCase.run)
var hers := {}                   ## her case's run, the ghost on the trace
var tried: Array = []            ## [{label, score}] newest first
var prog := 1.0                  ## how much of the trace is drawn
var run_ticks := RUN_TICKS       ## WP 26.6: the staged case (BogStagePlay) slows the year to watch it on the water


func view_size() -> Vector2:
	return Vector2(880, 430)


func howto_spec() -> Dictionary:
	return {"title": "Combined case", "tag": "the GASP IV loop, on the Cedar Bog", "accent": accent,
		"rules": ["Loop: performance measures → system description → design alternatives → assessment, and round again.",
			"Cedar Bog Lake runs on the real engine (RKF45, GASP IV's step rule). Two events are yours: a time event, STOCK (+0.30 to the plants every DT years), and a state event, SPRAY (plants × 0.90, herbivores × 0.85 when the herbivores rise through your threshold; KROSS finds the crossing by bisection).",
			"Read the measures and the GPLOT trace, then revise. The aim is ours: hold the herbivores within ±0.10 of the balance (0.64) for as much of the year as you can; each SPRAY costs 10."],
		"controls": [[ControlsHelp.key_of("move_forward") + " " + ControlsHelp.key_of("move_back"), "pick the event"],
			[ControlsHelp.key_of("move_left") + " " + ControlsHelp.key_of("move_right"), "change it"],
			[ControlsHelp.key_of("jump"), "run the year"], [ControlsHelp.key_of("interact"), "the case"],
			[ControlsHelp.key_of("ui_cancel"), "leave"]],
		"verb": "run the case"}


func _setup() -> void:
	game_id = "bog_case"
	alt = BogCase.HERS.duplicate()
	sel = 0
	tried = []
	hers = BogCase.run(BogCase.HERS)
	result = {}
	stage = 0
	prog = 0.0
	status.text = "The case first: %s. %s runs it." % [BogCase.label(alt), ControlsHelp.key_of("jump")]


func _begin() -> void:
	super._begin()
	_run()  # her own case, as her proof runs it


func preview_run() -> void:
	alt = {"period": 0.10, "threshold": 0.70}
	_run()
	prog = 1.0
	_done()


func _run() -> void:
	result = BogCase.run(alt)
	prog = 0.0
	stage = 1
	status.text = "Running: %s…" % BogCase.label(alt)


func _done() -> void:
	stage = 3
	var sc := int(result["score"])
	tried.push_front({"label": BogCase.label(alt), "score": sc, "hers": BogCase.is_hers(alt)})
	if tried.size() > 4:
		tried.resize(4)
	var best_line := ""
	if not preview:
		var was := HerGames.best(game_id, best_key)
		if HerGames.record(game_id, best_key, sc):
			best_line = " · a new best" if was >= 0 else " · your first"
		else:
			best_line = " · best %d" % was
	var lines: Array = []
	for t in tried:
		lines.append("%s%s → %d" % ["the case: " if t["hers"] else "", t["label"], int(t["score"])])
	status.text = "Tried: " + "  |  ".join(lines) + best_line


func _tick() -> void:
	if stage == 1 and prog < 1.0:
		prog = minf(1.0, prog + 1.0 / run_ticks)
		if prog >= 1.0:
			_done()


func _input_game(event: InputEvent) -> void:
	if event.is_action_pressed("move_back") or event.is_action_pressed("move_forward"):
		sel = 1 - sel
		stage = 2
	elif event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		var by := 1 if event.is_action_pressed("move_right") else -1
		if sel == 0:
			alt["period"] = BogCase.step(BogCase.PERIODS, float(alt["period"]), by)
		else:
			alt["threshold"] = BogCase.step(BogCase.THRESHOLDS, float(alt["threshold"]), by)
		stage = 2
		status.text = "Your alternative: %s. %s runs the year." % [BogCase.label(alt), ControlsHelp.key_of("jump")]
	elif event.is_action_pressed("interact"):
		alt = BogCase.HERS.duplicate()
		stage = 2
		status.text = "The case again: %s." % BogCase.label(alt)
	elif event.is_action_pressed("jump"):
		if stage != 1:
			_run()
	else:
		return
	get_viewport().set_input_as_handled()
	view.queue_redraw()


func _draw_view(c: Control) -> void:
	_draw_loop(c)
	_draw_trace(c, Rect2(8, 72, 520, 262))
	_draw_alternative(c, Rect2(548, 64, 332, 132))
	_draw_measures(c, Rect2(548, 206, 332, 132))
	_draw_assessment(c, Rect2(0, 352, 880, 78))


## Her loop: four cards, the one this moment belongs to lit.
func _draw_loop(c: Control) -> void:
	var w := 196.0
	for i in 4:
		var r := Rect2(i * (w + 32.0), 0, w, 52)
		var on := i == stage
		c.draw_rect(r, Color(accent, 0.22) if on else Color(1, 1, 1, 0.04))
		c.draw_rect(r, accent if on else Color(1, 1, 1, 0.18), false, 1.5)
		text(c, r.position + Vector2(0, 22), LOOP[i][0], Color.WHITE if on else Color(1, 1, 1, 0.55), DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, w)
		text(c, r.position + Vector2(0, 45), LOOP[i][1], Color.WHITE if on else Color(1, 1, 1, 0.55), DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, w)
		if i < 3:
			var a := Vector2(r.end.x + 6, 26)
			c.draw_line(a, a + Vector2(20, 0), Color(accent, 0.7), 2.0)
			c.draw_colored_polygon(PackedVector2Array([a + Vector2(20, -5), a + Vector2(26, 0), a + Vector2(20, 5)]), Color(accent, 0.7))
	# round again: the line under the cards back to the first
	c.draw_line(Vector2(w * 0.5, 56), Vector2(3 * (w + 32.0) + w * 0.5, 56), Color(accent, 0.25), 1.0)


## Her GPLOT: the three levels against TNOW (fixed scales), the band and threshold on the herbivores, her case's
## herbivores as a ghost, STOCK ticks and SPRAY marks (each where KROSS found it), the GPLOT points as dots.
func _draw_trace(c: Control, r: Rect2) -> void:
	c.draw_rect(r, Color(0, 0, 0, 0.45))
	c.draw_rect(r, Color(1, 1, 1, 0.15), false, 1.0)
	var plot := Rect2(r.position + Vector2(8, 30), r.size - Vector2(16, 66))
	var px := func(t: float) -> float: return plot.position.x + plot.size.x * t / BogCase.HORIZON
	var py := func(j: int, v: float) -> float: return plot.end.y - plot.size.y * clampf(v / SCALE[j], 0.0, 1.0)
	# the band (ours) and the threshold (yours) on the herbivores' scale
	var b0: float = py.call(1, BogCase.BAND[1])
	var b1: float = py.call(1, BogCase.BAND[0])
	c.draw_rect(Rect2(plot.position.x, b0, plot.size.x, b1 - b0), Color(COLS[1], 0.08))
	var th := float(alt["threshold"]) if result.is_empty() else float(result["alt"]["threshold"])
	if th > 0.0:
		var ty: float = py.call(1, th)
		var x := plot.position.x
		while x < plot.end.x:
			c.draw_line(Vector2(x, ty), Vector2(minf(x + 6, plot.end.x), ty), Color(COLS[1], 0.6), 1.0)
			x += 11
	for g in 5:
		var gx := plot.position.x + plot.size.x * g / 4.0
		c.draw_line(Vector2(gx, plot.position.y), Vector2(gx, plot.end.y), Color(1, 1, 1, 0.06), 1.0)
	c.draw_line(Vector2(plot.position.x, plot.end.y), plot.end, Color(1, 1, 1, 0.35), 1.0)
	# her case's herbivores, faint
	if not hers.is_empty():
		var ghost := PackedVector2Array()
		for s in hers["samples"]:
			ghost.append(Vector2(px.call(float(s["t"])), py.call(1, float(s["y"][1]))))
		if ghost.size() > 1:
			c.draw_polyline(ghost, Color(1, 1, 1, 0.18), 1.0, true)
	if result.is_empty():
		return
	var tnow := prog * BogCase.HORIZON
	for j in 3:
		var pts := PackedVector2Array()
		for s in result["samples"]:
			if float(s["t"]) > tnow + 1e-9:
				break
			pts.append(Vector2(px.call(float(s["t"])), py.call(j, float(s["y"][j]))))
		if pts.size() > 1:
			c.draw_polyline(pts, COLS[j], 2.0, true)
		for g in result["gplot"]:
			if float(g["t"]) <= tnow + 1e-9:
				c.draw_circle(Vector2(px.call(float(g["t"])), py.call(j, float(g["y"][j]))), 2.2, Color(COLS[j], 0.9))
	for e in result["events"]:
		var et := float(e["t"])
		if et > tnow + 1e-9:
			continue
		var ex: float = px.call(et)
		if String(e["name"]) == "STOCK":
			c.draw_line(Vector2(ex, plot.end.y), Vector2(ex, plot.end.y + 8), Color("#67e8f9"), 2.0)
		else:
			var ey: float = py.call(1, float(e["y"][1]) / BogCase.SPRAY_HERBS)  # where it crossed, before the spray
			c.draw_arc(Vector2(ex, ey), 4.0, 0, TAU, 12, Color("#ff5a5a"), 1.5, true)
			c.draw_colored_polygon(PackedVector2Array([Vector2(ex, plot.end.y + 2), Vector2(ex - 5, plot.end.y + 11),
				Vector2(ex + 5, plot.end.y + 11)]), Color("#ff5a5a"))
	var m: Dictionary = result["measures"]
	var leg := ["SS1(max=%.1f)" % float(m["max"][0]), "SS2(max=%.2f)" % float(m["max"][1]), "SS3(max=%.2f)" % float(m["max"][2])]
	for j in 3:
		text(c, r.position + Vector2(8 + j * 172, 22), leg[j], COLS[j], DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_LEFT, 170)
	text(c, Vector2(plot.position.x, r.end.y - 4), "TNOW %.2f yr  ▲ SPRAY  | STOCK  • GPLOT" % tnow, Color(1, 1, 1, 0.6))


func _draw_alternative(c: Control, r: Rect2) -> void:
	var rows := [["TIME EVENT · STOCK +0.30", "every %.2f yr" % float(alt["period"]) if float(alt["period"]) > 0.0 else "off"],
		["STATE EVENT · SPRAY (KROSS)", "herbivores ↑ %.2f" % float(alt["threshold"]) if float(alt["threshold"]) > 0.0 else "off"]]
	for i in 2:
		var rr := Rect2(r.position.x, r.position.y + i * 66, r.size.x, 58)
		var on := i == sel
		c.draw_rect(rr, Color(accent, 0.2) if on else Color(1, 1, 1, 0.05))
		c.draw_rect(rr, accent if on else Color(1, 1, 1, 0.2), false, 1.5)
		text(c, rr.position + Vector2(10, 22), String(rows[i][0]), Color(1, 1, 1, 0.75))
		text(c, rr.position + Vector2(10, 48), "◂ %s ▸" % String(rows[i][1]), accent if on else Color.WHITE)


## Her COLCT/TIMST: means over time, the most; the counts.
func _draw_measures(c: Control, r: Rect2) -> void:
	c.draw_rect(r, Color(0, 0, 0, 0.35))
	if result.is_empty() or prog < 1.0:
		text(c, r.position + Vector2(10, 24), "measures after the run", Color(1, 1, 1, 0.5))
		return
	var m: Dictionary = result["measures"]
	text(c, r.position + Vector2(10, 22), "TIMST     mean    max", Color(1, 1, 1, 0.6))
	var nm := ["plants", "herbs ", "carns "]
	for j in 3:
		var fmt := "%s  %6.2f  %6.2f" if j > 0 else "%s  %6.1f  %6.1f"
		text(c, r.position + Vector2(10, 46 + j * 22), fmt % [nm[j], float(m["mean"][j]), float(m["max"][j])], COLS[j])
	text(c, r.position + Vector2(10, 46 + 3 * 22 - 2), "STOCK %d  SPRAY %d  KROSS %d" % [int(m["STOCK"]), int(m["SPRAY"]), int(m["KROSS"])], Color.WHITE)
	text(c, r.position + Vector2(10, 46 + 4 * 22 - 4), "BISECT %d RKF45 %d GPLOT %d" % [int(m["BISECT"]), int(m["RKF45_STEPS"]), int(m["GPLOT_PTS"])], Color(1, 1, 1, 0.8))


## The assessment (ours) and her slide's counts for comparison.
func _draw_assessment(c: Control, r: Rect2) -> void:
	if result.is_empty() or prog < 1.0:
		text(c, r.position + Vector2(8, 24), "ASSESSMENT (ours): herbivores within ±0.10 of the balance 0.64, less 10 a SPRAY", Color(1, 1, 1, 0.55))
	else:
		var m: Dictionary = result["measures"]
		var her := int(hers.get("score", 0))
		text(c, r.position + Vector2(8, 24), "ASSESSMENT (ours): herbivores at the balance ±0.10 for %d%% of the year − %d × 10 = %d   (the case %d)" % [
			int(round(100.0 * float(m["in_band"]))), int(m["SPRAY"]), int(result["score"]), her], accent)
	var hs: Dictionary = BogCase.HER_SLIDE
	text(c, r.position + Vector2(8, 52), "The proof's panel 9 showed STOCK %d · REPLEN %d · SPRAY %d · KROSS %d · GPLOT %d · RKF45 %d" % [
		int(hs["STOCK"]), int(hs["REPLEN"]), int(hs["SPRAY"]), int(hs["KROSS"]), int(hs["GPLOT_PTS"]), int(hs["RKF45_STEPS"])], Color(1, 1, 1, 0.45))
