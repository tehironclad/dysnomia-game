class_name MoniacPanel
extends HerGamePanel
## Her MONIAC's valves (MoniacPuzzle): her six chambers as glass columns with her heads marked, the four valves below.
## A/D pick a valve, W/S open or close it.

var seed := 1
var sim: MoniacPuzzle
var sel := 0


func howto_spec() -> Dictionary:
	return {"title": "MONIAC", "tag": "the chambers under the Antikythera", "accent": accent,
		"rules": ["All the water starts in the Income Reservoir Y. Bring every chamber to the head (the bright mark): Y 600 mm, C 450, S 150, I 150, G 100, T 100.",
			"Four valves: the savings rate and the tax rate out of Y, the interest throttle from S into I, the spending tap from T into G. C, I and G flow back into Y.",
			"Shocks come (a run on savings, a tax cut, a spree): hold the balance through them. Score: the seconds every chamber is within 12 % of the head.",
			"Bill Phillips built the first MONIAC in 1949, a hydraulic computer of the UK economy: water stands for money."],
		"controls": [[ControlsHelp.key_of("move_left") + " " + ControlsHelp.key_of("move_right"), "pick a valve"],
			[ControlsHelp.key_of("move_forward") + " " + ControlsHelp.key_of("move_back"), "open / close it"], [ControlsHelp.key_of("ui_cancel"), "leave"]],
		"verb": "open the header"}


func _setup() -> void:
	game_id = "moniac"
	sim = MoniacPuzzle.new(seed)
	sel = 0


func preview_run() -> void:
	sim.valve = MoniacPuzzle.SOLUTION.duplicate()
	for i in 420:
		if i % 5 == 0:
			for v in 4:
				sim.turn(v, sim.steady_want(v) - sim.valve[v])
		_tick()
	sel = 2


func _input_game(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		sel = (sel + 3) % 4
	elif event.is_action_pressed("move_right"):
		sel = (sel + 1) % 4
	elif event.is_action_pressed("move_forward"):
		sim.turn(sel, 1)
	elif event.is_action_pressed("move_back"):
		sim.turn(sel, -1)
	else:
		return
	get_viewport().set_input_as_handled()


func _tick() -> void:
	sim.step()
	status.text = "%d s left · held at the balance %d s%s%s" % [(MoniacPuzzle.TICKS - sim.t) / 10, sim.held / 10,
		" · BALANCED" if sim.balanced() else "", (" · " + sim.last_shock) if sim.last_shock != "" else ""]
	if sim.done():
		finish(sim.score(), "The MONIAC held its balance for %d s of 120." % (sim.held / 10))


func _draw_view(c: Control) -> void:
	if sim == null:
		return
	var x := 40.0
	for k in MoniacPuzzle.ORDER:
		var head: float = MoniacPuzzle.HEADS[k]
		var top := 1000.0 if k == "Y" else (700.0 if k == "C" else 300.0)
		var r := Rect2(x, 40, 90, 260)
		var ok := absf(float(sim.lv[k]) - head) <= head * MoniacPuzzle.BAND
		bar(c, r, float(sim.lv[k]) / top, Color("#5fd3ff") if not ok else Color("#7dffb0"))
		var hy := r.position.y + r.size.y * (1.0 - head / top)
		c.draw_line(Vector2(r.position.x - 6, hy), Vector2(r.end.x + 6, hy), accent, 3.0)
		text(c, Vector2(x, 322), k, accent, 22, HORIZONTAL_ALIGNMENT_CENTER, 90)
		text(c, Vector2(x - 22, 346), "%d / %d" % [int(sim.lv[k]), int(head)], Color.WHITE, DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 134)
		x += 135.0
	text(c, Vector2(40, 22), "Each chamber's head in mm, against the mark", Color(0.7, 0.75, 0.85))
	var vx := 30.0
	for i in 4:
		var on := i == sel
		var top2: int = MoniacPuzzle.VALVES[i][1]
		c.draw_rect(Rect2(vx, 370, 196, 42), Color(accent, 0.25) if on else Color(1, 1, 1, 0.05))
		c.draw_rect(Rect2(vx, 370, 196, 42), accent if on else Color(1, 1, 1, 0.2), false, 2.0)
		text(c, Vector2(vx + 10, 398), "%s  %d/%d" % [String(MoniacPuzzle.VALVES[i][0]).to_upper(), sim.valve[i], top2], Color.WHITE)
		vx += 204.0
