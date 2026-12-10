class_name PauseMenu
extends PanelContainer
## Esc with nothing open: the menu (2026-11-29). Each row names its key, so the menu teaches the shortcuts.
## The host disables the player and shows the mouse while it is open; `rows` is what the host offers (a place
## offers "leave", a territory "field").
##
## WP 22.2 (2026-12-10, the owner: "to many menus makes it hard to see where a clear goal or instruction is"): one
## hub of at most seven rows (Resume · Play · You ▸ · Map · Help ▸ · Settings · Leave ▸); the rest sit one step down
## on its pages (GROUPS), each with a Back row. The host's sub line carries the one thing to do now (the HUD's NOW).
## Rows in KEYED open their panel the way their key does (the same action, sent once the menu is closed), so a
## host never needs a branch for them and the key stays the one way in.

signal resumed
signal picked(action: String)

const ROWS := {
	"resume": ["Resume", "ui_cancel"],
	"leave": ["Leave (back outside)", "interact"],
	"games": ["Play: every game in the town", ""],
	"controls": ["Controls", "controls_help"],
	"guide": ["Guide: the acts and money", "guide"],
	"settings": ["Settings", "settings"],
	"field": ["Map: the Field, every territory", "open_field"],
	"tour": ["Show me around (the first landing)", ""],
	"you": ["Your card: identity, holdings, your look", ""],
	"pack": ["Your pack: what you hold", "pack"],
	"levels": ["Your path: six chapters, every level", "levels"],
	"journey": ["Your journey: QING to QING", "journey"],
	"lamps": ["Your keeping lamps: eight acts, tended", ""],
	"report": ["Your report card", "report_card"],
	"book": ["Her Specimen Book: what you found", "specimen_book"],
	"opps": ["Opportunities: where a Su counts most", "opportunities"],
	"inspect": ["How is this drawn: each number's source", "inspect"],
	"notes": ["Notifications: invites and wagers", "notifications"],
	"photo": ["Photo mode", "photo_mode"],
	"photos": ["Open the photos folder", ""],
	"front_door": ["Front door", ""],
	"quit": ["Quit the game", ""],
}
## Rows that open what their key opens (sent as that action after the menu closes).
const KEYED := {"pack": "pack", "levels": "levels", "journey": "journey", "report": "report_card", "book": "specimen_book",
	"opps": "opportunities", "inspect": "inspect", "notes": "notifications"}
## The hub's pages: a page row shows on the hub when the host offers at least one of its rows (exactly one: that row itself).
const GROUPS := {
	"you": ["You ▸  your card, pack, path, journey, book", ["you", "pack", "levels", "lamps", "journey", "report", "book", "opps", "notes", "photo", "photos"]],
	"help": ["Help ▸  controls, the guide, a tour", ["controls", "guide", "tour", "inspect"]],
	"exit": ["Leave ▸  front door, quit", ["leave", "front_door", "quit"]],
}
## The hub's order; a GROUPS key stands for its page.
const HUB := ["resume", "games", "@you", "field", "@help", "settings", "@exit"]

var _title: Label
var _sub: Label
var _col: VBoxContainer
var _buttons: Dictionary = {}
var _first: Button
var _offered: Array = []
var page := ""  ## "" = the hub, else a GROUPS key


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
	custom_minimum_size = Vector2(420, 0)
	visible = false


## The rows the host offers (any order): the hub and its pages are laid out from them.
func build(rows: Array) -> void:
	_offered = rows.duplicate()
	if not _offered.has("resume"):
		_offered.push_front("resume")
	_render()


## Pure: the hub's rows for what a host offers: row ids, "@<page>" for a page, in HUB order.
static func hub_rows(offered: Array) -> Array:
	var out: Array = []
	for h in HUB:
		if String(h).begins_with("@"):
			var g := String(h).substr(1)
			var inside: Array = (GROUPS[g][1] as Array).filter(func(r): return offered.has(r))
			if inside.size() == 1:
				out.append(inside[0])
			elif inside.size() > 1:
				out.append(h)
		elif offered.has(h):
			out.append(h)
	return out


## Pure: a page's rows for what a host offers.
static func page_rows(g: String, offered: Array) -> Array:
	return (GROUPS.get(g, ["", []])[1] as Array).filter(func(r): return offered.has(r))


func _render() -> void:
	var keep_title := _title.text if _title else "PAUSED"
	var keep_sub := _sub.text if _sub else ""
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_buttons.clear()
	_first = null
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	add_child(_col)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.text = keep_title
	_col.add_child(_title)
	_sub = Label.new()
	_sub.theme_type_variation = "MutedLabel"
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size = Vector2(376, 0)
	_sub.text = keep_sub
	_col.add_child(_sub)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	_col.add_child(sp)
	if page != "":
		_add_row("@back", "◂ Back", "")
		for r in page_rows(page, _offered).filter(_allowed):
			_add_row(r, String(ROWS[r][0]), String(ROWS[r][1]))
	else:
		for r in hub_rows(_offered.filter(_allowed)):
			if String(r).begins_with("@"):
				_add_row(r, String(GROUPS[String(r).substr(1)][0]), "")
			else:
				_add_row(r, String(ROWS[r][0]), String(ROWS[r][1]))
	var pad := Label.new()
	pad.theme_type_variation = "MutedLabel"
	pad.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	pad.text = "Gamepad: left stick move · right stick look · A jump · X use · Start this menu"
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(pad)


## A keyed row waits with its key in the first hour (FirstHour.HIDDEN says when it comes).
func _allowed(r) -> bool:
	return not KEYED.has(r) or FirstHour.allows(String(KEYED[r]))


func _add_row(id: String, label: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_col.add_child(row)
	var b := Button.new()
	b.text = label
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	b.pressed.connect(_on_pick.bind(id))
	row.add_child(b)
	if action != "" and (action == "ui_cancel" or InputMap.has_action(action)):
		var k := DeepFieldTheme.key_chip(_key_for(action))
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(k)
	_buttons[id] = b
	if _first == null:
		_first = b


## WP 22.2: the sub line: the one thing to do now (the HUD's NOW line), then the place's verbs, then how to resume.
## WP 22.4: then the path's line (PlayPath.line: the chapter you are in and its next step), the long goal under the near one.
static func sub_line(now: String, verbs: String, path: String = "") -> String:
	var parts: PackedStringArray = []
	if now.strip_edges() != "":
		parts.append("NOW: " + now.strip_edges().replace("\n", " · "))
	if path.strip_edges() != "" and path != "—":
		parts.append("PATH: " + path.strip_edges())
	if verbs.strip_edges() != "":
		parts.append(verbs.strip_edges())
	parts.append("Esc resumes.")
	return "\n".join(parts)


static func _key_for(action: String) -> String:
	if action == "ui_cancel":
		return "Esc"
	return ControlsHelp.key_of(action)


func open(where: String, sub: String = "") -> void:
	if _title == null:
		build(["resume", "controls", "guide", "settings", "field", "front_door", "quit"])
	page = ""
	_render()
	_title.text = "PAUSED" if where == "" else where.to_upper()
	_sub.text = sub if sub != "" else "Esc resumes. Click a row, or press its key."
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if _first:
		_first.grab_focus()


func close() -> void:
	visible = false
	page = ""


func is_open() -> bool:
	return visible


## Tools (screenshot.gd --toggle=pause[:page]): open with the host's title, or close.
func toggle() -> void:
	if visible:
		close()
	else:
		open(GameManager.territory_name if get_node_or_null("/root/GameManager") else "")


## Shows a page ("" = the hub) while open.
func show_page(g: String) -> void:
	page = g if GROUPS.has(g) else ""
	_render()
	if _first:
		_first.grab_focus()


func _on_pick(r: String) -> void:
	if r == "@back":
		show_page("")
	elif r.begins_with("@"):
		show_page(r.substr(1))
	elif r == "resume":
		close()
		resumed.emit()
	elif r == "quit":
		get_tree().quit()
	elif KEYED.has(r):
		close()
		resumed.emit()
		_send.call_deferred(String(KEYED[r]))
	else:
		close()
		picked.emit(r)


## Opens what the key opens: the action, pressed and released, through the same input path.
func _send(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
