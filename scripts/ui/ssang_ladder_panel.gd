class_name SsangLadderPanel
extends Control
## The Ssang ladder, open (WP 23.5; rules in SsangLadder, kept by the game server). `/ladder` in the chat bar, the Ssang
## overlay's "The ladder…", the notification panel. This season's ratings (ranked after SsangLadder.MIN_MATCHES matches),
## your row, and the last season's champion. Every row is a match both machines agreed on, or a concession; nothing on
## chain, paid or awarded. Offline, or a server without a ladder: says so ("—"). Esc closes.

const W := 820.0
const ACCENT := Color("#67e8f9")

var state := {}      ## Invites.ladder()'s answer; {} while reading
var preview := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _head: Label
var _sum: Label
var _rows: RichTextLabel
var _last: Label
var _status: Label
var _live: VBoxContainer
var _here := ""


static func open_for(tree: SceneTree) -> SsangLadderPanel:
	var old := tree.root.get_node_or_null("SsangLadderLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 97
	layer.name = "SsangLadderLayer"
	var p := SsangLadderPanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin()
	return p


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
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.02, 0.03, 0.045, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(W, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_head.add_theme_color_override("font_color", ACCENT)
	v.add_child(_head)
	_sum = _label(v, DeepFieldTheme.FS_SMALL, Color("#ffe3a3"))
	_rows = RichTextLabel.new()
	_rows.bbcode_enabled = true
	_rows.fit_content = true
	_rows.scroll_active = false
	_rows.custom_minimum_size = Vector2(W - 40, 0)
	_rows.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_BODY)
	_rows.add_theme_font_size_override("bold_font_size", DeepFieldTheme.FS_BODY)
	v.add_child(_rows)
	_last = _label(v, DeepFieldTheme.FS_SMALL, DeepFieldTheme.ICE)
	_live = VBoxContainer.new()  # WP 23.6: Ssang matches being played in this QING now, each with Watch
	_live.add_theme_constant_override("separation", 4)
	v.add_child(_live)
	_status = _label(v, DeepFieldTheme.FS_CAPTION, DeepFieldTheme.MUTED)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)
	var foot := _label(bar, DeepFieldTheme.FS_CAPTION, DeepFieldTheme.MUTED)
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.text = "Ours: a rating (Elo, everyone starts a season at %d), ranked after %d matches; a pair's first %d matches a season " \
		% [SsangLadder.START, SsangLadder.MIN_MATCHES, SsangLadder.PAIR_MAX] + "move ratings. Kept by the game server, from matches both " \
		+ "machines agreed on. Nothing on chain or awarded."
	var again := Button.new()
	again.text = "Read again"
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(_read)
	bar.add_child(again)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(close)
	bar.add_child(close_b)


func _label(parent: Control, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 40, 0)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


func begin() -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ChatInputGuard.suspend()
	_refresh()
	if not preview:
		_read()
		var gm := get_node_or_null("/root/GameManager")
		_here = String(gm.territory_address).to_lower() if gm else ""
		if _here != "":
			Invites.tables_changed.connect(func(room): if room == _here: _refresh_live())
			Invites.ask_tables(_here)
	_refresh_live()


## The live Ssang matches here that you don't play (NetWatch's tables): "A vs B · leg …" + Watch.
static func live_rows(rows: Array, me: String) -> Array:
	return rows.filter(func(r): return String(r.get("game", "")) == "ssang" and not (r.get("players", []) as Array).has(me))


func _refresh_live() -> void:
	for c in _live.get_children():
		c.queue_free()
	if preview or _here == "":
		return
	var rows := live_rows(Invites.tables.get(_here, []), Invites.me())
	var head := _label(_live, DeepFieldTheme.FS_SMALL, Color("#ffe3a3"))
	head.text = "PLAYING NOW HERE: %s" % ("nobody (invite a player online with N)" if rows.is_empty() else str(rows.size()))
	for r in rows.slice(0, 4):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_live.add_child(row)
		var l := _label(row, DeepFieldTheme.FS_SMALL, DeepFieldTheme.ICE)
		l.custom_minimum_size = Vector2.ZERO
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pl: Array = r.get("players", ["", ""])
		l.text = "#%s · %s vs %s · %d watching" % [r["id"], _name(String(pl[0])), _name(String(pl[1])), int(r.get("watchers", 0))]
		var b := Button.new()
		b.text = "Watch"
		b.focus_mode = Control.FOCUS_NONE
		var id := String(r["id"])
		b.pressed.connect(func(): _watch(id))
		row.add_child(b)


func _watch(id: String) -> void:
	var tree := get_tree()
	close()
	var why: String = await SsangNetPanel.watch_in(tree, id)
	if why != "":
		Invites.add_note("refused", "Couldn't watch #%s: %s" % [id, why], id)  # under the bell (N)


## Tools (PREVIEW): draw this answer as it is, nothing read.
func show_state(p_state: Dictionary) -> void:
	preview = true
	state = p_state
	_refresh()


func _read() -> void:
	if preview:
		return
	state = {}
	_refresh()
	var r: Dictionary = await Invites.ladder()
	if not is_inside_tree():
		return
	state = r
	_refresh()


## The chain's name for a wallet (Invites.name_of: its LAU's, any wallet), else the short wallet. Never the name a player told the
## game server (the row's `name`): names on tags, chat and boards are the chain's.
func _name(w: String, _server_name: String = "") -> String:
	var d := Invites.name_of(w) if not preview else ""
	return d if d != "" else NetMatch.short(w)


func _refresh() -> void:
	if state.is_empty():
		_head.text = "SSANG LADDER"
		_sum.text = "Reading the ladder from the game server…"
		_rows.text = ""
		_last.text = ""
		_status.text = ""
		return
	if not state.get("ok", false):
		_head.text = "SSANG LADDER"
		_sum.text = "—  " + String(state.get("error", "the ladder can't be read"))
		_rows.text = ""
		_last.text = ""
		_status.text = "The ladder lives on the game server: play Ssang for two against a player online (N: invite)."
		return
	var season := int(state.get("season", -1))
	_head.text = "SSANG LADDER · %s" % Season.label_known(season * Season.SEASON_BLOCKS).to_upper()
	var me := Invites.me() if not preview else String(state.get("me", ""))
	var you: Dictionary = state.get("you", {})
	var min_m := int(state.get("min", SsangLadder.MIN_MATCHES))
	if you.is_empty():
		_sum.text = "You haven't played a counted match this season. Invite a player online to Ssang for two (N)."
	elif int(you["rank"]) > 0:
		_sum.text = "You: #%d of %d ranked · rating %d · %d–%d–%d" % [int(you["rank"]), int(state.get("ranked", 0)), int(you["rating"]),
			int(you["w"]), int(you["d"]), int(you["l"])]
	else:
		var need := maxi(0, min_m - int(you["matches"]))
		_sum.text = "You: rating %d · %d–%d–%d · ranked after %d more match%s" % [int(you["rating"]), int(you["w"]), int(you["d"]),
			int(you["l"]), need, "" if need == 1 else "es"]
	var lines: Array = []
	var rows: Array = state.get("rows", [])
	if rows.is_empty():
		lines.append("[color=#8e97a9]Nobody has played a counted match this season yet.[/color]")
	for r in rows:
		var line := SsangLadder.row_line(r, _name(String(r["wallet"]), String(r["name"])))
		if int(r["rank"]) == 0:
			line = "[color=#8e97a9]%s · %d of %d to rank[/color]" % [line, int(r["matches"]), min_m]
		if String(r["wallet"]) == me and me != "":
			line = "[b][color=#ffe3a3]%s  ← you[/color][/b]" % line
		elif int(r["rank"]) == 1:
			line = "[color=#67e8f9]%s[/color]" % line
		lines.append(line)
	_rows.text = "\n".join(lines)
	var last: Dictionary = state.get("last", {})
	_last.text = ("Last season's champion (season %d): %s · rating %d · %d–%d–%d" % [int(state.get("last_season", season - 1)),
		_name(String(last["wallet"]), String(last["name"])), int(last["rating"]), int(last["w"]), int(last["d"]), int(last["l"])]) \
		if not last.is_empty() else "Last season (%d): no champion on this server (nobody ranked)." % int(state.get("last_season", season - 1))
	_status.text = "%d player%s this season · ranked after %d matches · a season is %s blocks (≈ 11.6 days); the champion is the #1 when it ends." \
		% [int(state.get("players", 0)), "" if int(state.get("players", 0)) == 1 else "s", min_m, NetEvents.grouped(Season.SEASON_BLOCKS)]


func close() -> void:
	ChatInputGuard.restore()
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer is CanvasLayer and layer.name == "SsangLadderLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
