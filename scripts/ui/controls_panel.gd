class_name ControlsPanel
extends PanelContainer
## Settings → "Controls…": every action F1 lists with its key; click Change,
## press a key (Esc cancels); Reset all goes back to the project's keys. Keys
## are saved at once (KeyMap) and every hint follows the InputMap.

var _rows := {}     ## action → the key chip label
var _listening := ""
var _note: Label
var _list: VBoxContainer


func _ready() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.97
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(640, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", 20)
	title.text = "CONTROLS"
	col.add_child(title)
	_note = Label.new()
	_note.theme_type_variation = "MutedLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(600, 0)
	_note.text = "Click Change, then press the key you want (Esc keeps the old one). Mouse and gamepad bindings stay. Saved at once; every hint in the game follows."
	col.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(600, 440)
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_fill()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var reset := Button.new()
	reset.text = "Reset all"
	reset.pressed.connect(func():
		KeyMap.reset()
		_listening = ""
		_fill()
		_say("Back to the game's own keys."))
	row.add_child(reset)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): visible = false)
	row.add_child(close)


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var conflicts := KeyMap.conflicts(KeyMap.load_overrides(), KeyMap.defaults())
	for a in ControlsHelp.ACTIONS:
		var action := String(a[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)
		var words := Label.new()
		words.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		words.text = String(a[1]).split(" (")[0].split(":")[0]
		words.custom_minimum_size = Vector2(330, 0)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.tooltip_text = String(a[1])
		words.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(words)
		var chip := DeepFieldTheme.key_chip(KeyMap.label(action))
		chip.custom_minimum_size = Vector2(90, 0)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if conflicts.has(action):
			chip.add_theme_color_override("font_color", Color("#7a1f1f"))
			chip.tooltip_text = "Also: " + ", ".join(conflicts[action])
		row.add_child(chip)
		_rows[action] = chip
		var b := Button.new()
		b.text = "Change"
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		b.pressed.connect(_listen.bind(action))
		row.add_child(b)


func _listen(action: String) -> void:
	_listening = action
	if _rows.has(action):
		(_rows[action] as Label).text = "press a key…"
	_say("Press the key for \"%s\" (Esc keeps %s)." % [action.replace("_", " "), KeyMap.label(action)])


func _say(t: String) -> void:
	_note.text = t


func _unhandled_input(event: InputEvent) -> void:
	if _listening == "" or not visible:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var action := _listening
	_listening = ""
	if code == KEY_ESCAPE:
		_fill()
		_say("Kept %s for \"%s\"." % [KeyMap.label(action), action.replace("_", " ")])
		return
	KeyMap.set_key(action, code)
	_fill()
	_say("\"%s\" is now %s." % [action.replace("_", " "), KeyMap.label(action)])
