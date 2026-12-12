class_name SeekView
extends Control
## Seek (WP 20.7, LEARNINGS §127; rules in Seek, the read in SeekRead, the word book in WordBook). `> seek <word>` or
## `/seek <word>` in the chat bar opens it over the room you are in:
##   Praxis (her first gate): the shaft on the left lights downward while the room's history is read, window by window;
##   Poiesis: each line that says the word opens one of her 64 petals (the rose in the middle; its row on the right:
##            speaker, block, tx);
##   Odoiporikon: "Carry it up" takes the picked line up her 40 landings (8 taxons × 5 classes); at the top it can be quoted
##            (the chat bar opens with the quote: you post it, the full write path) or kept in your pack (this computer).
## The word is caught in your word book at the newest line that says it. Esc closes.

const W := 1180.0
const H := 600.0
const GOLD := Color("#e7c36b")
const LAVENDER := Color("#c9b8ea")
const CYAN := Color("#7fe7ff")
const DIM := Color(1, 1, 1, 0.16)

var word := ""
var room_name := ""
var state: Dictionary = {}
var picked := -1
var preview := false      ## a tool's shot: drawn from a given state, nothing kept
var _reader: SeekRead
var _t := 0.0
var _poiesis_t := 0.0     ## Poiesis lit for a moment after a petal opens
var _carry_t := -1.0      ## Odoiporikon: < 0 not carrying; then 0 … Seek.CARRY_S
var _carried := false
var _feed_qing := ""
var _mouse_before := Input.MOUSE_MODE_CAPTURED

var _card: PanelContainer
var _head: Label
var _gates: Label
var _shaft: Control
var _rose: Control
var _list: VBoxContainer
var _status: Label
var _carry_b: Button
var _quote_b: Button
var _keep_b: Button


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
	_card = PanelContainer.new()
	var sb := DeepFieldTheme.panel_style(GOLD)
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_card.add_theme_stylebox_override("panel", sb)
	_card.custom_minimum_size = Vector2(W, H)
	center.add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card.add_child(v)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	v.add_child(_head)
	_gates = Label.new()
	_gates.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	v.add_child(_gates)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_shaft = Control.new()
	_shaft.custom_minimum_size = Vector2(150, 400)
	_shaft.draw.connect(_draw_shaft)
	row.add_child(_shaft)
	_rose = Control.new()
	_rose.custom_minimum_size = Vector2(400, 400)
	_rose.draw.connect(_draw_rose)
	row.add_child(_rose)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(540, 400)
	row.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	sc.add_child(_list)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_status)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	v.add_child(bar)
	_carry_b = _button(bar, "Carry it up", _start_carry)
	_quote_b = _button(bar, "Quote it", _quote)
	_keep_b = _button(bar, "Keep it", _keep)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	_button(bar, "Close (%s)" % ControlsHelp.key_of("ui_cancel"), close)
	var foot := Label.new()
	foot.theme_type_variation = "MutedLabel"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.custom_minimum_size = Vector2(W - 40, 0)
	foot.text = "From Maria's work: Praxis · Poiesis · Odoiporikon (37 + 29 + 41 = 107 ns), the Gypsrosen's 64 petals, 40 stations = 8 taxons × 5 classes (the root prompt). Ours: the read, the drawing, the quote and the word book (this computer)."
	v.add_child(foot)
	_refresh()


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 34)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## Opens over the tree on the room you are in (ChatFeed.current) and starts Praxis.
static func open_for(tree: SceneTree, p_word: String) -> SeekView:
	var old := tree.root.get_node_or_null("SeekLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "SeekLayer"
	var v := SeekView.new()
	layer.add_child(v)
	tree.root.add_child(layer)
	v.begin(p_word)
	return v


func begin(p_word: String) -> void:
	word = p_word
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ChatInputGuard.suspend()
	var cf := get_node_or_null("/root/ChatFeed")
	var feed: RoomFeed = cf.current if cf else null
	if feed == null:
		room_name = "—"
		state = Seek.start(word, -1, -1)
		state["failed"] = true
		state["done"] = true
		_refresh()
		return
	_feed_qing = feed.qing
	room_name = "the Void" if feed.mode == "void" else String(feed.territory.get("name", NetProto.short_wallet(feed.qing)))
	var from := SeekRead.first_block(feed.mode, feed.territory)
	var head: int = await Chain.refresh_head()
	if not is_inside_tree():
		return
	_reader = SeekRead.new()
	_reader.stepped.connect(_on_step)
	await _reader.run(word, feed.emitter(), feed.mode != "void", from, head)
	if not is_inside_tree():
		return
	var found: Array = state.get("found", [])
	if not found.is_empty() and not preview:
		var w := Session.wallet
		WordBook.save_for(w, WordBook.catch_word(WordBook.load_for(w), word, found[0]))


## A tool's shot (PREVIEW): drawn from a given state.
func show_state(p_word: String, p_room: String, s: Dictionary, pick := -1, carry_f := -1.0) -> void:
	preview = true
	word = p_word
	room_name = p_room
	state = s
	picked = pick
	_carry_t = carry_f * Seek.CARRY_S if carry_f >= 0.0 else -1.0
	_carried = carry_f >= 1.0
	_fill_list()
	_refresh()


func _on_step(s: Dictionary) -> void:
	var before := (state.get("found", []) as Array).size()
	state = s
	if (s.get("found", []) as Array).size() > before:
		_poiesis_t = 0.6
		_fill_list()
	_refresh()


func _fill_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)  # out now, so the rows' indices are the petals' (the highlight in _refresh)
		c.queue_free()
	var found: Array = state.get("found", [])
	for i in found.size():
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		b.custom_minimum_size = Vector2(520, 28)
		b.text = "%2d  %s" % [i + 1, Seek.row_of(found[i], 60)]
		b.tooltip_text = String(found[i].get("text", ""))
		b.pressed.connect(_pick.bind(i))
		_list.add_child(b)


func _pick(i: int) -> void:
	if _carry_t >= 0.0 and not _carried:
		return  # on the way up
	picked = i
	_carry_t = -1.0
	_carried = false
	_refresh()


func _start_carry() -> void:
	if picked < 0:
		return
	_carry_t = 0.0
	_carried = false
	_refresh()


func _quote() -> void:
	var found: Array = state.get("found", [])
	if not _carried or picked < 0 or picked >= found.size():
		return
	var q := Seek.quote_of(found[picked])
	close()
	if ChatFeed.hud and ChatFeed.bar_allowed():
		ChatFeed.hud.bar.open(q)  # you post it, or not: the bar's own path (simulate, sign, receipt)


func _keep() -> void:
	var found: Array = state.get("found", [])
	if not _carried or picked < 0 or picked >= found.size() or preview:
		return
	var w := Session.wallet
	WordBook.save_for(w, WordBook.keep(WordBook.load_for(w), found[picked], word))
	_status.text = "Kept in your pack (this computer): %s" % Seek.quote_of(found[picked])
	_keep_b.disabled = true


func close() -> void:
	if _reader:
		_reader.cancel()
	ChatInputGuard.restore()
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer and layer.name == "SeekLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	_t += delta
	_poiesis_t = maxf(_poiesis_t - delta, 0.0)
	if _carry_t >= 0.0 and not _carried:
		_carry_t += delta
		if _carry_t >= Seek.CARRY_S:
			_carry_t = Seek.CARRY_S
			_carried = true
			_refresh()
	_shaft.queue_redraw()
	_rose.queue_redraw()
	_gates.text = _gates_text()


func _gate_now() -> String:
	if _carry_t >= 0.0:
		return "odoiporikon"
	if _poiesis_t > 0.0 or bool(state.get("done", false)):
		return "poiesis"
	return "praxis"


func _gates_text() -> String:
	var g := _gate_now()
	var parts: Array = []
	for x in Seek.GATES:
		var s := "%s (%s, %d ns)" % [String(x["name"]).to_upper(), x["en"], int(x["ns"])]
		parts.append(("▶ " + s) if String(x["key"]) == g else s)
	return "  ·  ".join(parts)


func _refresh() -> void:
	_head.text = "SEEK  '%s'  ·  %s" % [word, room_name]
	if preview:
		_head.text = "PREVIEW (a tool's shot) · " + _head.text
	_status.text = Seek.result_line(state) if not state.is_empty() else "seeking…"
	if _carry_t >= 0.0 and picked >= 0:  # the search's line stays: what was read is always said
		var c := Seek.carry_at(_carry_t)
		_status.text += "  ·  " + ("line %d carried up: quote it (you post it) or keep it in your pack." % (picked + 1) if _carried else
			"Odoiporikon: landing %d of %d (taxon %d, class %d)…" % [int(c["station"]) + 1, Seek.STATIONS, int(c["taxon"]), int(c["class"])])
	elif picked >= 0:
		_status.text += "  ·  line %d picked: carry it up." % (picked + 1)
	var rows := _list.get_children()
	for i in rows.size():
		if i == picked:
			(rows[i] as Button).add_theme_color_override("font_color", GOLD)
		else:
			(rows[i] as Button).remove_theme_color_override("font_color")
	var found: Array = state.get("found", [])
	_carry_b.disabled = picked < 0 or picked >= found.size() or (_carry_t >= 0.0 and not _carried)
	_quote_b.disabled = not _carried
	_keep_b.disabled = not _carried or preview
	_gates.text = _gates_text()


# --- Drawing (ours) --------------------------------------------------------------------------------

func _draw_shaft() -> void:
	var s := _shaft.size
	var x := s.x * 0.5
	var top := 16.0
	var bot := s.y - 16.0
	var font := DeepFieldTheme.mono_font()
	_shaft.draw_line(Vector2(x, top), Vector2(x, bot), LAVENDER * Color(1, 1, 1, 0.5), 2.0)
	for st in Seek.STATIONS:
		var y := bot - (bot - top) * float(st) / float(Seek.STATIONS - 1)
		var major := st % Seek.CLASSES == 0
		var lit := _carry_t >= 0.0 and st <= int(Seek.carry_at(_carry_t)["station"])
		var col := GOLD if lit else (LAVENDER if major else DIM)
		_shaft.draw_line(Vector2(x - (18.0 if major else 9.0), y), Vector2(x + (18.0 if major else 9.0), y), col, 2.0 if major else 1.0)
		if major:
			_shaft.draw_string(font, Vector2(x + 24.0, y + 6.0), "T%d" % (st / Seek.CLASSES + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, DeepFieldTheme.FS_MIN, col)
	# Praxis: the light goes down as the history is read (the top is the head, the bottom the room's first block).
	var p := Seek.progress(state) if not state.is_empty() else 0.0
	if p > 0.0:
		var yb := top + (bot - top) * p
		_shaft.draw_rect(Rect2(x - 4.0, top, 8.0, yb - top), CYAN * Color(1, 1, 1, 0.35 + 0.15 * sin(_t * 5.0)))
		_shaft.draw_circle(Vector2(x, yb), 6.0, CYAN)
	if _carry_t >= 0.0:
		var f := float(Seek.carry_at(_carry_t)["f"])
		var yc := bot - (bot - top) * f
		_shaft.draw_circle(Vector2(x, yc), 9.0, GOLD)
		_shaft.draw_circle(Vector2(x, yc), 14.0, GOLD * Color(1, 1, 1, 0.3), false, 2.0)


func _draw_rose() -> void:
	var s := _rose.size
	var c := s * 0.5
	var r0 := 34.0
	var r1 := minf(s.x, s.y) * 0.5 - 12.0
	var found: Array = state.get("found", [])
	for k in Seek.PETALS:
		var a := Seek.petal_angle(k)
		var open := k < found.size()
		var half := TAU / Seek.PETALS * 0.42
		var pts := PackedVector2Array([c + Vector2.from_angle(a) * r0, c + Vector2.from_angle(a - half) * (r0 + (r1 - r0) * 0.55),
			c + Vector2.from_angle(a) * r1, c + Vector2.from_angle(a + half) * (r0 + (r1 - r0) * 0.55)])
		if open:
			var col := GOLD if k != picked else Color.WHITE
			if k == found.size() - 1 and _poiesis_t > 0.0:
				col = col.lerp(CYAN, _poiesis_t)
			_rose.draw_colored_polygon(pts, col * Color(1, 1, 1, 0.85))
		pts.append(pts[0])
		_rose.draw_polyline(pts, (GOLD if open else DIM), 1.0, true)
	_rose.draw_circle(c, r0 - 6.0, Color(0.06, 0.05, 0.09))
	_rose.draw_arc(c, r0 - 6.0, 0, TAU, 48, LAVENDER * Color(1, 1, 1, 0.6), 1.5)
	var font := DeepFieldTheme.mono_font()
	var n := found.size() + int(state.get("more", 0))
	var t := str(n) if bool(state.get("done", false)) or n > 0 else "…"
	_rose.draw_string(font, c + Vector2(-40, 8), t, HORIZONTAL_ALIGNMENT_CENTER, 80, DeepFieldTheme.FS_LEAD, GOLD)
