class_name ConsolePanel
extends PanelContainer
## The console (WP 17.5, LEARNINGS §106): every game in the town in one menu (GameLibrary), with where it lives in
## the QING you would play it in and what it costs. Go walks you there: out in the territory a walk, a door's game
## through its door, from another place out of its door first, from the front door or the Field a warp first. Go
## never pays: each game asks for its own ticket at its own counter. Opened by the Esc menu's "Games", "/games" in
## the chat bar, and the front door's GAMES door (no key of its own: FirstHour keeps new keys for later).

signal closed

static var _ref: WeakRef = null

const W := 1180
const LIST_W := 650
const ROW_H := 58
const GOLD := Color("#ffd27a")
const HERE := Color("#64e3a8")
const AWAY := Color("#f9a8d4")

var rows: Array = []        ## GameLibrary.entries()
var shown: Array = []       ## after the group and the search
var here: Dictionary = {}   ## GameLibrary.route's `here`
var facts: Dictionary = {}  ## GameLibrary.status's facts (the QING you would play in)
var group_id := ""
var selected := ""
var go_fn: Callable         ## Go: (entry) -> String (why not, or "")
var elsewhere_fn: Callable  ## (entry) -> facts of another QING where it stands ({} = none known) (WP 18.1)
var go_to_fn: Callable      ## (entry, qing) -> String: warp there, then walk
var _alt := {}              ## the selected row's other QING, while it isn't here

var _sub: Label
var _search: LineEdit
var _chips: Dictionary = {}
var _list: VBoxContainer
var _scroll: ScrollContainer
var _row_btn: Dictionary = {}
var _d_title: Label
var _d_by: Label
var _d_blurb: Label
var _d_where: Label
var _d_cost: Label
var _d_state: Label
var _go: Button
var _say: Label


## Opens over `host` (a CanvasLayer at 95, dimmed, mouse shown). `ctx`: {here, facts, go} (see ConsoleGo.context).
static func open(host: Node, ctx: Dictionary) -> ConsolePanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "ConsoleLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := ConsolePanel.new()
	p.here = ctx.get("here", {})
	p.facts = ctx.get("facts", {})
	p.go_fn = ctx.get("go", Callable())
	p.elsewhere_fn = ctx.get("elsewhere", Callable())
	p.go_to_fn = ctx.get("go_to", Callable())
	center.add_child(p)
	host.add_child(layer)
	var prev := Input.mouse_mode
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# The search box has the keyboard: no gameplay key may move the body behind the console (ChatInputGuard).
	var guard := not ChatInputGuard.is_suspended()
	if guard:
		ChatInputGuard.suspend()
	p.closed.connect(func():
		if guard:
			ChatInputGuard.restore()
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(prev)
		layer.queue_free())
	_ref = weakref(p)
	return p


static func close_open() -> void:
	if is_open():
		(_ref.get_ref() as ConsolePanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


static func current() -> ConsolePanel:
	return _ref.get_ref() as ConsolePanel if is_open() else null


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(GOLD, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(W, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	# Title · where you would play · close
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	box.add_child(top)
	var head := Label.new()
	head.theme_type_variation = "DisplayLabel"
	head.text = "THE CONSOLE"
	head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	head.add_theme_color_override("font_color", GOLD)
	top.add_child(head)
	_sub = _text(top, "", DeepFieldTheme.MUTED, 0)
	_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var x := Button.new()
	x.text = "Close  %s" % ControlsHelp.key_of("ui_cancel")
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	top.add_child(x)
	# Groups and the search
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	box.add_child(bar)
	_chip(bar, "", "ALL")
	for g in GameLibrary.GROUPS:
		_chip(bar, String(g["id"]), _short_group(String(g["title"])))
	_search = LineEdit.new()
	_search.placeholder_text = "search…"
	_search.custom_minimum_size = Vector2(170, 0)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_search.text_changed.connect(func(_t): _refill())
	_search.text_submitted.connect(func(_t): _go_pressed())
	bar.add_child(_search)
	# The list · the chosen game
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	box.add_child(body)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(LIST_W, 452)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var det := VBoxContainer.new()
	det.add_theme_constant_override("separation", 8)
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(det)
	var dw := W - 40 - LIST_W - 18
	_d_title = _text(det, "", GOLD, dw)
	_d_title.theme_type_variation = "DisplayLabel"
	_d_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_d_by = _text(det, "", DeepFieldTheme.MUTED, dw)
	_d_blurb = _text(det, "", DeepFieldTheme.INK, dw)
	_d_blurb.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_caption(det, "WHERE")
	_d_where = _text(det, "", DeepFieldTheme.ICE, dw)
	_caption(det, "WHAT IT COSTS")
	_d_cost = _text(det, "", DeepFieldTheme.INK, dw)
	_d_state = _text(det, "", AWAY, dw)
	var gr := HBoxContainer.new()
	det.add_child(gr)
	_go = Button.new()
	_go.text = "Go there"
	_go.custom_minimum_size = Vector2(220, 44)
	_go.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_go.pressed.connect(_go_pressed)
	gr.add_child(_go)
	_say = _text(det, "", AWAY, dw)
	var foot := _text(box, "Go only walks you there: each game sells its own ticket at its own counter.   ↑ ↓ choose · Enter goes · Esc closes · /games or the Esc menu opens this.", DeepFieldTheme.MUTED, W - 40)
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)


func _ready() -> void:
	rows = GameLibrary.entries()
	var n := rows.size()
	var where := String(facts.get("name", ""))
	_sub.text = "%d games in the town · %s" % [n, ("statuses for %s" % where) if where != "" else "connect, or visit a QING, to see what stands where"]
	_pick_group("")
	_search.grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_step(1 if event.is_action_pressed("ui_down") else -1)


# ── the list ─────────────────────────────────────────────────────────────────────────────────────────────────────────

func _pick_group(id: String) -> void:
	group_id = id
	for k in _chips:
		(_chips[k] as Button).button_pressed = k == id
	_refill()


func _refill() -> void:
	shown = GameLibrary.search(rows, _search.text, group_id)
	for c in _list.get_children():
		_list.remove_child(c)  # out of the layout now: the new rows start at the top
		c.queue_free()
	_scroll.scroll_vertical = 0
	_row_btn.clear()
	var last_group := ""
	for e in shown:
		if String(e["group"]) != last_group and group_id == "":
			last_group = String(e["group"])
			var g := GameLibrary.group(last_group)
			var h := _caption(_list, String(g["title"]))
			h.add_theme_color_override("font_color", GOLD)
		_list.add_child(_row(e))
	if shown.is_empty():
		_text(_list, "No game matches “%s”." % _search.text, DeepFieldTheme.MUTED, LIST_W - 20)
	if not shown.any(func(e): return String(e["id"]) == selected):
		selected = String(shown[0]["id"]) if not shown.is_empty() else ""
	_show(selected)


func _row(e: Dictionary) -> Button:
	var st := GameLibrary.status(e, facts) if not facts.is_empty() else {"state": "unknown", "why": "", "where": String(e["where"])}
	var b := Button.new()
	b.custom_minimum_size = Vector2(LIST_W - 20, ROW_H)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): _show(String(e["id"])))
	var cart := ConsoleCart.new()  # the cartridge in its slot: group label, lamp lit when it is here
	cart.group = String(e["group"])
	cart.state = String(st["state"])
	cart.lit = HERE
	cart.away = AWAY
	cart.position = Vector2(10, (ROW_H - ConsoleCart.SIZE.y) / 2.0)
	b.add_child(cart)
	var t := Label.new()
	t.text = String(e["title"])
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	t.add_theme_color_override("font_color", DeepFieldTheme.INK if st["state"] != "elsewhere" else DeepFieldTheme.MUTED)
	t.position = Vector2(60, 2)
	t.size = Vector2(LIST_W - 252, 28)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var w := Label.new()
	w.text = String(st["where"])
	w.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	w.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	w.position = Vector2(60, 29)
	w.size = Vector2(LIST_W - 252, 26)
	w.clip_text = true
	w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(w)
	var c := Label.new()
	c.text = String(e["cost"])
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	c.add_theme_color_override("font_color", HERE if bool(e["free"]) else GOLD)
	c.position = Vector2(LIST_W - 200, 14)
	c.size = Vector2(170, 28)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(c)
	_row_btn[String(e["id"])] = b
	return b


func _step(d: int) -> void:
	if shown.is_empty():
		return
	var i := 0
	for k in shown.size():
		if String(shown[k]["id"]) == selected:
			i = k
	i = clampi(i + d, 0, shown.size() - 1)
	_show(String(shown[i]["id"]))


func _show(id: String) -> void:
	selected = id
	for k in _row_btn:
		(_row_btn[k] as Button).button_pressed = k == id
	var e := GameLibrary.find(id, rows)
	_say.text = ""
	if e.is_empty():
		for l in [_d_title, _d_by, _d_blurb, _d_where, _d_cost, _d_state]:
			l.text = ""
		_go.disabled = true
		return
	var st := GameLibrary.status(e, facts) if not facts.is_empty() else {"state": "unknown", "why": "", "where": String(e["where"])}
	_d_title.text = String(e["title"])
	_d_by.text = "%s · %s" % [String(GameLibrary.group(String(e["group"])).get("title", "")).capitalize(), String(e["by"])]
	_d_blurb.text = String(e["blurb"])
	_d_where.text = String(st["where"]).left(1).to_upper() + String(st["where"]).substr(1)
	_d_cost.text = String(e["cost_more"])
	_d_state.text = String(st["why"])
	_d_state.add_theme_color_override("font_color", AWAY if st["state"] == "elsewhere" else DeepFieldTheme.MUTED)
	var r := GameLibrary.route(e, here)
	var away: bool = st["state"] == "elsewhere"
	_alt = elsewhere_fn.call(e) if away and elsewhere_fn.is_valid() else {}
	_go.disabled = (r["step"] == "none" or not go_fn.is_valid() or away) and (_alt.is_empty() or not go_to_fn.is_valid())
	_go.text = "Not in this QING" if away else {"walk": "Walk there", "door": "Walk there", "inside": "Walk there",
		"out": "Out, then there", "warp": "Warp, then walk", "none": "Go there"}[String(r["step"])]
	if not _alt.is_empty():
		_go.text = "Warp, then walk"
		_say.text = "It stands in %s: Go warps there, then walks you to it." % GameLibrary.elsewhere_why(_alt)
	elif away:
		_say.text = "No other QING known to stand it yet."
	elif r["step"] == "none":
		_say.text = String(r["why"])
	elif r["step"] == "warp" and not away:
		_say.text = "Warps to %s first." % (String(facts.get("name", "")) if String(facts.get("name", "")) != "" else "the QING")
	if _row_btn.has(id):
		_scroll.ensure_control_visible.call_deferred(_row_btn[id])


func _go_pressed() -> void:
	var e := GameLibrary.find(selected, rows)
	if e.is_empty() or _go.disabled:
		return
	var why: String = go_to_fn.call(e, String(_alt["qing"])) if not _alt.is_empty() else go_fn.call(e)
	if why != "":
		_say.text = why
		return
	close()


# ── bits ─────────────────────────────────────────────────────────────────────────────────────────────────────────────

func _chip(parent: Node, id: String, label: String) -> void:
	var b := Button.new()
	b.text = label
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	b.pressed.connect(func(): _pick_group(id))
	parent.add_child(b)
	_chips[id] = b


## "THE AFFECTION FAIR" → "FAIR" for the chip row (the list's headers keep the whole title).
static func _short_group(t: String) -> String:
	return {"THE ARCADE": "ARCADE", "THE AFFECTION FAIR": "FAIR", "ROOF AND SKY": "SKY", "THE PAD": "PAD", "ON HER SITE": "SITE"}.get(t, t)


func _caption(parent: Node, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	parent.add_child(l)
	return l


func _text(parent: Node, t: String, color: Color, width: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	if width > 0:
		l.custom_minimum_size = Vector2(width, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
