class_name NymPanel
extends Control
## Her acronym game, open (WP 20.16, LEARNINGS §131; rules in Nym, reads in NymRead). `/nym` in the chat bar, the console's
## "Nym" row (it walks you to the Room's door) or `> nym`. Over the room you are in:
##   the round's letters, read from her libStrings at the round's block (RandomAcronym as a call: nothing sent);
##   your phrase, with our preview of her rule as you type;
##   "Post it": the room line "🔤 nym <round> <phrase>" through the chat's own write path (simulate → sign → receipt);
##   the round's answers from the room's lines, each judged by her CheckAcronym (✓ / ✗ / "—" unread), the first ✓ marked.
## Esc closes. Nothing is paid or minted: her NYM prizes and votes are not here.

const W := 1000.0
const H := 560.0
const GOLD := Color("#e7c36b")
const GREEN := Color("#8ee6a1")
const RED := Color("#ff8a8a")
const REFRESH_S := 4.0

var room_name := ""
var qing := ""
var rnd := -1
var head := -1
var letters := {}          ## NymRead.letters: {state, letters?, why?}
var rows: Array = []       ## Nym.board
var covered := false       ## the room's lines are read back to the round's start (Nym.covered); else the board is "—"
var preview := false       ## a tool's shot: drawn from given values, nothing read or kept
var _t := 0.0
var _busy := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED

var _head: Label
var _letters: Label
var _info: Label
var _edit: LineEdit
var _hint: Label
var _post: Button
var _list: VBoxContainer
var _status: Label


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
	_letters = Label.new()
	_letters.theme_type_variation = "DisplayLabel"
	_letters.add_theme_font_size_override("font_size", 64)
	_letters.add_theme_color_override("font_color", GOLD)
	_letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_letters)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(W - 40, 0)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = "your phrase: one word for each letter"
	_edit.max_length = Nym.PHRASE_MAX
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size = Vector2(0, 38)
	_edit.text_changed.connect(func(_t2): _refresh())
	_edit.text_submitted.connect(func(_t2): _post_it())
	row.add_child(_edit)
	_post = Button.new()
	_post.text = "Post it"
	_post.custom_minimum_size = Vector2(140, 38)
	_post.tooltip_text = "A room line on chain (gas only): simulated, signed in your wallet, its receipt read."
	_post.pressed.connect(_post_it)
	row.add_child(_post)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	v.add_child(_hint)
	var cap := Label.new()
	cap.theme_type_variation = "MutedLabel"
	cap.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	cap.text = "THIS ROUND'S ANSWERS · judged by the CheckAcronym"
	v.add_child(cap)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(W - 40, 150)
	v.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	sc.add_child(_list)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_status)
	var bar := HBoxContainer.new()
	v.add_child(bar)
	var foot := Label.new()
	foot.theme_type_variation = "MutedLabel"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.text = "From Maria's work: libStrings' RandomAcronym and CheckAcronym; the Nym's 2–6 letters and 10-minute rounds. Ours: a round is %d blocks, answers are room lines, the first ✓ is marked; no NYM is paid and there are no votes." % Nym.ROUND_BLOCKS
	bar.add_child(foot)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.custom_minimum_size = Vector2(140, 34)
	close_b.pressed.connect(close)
	bar.add_child(close_b)


## Opens over the tree on the room you are in (ChatFeed.current).
static func open_for(tree: SceneTree) -> NymPanel:
	var old := tree.root.get_node_or_null("NymLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "NymLayer"
	var p := NymPanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin()
	return p


func begin() -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ChatInputGuard.suspend()
	var feed: RoomFeed = ChatFeed.current
	if feed != null:
		qing = feed.qing
		room_name = "the Void" if feed.mode == "void" else String(feed.territory.get("name", NetProto.short_wallet(feed.qing)))
	_edit.grab_focus.call_deferred()
	_refresh()
	_read()


## A phrase typed before the letters were read ("/nym …" in the chat bar): it waits in the line, nothing is posted.
func set_draft(t: String) -> void:
	_edit.text = t
	_edit.caret_column = t.length()
	_refresh()


## A tool's shot (PREVIEW): drawn from given values.
func show_state(p_room: String, p_round: int, p_head: int, p_letters: Dictionary, p_rows: Array, draft := "") -> void:
	preview = true
	room_name = p_room
	rnd = p_round
	head = p_head
	letters = p_letters
	rows = p_rows
	_edit.text = draft
	_fill()
	_refresh()


func _read() -> void:
	if preview or _busy or not is_inside_tree():
		return
	_busy = true
	head = await Chain.refresh_head()
	if not is_inside_tree():
		return
	var r := Nym.round_of(head)
	if r != rnd:
		rnd = r
		letters = {"state": "reading"}
		_refresh()
		letters = await NymRead.letters(rnd)
		if not is_inside_tree():
			return
	var feed: RoomFeed = ChatFeed.current
	var ans := Nym.answers(feed.lines if feed != null else [], rnd)
	var verdicts := {}
	if String(letters.get("state", "")) == "read" and not ans.is_empty():
		verdicts = await NymRead.referee(String(letters["letters"]), ans.map(func(a): return String(a["phrase"])))
		if not is_inside_tree():
			return
	rows = Nym.board(ans, verdicts)
	var oldest := -1
	if feed != null:
		for l in feed.lines:
			var b := int(l.get("block", -1))
			if b >= 0 and (oldest < 0 or b < oldest):
				oldest = b
	covered = feed != null and Nym.covered(feed.loaded_limit > 0 and not feed.loading, feed.scanned_from, feed.capped, oldest, rnd)
	_busy = false
	_fill()
	_refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t >= REFRESH_S:
		_t = 0.0
		_read()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if rows.is_empty():
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		l.text = "None yet this round." if String(letters.get("state", "")) == "read" and (covered or preview) \
			else "— (the room's lines for this round aren't read yet)"
		_list.add_child(l)
		return
	for r in rows:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.custom_minimum_size = Vector2(W - 60, 0)
		var mark := String(r["mark"])
		l.add_theme_color_override("font_color", GREEN if mark == "✓" else (RED if mark == "✗" else DeepFieldTheme.MUTED))
		l.text = "%s %s%s · %s · block %s%s" % [mark, "★ first · " if bool(r["first"]) else "", String(r["who"]), String(r["phrase"]),
			TokenFormat.group(str(int(r["block"]))), ("  " + NetProto.short_wallet(String(r["tx"]))) if String(r["tx"]) != "" else ""]
		l.tooltip_text = "CheckAcronym(\"%s\", phrase): %s. Line block %d, tx %s." % [String(letters.get("letters", "—")),
			{"✓": "true", "✗": "false"}.get(mark, "— (unread)"), int(r["block"]), String(r["tx"]) if String(r["tx"]) != "" else "—"]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_list.add_child(l)


func _refresh() -> void:
	_head.text = "NYM · ACRONYM GAME · %s%s" % [room_name if room_name != "" else "—", " · PREVIEW" if preview else ""]
	var st := String(letters.get("state", ""))
	var lt := String(letters.get("letters", ""))
	_letters.text = Nym.spaced(lt) if st == "read" else ("…" if st == "reading" or st == "" else "—")
	var left := Nym.blocks_left(rnd, head)
	match st:
		"read":
			_info.text = "Read at block %s: RandomAcronym(%d) on the libStrings, as a call (nothing sent); the same letters for everyone · %s" % [
				TokenFormat.group(str(rnd)), Nym.MAX_LENGTH, ("≈ %d min left (%d blocks)" % [maxi(1, left * 10 / 60), left]) if left > 0 else "the round is over: the next letters at block %s" % TokenFormat.group(str(rnd + Nym.ROUND_BLOCKS))]
		"reverts":
			_info.text = "libStrings refused at block %s (%s): no letters this round (—)." % [TokenFormat.group(str(rnd)), String(letters.get("why", "—"))]
		"unread":
			_info.text = "The round's letters could not be read (—): the node didn't answer. They are read again in a moment."
		_:
			_info.text = "Reading the round's letters from the libStrings…"
	var why := Nym.hint(lt if st == "read" else "", _edit.text)
	_hint.text = ("fits the rule (our preview: the CheckAcronym judges the posted line)" if why == "" else why)
	_hint.add_theme_color_override("font_color", GREEN if why == "" else DeepFieldTheme.MUTED)
	_post.disabled = why != "" or left <= 0 or ChatFeed.current == null or preview
	var mine := rows.filter(func(r): return String(r["mark"]) == "✓").size()
	var count := str(rows.size()) if covered or preview or not rows.is_empty() else "—"
	_status.text = "%s answer%s this round · %d fit the rule%s" % [count, "" if rows.size() == 1 else "s", mine,
		(" · the round ends in %d block%s: a line mined after it doesn't count" % [left, "" if left == 1 else "s"]) if left > 0 and left <= 3 else ""]


func _post_it() -> void:
	if _post.disabled:
		return
	var why: String = ChatFeed.run_verb("/nym " + _edit.text)
	_status.text = why if why != "" else "Posting “%s” to this room (simulate → sign → receipt): it shows here once mined." % Nym.line_of(rnd, _edit.text)
	if why == "":
		_edit.text = ""


func close() -> void:
	ChatInputGuard.restore()
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer and layer.name == "NymLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
