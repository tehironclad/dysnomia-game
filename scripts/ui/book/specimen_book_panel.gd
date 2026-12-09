class_name SpecimenBookPanel
extends PanelContainer
## Her Specimen Book, open (F6; SpecimenBook, LEARNINGS §60): one page per kind (her organisms, her segments &
## machines, her Srung-ma, meteorites), what you have found (her plate of the territory it came from, where and at
## which block), and for each thing still missing the territories that hold it, best developed first, with a warp.
## Where things live comes from the registry by the same pure rules everyone uses (read once, on a worker thread).
## Your finds are yours, kept on this machine.

signal closed

const COLS := 4
const HUNT_SHOWN := 3

static var _ref: WeakRef = null
static var _index := {}          ## id → [addresses], once built (shared by every opening this session)
static var _index_state := "idle"  ## idle | reading | ok
static var _task := -1

var _page := "today"
var _head: Label
var _tabs: HBoxContainer
var _grid: GridContainer
var _info: Label
var _scroll: ScrollContainer
var _found := {}


static func open(host: Node) -> SpecimenBookPanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "BookLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := SpecimenBookPanel.new()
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
	if _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref()):
		(_ref.get_ref() as SpecimenBookPanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(Color("#c9b6ff"), 0.97)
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
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	var x := Button.new()
	x.text = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	var sub := Label.new()
	sub.theme_type_variation = "MutedLabel"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(900, 0)
	sub.text = "Walk her land to fill it: arriving finds a territory's organism, the far land of a quarter its segment or machine, an awake Srung-ma on the package rim its receiver, a crater after a meteor shower its meteorite. Your book is yours, kept on this machine."
	box.add_child(sub)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	box.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(960, 470)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	_info = Label.new()
	_info.theme_type_variation = "MutedLabel"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(900, 0)
	box.add_child(_info)


func _ready() -> void:
	_ensure_index()
	refresh()
	_read_day()


## Today's expeditions need the day's seed block: read it if nothing has yet, then redraw.
func _read_day() -> void:
	var ex := Expeditions.today(_owner())
	if ex.state == "ok":
		return
	await DailySeed.find(String(ex.day))
	if is_instance_valid(self) and visible:
		refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("specimen_book")):
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if _index_state == "reading" and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_index_state = "ok"
		refresh()


## Where everything lives: built once from the registry on a worker thread (pure rules; ~940 territories).
func _ensure_index() -> void:
	if _index_state != "idle":
		return
	var reg = get_node_or_null("/root/Registry")
	if reg == null:
		return
	var records: Array = (reg.all() as Array).duplicate(true)
	_index_state = "reading"
	_task = WorkerThreadPool.add_task(func(): _index = SpecimenBook.index_of(records), false, "specimen book index")


func _owner() -> String:
	var s = get_node_or_null("/root/Session")
	return String(s.get("wallet")) if s != null else ""


func refresh() -> void:
	_found = SpecimenBook.found(_owner())
	var pr := SpecimenBook.progress(_found)
	_head.text = "HER SPECIMEN BOOK · %d OF %d%s" % [pr[0], pr[1], (" · %d METEORITE%s" % [pr[2], "" if pr[2] == 1 else "S"]) if pr[2] > 0 else ""]
	for c in _tabs.get_children():
		c.queue_free()
	var ex := Expeditions.today(_owner())
	var errands := Errand.kept(_owner())
	for page in ["today"] + SpecimenBook.PAGES + ["meteorites", "errands"]:
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = page == _page
		var cnt := ""
		if page == "today":
			cnt = ("%d/%d" % [(ex.done as Dictionary).size(), (ex.tasks as Array).size()]) if ex.state == "ok" else "—"
		elif page == "meteorites":
			cnt = str(pr[2])
		elif page == "errands":
			cnt = str(errands.size())
		else:
			cnt = "%d/%d" % SpecimenBook.page_progress(_found, page)
		b.text = "%s  %s" % ["◆ Today's expeditions" if page == "today" else ("◇ Errands" if page == "errands" else SpecimenBook.PAGE_TITLES[page]), cnt]
		b.pressed.connect(func():
			_page = page
			refresh())
		_tabs.add_child(b)
	for c in _grid.get_children():
		c.queue_free()
	if _page == "today":
		_grid.columns = 1
		_today_page(ex)
	elif _page == "meteorites":
		_grid.columns = 1
		_meteorite_page()
	elif _page == "errands":
		_grid.columns = 1
		_errand_page(errands)
	else:
		_grid.columns = COLS
		for e in SpecimenBook.catalogue():
			if e.page == _page:
				_grid.add_child(_card(e))
	var here := ""
	var tree := get_tree()
	if tree and tree.current_scene and tree.current_scene.get("territory") is Dictionary:
		here = String((tree.current_scene.get("territory") as Dictionary).get("name", ""))
	_info.text = ("Where things live: reading the registry…" if _index_state == "reading" else
		"Where things live: %d territories read (the registry; the same rules for everyone)." % _registry_count()) + \
		(("  You are in %s." % here) if here != "" else "")


func _registry_count() -> int:
	var reg = get_node_or_null("/root/Registry")
	return (reg.all() as Array).size() if reg != null else 0


func _card(e: Dictionary) -> Control:
	var have: bool = _found.has(e.id)
	var card := PanelContainer.new()
	var sb := DeepFieldTheme.accent_style(e.color if have else DeepFieldTheme.MUTED, 0.9 if have else 0.55)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(228, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	if have and e.page == "organisms":
		var at := String(_found[e.id].get("at", ""))
		var reg = get_node_or_null("/root/Registry")
		var q: Dictionary = reg.get_territory(at) if reg != null and at != "" else {}
		if not q.is_empty():
			var plate := SpecimenPlate.new()
			plate.custom_minimum_size = Vector2(190, 120)
			plate.apply(Qingdom.of(q), {"theme": "neon", "labels": false})
			v.add_child(plate)
	var n := Label.new()
	n.text = ("%s%s" % [e.name, "  ★" if e.rare else ""]) if have else "? %s" % e.name
	n.add_theme_color_override("font_color", e.color if have else DeepFieldTheme.MUTED)
	v.add_child(n)
	var w := Label.new()
	w.theme_type_variation = "MutedLabel"
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	w.text = "%s\n%s" % [e.what, e.note]
	v.add_child(w)
	if have:
		var f: Dictionary = _found[e.id]
		var fl := Label.new()
		fl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		fl.add_theme_color_override("font_color", Color("#64e3a8"))
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var blk := int(f.get("block", -1))
		fl.text = "✓ found at %s%s%s" % [String(f.get("where", "—")), (" · " + String(f.get("side"))) if String(f.get("side", "")) != "" else "",
			(" · block %d" % blk) if blk >= 0 else ""]
		v.add_child(fl)
	else:
		_hunt(v, e)
	return card


## Where a missing thing lives: how many territories hold it, the best developed few, a warp to each.
func _hunt(v: VBoxContainer, e: Dictionary) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if _index_state != "ok":
		l.text = "where: reading…"
		return
	var at: Array = _index.get(e.id, [])
	if at.is_empty():
		l.text = "where: nowhere yet (no territory holds it now)"
		return
	var how: String = {"organisms": "arrive there", "forms": "walk out to its quarter", "srungma": "stand by it on the rim", "summits": "climb to the top of its range"}.get(e.page, "")
	l.text = "in %d territor%s · %s" % [at.size(), "y" if at.size() == 1 else "ies", how]
	var reg = get_node_or_null("/root/Registry")
	if reg == null:
		return
	# Here, where you stand: say where to walk (the nearest find is the best one).
	var here := _here()
	if here != "" and at.has(here):
		var h := Label.new()
		h.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		h.add_theme_color_override("font_color", Color("#64e3a8"))
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var hq: Dictionary = reg.get_territory(here)
		var where_here := "right here"
		if e.page == "forms":
			var fs: Dictionary = SpecimenBook.finds_of(hq).quarters
			for sd in fs:
				if fs[sd] == e.id:
					where_here = "HERE · walk out to the %s quarter (past %d m)" % [sd, int(SpecimenBook.QUARTER_FROM_M)]
		elif e.page == "srungma":
			where_here = "HERE · awake on the package rim, by its two lit pads"
		h.text = where_here
		v.add_child(h)
	var best := at.duplicate()
	best.sort_custom(func(a, b): return _dev_rank(a) > _dev_rank(b))
	for a in best.slice(0, HUNT_SHOWN):
		var q: Dictionary = reg.get_territory(a)
		if q.is_empty():
			continue
		var side := ""
		if e.page == "forms":
			var fs: Dictionary = SpecimenBook.finds_of(q).quarters
			for s in fs:
				if fs[s] == e.id:
					side = s
		var b := Button.new()
		b.text = "→ %s%s" % [String(q.get("name", a)).left(22), (" (%s)" % side) if side != "" else ""]
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		b.tooltip_text = "Warp to %s" % String(q.get("name", a))
		b.pressed.connect(func():
			var tree := get_tree()
			close()
			Warp.to(tree, a))
		v.add_child(b)


## The territory you stand in (its address, lower case), or "".
func _here() -> String:
	var tree := get_tree()
	if tree and tree.current_scene and tree.current_scene.get("territory") is Dictionary:
		return String((tree.current_scene.get("territory") as Dictionary).get("address", "")).to_lower()
	return ""


## A territory's development for ordering the hunt (the snapshot's Hypobar total; unmeasured last).
static func _dev_rank(address: String) -> int:
	var rec := DevelopmentSnapshot.lookup(address)
	if rec.is_empty():
		return -1
	return Development.tier_of(BigInt.from_decimal(String(rec.get("hypo", "0"))))


## Today's expeditions: the day's three tasks (the same for everyone, from the chain's first block of the UTC day), what
## you have done, where to go for the rest; your streak and the titles it and the book have earned.
func _today_page(ex: Dictionary) -> void:
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ex.state != "ok":
		head.text = "Today's expeditions come from the first PulseChain block after 00:00 UTC (the daily challenge's block): %s" % (
			"not read (—). Try again shortly." if ex.state == "failed" else "reading it…")
		_grid.add_child(head)
		return
	head.text = "%s · three tasks, the same for everyone, from block %d · %s · done by going there today (already in your book counts)" % [
		String(ex.day), int(ex.block), String(ex.left_text)]
	_grid.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_grid.add_child(row)
	var done: Dictionary = ex.done
	for t in ex.tasks:
		var card := PanelContainer.new()
		var have := done.has(String(t.id))
		var sb := DeepFieldTheme.accent_style(Color("#64e3a8") if have else Color("#ffd36b"), 0.9)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", sb)
		card.custom_minimum_size = Vector2(300, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		card.add_child(v)
		var n := Label.new()
		n.text = ("✓ " if have else "◆ ") + String(t.title)
		n.add_theme_color_override("font_color", Color("#64e3a8") if have else Color("#ffd36b"))
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		var w := Label.new()
		w.theme_type_variation = "MutedLabel"
		w.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.text = "%s\n%s" % [String(t.what), String(t.how)]
		v.add_child(w)
		if have:
			var d: Dictionary = done[String(t.id)]
			var dl := Label.new()
			dl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			dl.add_theme_color_override("font_color", Color("#64e3a8"))
			dl.text = "done at %s%s" % [String(d.get("where", "—")), (" · block %d" % int(d.get("block", -1))) if int(d.get("block", -1)) >= 0 else ""]
			v.add_child(dl)
		elif String(t.kind) != "rally":
			var e := SpecimenBook.entry(String(t.id))
			if not e.is_empty():
				_hunt(v, e)
		row.add_child(card)
	var st := Label.new()
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var best := int(ex.best)
	var nt := Expeditions.next_title(best)
	var earned := Expeditions.titles(best, _found)
	st.text = "Streak: %d day%s in a row (your best %d)%s\nTitles: %s" % [int(ex.streak), "" if int(ex.streak) == 1 else "s", best,
		(" · next title, %s, at %d days" % nt) if not nt.is_empty() else "", ", ".join(earned) if not earned.is_empty() else "none yet (a 3-day streak, or a finished page of the book)"]
	st.add_theme_color_override("font_color", Color("#ffd36b"))
	_grid.add_child(st)


func _meteorite_page() -> void:
	var t := Label.new()
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.text = "A meteor shower comes when a weather window's block hash rolls one (the same for everyone). Its strikes land at points the hash decides, and each crater holds a meteorite until the window ends: walk into it. The front door's Weather now lists the showers across Dysnomia this window."
	_grid.add_child(t)
	var any := false
	for id in _found:
		if not String(id).begins_with("meteorite:"):
			continue
		any = true
		var f: Dictionary = _found[id]
		var parts := String(id).split(":")
		var l := Label.new()
		l.add_theme_color_override("font_color", Color("#ffb46b"))
		l.text = "☄ %s · window %s, strike %s%s" % [String(f.get("where", "—")), parts[2] if parts.size() > 2 else "—", parts[3] if parts.size() > 3 else "—",
			(" · block %d" % int(f.get("block", -1))) if int(f.get("block", -1)) >= 0 else ""]
		_grid.add_child(l)
	if not any:
		var n := Label.new()
		n.theme_type_variation = "MutedLabel"
		n.text = "None yet."
		_grid.add_child(n)


## WP 20.11: the errands you finished with a party of three (this computer): where, your role, with whom, when.
func _errand_page(errands: Array) -> void:
	var t := Label.new()
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.text = "Three of you, one errand: in a party of three, one finds the key (a cel of the town), one opens the lock (a thing indoors, once the key is in), one walks the route (four stops in %d minutes). Each undo takes back only your own step (her \"undo isolated\"). The steps are your party's word over the game server, never a chain fact; this page is this computer's." % (Errand.ROUTE_S / 60)
	_grid.add_child(t)
	if errands.is_empty():
		var n := Label.new()
		n.theme_type_variation = "MutedLabel"
		n.text = "None yet: arrive in a town with two friends (or Join me), then /errand."
		_grid.add_child(n)
		return
	var reg = get_node_or_null("/root/Registry")
	var net = get_node_or_null("/root/Net")
	var name_of := func(w: String) -> String:
		return String(net.names.display(w)) if net != null and net.get("names") != null else NetProto.short_wallet(w)  # the chain's name
	for i in range(errands.size() - 1, -1, -1):
		var e: Dictionary = errands[i]
		var q := String(e.get("qing", ""))
		var town := String((reg.call("get_territory", q) as Dictionary).get("name", "")) if reg else ""
		var l := Label.new()
		l.add_theme_color_override("font_color", Color("#ffd36b"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = "◇ %s · you were the %s · with %s · %s" % [town if town != "" else NetProto.short_wallet(q), String(e.get("role", "—")),
			", ".join((e.get("with", []) as Array).map(func(w): return name_of.call(String(w)))),
			Time.get_datetime_string_from_unix_time(int(e.get("at", 0)), true).left(16) + " UTC (this computer's clock)"]
		_grid.add_child(l)
