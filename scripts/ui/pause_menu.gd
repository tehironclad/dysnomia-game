class_name PauseMenu
extends PanelContainer
## Esc with nothing open: the menu (2026-11-29). One place for the things a
## newcomer looks for: resume, controls, the guide, settings, the Field, the
## front door, quit. Each row names its key, so the menu teaches the shortcuts.
## The host disables the player and shows the mouse while it is open; `rows`
## is what the host offers (a place offers "leave", a territory "field").

signal resumed
signal picked(action: String)

const ROWS := {
	"resume": ["Resume", "ui_cancel"],
	"leave": ["Leave (back outside)", "interact"],
	"games": ["Games: every game in the town", ""],
	"controls": ["Controls", "controls_help"],
	"guide": ["Guide: the acts and money", "guide"],
	"settings": ["Settings", "settings"],
	"field": ["The Field: every territory", "open_field"],
	"tour": ["Show me around (the first landing)", ""],
	"you": ["You: identity, holdings, your look", ""],
	"photo": ["Photo mode", "photo_mode"],
	"photos": ["Open the photos folder", ""],
	"front_door": ["Front door", ""],
	"quit": ["Quit the game", ""],
}

var _title: Label
var _sub: Label
var _buttons: Dictionary = {}
var _first: Button


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.94
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	add_theme_stylebox_override("panel", sb)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(380, 0)
	visible = false


## Builds the rows the host offers, in this order.
func build(rows: Array) -> void:
	for c in get_children():
		c.queue_free()
	_buttons.clear()
	_first = null
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.text = "PAUSED"
	col.add_child(_title)
	_sub = Label.new()
	_sub.theme_type_variation = "MutedLabel"
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_sub)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	col.add_child(sp)
	for r in rows:
		if not ROWS.has(r):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var b := Button.new()
		b.text = String(ROWS[r][0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
		b.pressed.connect(_on_pick.bind(r))
		row.add_child(b)
		var action := String(ROWS[r][1])
		if action != "":
			var k := DeepFieldTheme.key_chip(_key_for(action))
			k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(k)
		_buttons[r] = b
		if _first == null:
			_first = b
	var pad := Label.new()
	pad.theme_type_variation = "MutedLabel"
	pad.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	pad.text = "Gamepad: left stick move · right stick look · A jump · X use · Start this menu"
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(pad)


static func _key_for(action: String) -> String:
	if action == "ui_cancel":
		return "Esc"
	return ControlsHelp.key_of(action)


func open(where: String, sub: String = "") -> void:
	if _title == null:
		build(["resume", "controls", "guide", "settings", "field", "front_door", "quit"])
	_title.text = "PAUSED" if where == "" else where.to_upper()
	_sub.text = sub if sub != "" else "Esc resumes. Click a row, or press its key."
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if _first:
		_first.grab_focus()


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


## Tools (screenshot.gd --toggle=pause): open with the host's title, or close.
func toggle() -> void:
	if visible:
		close()
	else:
		open(GameManager.territory_name if get_node_or_null("/root/GameManager") else "")


func _on_pick(r: String) -> void:
	if r == "resume":
		close()
		resumed.emit()
	elif r == "quit":
		get_tree().quit()
	else:
		close()
		picked.emit(r)
