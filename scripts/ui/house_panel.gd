class_name HousePanel
extends Control
## Houses, open (WP 33.1; rules in Houses, reads in HousesRead and SideRead). `/house` in the chat bar, anywhere with a room:
##   your house and the side you fight for; found a house (or join it) by name; choose Raven or Eagle on purpose; leave;
##   every house with its members, whether it stands (3 members), its land, and Join.
## Each button posts one room line ("⚑ house <name>", "⚑ join raven", "⚑ leave") through the chat's own write path
## (simulate → sign → receipt → re-read) in the room you are in: nothing else is signed. Esc closes.

const W := 920.0
const H := 560.0
const GOLD := Color("#e7c36b")

var read := {}       ## HousesRead.read
var halls: Array = []  ## WP 37.1: HallsRead's halls ([] unread or none)
var war := {}        ## SideRead.read (for each standing house's land)
var preview := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED

var _head: Label
var _you: Label
var _edit: LineEdit
var _list: VBoxContainer
var _status: Label
var _buttons: Array = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DeepFieldTheme.get_theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	var sb := DeepFieldTheme.panel_style(GOLD)
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(W, H)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	v.add_child(_head)
	_you = Label.new()
	_you.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_you.add_theme_color_override("font_color", GOLD)
	_you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_you.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_you)
	var rule := Label.new()
	rule.theme_type_variation = "MutedLabel"
	rule.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.custom_minimum_size = Vector2(W - 40, 0)
	rule.text = ("A house is a side players make. Found one by name, or join one: each is a room line in any town (gas only), and your " +
		"latest line is your house. A house fights once it has %d members; until then you fight for the side your bars give you. " +
		"No caps, no founder powers: a name, a colour and members. Raven and Eagle are Maria's two moieties: choose one on purpose, " +
		"or leave and let your bars choose.") % Houses.STANDING
	v.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = "a house's name (up to %d bytes)" % Houses.NAME_MAX
	_edit.custom_minimum_size = Vector2(300, 0)
	_edit.text_submitted.connect(func(_t): _found())
	row.add_child(_edit)
	_buttons.append(_btn(row, "Found it, or join it", _found))
	_buttons.append(_btn(row, "Choose ■ Raven", func(): _post(Houses.line_for("join", "raven"))))
	_buttons.append(_btn(row, "Choose ◆ Eagle", func(): _post(Houses.line_for("join", "eagle"))))
	_buttons.append(_btn(row, "Leave", func(): _post(Houses.line_for("leave"))))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	_status = Label.new()
	_status.theme_type_variation = "MutedLabel"
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_status)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.pressed.connect(close)
	v.add_child(close_b)


func _btn(parent: Control, words: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.pressed.connect(f)
	parent.add_child(b)
	return b


static func open_for(tree: SceneTree, draft := "") -> HousePanel:
	var old := tree.root.get_node_or_null("HouseLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "HouseLayer"
	var p := HousePanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin(draft)
	return p


func begin(draft := "") -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_edit.text = draft
	_status.text = "Reading the houses from the chain…"
	_refresh()
	_read()


## A screenshot's PREVIEW: a given read, nothing posted.
func show_state(p_read: Dictionary, p_war: Dictionary = {}) -> void:
	preview = true
	read = p_read
	war = p_war
	_refresh()


func _read() -> void:
	var r: Dictionary = await HousesRead.read()
	if not is_inside_tree() or preview:
		return
	read = r
	war = SideRead.cached()
	_refresh()
	var hr: Dictionary = await HallsRead.read()  # WP 37.1: each standing house's halls (its members' towers over the moon)
	if is_inside_tree() and not preview and bool(hr.get("ok", false)):
		halls = hr["halls"]
		_refresh()


func _refresh() -> void:
	_head.text = "HOUSES · the sides players make%s" % ("  (PREVIEW)" if preview else "")
	for c in _list.get_children():
		c.queue_free()
	for b in _buttons:
		(b as Button).disabled = preview or ChatFeed.current == null
	if not bool(read.get("ok", false)):
		_you.text = "—"
		if not read.is_empty():
			_status.text = "The house lines did not read (%s). Try again in a minute." % String(read.get("error", "—"))
		return
	var r: Dictionary = read["result"]
	var w := String(Session.wallet)
	for hk in r.get("houses", {}):  # names for the side labels (this read's, or its PREVIEW's)
		SideWar.names[Houses.PREFIX + String(hk)] = String(r["houses"][hk]["name"])
	if w == "":
		_you.text = "Connect a wallet to found or join a house."
	elif Houses.side_of(r, w, "") != "":
		_you.text = Houses.you_line(r, w)  # a standing house or a moiety chosen: the line decides
	else:
		var side := SideRead.side_known(w, Moiety.of_bars(Session.bars, Session.bars_block))
		var bs := String(side.get("bars_side", side.get("side", "")))
		_you.text = "%s · your bars put you on %s" % [Houses.you_line(r, w), SideWar.label(bs) if SideWar.is_side(bs) else
			("no side (they are level)" if not side.is_empty() else "— (not read yet)")]
	var rows := Houses.rows(r)
	if rows.is_empty():
		var none := Label.new()
		none.theme_type_variation = "MutedLabel"
		none.text = "No house yet: found the first one."
		_list.add_child(none)
	for h in rows:
		_list.add_child(_row(r, h, w))
	_status.text = "Read to block %s from every town's room lines since block %s%s. %s" % [TokenFormat.group(str(int(read.get("head", 0)))),
		TokenFormat.group(str(Houses.FROM_BLOCK)), (" (%d speaker(s) not read yet)" % int(read.get("unread", 0))) if int(read.get("unread", 0)) > 0 else "",
		"Lines are posted in the room you are in." if ChatFeed.current != null else "Open a town's room to post (the chat bar, T)."]


func _row(r: Dictionary, h: Dictionary, me: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var key := Houses.PREFIX + String(h["key"])
	var crest := CrestView.new()  # WP 34.2: the house's coat of arms
	crest.custom_minimum_size = Vector2(26, 31)
	crest.show_side(key)
	row.add_child(crest)
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cells := ""
	if bool(h["stands"]) and bool(war.get("ok", false)):
		var st: Dictionary = war["tally"]["sides"].get(key, {})
		cells = " · %d cell%s" % [int(st.get("cells", 0)), "" if int(st.get("cells", 0)) == 1 else "s"]
	l.text = "%s · %d member%s · %s%s · founded by %s at block %s" % [String(h["name"]), int(h["members"]), "" if int(h["members"]) == 1 else "s",
		"stands" if bool(h["stands"]) else "%d more to stand" % (Houses.STANDING - int(h["members"])), cells,
		"you" if String(h["founder"]) == me.to_lower() else NetProto.short_wallet(String(h["founder"])), TokenFormat.group(str(int(h["block"])))]
	var hl := HouseHalls.line_for(String(h["key"]), halls, func(q): return String(Registry.get_territory(q).get("name", NetProto.short_wallet(q))))
	if hl != "":
		l.text += " · " + hl
	row.add_child(l)
	var mine := String(r.get("member", {}).get(me.to_lower(), "")) == String(h["key"])
	var b := Button.new()
	b.text = "Yours" if mine else "Join"
	b.disabled = mine or preview or ChatFeed.current == null
	b.pressed.connect(func(): _post(Houses.line_for("join", String(h["name"]))))
	row.add_child(b)
	return row


func _found() -> void:
	var nm := Houses.clean(_edit.text)
	if nm == "":
		_status.text = "A house's name: 1 to %d bytes." % Houses.NAME_MAX
		return
	_post(Houses.line_for("house", nm))


func _post(line: String) -> void:
	if preview:
		return
	var why: String = ChatFeed.post_line(line)
	if why != "":
		_status.text = why
		return
	HousesRead.invalidate()
	SideRead.invalidate()
	_status.text = "\"%s\" is in your outbox: sign it in your wallet. Your house changes once its receipt is read; this list reads it again then." % line


func close() -> void:
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer is CanvasLayer and layer.name == "HouseLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
