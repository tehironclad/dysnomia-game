class_name DescentPanel
extends PanelContainer
## At the bottom of her descent (WP 20.6; the rules in Descent): the eight hops as read (each landing's contract, the
## address, ✓ the game's), her six numbers with their swatches, and the strike: Pi (the head block, or typed) against
## your LAU's Rod or Cone, SHA.React(Pi, Theta) read as a CALL, its answer checked against her formula. Nothing is
## signed or sent. "Up to the deck" (or Esc) takes the lift back up. Shown by the Void place, on its panel layer, at the
## right so the shaft stays in view.

signal up
signal strike(which: String, pi: int)

const W := 470.0

var _head: Label
var _hops: Label
var _lights: GridContainer
var _pi: LineEdit
var _out: Label
var _rod: Button
var _cone: Button


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	visible = false
	anchor_left = 1.0  # at the right edge, centred top to bottom: the shaft stays in view on the left
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -W - 24.0
	offset_right = -24.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(W, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "HER DESCENT"
	v.add_child(title)
	_head = _muted(v, "")
	_hops = Label.new()
	_hops.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_hops.custom_minimum_size = Vector2(W - 24.0, 0)
	v.add_child(_hops)
	v.add_child(HSeparator.new())
	_muted(v, "HER SIX NUMBERS · ReactionsLib, fixed at deployment · colours ours (n ÷ her MotzkinPrime as a hue)")
	_lights = GridContainer.new()
	_lights.columns = 2
	_lights.add_theme_constant_override("h_separation", 14)
	v.add_child(_lights)
	v.add_child(HSeparator.new())
	_muted(v, "STRIKE YOUR LAU'S ROD OR CONE · SHA.React(Pi, Theta) as a call, never sent · Theta = her MotzkinPrime")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var pl := Label.new()
	pl.text = "Pi"
	row.add_child(pl)
	_pi = LineEdit.new()
	_pi.custom_minimum_size = Vector2(130, 30)
	_pi.placeholder_text = "the head block"
	row.add_child(_pi)
	_rod = Button.new()
	_rod.text = "Strike the Rod"
	_rod.pressed.connect(func(): _strike("rod"))
	row.add_child(_rod)
	_cone = Button.new()
	_cone.text = "Strike the Cone"
	_cone.pressed.connect(func(): _strike("cone"))
	row.add_child(_cone)
	_out = _muted(v, "")
	var up_b := Button.new()
	up_b.text = "Up to the deck"
	up_b.pressed.connect(func(): up.emit())
	v.add_child(up_b)


func _muted(parent: Node, t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 24.0, 0)
	l.text = t
	parent.add_child(l)
	return l


## The hops as read so far ([] = Descent.parse_hop answers in order) at `block`.
func show_hops(hops: Array, block: int) -> void:
	var n := Descent.reach(hops)
	_head.text = "VOID → %s · one call a hop, all at block %s%s" % [
		" → ".join(Descent.HOPS.map(func(h): return String(h["to"]))), str(block) if block >= 0 else "—",
		"" if n == Descent.HOPS.size() else " · the lift stopped at the first hop with no answer"]
	var t: Array = []
	for k in Descent.HOPS.size():
		var lines := Descent.plaque(k, hops[k] if k < hops.size() else {}, block)
		t.append("%d  %s.%s → %s  %s" % [k + 1, Descent.HOPS[k]["from"], String(Descent.HOPS[k]["call"]), lines[0], lines[1]])
	_hops.text = "\n".join(t)


func show_lights(ns: Array) -> void:
	for c in _lights.get_children():
		c.queue_free()
	var lines := Descent.light_lines(ns)
	for i in Descent.LIGHTS.size():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var sw := ColorRect.new()
		sw.color = Descent.light_color(ns[i] if i < ns.size() else null)
		sw.custom_minimum_size = Vector2(16, 16)
		h.add_child(sw)
		var l := Label.new()
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.text = String(lines[i])
		h.add_child(l)
		_lights.add_child(h)


func set_pi(pi: int) -> void:
	if _pi.text.strip_edges() == "" and pi > 0:
		_pi.placeholder_text = "%d (the head block)" % pi


func show_out(lines: Array) -> void:
	_out.text = "\n".join(lines)


## Strikes allowed (a LAU's Rod and Cone read) or not, with why.
func set_strikable(ok: bool, why: String = "") -> void:
	_rod.disabled = not ok
	_cone.disabled = not ok
	if not ok and why != "":
		_out.text = why


func open() -> void:
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


## Pi as typed (a whole number above 0, at most 2^63 − 1), else -1 (the head block is used).
func typed_pi() -> int:
	var s := _pi.text.strip_edges().replace(",", "")
	return int(s) if s.is_valid_int() and s.length() <= 18 and int(s) > 0 else -1


func _strike(which: String) -> void:
	strike.emit(which, typed_pi())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		up.emit()
