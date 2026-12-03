class_name FictionPanel
extends PanelContainer
## The Void terminal's screen (WP 9.8): the seven scenes of VoidFiction, one at a time.
## 1 look closer · 2 outward · 3 inward · Esc step away.

signal closed

var scene := 0
var looked := false
var _text: RichTextLabel


func _init() -> void:
	visible = false
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.94
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(620, 0)
	set_anchors_preset(Control.PRESET_CENTER)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(600, 0)
	add_child(_text)


func open_at(i: int = 0) -> void:
	scene = clampi(i, 0, VoidFiction.SCENES.size() - 1)
	looked = false
	visible = true
	_show()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func is_open() -> bool:
	return visible


func choose(c: int) -> void:
	if c == 1:
		looked = true
	else:
		scene = VoidFiction.next(scene, c)
		looked = false
	_show()


func text() -> String:
	return _text.text


func _show() -> void:
	_text.text = VoidFiction.page(scene, looked)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		get_viewport().set_input_as_handled()
		choose(event.keycode - KEY_1 + 1)
