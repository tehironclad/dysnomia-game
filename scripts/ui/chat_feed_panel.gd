class_name ChatFeedPanel
extends PanelContainer
## The room's chat, docked bottom-left of the HUD: always there in a territory
## (and the arcade and the pub), the QING's own colours on its header.
##
## - On arrival it greets you with the room's last words (the newest lines
##   read from the chain), so a room you walk into already has a voice.
## - The latest ROWS lines stay: each with its speaker's face (their avatar
##   head) and colour, and how long ago (from the block; hover: the block).
##   Older lines fade back but never vanish; a new line slides in with a soft
##   tick and a flash; a line that names you (your Username) stands out in
##   gold with its own chime.
## - Your own lines show their state (signing…, on chain · block N, or why not).
## - U folds the dock to its header (an unread count shows there); Y opens the
##   scrollable history (hover a line for its block, tx and source).
## Loading, empty, unavailable and quiet are four different states, each said.

const ROWS := 3  # WP 22.1: three lines on the HUD (Y: the whole history)
const WIDTH := 540.0  # HudLayout.DOCK_W
const GREET_S := 22.0  # how long the arrival greeting heads the dock
const FRESH_S := 45.0  # a new line stays bright this long, then settles
const OWN_TTL := 12.0  # a posted/failed line of yours
const FACE_PX := 34.0
const HISTORY_W := 840.0  # the history opens beside the dock, clear of both columns
const GOLD := Color("#ffd27a")
const UI_PREFS := "user://ui.cfg"  # this machine's UI choices (the dock folded or not)

var header: Label
var party_row: Label  ## your party (NetParty): the others' names as written; hidden when none
var stat: Label
var unread_chip: Label
var sub: Label
var rows: VBoxContainer
var own: VBoxContainer
var foot: HBoxContainer
var history: PanelContainer
var history_text: RichTextLabel
var history_sub: Label
var history_hover: Label
var unread := 0
var mentions := 0
var collapsed := false
var tint := DeepFieldTheme.ICE
var _feed: RoomFeed
var _row_nodes := {}  # line key → row Control
var _fresh := {}  # line key → time it arrived (this session)
var _own_shown := {}  # entry id → seconds left after done
var _t := 0.0
var _greet_until := 0.0
var _pulse := 0.0
var _style: StyleBoxFlat
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _keys := {}  # meta key → line (history hover)
var _focus_key := ""  # a line the history was opened at (Alerts: a card line or a toast), highlighted
var _who_key := ""  # a line clicked in the history: its speaker card stays under the lines (SoulBook, WP 20.15)
const HOVER_HINT := "Hover a line for its block, transaction and source; click it for who spoke."
## What the dock shows: "room" (this QING's chain lines) or "telegram" (the game server's
## Telegram group, NetTg: free text, not on chain). The Telegram tab exists only while the
## server bridges a group; 0 (`chat_source`) switches (ChatHud), and the bar's Telegram mode opens it.
var source := "room"
var tabs: HBoxContainer
var tg_rows: VBoxContainer
var _tab_room: Label
var _tab_tg: Label
var _tg_auto := false  # the bar's mode opened the Telegram tab (its other modes close it again)
var _tg_seen := 0      # Telegram lines when the tab was last looked at
const TG_BLUE := Color("#7cc7ff")


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	_style = DeepFieldTheme.accent_style(tint, 0.9)  # nearly solid: floating world labels behind it made the lines hard to read
	_style.content_margin_top = 8
	_style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", _style)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_theme_constant_override("separation", 10)
	col.add_child(head_row)
	header = Label.new()
	header.theme_type_variation = "DisplayLabel"
	header.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.clip_text = true
	head_row.add_child(header)
	party_row = Label.new()
	party_row.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	party_row.add_theme_color_override("font_color", Color("#ffd27a"))
	party_row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	party_row.clip_text = true
	party_row.text_direction = Control.TEXT_DIRECTION_LTR
	party_row.tooltip_text = "Your party: up to three players who arrived in this QING together (within %d s), or by a \"Join me\". The game server forms it; it is company, free, never on chain and never a score. /alone leaves it." % int(NetParty.WINDOW_S)
	party_row.mouse_filter = Control.MOUSE_FILTER_PASS
	party_row.visible = false
	col.add_child(party_row)
	stat = Label.new()
	stat.theme_type_variation = "MonoLabel"
	stat.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	head_row.add_child(stat)
	unread_chip = Label.new()
	unread_chip.theme_type_variation = "MonoLabel"
	unread_chip.add_theme_color_override("font_color", DeepFieldTheme.BLACK)
	var us := StyleBoxFlat.new()
	us.bg_color = GOLD
	us.set_corner_radius_all(9)
	us.content_margin_left = 8
	us.content_margin_right = 8
	unread_chip.add_theme_stylebox_override("normal", us)
	unread_chip.visible = false
	head_row.add_child(unread_chip)
	tabs = HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override("separation", 6)
	tabs.visible = false
	col.add_child(tabs)
	_tab_room = _tab_chip("ROOM · ON CHAIN")
	tabs.add_child(_tab_room)
	_tab_tg = _tab_chip("TELEGRAM · FREE")
	tabs.add_child(_tab_tg)
	tabs.add_child(DeepFieldTheme.key_chip(ControlsHelp.key_of("chat_source")))
	var tl := Label.new()
	tl.theme_type_variation = "MutedLabel"
	tl.text = "switch"
	tabs.add_child(tl)
	sub = Label.new()
	sub.theme_type_variation = "MutedLabel"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(WIDTH - 32, 0)
	col.add_child(sub)
	rows = VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 4)
	col.add_child(rows)
	tg_rows = VBoxContainer.new()
	tg_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tg_rows.add_theme_constant_override("separation", 4)
	tg_rows.visible = false
	col.add_child(tg_rows)
	own = VBoxContainer.new()
	own.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(own)
	foot = HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 6)
	col.add_child(foot)
	_build_foot()
	_build_history()


## The keys under the dock: talk, history, the quick lines, fold.
func _build_foot() -> void:
	for c in foot.get_children():
		c.queue_free()
	var keys := [[ControlsHelp.key_of("chat"), "talk"], [ControlsHelp.key_of("chat_history"), "history"],
			["1–4", "quick line"], [ControlsHelp.key_of("chat_dock"), "fold"]]
	if telegram_shown():
		keys.insert(2, [ControlsHelp.key_of("chat_source"), "Telegram" if source == "room" else "room"])
		keys.remove_at(3)  # the quick lines stay in the bar's own hint
	for kv in keys:
		foot.add_child(DeepFieldTheme.key_chip(String(kv[0])))
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.text = String(kv[1]) + "  "
		foot.add_child(l)


func _build_history() -> void:
	history = PanelContainer.new()
	var sb := DeepFieldTheme.accent_style(tint, 0.94)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	history.add_theme_stylebox_override("panel", sb)
	history.visible = false
	history.mouse_filter = Control.MOUSE_FILTER_STOP
	history.custom_minimum_size = Vector2(HISTORY_W, 700)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	history.add_child(col)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = "DisplayLabel"
	col.add_child(title)
	history_sub = Label.new()
	history_sub.theme_type_variation = "MutedLabel"
	history_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_sub.custom_minimum_size = Vector2(HISTORY_W - 50, 0)
	col.add_child(history_sub)
	history_text = RichTextLabel.new()
	history_text.bbcode_enabled = true
	history_text.scroll_following = true
	history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_text.custom_minimum_size = Vector2(HISTORY_W - 50, 460)
	history_text.add_theme_font_override("normal_font", DeepFieldTheme.mono_font())
	history_text.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_SMALL)
	history_text.meta_underlined = false
	history_text.meta_hover_started.connect(func(m): _hover(String(m)))
	history_text.meta_hover_ended.connect(func(_m):
		if _who_key == "":
			history_hover.text = HOVER_HINT)
	history_text.meta_clicked.connect(func(m): show_who(String(m)))
	col.add_child(history_text)
	history_hover = Label.new()
	history_hover.theme_type_variation = "MonoLabel"
	history_hover.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	history_hover.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_hover.custom_minimum_size = Vector2(HISTORY_W - 50, 0)
	history_hover.text = HOVER_HINT
	col.add_child(history_hover)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	col.add_child(f)
	for kv in [[ControlsHelp.key_of("chat_history"), "close"], [ControlsHelp.key_of("chat"), "talk"], [ControlsHelp.key_of("inspect"), "where these lines come from"]]:
		f.add_child(DeepFieldTheme.key_chip(String(kv[0])))
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.text = String(kv[1]) + "   "
		f.add_child(l)


func _ready() -> void:
	ChatFeed.party_changed.connect(func(_pt): _refresh_party())
	_refresh_party()
	ChatFeed.current_changed.connect(bind_feed)
	ChatFeed.outbox_changed.connect(_render_own)
	if Session.has_signal("changed"):
		Session.changed.connect(func(): _render_rows())
	if ChatFeed.current:
		bind_feed(ChatFeed.current)
	var cf := ConfigFile.new()
	if cf.load(UI_PREFS) == OK and bool(cf.get_value("chat", "dock_folded", false)):
		set_collapsed(true)
	ChatFeed.mode_changed.connect(_on_mode)
	var n := get_node_or_null("/root/Net")
	if n != null and n.has_signal("telegram_changed"):
		n.telegram_changed.connect(_on_telegram)


# --- The Telegram tab (NetTg) --------------------------------------------------------------

func _tab_chip(text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MonoLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.text = text
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(6)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", s)
	return l


## The server bridges a Telegram group: the dock has its tab.
func telegram_shown() -> bool:
	var n := get_node_or_null("/root/Net") if is_inside_tree() else null
	return n != null and n.has_method("telegram_available") and n.telegram_available()


func tg_lines() -> Array:
	var n := get_node_or_null("/root/Net") if is_inside_tree() else null
	return n.tg_lines if n != null and n.get("tg_lines") is Array else []


func set_source(s: String) -> void:
	source = "telegram" if s == "telegram" and telegram_shown() else "room"
	if source == "telegram":
		_tg_seen = tg_lines().size()
	_refresh_tabs()
	_build_foot()
	_render_rows()
	_refresh_header()
	_refresh_party()
	if history.visible:
		_render_history()


func toggle_source() -> void:
	_tg_auto = false
	set_source("room" if source == "telegram" else "telegram")


func _on_mode(m: String) -> void:
	if m == "telegram":
		if source != "telegram":
			_tg_auto = true
			set_source("telegram")
	elif _tg_auto:
		_tg_auto = false
		set_source("room")


func _on_telegram() -> void:
	if source == "telegram" and not telegram_shown():
		set_source("room")  # the server went, or stopped bridging: quietly back
		return
	if source == "telegram":
		_tg_seen = tg_lines().size()
		_pulse = 1.0
	_refresh_tabs()
	_build_foot()
	_render_rows()
	_refresh_header()
	if history.visible:
		_render_history()


func _refresh_tabs() -> void:
	var shown := telegram_shown()
	tabs.visible = shown and not collapsed
	if not shown:
		return
	var unseen := maxi(0, tg_lines().size() - _tg_seen) if source == "room" else 0
	_tab_tg.text = "TELEGRAM · FREE" + ("  ● %d" % unseen if unseen > 0 else "")
	for pair in [[_tab_room, source == "room", tint], [_tab_tg, source == "telegram", TG_BLUE]]:
		var l: Label = pair[0]
		var on: bool = pair[1]
		var c: Color = pair[2]
		var sb := l.get_theme_stylebox("normal") as StyleBoxFlat
		sb.bg_color = Color(c, 0.85) if on else Color(c, 0.12)
		l.add_theme_color_override("font_color", DeepFieldTheme.BLACK if on else c.lerp(Color.WHITE, 0.2))


## The newest Telegram lines (the same ROWS), each labelled as Telegram: the speaker
## "<name> · Telegram" (or a player "(in game)", or the game's digest), never a ✓.
func _render_tg_rows() -> void:
	for c in tg_rows.get_children():
		c.queue_free()
	var ls := tg_lines()
	var tail: Array = ls.slice(maxi(0, ls.size() - ROWS))
	for i in tail.size():
		var r := _make_tg_row(tail[i])
		r.modulate.a = row_alpha(tail.size() - 1 - i, false)
		tg_rows.add_child(r)
	tg_rows.visible = not collapsed and not tail.is_empty()


func _make_tg_row(l: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	var badge := Label.new()
	badge.text = "TG" if String(l.get("src", "")) != "game" else "◆"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(FACE_PX, FACE_PX)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	badge.add_theme_color_override("font_color", DeepFieldTheme.BLACK)
	var bs := StyleBoxFlat.new()
	bs.bg_color = tg_color(l)
	bs.set_corner_radius_all(int(FACE_PX * 0.5))
	badge.add_theme_stylebox_override("normal", bs)
	h.add_child(badge)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_BODY)
	r.add_theme_font_size_override("bold_font_size", DeepFieldTheme.FS_BODY)
	r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	r.add_theme_constant_override("outline_size", 3)
	r.text = tg_bbcode(l, Net.tg_speaker(l))
	h.add_child(r)
	var age := Label.new()
	age.theme_type_variation = "MonoLabel"
	age.add_theme_color_override("font_color", DeepFieldTheme.DIM.lerp(DeepFieldTheme.MUTED, 0.5))
	age.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	age.text = tg_age(l)
	h.add_child(age)
	return h


## Pure: the colour a Telegram line's speaker is drawn in.
static func tg_color(l: Dictionary) -> Color:
	match String(l.get("src", "")):
		"game":
			return DeepFieldTheme.ICE
		"bot":
			return GOLD
	return TG_BLUE


## Pure: a Telegram row's BBCode: who (as NetTg.speaker says, never a badge), then the text.
static func tg_bbcode(l: Dictionary, who: String) -> String:
	return "[b][color=#%s]%s[/color][/b]  %s" % [tg_color(l).to_html(false), ChatLines.esc(who),
		ChatLines.esc(NetTg.clip(String(l.get("text", "")), 160))]


## Pure: "12:04 UTC" (and "edited"); "" when the time is unknown.
static func tg_age(l: Dictionary) -> String:
	var c := NetTg.clock(int(l.get("ts", 0)))
	if bool(l.get("edited", false)):
		return (c + " · edited") if c != "" else "edited"
	return c


## Pure: the line under the header on the Telegram tab.
static func tg_state_line(available: bool, n: int) -> String:
	if not available:
		return "Telegram: — (no game server here bridges it)."
	if n == 0:
		return "%s on Telegram: nothing said since the server started. Lines show here as people write there." % NetTg.GROUP
	return "%s on Telegram · free · not on chain · names are Telegram's, not LAUs" % NetTg.GROUP


func bind_feed(f: RoomFeed) -> void:
	if _feed and is_instance_valid(_feed):
		if _feed.arrived.is_connected(_on_arrived):
			_feed.arrived.disconnect(_on_arrived)
		if _feed.lines_changed.is_connected(_on_lines):
			_feed.lines_changed.disconnect(_on_lines)
	_feed = f
	unread = 0
	mentions = 0
	_fresh.clear()
	for k in _row_nodes:
		(_row_nodes[k] as Node).queue_free()
	_row_nodes.clear()
	if f == null:
		_refresh_header()
		return
	tint = room_tint(f.territory)
	_restyle()
	f.arrived.connect(_on_arrived)
	f.lines_changed.connect(_on_lines)
	_greet_until = _t + GREET_S
	_on_lines(f.lines)
	_register()


## The QING's own colour (its Deep Field hue, kept as a tint; its picture is its plate), or ice when unknown.
static func room_tint(t: Dictionary) -> Color:
	if t.is_empty() or String(t.get("entropy", "")) == "":
		return DeepFieldTheme.ICE
	var c := DeepField.to_color(DeepField.for_territory(t)["color"])
	return c.lerp(DeepFieldTheme.ICE, 0.25)


func _restyle() -> void:
	_style.border_color = Color(tint, 0.55)
	header.add_theme_color_override("font_color", tint.lerp(Color.WHITE, 0.35))
	var hs := history.get_theme_stylebox("panel") as StyleBoxFlat
	if hs:
		hs.border_color = Color(tint, 0.6)
	(history.get_child(0).get_node("Title") as Label).add_theme_color_override("font_color", tint.lerp(Color.WHITE, 0.35))


func _on_lines(_ls: Array) -> void:
	_refresh_header()
	_render_rows()
	if history.visible:
		_render_history()


func _on_arrived(fresh: Array) -> void:
	var named := false
	for l in fresh:
		_fresh[ChatLines.key(l)] = _t
		if _is_own_shown(l):
			continue
		if collapsed or not is_visible_in_tree():
			unread += 1
		if is_mention(l):
			mentions += 1
			named = true
	_pulse = 1.0
	_render_rows()
	_refresh_header()
	var sc := get_tree().current_scene if is_inside_tree() else null
	if is_visible_in_tree() and not (sc and sc.get("chat_ctl") != null):  # places chime themselves
		Cues.play(self, "mention" if named else "line")


## A line that names you (your LAU's Username), not one of your own.
func is_mention(l: Dictionary) -> bool:
	var ps: PlayerState = Session.player
	if ps == null or ps.username == "":
		return false
	if Session.wallet != "" and String(l.get("wallet", "")) == Session.wallet:
		return false
	if String(l.get("name", "")).to_lower() == ps.username.to_lower():
		return false
	return ChatLines.mentions(String(l.get("text", "")), ps.username)


func _is_own_shown(l: Dictionary) -> bool:
	var tx := String(l.get("tx", "")).to_lower()
	if tx == "":
		return false
	for e in ChatFeed.outbox.entries:
		if String(e.get("tx", "")).to_lower() == tx and _own_shown.has(e["id"]):
			return true
	return false


# --- Rows ------------------------------------------------------------------------------------

## The newest ROWS lines, oldest first; rows are kept per line so a new one can
## slide in while the others stay put.
func _render_rows() -> void:
	if source == "telegram":
		rows.visible = false
		_render_tg_rows()
		return
	tg_rows.visible = false
	if _feed == null or not is_instance_valid(_feed):
		return
	var tail: Array = _feed.lines.slice(maxi(0, _feed.lines.size() - ROWS))
	var keep := {}
	for i in tail.size():
		var l: Dictionary = tail[i]
		var k := ChatLines.key(l)
		keep[k] = true
		var r: Control = _row_nodes.get(k)
		var is_new := r == null
		if is_new:
			r = _make_row(l)
			_row_nodes[k] = r
			rows.add_child(r)
		else:
			_fill_row(r, l)
		rows.move_child(r, i)
		if is_new and _fresh.has(k):
			_slide_in(r)
	for k in _row_nodes.keys():
		if not keep.has(k):
			(_row_nodes[k] as Node).queue_free()
			_row_nodes.erase(k)
	_fade_rows()
	rows.visible = not collapsed and not tail.is_empty()


func _make_row(l: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.name = "Row"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var face := HeadBadge.new("bear", DeepFieldTheme.ICE, FACE_PX)
	face.name = "Face"
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(face)
	var r := RichTextLabel.new()
	r.name = "Text"
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_BODY)
	r.add_theme_font_size_override("bold_font_size", DeepFieldTheme.FS_BODY)
	r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	r.add_theme_constant_override("outline_size", 3)
	h.add_child(r)
	var age := Label.new()
	age.name = "Age"
	age.theme_type_variation = "MonoLabel"
	age.add_theme_color_override("font_color", DeepFieldTheme.DIM.lerp(DeepFieldTheme.MUTED, 0.5))
	age.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	age.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(age)
	_fill_row(p, l)
	return p


func _fill_row(p: Control, l: Dictionary) -> void:
	var h := p.get_node("Row")
	var col := ChatLines.speaker_color(l)
	(h.get_node("Face") as HeadBadge).set_face(head_of(l), col)
	var mention := is_mention(l)
	(h.get_node("Text") as RichTextLabel).text = row_bbcode(l, col, mention)
	var age := h.get_node("Age") as Label
	var say := String(l.get("source", "chain")) == "say"
	age.text = "say" if say else ChatLines.age_text(int(l.get("block", -1)), _head())
	var who := SoulBook.short_line(l)
	age.tooltip_text = ChatLines.provenance(l) + ("\n" + who if who != "" else "")
	p.set_meta("mention", mention)
	var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
	if mention:
		sb.bg_color = Color(GOLD, 0.12)
		sb.border_width_left = 3
		sb.border_color = GOLD


## Pure: a dock row's BBCode: the speaker in their colour (with ✓/⚠), then the
## line; a line naming you is tagged and gold.
static func row_bbcode(l: Dictionary, col: Color, mention: bool = false) -> String:
	var badge := ""
	match String(l.get("badge", "")):
		"og": badge = " [color=#64e3a8]✓[/color]"
		"imposter": badge = " [color=#ff8fa0]⚠[/color]"
	var text := ChatLines.esc(ChatLines.clean_text(String(l.get("text", "")), 120))
	if mention:
		text = "[color=#ffd27a]%s[/color]  [color=#ffd27a][font_size=%d]· names you[/font_size][/color]" % [text, DeepFieldTheme.FS_CAPTION]
	return "[b][color=#%s]%s[/color][/b]%s  %s" % [col.to_html(false), ChatLines.esc(ChatLines.speaker(l)), badge, text]


## The face a line's speaker wears: yours as your avatar wears it (your pick on
## this machine, else your LAU's), anyone else's from their logged Username
## (the AvatarHeads rules, the same as their echo at the Room).
func head_of(l: Dictionary) -> String:
	var w := String(l.get("wallet", ""))
	var ps: PlayerState = Session.player
	if w != "" and w == Session.wallet and ps != null:
		var pick := AvatarHeads.local_choice(w)
		return pick if pick != "" else ps.head_kind()
	return AvatarHeads.kind_for(String(l.get("name", "")), "", "")


func _head() -> int:
	var h := int(_feed.head_seen) if _feed else -1
	return maxi(h, Chain.head_block)


func _slide_in(r: Control) -> void:
	var sb := r.get_theme_stylebox("panel") as StyleBoxFlat
	var mention: bool = r.get_meta("mention", false)
	var base := Color(GOLD, 0.12) if mention else Color(0, 0, 0, 0)
	sb.bg_color = Color(GOLD if mention else tint, 0.38)
	r.modulate.a = 0.0
	var face := r.get_node("Row/Face") as HeadBadge
	face.pulse()
	r.set_meta("sliding", true)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(sb, "bg_color", base, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): r.remove_meta("sliding"))


## Older lines settle back, never under 0.55; new ones stay bright for FRESH_S.
func _fade_rows() -> void:
	var n := rows.get_child_count()
	for i in n:
		var r := rows.get_child(i) as Control
		if r.is_queued_for_deletion():
			continue
		var k := ""
		for kk in _row_nodes:
			if _row_nodes[kk] == r:
				k = kk
				break
		var target := row_alpha(n - 1 - i, _fresh.has(k) and _t - float(_fresh[k]) < FRESH_S)
		if r.get_meta("mention", false):
			target = 1.0
		if absf(r.modulate.a - target) > 0.01 and not r.has_meta("sliding"):
			r.modulate.a = target


## Pure: a row's opacity from its place (0 = newest) and freshness.
static func row_alpha(from_newest: int, fresh: bool) -> float:
	if fresh:
		return 1.0
	return clampf(0.92 - 0.09 * float(from_newest), 0.55, 1.0)


# --- Header and states --------------------------------------------------------------------------

func _refresh_party() -> void:
	var t := NetParty.row(ChatFeed.party, String(Session.wallet))
	if t != "" and String(ChatFeed.party.get("id", "")) == "preview":
		t = "PREVIEW · " + t  # screenshot.gd --party: no server formed it
	party_row.text = t
	party_row.visible = t != "" and source != "telegram"


func _refresh_header() -> void:
	if source == "telegram":
		header.text = "TELEGRAM · %s" % NetTg.GROUP.to_upper()
		header.add_theme_color_override("font_color", TG_BLUE)
		stat.text = ""  # the line under the tabs says it: free, not on chain
		stat.tooltip_text = "Relayed by the game server's Telegram bot. Nothing here is on chain; Telegram names are free text, never a LAU."
		unread_chip.visible = false
		sub.text = tg_state_line(telegram_shown(), tg_lines().size())
		sub.visible = not collapsed
		return
	header.add_theme_color_override("font_color", tint.lerp(Color.WHITE, 0.35))
	if tabs.visible:
		_refresh_tabs()  # the unseen count on the Telegram tab
	if _feed == null or not is_instance_valid(_feed):
		header.text = "ROOM"
		stat.text = ""
		sub.text = "No room here: the territory is not known (—)."
		unread_chip.visible = false
		return
	var nm := String(_feed.territory.get("name", _feed.qing)).to_upper()
	header.text = "ROOM · %s" % nm
	var st: Dictionary = ChatFeed.stats()
	stat.text = ("%s today" % ChatLines.count_text(st)) if _feed.is_loaded() else ""  # the state line says it is reading
	stat.tooltip_text = "Lines in the last %s blocks (≈ 24 h), from this room's LogEvent logs" % TokenFormat.group(str(ChatLines.DAY_BLOCKS))
	var n := unread
	unread_chip.text = ("@ %d" % mentions) if mentions > 0 and collapsed else "● %d new" % n
	unread_chip.visible = n > 0 and collapsed and not history.visible
	sub.text = state_line(_feed.is_loaded(), _feed.history_ok, _feed.lines, _head(), _t < _greet_until,
		String(_feed.territory.get("name", "")), Session.wallet != "", _feed.loading)
	sub.visible = not collapsed and sub.text != ""


## Pure: the line under the dock's header. Loading, unavailable, empty, quiet
## and talking are different things and say so; `greet` on arrival. `reading`:
## a history read is under way (else a first read that failed waits to retry).
static func state_line(loaded: bool, history_ok: bool, ls: Array, head: int, greet: bool, room: String, has_wallet: bool, reading: bool = true) -> String:
	if not loaded and ls.is_empty():
		return "Reading the room's lines from the chain…" if reading \
			else "The room's history could not be read: — (trying again with the next tail read)."
	if loaded and ls.is_empty():
		return "History unavailable: — (the log scan stopped)." if not history_ok \
			else "No lines in the scanned range. Every QING is a room: say the first word (%s)." % ControlsHelp.key_of("chat")
	var last := -1
	for l in ls:
		if ChatLines.is_chain_shaped(l):
			last = maxi(last, int(l["block"]))
	var quiet := last > 0 and head > 0 and head - last > ChatLines.DAY_BLOCKS
	if greet:
		var w := "You walk into %s's room. Its last words, from the chain:" % room if room != "" else "Its last words, from the chain:"
		return w + (" (quiet for ≈ %s)" % ChatLines.age_text(last, head) if quiet else "")
	if quiet:
		return "Quiet for ≈ %s (last line at block %s). %s" % [ChatLines.age_text(last, head), TokenFormat.group(str(last)),
			"Wake it: %s" % ControlsHelp.key_of("chat") if has_wallet else "Anyone with a LAU can wake it."]
	return ""


func mark_read() -> void:
	unread = 0
	mentions = 0
	_refresh_header()


## U: fold the dock to its header (the unread count shows there) or unfold it.
func set_collapsed(c: bool) -> void:
	collapsed = c
	rows.visible = not c and rows.get_child_count() > 0 and source == "room"
	tg_rows.visible = not c and tg_rows.get_child_count() > 0 and source == "telegram"
	tabs.visible = not c and telegram_shown()
	own.visible = not c
	foot.visible = not c
	if not c:
		mark_read()
	_refresh_header()
	var cf := ConfigFile.new()
	cf.load(UI_PREFS)
	cf.set_value("chat", "dock_folded", c)
	cf.save(UI_PREFS)


func toggle_collapsed() -> void:
	set_collapsed(not collapsed)


# --- Your lines in flight ---------------------------------------------------------------

func _render_own() -> void:
	for c in own.get_children():
		c.queue_free()
	for e in ChatFeed.outbox.entries:
		var done: bool = e["state"] == "posted" or e["state"] == "failed"
		if done and not _own_shown.has(e["id"]):
			_own_shown[e["id"]] = OWN_TTL if e["state"] == "posted" else OWN_TTL * 2.0
		if done and float(_own_shown[e["id"]]) <= 0.0:
			continue
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.custom_minimum_size = Vector2(WIDTH - 32, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_theme_font_override("normal_font", DeepFieldTheme.mono_font())
		r.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_CAPTION)
		r.text = own_bbcode(e)
		own.add_child(r)


static func own_bbcode(e: Dictionary) -> String:
	var col := "#8e97a9"
	match String(e["state"]):
		"posted": col = "#64e3a8"
		"failed": col = "#ff8fa0"
		"signing": col = "#ffd27a"
	var extra := ""
	if e["state"] == "failed":
		extra = " · T: the line is back in the bar" + (" (Join there)" if e.get("kind", "") == "join" else "")
	return "[color=#a8e6ff]you[/color]  %s  [color=%s]%s%s[/color]" % [
		ChatLines.esc(ChatLines.clean_text(String(e["text"]), 90)), col, ChatLines.esc(ChatOutbox.status_text(e)), extra]


# --- History ------------------------------------------------------------------------------

func is_history_open() -> bool:
	return history.visible


func toggle_history() -> void:
	history.visible = not history.visible
	if history.visible:
		_mouse_before = Input.get_mouse_mode()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		mark_read()
		_render_history()
		_ask_souls()
		history.modulate.a = 0.0
		history.create_tween().tween_property(history, "modulate:a", 1.0, 0.18)
	else:
		Input.set_mouse_mode(_mouse_before if _mouse_before != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED)
		_focus_key = ""
		_who_key = ""
		history_hover.text = HOVER_HINT
		history_text.custom_minimum_size.y = 460
		history_text.scroll_following = true
	_refresh_header()


## Opens the history scrolled to one line (its key: tx:log index), highlighted. Reads
## further back first when that line is older than what is loaded.
func open_history_at(key: String, block: int = -1) -> void:
	if _feed == null:
		return
	_focus_key = key
	var found := _feed.lines.any(func(l): return ChatLines.key(l) == key)
	if not found and block > 0:
		await _feed.ensure_history(maxi(_feed.loaded_limit * 2, 200))
	if not history.visible:
		toggle_history()
	else:
		_render_history()
	history_text.scroll_following = false
	await get_tree().process_frame
	await get_tree().process_frame
	var i := _focus_index()
	if i >= 0:
		history_text.scroll_to_paragraph(i)


## The paragraph of the focused line in the history ("" none: -1).
func _focus_index() -> int:
	if _focus_key == "" or _feed == null:
		return -1
	var off := 1 if (not _feed.is_loaded() and _feed.lines.is_empty()) or _feed.lines.is_empty() else 0
	for i in _feed.lines.size():
		if ChatLines.key(_feed.lines[i]) == _focus_key:
			return i + off
	return -1


func _render_history() -> void:
	if source == "telegram":
		(history.get_child(0).get_node("Title") as Label).text = "TELEGRAM · %s" % NetTg.GROUP.to_upper()
		history_sub.text = "Relayed by the game server's Telegram bot: free, not on chain. A Telegram name is whatever its owner typed, never a LAU; players writing from the game show their chain name and \"(in game)\".\n%s" % tg_state_line(telegram_shown(), tg_lines().size())
		_keys.clear()
		var tp: PackedStringArray = []
		for l in tg_lines():
			tp.append("[color=#5d6578]%s[/color]  %s" % [ChatLines.esc(tg_age(l)), tg_bbcode(l, Net.tg_speaker(l))])
		history_text.text = "\n".join(tp) if not tp.is_empty() else "[color=#5d6578]%s[/color]" % ChatLines.esc(tg_state_line(telegram_shown(), 0))
		return
	if _feed == null:
		return
	(history.get_child(0).get_node("Title") as Label).text = "ROOM · %s" % String(_feed.territory.get("name", _feed.qing)).to_upper()
	var st: Dictionary = ChatFeed.stats()
	# Loading is not zero: no count until the history has been read.
	history_sub.text = "%s\nLines today (last %s blocks): %s" % [_feed.describe(), TokenFormat.group(str(ChatLines.DAY_BLOCKS)),
		("%s · speakers today: %d" % [ChatLines.count_text(st), st["speakers"].size()]) if _feed.is_loaded() else "— (reading the history…)"]
	_keys.clear()
	var parts: PackedStringArray = []
	if not _feed.is_loaded() and _feed.lines.is_empty():
		parts.append("[color=#5d6578]Reading the room's lines from the chain…[/color]")
	elif _feed.lines.is_empty():
		parts.append("[color=#5d6578]%s[/color]" % ("No lines in the scanned range." if _feed.history_ok else "History unavailable: —"))
	for l in _feed.lines:
		_keys[ChatLines.key(l)] = l
		var b := ChatLines.bbcode(l, true, true, 400)
		if _focus_key != "" and ChatLines.key(l) == _focus_key:
			b = "[bgcolor=#a8e6ff40]%s[/bgcolor]" % b
		elif is_mention(l):
			b = "[bgcolor=#ffd27a22]%s[/bgcolor]" % b
		parts.append(b)
	history_text.text = "\n".join(parts)


func _hover(k: String) -> void:
	if _who_key != "":
		return  # a clicked line's speaker card stays until another click
	var l: Dictionary = _keys.get(k, {})
	history_hover.text = ChatLines.provenance(l) if not l.is_empty() else ""


## Who spoke (WP 20.15): a clicked line's speaker card (SoulBook): the wallet behind its Soul, checked by its Aura, the
## LAU it plays now, its organism and its tower here, each with its block. Click the same line again to let it go.
func show_who(k: String) -> void:
	if k == _who_key or not _keys.has(k):
		_who_key = ""
		history_hover.text = HOVER_HINT
		history_text.custom_minimum_size.y = 460
		return
	_who_key = k
	history_text.custom_minimum_size.y = 320
	var l: Dictionary = _keys[k]
	history_hover.text = SoulBook.card(l, SoulBook.cached(String(l.get("soul", ""))), _here())
	var soul := String(l.get("soul", ""))
	if SoulBook.cached(soul).is_empty() and soul != "":
		if SoulBook.asking(soul):
			# The history's own read (_ask_souls) is on its way: wait for it rather than ask twice.
			var t0 := Time.get_ticks_msec()
			while SoulBook.asking(soul) and is_inside_tree() and Time.get_ticks_msec() - t0 < 90000:
				await get_tree().process_frame
		else:
			await SoulBook.resolve([[soul, String(l.get("aura", ""))]])
		if _who_key == k and is_inside_tree():
			history_hover.text = SoulBook.card(l, SoulBook.cached(String(l["soul"])), _here())


## The board of the territory you stand in ({} elsewhere): its QING, rows sorted by Hypobar, its block.
func _here() -> Dictionary:
	var sc := get_tree().current_scene if is_inside_tree() else null
	var st = sc.get("state") if sc != null else null
	if st is TerritoryState:
		return {"qing": String(st.address), "board": st.board, "block": int(st.block)}
	return {}


## Asks CHO for the Souls of the history's last lines, so a click or a dock row's tooltip answers at once.
func _ask_souls() -> void:
	if _feed == null:
		return
	var pairs: Array = []
	for l in _feed.lines.slice(maxi(0, _feed.lines.size() - 40)):
		if String(l.get("soul", "")) != "":
			pairs.append([String(l["soul"]), String(l.get("aura", ""))])
	await SoulBook.resolve(pairs)
	if is_inside_tree():
		_render_rows()


func _register() -> void:
	if _feed == null:
		return
	Inspector.register(self, "Room chat · %s" % String(_feed.territory.get("name", _feed.qing)),
		"%s\nSpeakers' names are LAU.Username() as logged; ✓ OG / ⚠ imposter compare the speaking LAU's Aura with the name's owner. Faces: your own head as your avatar wears it; others' from their logged Username (the same rules as their echo at the Room). Ages are block counts at ≈ %d blocks a day. Free \"say\" lines (presence server) are tagged say and never on chain." % [_feed.describe(), ChatLines.DAY_BLOCKS])


func _process(delta: float) -> void:
	_t += delta
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 0.6)
		_style.border_color = Color(tint, 0.55 + 0.45 * _pulse)
		_style.shadow_color = Color(tint, 0.35 * _pulse)
		_style.shadow_size = int(10.0 * _pulse)
	var changed := false
	for id in _own_shown.keys():
		var e: Dictionary = ChatFeed.outbox.get_entry(id)
		if e.is_empty():
			_own_shown.erase(id)
			continue
		if float(_own_shown[id]) > 0.0:
			_own_shown[id] = float(_own_shown[id]) - delta
			if float(_own_shown[id]) <= 0.0:
				changed = true
	if changed:
		_render_own()
	if int(_t) != int(_t - delta):
		_refresh_header()  # once a second: today's count moves with the head
		if int(_t) % 5 == 0:
			_fade_rows()
