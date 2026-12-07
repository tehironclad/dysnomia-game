class_name HerDesk
extends CanvasLayer
## The card at her places where the real moves are made (2026-12-06, the owner: "reinforce getting power tokens, and
## AFFECTION, and increasing Hypobar and Epibar … fun ways … that coincide with Maria's files and games"): her furnace at
## the engine house (FurnaceDesk), her Court's bears (CourtDesk). Facts at the top, each read from the chain with its block
## ("—" when unread, never a guess); then the moves, each one a button that opens the move's own flow (simulate → sign →
## receipt → re-read, never written from here); a status line. Esc leaves. `closed(score)` matches HerGamePanel's, so
## HerGameSpots and the places pause the player the same way.

signal closed(score: int)

var title := ""
var accent := Color("#ffd27a")
var facts: VBoxContainer
var moves: GridContainer   ## two columns of moves, so a long desk still fits a 720-line screen
var status: Label
var _panel: PanelContainer


func _ready() -> void:
	layer = 46
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(accent)
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(880, 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var t := Label.new()
	t.theme_type_variation = "DisplayLabel"
	t.text = title
	t.add_theme_color_override("font_color", accent)
	v.add_child(t)
	facts = VBoxContainer.new()
	facts.add_theme_constant_override("separation", 4)
	v.add_child(facts)
	v.add_child(HSeparator.new())
	moves = GridContainer.new()
	moves.columns = 2
	moves.add_theme_constant_override("h_separation", 10)
	moves.add_theme_constant_override("v_separation", 8)
	v.add_child(moves)
	status = Label.new()
	status.theme_type_variation = "MutedLabel"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(830, 0)
	v.add_child(status)
	var hint := Label.new()
	hint.theme_type_variation = "MutedLabel"
	hint.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	hint.text = "%s to leave" % ControlsHelp.key_of("ui_cancel")
	v.add_child(hint)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_fill()


## Overridden: the facts and the moves (and again whenever what they read changes).
func _fill() -> void:
	pass


## Re-draws the card (after a read lands).
func refill() -> void:
	for c in facts.get_children():
		c.queue_free()
	for c in moves.get_children():
		c.queue_free()
	_fill()


## One fact line (`lead` lines are brighter).
func fact(text: String, lead := false, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(830, 0)
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY if lead else DeepFieldTheme.FS_SMALL)
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	elif not lead:
		l.theme_type_variation = "MutedLabel"
	facts.add_child(l)
	return l


## One move: a wide button, its name and a line of what it does; disabled moves say why in `sub`.
func move(label: String, sub: String, call: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = "%s\n%s" % [label, sub]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(410, 84)
	b.size_flags_vertical = Control.SIZE_FILL
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	b.disabled = not enabled
	if enabled:
		b.pressed.connect(call)
	moves.add_child(b)
	return b


func say(text: String, color := Color(0.75, 0.8, 0.9)) -> void:
	status.text = text
	status.add_theme_color_override("font_color", color)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit(0)
	queue_free()


## The amount as tokens, or "—" when unread.
static func tokens_or_dash(wei: PackedInt64Array, read: bool) -> String:
	return TokenFormat.wei_to_tokens(wei) if read else "—"
