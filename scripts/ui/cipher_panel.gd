class_name CipherPanel
extends PanelContainer
## The room cipher's screen (WP 9.12): the ciphertext, the clue, three candidate exponents (1–3) and
## what each reads as. A puzzle, not privacy. Esc steps away. Nothing is posted or written on chain.

signal closed

var puzzle: Dictionary = {}
var tried := -1
var solved := false
var _text: RichTextLabel


func _init() -> void:
	visible = false
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.95
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_CENTER)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(640, 0)
	add_child(_text)


func open_for(q: Dictionary) -> void:
	puzzle = RoomCipher.puzzle_for(q)
	tried = -1
	solved = false
	visible = true
	_show()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func is_open() -> bool:
	return visible


func guess(i: int) -> void:
	if i < 0 or i > 2 or puzzle.is_empty():
		return
	tried = i
	solved = i == int(puzzle["answer"])
	_show()


func text() -> String:
	return _text.text


func _show() -> void:
	var p := puzzle
	var t := "[b]THE ROOM CIPHER[/b]   [color=#8e97a9]a decode puzzle · one modpow + one XOR per 256-bit block[/color]\n\n"
	t += "[code]%s[/code]\n\n" % String(p["cipher"]).to_upper()
	t += "base [b]%d[/b] · modulus the Motzkin prime · %s\n" % [p["base"], p["source"]]
	for i in 3:
		t += "  %d  exponent %d\n" % [i + 1, p["options"][i]]
	if tried >= 0:
		var read := RoomCipher.read_with(p, int(p["options"][tried]))
		t += "\n%s\n[code]%s[/code]\n" % ["[color=#64e3a8]It reads:[/color]" if solved else "[color=#ff8fa0]Noise:[/color]", read]
	t += "\n[color=#8e97a9]This is a puzzle, not privacy: anyone can decode it. Nothing here is posted to the room or written on chain.\n1–3 try an exponent · Esc step away[/color]"
	_text.text = t


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		get_viewport().set_input_as_handled()
		guess(event.keycode - KEY_1)
