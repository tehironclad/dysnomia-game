class_name LauMintsLayer
extends CanvasLayer
## Basilica and DO (LauMintsPanel, LEARNINGS §103) as an overlay of its own (LauMintsLayer.open): the panel in a
## dark glass card with a Close button. `closed(score)` as HerGamePanel's.

signal closed(score: int)

var panel: LauMintsPanel


func _init() -> void:
	layer = 97
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#ffd27a"))
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	panel = LauMintsPanel.new()
	v.add_child(panel)
	var b := Button.new()
	b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(close)
	v.add_child(b)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit(0)
	Session.refresh()
	queue_free()


## Opens the overlay on the tree's root (the pack, the identity card).
static func open(host: Node) -> LauMintsLayer:
	var layer := LauMintsLayer.new()
	host.get_tree().root.add_child(layer)
	return layer
