class_name SealPanel
extends Control
## The seal up close (WP 9.4): nine symbols round an ouroboros and the inscription. Press 1–9 (or
## click a symbol) to press it in; three in, and the seal either opens or jams and resets.
## Esc closes. Local only: nothing is read from or written to the chain.

signal closed
signal opened_seal

const RING_R := 118.0
const SLOT_R := 26.0
const JAM_TIME := 1.1

var seal: Dictionary = {}
var reveal := ""  ## what the open seal shows
var picks: Array = []
var state := "wait"  ## wait | jam | open
var _jam_t := 0.0
var _t := 0.0


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func open_seal(p_seal: Dictionary, p_reveal: String) -> void:
	seal = p_seal
	reveal = p_reveal
	picks = []
	state = "wait"
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if is_inside_tree():
		grab_focus()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## Press slot i in (or out again, before the third). Pure on the panel's own state.
func press(i: int) -> void:
	if state != "wait" or i < 0 or i >= SealPuzzle.SLOTS:
		return
	if picks.has(i):
		picks.erase(i)
	else:
		picks.append(i)
	var v := SealPuzzle.judge(seal, picks)
	if v == "open":
		state = "open"
		opened_seal.emit()
	elif v == "jam":
		state = "jam"
		_jam_t = JAM_TIME
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if state == "jam":
		_jam_t -= delta
		if _jam_t <= 0.0:
			state = "wait"
			picks = []
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in SealPuzzle.SLOTS:
			if event.position.distance_to(_slot_pos(i)) < SLOT_R:
				press(i)
				accept_event()
				return


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			get_viewport().set_input_as_handled()
			press(k - KEY_1)


func _centre() -> Vector2:
	return size * 0.5 + Vector2(0, -20)


func _slot_pos(i: int) -> Vector2:
	var a := -PI * 0.5 + TAU * i / SealPuzzle.SLOTS
	var shake := Vector2(sin(_t * 70.0) * 4.0, 0) if state == "jam" else Vector2.ZERO
	return _centre() + Vector2(cos(a), sin(a)) * RING_R + shake


func _draw() -> void:
	if seal.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.008, 0.02, 0.88))
	var c := _centre()
	var gold := Color("#ffd36b")
	var ice := Color("#7fe9ff")
	var mag := Color("#ff4fd8")
	var font := ThemeDB.fallback_font
	# The ouroboros: a ring that swallows its own tail (a head wedge at the top).
	var ring_c := gold if state == "open" else (mag if state == "jam" else Color("#9d8cff"))
	draw_arc(c, RING_R - 44, 0, TAU, 96, Color(ring_c, 0.25), 9.0, true)
	draw_arc(c, RING_R - 44, -PI * 0.5 + 0.25, TAU - PI * 0.5 - 0.05, 96, ring_c, 3.0, true)
	var head := c + Vector2(0, -(RING_R - 44))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-10, -7), head + Vector2(12, 0), head + Vector2(-10, 7)]), ring_c)
	for i in SealPuzzle.SLOTS:
		var p := _slot_pos(i)
		var on := picks.has(i)
		var col := gold if state == "open" and on else (mag if state == "jam" and on else (ice if on else Color(0.8, 0.82, 0.95)))
		draw_circle(p, SLOT_R, Color(0.03, 0.03, 0.06))
		draw_arc(p, SLOT_R, 0, TAU, 40, Color(col, 0.9 if on else 0.4), 2.0 if on else 1.0, true)
		_glyph(p, int(seal["counts"][i]), col)
		draw_string(font, p + Vector2(-6, SLOT_R + 22), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, DeepFieldTheme.FS_MIN, DeepFieldTheme.MUTED)
	var y := c.y + RING_R + 64  # type from the house scale, never under FS_MIN (the Phase 9 review found 11–18 px)
	draw_string(font, Vector2(0, y), String(seal["riddle"]["text"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, DeepFieldTheme.FS_LEAD, Color(0.92, 0.9, 1.0))
	var sub := "1–9 or click: press a symbol in · three in, and it opens or jams · Esc: step back"
	if state == "jam":
		sub = "It jams. The symbols slide back out."
	elif state == "open":
		sub = reveal
	draw_string(font, Vector2(0, y + 34), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, DeepFieldTheme.FS_CAPTION, gold if state == "open" else (mag if state == "jam" else DeepFieldTheme.MUTED))
	draw_string(font, Vector2(0, y + 62), "A puzzle of this place, not chain data.", HORIZONTAL_ALIGNMENT_CENTER, size.x, DeepFieldTheme.FS_MIN, DeepFieldTheme.MUTED)


## An original glyph: k marks in a ring (a dot for 1), with a centre stroke turned by k.
func _glyph(p: Vector2, k: int, col: Color) -> void:
	if k == 1:
		draw_circle(p, 4.0, col)
		return
	for j in k:
		var a := -PI * 0.5 + TAU * j / k
		var q := p + Vector2(cos(a), sin(a)) * 13.0
		draw_line(q, q + Vector2(cos(a), sin(a)) * 6.0, col, 2.0, true)
	var a0 := PI * k / 9.0
	draw_line(p - Vector2(cos(a0), sin(a0)) * 6.0, p + Vector2(cos(a0), sin(a0)) * 6.0, Color(col, 0.6), 1.5, true)
