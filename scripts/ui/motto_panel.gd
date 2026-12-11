class_name MottoPanel
extends Control
## A town's motto, open (WP 23.1; rules in Motto, reads in MottoRead). `/motto` in the chat bar, over the room you are in:
##   the motto that stands, who backs it, since which block;
##   every other motto posted here with its two measures and what it still needs to take over;
##   "Post my motto" (the line "📜 motto <words>") and "Back it" (the line "📜 aye <tx>"): ordinary room lines through
##   the chat's own write path (simulate → sign → receipt), nothing else signed;
##   the mottos that stood before, with the blocks they stood between.
## Esc closes.

const W := 1000.0
const H := 580.0
const GOLD := Color("#e7c36b")

var room_name := ""
var qing := ""
var read := {}          ## MottoRead.read
var my_soul := ""
var preview := false
var _busy := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED

var _head: Label
var _words: Label
var _by: Label
var _rule: Label
var _edit: LineEdit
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
	_words = Label.new()
	_words.theme_type_variation = "DisplayLabel"
	_words.add_theme_font_size_override("font_size", 40)
	_words.add_theme_color_override("font_color", GOLD)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_words)
	_by = Label.new()
	_by.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_by.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_by.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_by)
	_rule = Label.new()
	_rule.theme_type_variation = "MutedLabel"
	_rule.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule.custom_minimum_size = Vector2(W - 40, 0)
	_rule.text = "A motto takes over only with MORE backers AND MORE of their Hypobar here than the one standing. Each backer's " \
		+ "Hypobar counts as it was at the block of their own 📜 line: stoke first, then back. One motto a player: your latest line."
	v.add_child(_rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = "your words for this town (up to %d characters)" % Motto.WORDS_MAX
	_edit.max_length = Motto.WORDS_MAX
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size = Vector2(0, 38)
	_edit.text_submitted.connect(func(_t): _post_mine())
	row.add_child(_edit)
	_post = Button.new()
	_post.text = "Post my motto"
	_post.custom_minimum_size = Vector2(170, 38)
	_post.tooltip_text = "A room line on chain (gas only): simulated, signed in your wallet, its receipt read. It backs your own words."
	_post.pressed.connect(_post_mine)
	row.add_child(_post)
	var cap := Label.new()
	cap.theme_type_variation = "MutedLabel"
	cap.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	cap.text = "EVERY MOTTO POSTED HERE · since block %s" % TokenFormat.group(str(Motto.FROM_BLOCK))
	v.add_child(cap)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(W - 40, 170)
	v.add_child(sc)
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
	v.add_child(bar)
	var foot := Label.new()
	foot.theme_type_variation = "MutedLabel"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.text = "From Maria's work: a standing word replaced only on two measures at once, and the replaced one kept with its blocks. Ours: the " \
		+ "measures (backers, their Hypobar here), the 📜 lines. Nothing is paid or minted; it lives in this room's lines."
	bar.add_child(foot)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.custom_minimum_size = Vector2(140, 34)
	close_b.pressed.connect(close)
	bar.add_child(close_b)


## Opens over the tree on the room you are in (ChatFeed.current).
static func open_for(tree: SceneTree, draft := "") -> MottoPanel:
	var old := tree.root.get_node_or_null("MottoLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "MottoLayer"
	var p := MottoPanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin(draft)
	return p


func begin(draft := "") -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ChatInputGuard.suspend()
	var feed: RoomFeed = ChatFeed.current
	if feed != null and feed.mode != "void":
		qing = feed.qing
		room_name = String(feed.territory.get("name", NetProto.short_wallet(feed.qing)))
	if Session.player != null and Session.player.ok:
		my_soul = Session.player.soul  # LAU.Saat(1): the Soul a room line carries
	_edit.text = draft
	_edit.grab_focus.call_deferred()
	_refresh()
	_read()


## A tool's shot (PREVIEW): drawn from a given read, nothing posted.
func show_state(p_room: String, p_read: Dictionary, p_soul := "") -> void:
	preview = true
	room_name = p_room
	read = p_read
	my_soul = p_soul
	_refresh()


func _read() -> void:
	if qing == "" or _busy:
		return
	_busy = true
	_status.text = "Reading this room's 📜 lines and each backer's Hypobar at their line's block…"
	read = await MottoRead.read(qing, true)
	_busy = false
	if is_inside_tree():
		_status.text = "" if bool(read.get("ok", false)) else "Not read: %s" % String(read.get("error", "—"))
		_refresh()


func _refresh() -> void:
	_head.text = "THE TOWN'S MOTTO · %s%s" % [room_name.to_upper() if room_name != "" else "—", "  (PREVIEW)" if preview else ""]
	_post.disabled = qing == "" and not preview
	if qing == "" and not preview:
		_words.text = "—"
		_by.text = "A motto belongs to a QING's room: open this in a territory or one of its places."
		return
	var r: Dictionary = read.get("result", {})
	var t := Motto.sign_text(r, bool(read.get("ok", false)) or preview)
	_words.text = String(t[0]) if not read.is_empty() else "reading…"
	var st: Dictionary = r.get("standing", {})
	_by.text = ("%s · since block %s  ·  %s%s" % [String(st["by"]) if String(st["by"]) != "" else "—", TokenFormat.group(str(int(st["since"]))),
		Motto.line_text(st), " · later lines —" if String(r.get("state", "")) == "partial" else ""]) if not st.is_empty() else String(t[1])
	for c in _list.get_children():
		c.queue_free()
	for row in r.get("mottos", []):
		_list.add_child(_row(r, row))
	for f in r.get("fallen", []):
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		l.text = "✝ “%s” · %s · stood from block %s to %s" % [String(f["words"]), String(f["by"]),
			TokenFormat.group(str(int(f["from"]))), TokenFormat.group(str(int(f["to"])))]
		_list.add_child(l)
	if r.get("mottos", []).is_empty() and not read.is_empty():
		var l2 := Label.new()
		l2.theme_type_variation = "MutedLabel"
		l2.text = "No motto has been posted here yet: the first one stands."
		_list.add_child(l2)


func _row(r: Dictionary, row: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var mark := Label.new()
	mark.custom_minimum_size = Vector2(24, 0)
	mark.text = "★" if bool(row["standing"]) else "·"
	mark.add_theme_color_override("font_color", GOLD if bool(row["standing"]) else DeepFieldTheme.MUTED)
	h.add_child(mark)
	var t := Label.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var need := "" if bool(row["standing"]) else "  ·  needs " + Motto.needs_text(Motto.needs(r, String(row["tx"])))
	t.text = "“%s”  ·  %s  ·  %s%s" % [String(row["words"]), String(row["by"]), Motto.line_text(row), need]
	if bool(row["standing"]):
		t.add_theme_color_override("font_color", Color.WHITE)
	h.add_child(t)
	var mine := my_soul != "" and String(row["soul"]) == my_soul
	var b := Button.new()
	b.text = "Yours" if mine else "Back it"
	b.disabled = mine or preview
	b.custom_minimum_size = Vector2(110, 32)
	b.tooltip_text = "Posts the room line “%s” (simulate → sign → receipt). Your backing moves to it; one motto a player." % Motto.aye_for(String(row["tx"]))
	b.pressed.connect(_back.bind(String(row["tx"]), String(row["words"])))
	h.add_child(b)
	return h


func _post_mine() -> void:
	var w := Motto.clean(_edit.text)
	if w == "":
		_status.text = "Say your words first (up to %d characters)." % Motto.WORDS_MAX
		return
	var why: String = ChatFeed.run_verb("/motto " + w)
	_status.text = why if why != "" else "Posting “%s” here (simulate → sign → receipt): it shows once mined and read." % Motto.line_for(w)
	if why == "":
		_edit.text = ""


func _back(tx: String, words: String) -> void:
	var why: String = ChatFeed.post_line(Motto.aye_for(tx))
	_status.text = why if why != "" else "Backing “%s” (simulate → sign → receipt): counted once mined and read." % words


func close() -> void:
	ChatInputGuard.restore()
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer and layer.name == "MottoLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
