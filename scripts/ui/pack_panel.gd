class_name PackPanel
extends PanelContainer
## Your pack, open (WP 17.1, LEARNINGS §98; the `pack` key, or "> i" in the chat bar): her inventory as two columns that
## never mix. FROM THE CHAIN: each token on your wallet, LAU and YUE from one Multicall at one block (Pack.chain), "—"
## unread; a Move… opens "Where to keep it" (HoldingsPanel), which checks, signs, verifies the Transfer log, re-reads.
## FROM PLAY: what this computer kept of your runs and walks (Pack.local), labelled so. The foot teaches the typed verbs.

signal closed

static var _ref: WeakRef = null

var _chain: GridContainer
var _system: Label  ## her contracts' own tokens (WP 20.15)
var _chain_head: Label
var _play: VBoxContainer
var _foot: Label
var _say: Label


static func open(host: Node) -> PackPanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "PackLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := PackPanel.new()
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
		(_ref.get_ref() as PackPanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(Color("#ffd27a"), 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var head := Label.new()
	head.theme_type_variation = "DisplayLabel"
	head.text = "YOUR PACK"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var x := Button.new()
	x.text = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(600, 0)
	row.add_child(left)
	_title(left, "FROM THE CHAIN")
	_chain_head = _text(left, "", Color("#9be7ff"), 600)
	_chain = GridContainer.new()
	_chain.columns = 5
	_chain.add_theme_constant_override("h_separation", 18)
	_chain.add_theme_constant_override("v_separation", 4)
	left.add_child(_chain)
	# WP 20.15: her contracts' own tokens, on the wallet, read in the same Multicall (shown, never moved here).
	var sh := Label.new()
	sh.theme_type_variation = "MutedLabel"
	sh.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	sh.text = "FROM HER CONTRACTS · on your wallet, the same block · shown, not moved"
	left.add_child(sh)
	_system = _text(left, "—", Color("#c9d3e3"), 600)
	_system.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(430, 0)
	row.add_child(right)
	_title(right, "FROM PLAY")
	_text(right, "kept on this computer: your own record, not a chain fact", Color("#9be7ff"), 430)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(430, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	_play = VBoxContainer.new()
	_play.add_theme_constant_override("separation", 4)
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_play)
	_say = _text(box, "", Color("#9aa3b5"), 1056)
	_foot = _text(box, "", Color("#9aa3b5"), 1056)
	_foot.theme_type_variation = "MutedLabel"


func _ready() -> void:
	Session.changed.connect(refresh)
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pack"):
		# A "Where to keep it" opened from here takes Esc first (it is above, and closes itself).
		if event.is_action_pressed("ui_cancel") and get_tree().root.get_children().any(func(n): return n is HoldingsLayer or n is LauMintsLayer):
			return
		get_viewport().set_input_as_handled()
		close()


func refresh() -> void:
	for n in _chain.get_children():
		n.queue_free()
	for n in _play.get_children():
		n.queue_free()
	var ps: PlayerState = Session.player
	var w := String(Session.wallet)
	if w == "":
		_chain_head.text = "Connect a wallet (the wallet chip): what you hold is read from it."
	elif ps == null:
		_chain_head.text = "Reading…"
	elif not ps.ok:
		_chain_head.text = "The read failed (%s): nothing is known (—)." % ps.error
	else:
		_chain_head.text = "read at block %d, one Multicall · wallet %s" % [ps.block, AccessGates.short(ps.wallet)]
	for h in ["", "wallet", "LAU", "YUE", ""]:
		_cell(h, Color("#9aa3b5"), true)
	for r in Pack.chain(ps):
		var col := Color("#f2f4f8") if r["held"] else Color("#9aa3b5")
		_cell(String(r["name"]), col, false)
		for p in HoldingsMoves.PLACES:
			_cell(String(r[p]), col if String(r[p]) != "—" else Color("#6f7787"), false, true)
		if r["movable"] and r["held"] and w != "":
			var b := Button.new()
			b.text = "Move…"
			b.focus_mode = Control.FOCUS_NONE
			var key := String(r["key"])
			var dir := 0 if String(r["wallet"]) not in ["—", "0"] else 1
			b.pressed.connect(func():
				var layer: HoldingsLayer = ReactorMoves.open_holdings(get_tree().root, key)
				layer.panel.preset(key, dir))
			_chain.add_child(b)
		elif String(r["key"]) in ["basilica", "do"] and w != "":
			# Not moved here: each pays one token to your LAU, once (LauMints, LEARNINGS §103).
			var mb := Button.new()
			mb.text = "Mint…" if String(r["key"]) == "basilica" else "Take…"
			mb.tooltip_text = "Basilica & DO: one token each to your LAU, once, checked before you sign."
			mb.focus_mode = Control.FOCUS_NONE
			mb.pressed.connect(func(): LauMintsLayer.open(self))
			_chain.add_child(mb)
		else:
			_cell("" if r["movable"] else "shown", Color("#6f7787"), false)
	_system.text = Pack.system_line(ps) if w != "" else "—"
	_system.tooltip_text = "Each of her CHATLOG and Dysnomia contracts is a token too (symbol() and name() as the chain gives them); players hold them on their wallet. x <symbol> in the chat bar says one."
	var finds := Pack.local(Pack.read_finds(w))
	if finds.is_empty():
		_text(_play, "Nothing yet. Her basins (a paid run over the mark), her Specimen Book (walk her land; %s) and the fair's prizes keep here." % ControlsHelp.key_of("specimen_book"),
			Color("#9aa3b5"), 420)
	for it in finds:
		_text(_play, String(it["name"]), Color("#f2f4f8"), 420)
		var src := String(it["what"])
		if int(it["block"]) >= 0:
			src += " · block %d" % int(it["block"])
		var s := _text(_play, "   " + src, Color("#9aa3b5"), 420)
		s.theme_type_variation = "MutedLabel"
	_say.text = Pack.contents_line(ps, finds)
	_foot.text = "Type in the chat bar (%s): > i · > x fornax · > put 5 fornax in lau · > take all fornax from lau · > drop 1 fornax in yue. Words never sign: a move opens \"Where to keep it\" with what you typed, and Move checks it first. %s closes." % [
		ControlsHelp.key_of("chat"), ControlsHelp.key_of("pack")]


func _title(c: VBoxContainer, t: String) -> void:
	var l := Label.new()
	l.theme_type_variation = "DisplayLabel"
	l.text = t
	c.add_child(l)


func _cell(t: String, col: Color, head: bool, mono := false) -> void:
	var l := Label.new()
	if mono:
		l.theme_type_variation = "MonoLabel"
	elif head:
		l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL if not head else DeepFieldTheme.FS_CAPTION)
	l.text = t
	l.text_direction = Control.TEXT_DIRECTION_LTR
	l.add_theme_color_override("font_color", col)
	_chain.add_child(l)


func _text(c: Container, t: String, col: Color, w: float) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_direction = Control.TEXT_DIRECTION_LTR
	l.custom_minimum_size = Vector2(w, 0)
	l.text = t
	l.add_theme_color_override("font_color", col)
	c.add_child(l)
	return l
