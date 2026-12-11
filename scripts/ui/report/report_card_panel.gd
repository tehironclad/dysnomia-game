class_name ReportCardPanel
extends PanelContainer
## Her Iris, Thistle and Report Card, open (F9 `report_card`; WP 13.4, ReportCard, LEARNINGS §74): three columns, each row
## with where it was read. Iris: pass or not yet. Thistle: your room lines, as yourself, never scored. Report card: what you
## did, each with its block. Unread is "—".

signal closed

static var _ref: WeakRef = null

var _cols: Array[VBoxContainer] = []
var _head: Label
var _name: Label
var _foot: Label


static func open(host: Node) -> ReportCardPanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "ReportLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := ReportCardPanel.new()
	center.add_child(p)
	host.add_child(layer)
	var prev := Input.mouse_mode
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	p.closed.connect(func():
		Input.set_mouse_mode(prev)
		layer.queue_free())
	_ref = weakref(p)
	return p


static func close_open() -> void:
	if is_open():
		(_ref.get_ref() as ReportCardPanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(Color("#9be7ff"), 0.97)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	top.add_child(_head)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_name.add_theme_color_override("font_color", Color("#9be7ff"))
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name)
	var x := Button.new()
	x.text = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for i in 3:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 4)
		c.custom_minimum_size = Vector2(320, 430)
		row.add_child(c)
		_cols.append(c)
	_foot = Label.new()
	_foot.theme_type_variation = "MutedLabel"
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.custom_minimum_size = Vector2(990, 0)
	box.add_child(_foot)


func _ready() -> void:
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("report_card")):
		get_viewport().set_input_as_handled()
		close()


func refresh() -> void:
	for c in _cols:
		for n in c.get_children():
			n.queue_free()
	var w := String(Session.wallet)
	var ps: PlayerState = Session.player
	var nm := ps.username if ps != null and ps.username != "" else ""
	_head.text = "REPORT CARD"
	_name.text = nm  # the name as written, never upper-cased (LEARNINGS §66), so not in the display style
	if w == "":
		_title(_cols[0], "IRIS", "")
		_text(_cols[0], "Connect a wallet: the card is yours.", Color("#ffd27a"))
		_foot.text = "The three words (Iris, Thistle, Report Card); what fills them is ours. %s closes." % ControlsHelp.key_of("report_card")
		return
	var ledger: Array = Ledger.verified()
	# Iris
	var items := ReportCard.iris(Levels.ladder(Levels.facts_now()), BasinRecord.kept(w), ReportCard.colours_kept(w))
	var ic := ReportCard.iris_count(items)
	_title(_cols[0], "IRIS", "the curriculum · %d of %d passed" % [ic[0], ic[1]])
	var basin_hint := false
	for it in items:
		var p = it["passed"]
		var basin := String(it["id"]).begins_with("basin_")
		# A basin not yet passed takes one line; the shared "how" follows the eight once.
		var how := "" if basin and p != true else String(it["how"])
		_row(_cols[0], ("✓ " if p == true else ("— " if p == null else "· ")) + String(it["title"]), how,
			Color("#64e3a8") if p == true else (Color("#9aa3b5") if p == null else Color("#d9dde8")))
		if basin and p != true:
			basin_hint = true
		if basin and String(it["id"]) == "basin_7" and basin_hint:
			_text(_cols[0], "   not yet: a paid run over the mark at its cabinet", Color("#9aa3b5"))
	_text(_cols[0], "Pass or not yet; nothing in between.", Color("#9aa3b5"))
	# Thistle
	var th := ReportCard.thistle(ledger)
	_title(_cols[1], "THISTLE", "how you speak")
	_row(_cols[1], "%d room line%s, as yourself" % [th["lines"], "" if int(th["lines"]) == 1 else "s"],
		"signed by %s (tx.from); verified receipts in the Ledger (this machine's last %d writes)" % [AccessGates.short(w), Ledger.KEEP], Color("#d9dde8"))
	var rooms: Dictionary = th["rooms"]
	var keys := rooms.keys()
	keys.sort_custom(func(a, b): return int(rooms[a]) > int(rooms[b]))
	for r in keys.slice(0, 8):
		_row(_cols[1], "%s · %d" % [r, int(rooms[r])], "", Color("#d9dde8"))
	if int(th["last_block"]) >= 0:
		_row(_cols[1], "last line: block %d" % int(th["last_block"]), "tx %s" % AccessGates.short(String(th["last_tx"])), Color("#9aa3b5"))
	_text(_cols[1], "Nothing scores what anyone says.", Color("#9aa3b5"))
	# Report card
	var rec: PlayerRecord = Session.record
	var r := {}
	if rec != null and rec.ok:
		r = {"ok": true, "reactions": rec.reactions, "complete": rec.complete, "current": rec.current, "best": rec.best, "block": rec.block}
	var deck = BarDeck.of_bars(Session.bars, Session.bars_block) if Session.bars_block >= 0 else null
	_title(_cols[2], "REPORT CARD", "what you did")
	for row in ReportCard.report(r, deck, Session.bars_block, ledger, JourneyBook.past(w)):
		_row(_cols[2], "%s   %s" % [row["what"], row["value"]], String(row["source"]), Color("#d9dde8"))
	_foot.text = "The three words (Iris, Thistle, Report Card); what fills them is ours, from reads the game already makes. Unread is —. %s closes." % ControlsHelp.key_of("report_card")


func _title(c: VBoxContainer, t: String, sub: String) -> void:
	var l := Label.new()
	l.theme_type_variation = "DisplayLabel"
	l.text = t
	c.add_child(l)
	if sub != "":
		_text(c, sub, Color("#9be7ff"))


func _row(c: VBoxContainer, main: String, sub: String, col: Color) -> void:
	_text(c, main, col)
	if sub != "":
		var s := _text(c, "   " + sub, Color("#9aa3b5"))
		s.theme_type_variation = "MutedLabel"


func _text(c: VBoxContainer, t: String, col: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_direction = Control.TEXT_DIRECTION_LTR  # room names in any script keep the line left to right
	l.custom_minimum_size = Vector2(320, 0)
	l.text = t
	l.add_theme_color_override("font_color", col)
	c.add_child(l)
	return l
