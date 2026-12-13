class_name TournamentPanel
extends CanvasLayer
## Her tournament's stage desk (WP 17.3, LEARNINGS §104), an overlay in her arena (ArenaPlace): the bears here, the draw,
## the bracket, "Play it out" (the arena plays the bouts), the room line to post, and the room's posted brackets replayed.
##
## Every number shown is read at one block and labelled with it; an unread card is "—" and never enters. Drawing reads only;
## posting the line is a room line (CHOA.Chat: simulated, signed, the receipt read, the line read back: TableBook.post).
## Nothing is paid, minted or claimed.

signal play_requested(res: Dictionary)
signal drawn(res: Dictionary)
signal posted(line: Dictionary)
signal closed

const ACCENT := Color("#f6a04d")
const WIDTH := 860.0

var qing := ""
var qing_name := ""
var res := {}                 ## the last draw (TournamentRead.draw_now), {} none
var replays: Array = []       ## the place's [{line, state: reading|ok|failed, rp}] (the room's 🧸 lines)
var _bears: RichTextLabel
var _bracket: RichTextLabel
var _posted: RichTextLabel
var _line: Label
var _status: Label
var _draw_b: Button
var _play_b: Button
var _post_b: Button
var _busy := false


func _init() -> void:
	layer = 96
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.035, 0.025, 0.03, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(WIDTH, 0)
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var head := HBoxContainer.new()
	var t := Label.new()
	t.text = "TOURNAMENT BRACKET · STAGE A"
	t.theme_type_variation = "DisplayLabel"
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	t.add_theme_color_override("font_color", ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.pressed.connect(close)
	head.add_child(close_b)
	v.add_child(head)
	var intro := Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	intro.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	intro.text = "From Maria's work: the bear arena, the bracket, the five Court bears. Ours: up to eight bears here (you and the signed-in " \
		+ "players in this room) play the card of their bars HERE, read at one block; the Court fills the empty seats with " \
		+ "Dysnomia's cards from this build's snapshot. The block's hash seeds the bracket and picks each bout's stat (RAVEN = " \
		+ "Hypobar floors, EAGLE = Epibar floors); bars exactly equal go to the hash. Free: nothing is paid or minted."
	v.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 6)
	scroll.add_child(inner)
	_bears = _rich(inner)
	_bracket = _rich(inner)
	_line = Label.new()
	_line.theme_type_variation = "MonoLabel"
	_line.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_line.add_theme_color_override("font_color", Color("#ffd9a8"))
	_line.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	inner.add_child(_line)
	_posted = _rich(inner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_draw_b = _button(row, "Draw the bracket", _draw)
	_play_b = _button(row, "Play it out", func(): play_requested.emit(res))
	_post_b = _button(row, "Post it (a room line)", _post)
	v.add_child(row)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	v.add_child(_status)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func setup(p_qing: String, p_name: String, p_replays: Array, last := {}) -> void:
	qing = p_qing.to_lower()
	qing_name = p_name
	replays = p_replays
	res = last
	refresh()


func refresh() -> void:
	var drawn := bool(res.get("ok", false))
	_play_b.disabled = not drawn or _busy
	_post_b.disabled = not drawn or _busy
	_draw_b.disabled = _busy
	_bears.text = bears_text(res, TournamentRead.present_wallets(), TournamentRead.house())
	_bracket.text = bracket_text(res)
	_line.text = ("ROOM LINE  " + line_of(res)) if drawn else ""
	_posted.text = posted_text(replays)


## The line `res` would post ("" when it isn't drawn).
static func line_of(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return ""
	return BearTournament.line(r["t"], r["field"], int(r.get("house_block", -1)))


## Pure: the bears section. Before a draw: who is here (unread: "—") and the house's cards; after it: who entered with which
## card at which block, who is out and why.
static func bears_text(r: Dictionary, present: Array, house: Dictionary) -> String:
	var s := "[color=#f6a04d]THE BEARS HERE[/color]\n"
	if r.is_empty() or int(r.get("block", -1)) < 0:
		if present.is_empty():
			s += "  nobody here with a wallet: connect yours, or wait for players (the house plays on its own)\n"
		for w in present:
			s += "  %s · bars here: — (read when you draw)\n" % BearTournament.short(String(w))
		var hb: Array = house.get("bears", [])
		if hb.is_empty():
			s += "  the Court: no snapshot ships with this build: the house can't play (—)\n"
		else:
			s += "  the Court, Dysnomia's cards from the snapshot of block %s:\n" % TokenFormat.group(str(int(house["block"])))
			for b in hb:
				s += "    [color=%s]%s[/color] · %s\n" % [b["color"], b["name"], card_text(b["card"])]
		return s
	for e in r.get("field", []):
		var col := String(e.get("color", "#9ee6ff"))
		s += "  [color=%s]%s[/color] · %s%s\n" % [col, ChatLines.esc(String(e["name"])), card_text(e["card"]),
			" · the Court" if String(e.get("kind", "")) == "house" else ""]
	for o in r.get("out", []):
		s += "  [color=#8a8f9c]%s · out: %s[/color]\n" % [BearTournament.short(String(o["wallet"])), ChatLines.esc(String(o["why"]))]
	return s


## Pure: "Zürich QING · RAVEN 9 · EAGLE 4 · block 28,258,600".
static func card_text(c: Dictionary) -> String:
	return "%s · RAVEN %d · EAGLE %d · block %s" % [ChatLines.esc(String(c.get("name", ""))), int(c["floors"][0]), int(c["floors"][1]),
		TokenFormat.group(str(int(c.get("block", -1))))]


## Pure: the bracket, round by round, in plain words (the arena log), or why it isn't drawn.
static func bracket_text(r: Dictionary) -> String:
	if r.is_empty():
		return "[color=#8a8f9c]Draw the bracket: the bars here are read at the head block, and its hash seeds the draw.[/color]"
	if not bool(r.get("ok", false)):
		return "[color=#ff8a8a]Not drawn: %s[/color]" % ChatLines.esc(String(r.get("why", "—")))
	var t: Dictionary = r["t"]
	var by_id := {}
	for e in r["field"]:
		by_id[String(e["id"])] = e
	var s := "[color=#f6a04d]THE BRACKET[/color] · block %s · hash %s…\n" % [TokenFormat.group(str(int(t["block"]))), String(t["hash"]).left(12)]
	var rounds: Array = t["rounds"]
	for i in rounds.size():
		s += "  %s\n" % BearTournament.round_name(i, rounds.size())
		for bt in rounds[i]:
			s += "    %s\n" % ChatLines.esc(BearTournament.bout_text(bt, by_id))
	var ch := String(t["champion"])
	s += "  [color=#ffd27a]CHAMPION · %s[/color]\n" % ChatLines.esc(String(by_id[ch]["name"]) if by_id.has(ch) else ch)
	return s


## Pure: the room's posted brackets and what this machine's replay of each says.
static func posted_text(rs: Array) -> String:
	var s := "[color=#f6a04d]POSTED HERE[/color] · each replayed from the chain\n"
	if rs.is_empty():
		return s + "  [color=#8a8f9c]no bracket posted in this room yet[/color]"
	for x in rs.slice(maxi(0, rs.size() - 6)):
		var l: Dictionary = x["line"]
		var p := BearTournament.parse(String(l.get("text", "")))
		var head := "block %s · %d bears · champion %s" % [TokenFormat.group(str(int(l.get("block", -1)))), p.get("ids", []).size(),
			String(p.get("champion", "?"))]
		match String(x.get("state", "")):
			"ok":
				var rp: Dictionary = x["rp"]
				s += "  [color=#64e3a8]✓[/color] %s · replayed: the same champion\n" % head if bool(rp.get("champion_ok", false)) \
					else "  [color=#ff8a8a]✗[/color] %s · %s\n" % [head, ChatLines.esc(String(rp.get("why", "")))]
			"failed":
				s += "  [color=#8a8f9c]—[/color] %s · %s\n" % [head, ChatLines.esc(String(x["rp"].get("why", "—")))]
			_:
				s += "  … %s · replaying\n" % head
	return s


func _draw() -> void:
	if _busy:
		return
	_busy = true
	_status.text = "Reading the bars here at the head block, and its hash…"
	refresh()
	var names := {}
	var net := get_node_or_null("/root/Net")
	var present := TournamentRead.present_wallets()
	if net and net.get("names"):
		for w in present:
			names[w] = String(net.names.display(w))
	var s := get_node_or_null("/root/Session")
	if s and String(s.wallet) != "":
		names[String(s.wallet).to_lower()] = "you"
	res = await TournamentRead.draw_now(qing, qing_name, present, names)
	_busy = false
	if not is_inside_tree():
		return
	drawn.emit(res)
	_status.text = "Drawn at block %s. Play it out in the ring, or post it for anyone to replay." % TokenFormat.group(str(int(res["block"]))) \
		if bool(res.get("ok", false)) else "Not drawn: %s" % String(res.get("why", "—"))
	refresh()


func _post() -> void:
	var text := line_of(res)
	if text == "" or _busy:
		return
	var blocker := ChatController._signer_blocker()
	if blocker == "":
		blocker = ChatController._identity_blocker()
	if blocker != "":
		_status.text = blocker
		AccessSteps.popup(self, "fair_post", {"qing": qing, "room_name": qing_name})
		return
	_busy = true
	refresh()
	_status.text = "Approve the room line in your wallet window… (simulate → sign → receipt → read back)"
	var r: Dictionary = await TableBook.post(qing, text, "Tournament · post the bracket")
	_busy = false
	if not is_inside_tree():
		return
	if not bool(r.get("ok", false)):
		_status.text = "Not posted (%s): %s" % [r.get("stage", "?"), r.get("message", "cancelled")]
		if AccessSteps.goal_for_failure(r, "fair_post") != "":
			AccessSteps.popup(self, "fair_post", {"qing": qing, "room_name": qing_name})
		refresh()
		return
	_status.text = "Posted in block %s and read back. Anyone can replay it from the chain." % TokenFormat.group(str(int(r["block"])))
	posted.emit(r.get("line", {}))
	var s := get_node_or_null("/root/Session")
	if s:
		s.refresh()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


static func _rich(parent: Control) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_SMALL)
	parent.add_child(r)
	return r


static func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
