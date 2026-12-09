class_name BarsTable
extends CanvasLayer
## Cards across the table (WP 17.4, LEARNINGS §105): the Bars Duel between two players, and your deck as a room line.
##
## Match: a NetMatch of kind "bars" (Invites replays it; this only draws it and sends your moves). Your card is face up when
## it is your pick; the other card is face down until the block after the pick draws it ("drawn by the first block at or
## after …"). The decks are both players' bars at the deal block (BarsRead), each card labelled with that block.
## Deck: your deck read at the head (BarsRead.deck_of), "Post my deck" as one room line (DeckLine: TableBook.post, simulate
## → sign → receipt → read back), and every 🃏 deck line in this room checked against the chain at its own block.
## Nothing here is paid, minted or claimed; a stake is honour-bound (Wager), as at pool.

signal closed

const ACCENT := Color("#e8b04a")
const WIDTH := 1100.0
const REVEAL_S := 2.6

var match_id := ""
var mode := "match"             ## match | deck
var qing := ""
var qing_name := ""
var preview: NetMatch = null    ## tools: a match to draw without Invites (PREVIEW)
var preview_me := 0
var deck := {}                  ## deck mode: BarsRead.deck_of's result, {} unread
var checks: Array = []          ## deck mode: [{line, state: reading|ok|failed, res}]
var _seen := {}
var _line_b: Button              ## watching: the line for the table (WP 18.2)
var _watch_l: Label               ## watching: how many watch, your place in line
var _cards: Array = []          ## the two BarCardFace controls (left = you, or player 1 when watching)
var _title: Label
var _sub: Label
var _round: Label
var _lives: RichTextLabel
var _verdict: Label
var _wait: Label
var _pick_row: HBoxContainer
var _pick_b: Array = []
var _stake_row: HBoxContainer
var _concede_b: Button
var _log: RichTextLabel
var _foot: Label
var _match_box: VBoxContainer
var _deck_box: VBoxContainer
var _deck_text: RichTextLabel
var _checks_text: RichTextLabel
var _post_b: Button
var _status: Label
var _tab_b: Button
var _shown_rounds := 0
var _reveal_until := 0
var _busy := false
var freeze_reveal := false      ## tools: keep the last round's reveal on screen (PREVIEW)


func _init() -> void:
	layer = 96
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.03, 0.028, 0.04, 0.97)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(WIDTH, 0)
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_title = Label.new()
	_title.text = "BARS DUEL · ACROSS THE TABLE"
	_title.theme_type_variation = "DisplayLabel"
	_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	_title.add_theme_color_override("font_color", ACCENT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_tab_b = _button(head, "Your deck", _toggle_mode)
	_button(head, "Close (%s)" % ControlsHelp.key_of("ui_cancel"), close)
	v.add_child(head)
	_sub = _caption(v, DeepFieldTheme.MUTED)
	# --- the match ---
	_match_box = VBoxContainer.new()
	_match_box.add_theme_constant_override("separation", 6)
	v.add_child(_match_box)
	var table := HBoxContainer.new()
	table.add_theme_constant_override("separation", 14)
	table.alignment = BoxContainer.ALIGNMENT_CENTER
	_match_box.add_child(table)
	_cards.append(BarCardFace.new())
	table.add_child(_cards[0])
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(430, 0)
	mid.add_theme_constant_override("separation", 6)
	table.add_child(mid)
	_cards.append(BarCardFace.new())
	table.add_child(_cards[1])
	_round = Label.new()
	_round.theme_type_variation = "DisplayLabel"
	_round.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_round)
	_lives = RichTextLabel.new()
	_lives.bbcode_enabled = true
	_lives.fit_content = true
	_lives.scroll_active = false
	_lives.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_BODY)
	mid.add_child(_lives)
	_verdict = Label.new()
	_verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_verdict.add_theme_color_override("font_color", Color("#ffe3a3"))
	_verdict.custom_minimum_size = Vector2(430, 0)
	mid.add_child(_verdict)
	_wait = _caption(mid, DeepFieldTheme.MUTED)
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.custom_minimum_size = Vector2(430, 0)
	_pick_row = HBoxContainer.new()
	_pick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pick_row.add_theme_constant_override("separation", 10)
	mid.add_child(_pick_row)
	for k in 2:
		var kk := k
		_pick_b.append(_button(_pick_row, BarDeck.STATS[k], func(): _pick(kk)))
		_pick_b[k].custom_minimum_size = Vector2(190, 46)
	_stake_row = HBoxContainer.new()
	_stake_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stake_row.add_theme_constant_override("separation", 10)
	mid.add_child(_stake_row)
	var cr := HBoxContainer.new()
	cr.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(cr)
	_concede_b = _button(cr, "Concede", _concede)
	_line_b = _button(cr, "Wait for the table", _toggle_line)  # watching (WP 18.2): play the next game here
	_watch_l = _caption(mid, DeepFieldTheme.ICE)
	_watch_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watch_l.custom_minimum_size = Vector2(430, 0)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(WIDTH, 112)
	_log.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_CAPTION)
	_match_box.add_child(_log)
	# --- the deck ---
	_deck_box = VBoxContainer.new()
	_deck_box.add_theme_constant_override("separation", 6)
	_deck_box.visible = false
	v.add_child(_deck_box)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(WIDTH, 450)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_deck_box.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	sc.add_child(inner)
	_deck_text = _rich(inner)
	_checks_text = _rich(inner)
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 8)
	_deck_box.add_child(dr)
	_button(dr, "Read my deck again", _read_deck)
	_post_b = _button(dr, "Post my deck (a room line)", _post_deck)
	_status = _caption(_deck_box, Color("#ffd9a8"))
	_foot = _caption(v, DeepFieldTheme.DIM)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


## Draw this match (Invites') at `p_qing`'s table.
func bind(id: String, p_qing: String = "", p_name: String = "") -> void:
	match_id = id
	qing = p_qing.to_lower()
	qing_name = p_name
	mode = "match"
	var inv := _invites()
	if inv and not inv.match_changed.is_connected(_on_match):
		inv.match_changed.connect(_on_match)
	if inv and not inv.tables_changed.is_connected(_on_tables):
		inv.tables_changed.connect(_on_tables)
	_apply_mode()
	refresh()


func _on_tables(room: String) -> void:
	if room == "" or room == qing:
		refresh()


## Watching (WP 18.2): into the line for this table, or out of it. Nothing is sent but the request.
func _toggle_line() -> void:
	if preview != null:
		_wait.text = "PREVIEW: nothing is sent."
		return
	var inv := _invites()
	var why: String = inv.toggle_line(qing, "bars") if inv else "No game server here."
	if why != "":
		_wait.text = why


## " · 3 watching · you are 2nd in line" for this game, from the server's last table list ("" when it sent none).
func _watch_text() -> String:
	if preview != null:
		return "WATCHING · PREVIEW"
	var inv := _invites()
	if inv == null:
		return "WATCHING"
	var out := "WATCHING"
	for r in inv.tables.get(qing, []):
		if String(r["id"]) == match_id:
			out += " · %d watching" % int(r["watchers"])
			if int(r.get("waiting", 0)) > 0:
				out += " · %d in line" % int(r["waiting"])
	var pos: int = inv.line_place(qing, "bars")
	if pos > 0:
		out += " · you are %s in line for the table" % NetWatch.place_text(pos)
	return out


## Your deck and the room's posted decks (no match needed).
func show_deck(p_qing: String, p_name: String = "") -> void:
	qing = p_qing.to_lower()
	qing_name = p_name
	mode = "deck"
	_apply_mode()
	_read_deck()
	_watch_feed()


func _apply_mode() -> void:
	_match_box.visible = mode == "match"
	_deck_box.visible = mode == "deck"
	_tab_b.visible = match_id != "" or preview != null
	_tab_b.text = "The match" if mode == "deck" else "Your deck"
	_title.text = "BARS DUEL · YOUR DECK" if mode == "deck" else "BARS DUEL · ACROSS THE TABLE"
	_foot.text = FOOT_DECK if mode == "deck" else FOOT_MATCH


const FOOT_MATCH := "Both decks are the players' bars at the deal block (CHAN.Yan → YUE.Bar over every QING founded by then, one " \
	+ "Multicall). RAVEN = Hypobar floors, EAGLE = Epibar floors; equal floors go to the exact bars. The card you don't see is " \
	+ "drawn by the first block at least 2 s after the pick: nobody knew it when the pick was made. Rules (12 rounds, 3 wounds) are ours."
const FOOT_DECK := "A deck line names its block and up to 12 cards (a QING's first 8 hex, RAVEN and EAGLE floors); its signer is " \
	+ "the wallet that sent it. Each posted line is read again at its own block: ✓ the chain agrees, ✗ it doesn't, — unread."


func _toggle_mode() -> void:
	if mode == "deck":
		mode = "match"
		_apply_mode()
		refresh()
	else:
		show_deck(qing, qing_name)


func _invites() -> Node:
	return get_node_or_null("/root/Invites") if is_inside_tree() else null


func _nm() -> NetMatch:
	if preview != null:
		return preview
	var inv := _invites()
	return inv.matches.get(match_id) if inv and match_id != "" else null


func _me(nm: NetMatch) -> int:
	if preview != null:
		return preview_me
	var inv := _invites()
	return nm.index_of(String(inv.me())) if inv else -1


func _on_match(id: String) -> void:
	if id == match_id and mode == "match":
		refresh()


## A round lands: the cards pulse once (the reveal).
func _beat() -> void:
	for c in _cards:
		c.pivot_offset = BarCardFace.SIZE * 0.5
		c.scale = Vector2(1.06, 1.06)
		create_tween().tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_dt: float) -> void:
	if _reveal_until > 0 and Time.get_ticks_msec() >= _reveal_until and not freeze_reveal:
		_reveal_until = 0
		refresh()


func refresh() -> void:
	if mode != "match":
		return
	var nm := _nm()
	if nm == null:
		_sub.text = "#%s: this game is not on this machine any more (the game server may have restarted): —" % match_id
		for c in _cards:
			c.set_card({}, "", false, "—")
		_pick_row.visible = false
		_stake_row.visible = false
		_concede_b.visible = false
		return
	var m := nm.m
	var g: BarsMatch = m["game"]
	var me := _me(nm)
	var left := 0 if me <= 0 else 1  # you sit on the left; watching, player 1 does
	var names := [nm.name_of(0), nm.name_of(1)]
	var stake := "no stake" if BigInt.is_zero(m["stake"]) else "%s, honour-bound%s" % [NetMatch.fmt(m["stake"]),
		"" if m["stake_state"] == "agreed" else " (to confirm)"]
	_sub.text = "#%s · %s vs %s · %s · %s" % [nm.id(), names[0], names[1], stake,
		("at " + qing_name) if qing_name != "" else NetMatch.short(String(m["room"]))] + (" · PREVIEW: real decks and blocks, nothing sent" if preview != null else "")
	# A round just resolved: show both of its cards for a moment before the next one.
	if g.history.size() > _shown_rounds:
		_shown_rounds = g.history.size()
		_reveal_until = Time.get_ticks_msec() + int(REVEAL_S * 1000.0)
		_beat()
	var reveal := _reveal_until > 0 and not g.history.is_empty()
	var h: Dictionary = g.history[-1] if not g.history.is_empty() else {}
	for side in 2:
		var who := left if side == 0 else 1 - left
		var face: BarCardFace = _cards[side]
		face.owner_line = "%s%s" % [names[who], " (you)" if who == me else ""]
		if not g.dealt:
			face.set_card({}, "", false, "the decks are read at the deal block")
			continue
		if reveal or (g.over() and not h.is_empty()):
			var slot := 0 if int(h["picker"]) == who else 1
			face.set_card(_card_by_qing(g, who, String(h["qings"][slot])), "", true, "")
			face.stat = int(h["k"])
			face.mark = "win" if int(h["result"]) == who else ("" if int(h["result"]) < 0 else "lose")
			continue
		face.stat = -1
		face.mark = ""
		var c := g.card_of(who)
		if not c.is_empty():
			face.set_card(c, "", true, "")
		elif g.over():
			face.set_card({}, "", false, "—")
		else:
			face.set_card({}, "", false, "drawn by the first block at least 2 s after %s's pick" % names[g.turn])
	var won := "%d round%s"
	_round.text = "OVER · " + _end_text(nm, g, names) if nm.over() else ("ROUND %d OF %d" % [mini(g.round_n + 1, BarsMatch.ROUNDS), BarsMatch.ROUNDS] if g.dealt else "THE DEAL")
	var lv := ""
	for i in [left, 1 - left]:
		var hearts := "♥".repeat(BarsMatch.LIVES - int(g.wounds[i])) + "♡".repeat(int(g.wounds[i]))
		lv += "[center]%s  [color=#ff6b7a]%s[/color]  [color=#8e97a9]%s[/color]%s[/center]" % [names[i], hearts,
			won % [int(g.won[i]), "" if int(g.won[i]) == 1 else "s"], "\n" if i == left else ""]
	_lives.text = lv
	_verdict.text = BarsMatch.round_text(h, names) if not h.is_empty() else (
		"%s picks first." % names[0] if g.dealt and not g.over() else "")
	var waiting := String(m.get("waiting", ""))
	if waiting == "" and m["status"] == "confirm":
		waiting = "The stake: both players confirm it, or either plays without it."
	elif waiting == "" and g.dealt and not g.over() and me >= 0:
		waiting = "Your pick: your card is up, theirs isn't drawn yet." if g.turn == me else "%s picks…" % names[g.turn]
	elif waiting == "" and g.dealt and not g.over() and me < 0:
		waiting = "%s picks: the other card is drawn by the block after." % names[g.turn]
	elif waiting == "" and not m["seated"][1 - maxi(me, 0)] and me >= 0 and not nm.over():
		waiting = "Waiting for %s to sit down at the table." % names[1 - me]
	if reveal and not nm.over():  # the last round's two cards are on show: the next round waits for them
		_round.text = "ROUND %d OF %d" % [int(h["n"]), BarsMatch.ROUNDS]
		waiting = "Next: %s picks." % ("you" if g.turn == me else names[g.turn])
	_wait.text = waiting
	var my_pick: bool = me >= 0 and not nm.over() and m["status"] == "playing" and g.dealt and g.turn == me \
		and String(m.get("waiting", "")) == "" and not reveal
	_pick_row.visible = me >= 0 and not nm.over()
	var mine := g.card_of(me) if me >= 0 else {}
	for k in 2:
		var b: Button = _pick_b[k]
		b.disabled = not my_pick or _busy
		b.text = "%s %s" % [BarDeck.STATS[k], ("%d fl" % int(mine["floors"][k])) if not mine.is_empty() else ""]
		b.tooltip_text = ("Play %s: your %s here is %s" % [BarDeck.STATS[k], BarDeck.WHAT[k], BarDeck.exact_text(mine, k)]) if not mine.is_empty() else ""
	_build_stake(nm, me)
	_concede_b.visible = me >= 0 and not nm.over()
	var watching := me < 0
	_line_b.visible = watching
	_watch_l.visible = watching
	if watching:
		var inv := _invites()
		var pos: int = inv.line_place(qing, "bars") if inv and preview == null else 0
		_line_b.text = ("Leave the line (you are %s)" % NetWatch.place_text(pos)) if pos > 0 else "Wait for the table: play next"
		_watch_l.text = _watch_text()
		_title.text = "BARS DUEL · WATCHING"
	elif mode == "match":
		_title.text = "BARS DUEL · ACROSS THE TABLE"
	_log.text = _log_text(nm, g, names)


func _end_text(nm: NetMatch, g: BarsMatch, names: Array) -> String:
	if nm.m["push"]:
		return "a push" if g.dealt and g.why.find("no contest") < 0 else "no contest"
	return "%s wins" % names[nm.winner_index()]



static func _card_by_qing(g: BarsMatch, who: int, q: String) -> Dictionary:
	for c in g.decks[who]:
		if String(c["qing"]) == q:
			return c
	return {}


func _log_text(nm: NetMatch, g: BarsMatch, names: Array) -> String:
	var out: Array = []
	for e in nm.m["events"]:
		out.append(String(e))
	var inv := _invites()
	if nm.over() and inv != null and not BigInt.is_zero(nm.m["stake"]):
		out.append("[color=#ffd27a]%s[/color]" % Wager.text(nm.m, String(inv.me()), inv.display))
	return "\n".join(out.slice(maxi(0, out.size() - 40)))


func _build_stake(nm: NetMatch, me: int) -> void:
	for c in _stake_row.get_children():
		c.queue_free()
	_stake_row.visible = false
	if me < 0 or nm.m["status"] != "confirm" or nm.m["stake_ok"][me]:
		return
	_stake_row.visible = true
	_button(_stake_row, "Agree to %s" % NetMatch.fmt(nm.m["stake"]), func(): _send("stake_ok"))
	_button(_stake_row, "Play without it", func(): _send("stake_no"))


func _pick(k: int) -> void:
	_send("pick", [k])


func _concede() -> void:
	_send("concede")


func _send(op: String, args: Array = []) -> void:
	if preview != null:
		return  # PREVIEW: nothing is sent
	var inv := _invites()
	if inv == null or not inv.send_move(match_id, op, args):
		_wait.text = "Not sent: the game server isn't answering. —"
		return
	if op == "pick":
		_busy = true
		_wait.text = "Picked %s: the next block draws their card…" % BarDeck.STATS[int(args[0])]
		for b in _pick_b:
			b.disabled = true
		await get_tree().create_timer(1.0).timeout
		_busy = false


# --- Your deck, and the decks posted here ----------------------------------------------------------------------------

func _read_deck() -> void:
	var s := get_node_or_null("/root/Session")
	var w := String(s.wallet) if s else ""
	if w == "":
		deck = {"ok": false, "error": "Connect a wallet: your deck is your bars.", "deck": [], "block": -1}
		_refresh_deck()
		return
	deck = {}
	_refresh_deck()
	deck = await BarsRead.deck_of(w)
	if is_inside_tree():
		_refresh_deck()


func _refresh_deck() -> void:
	_deck_text.text = deck_text(deck)
	_checks_text.text = checks_text(checks, _qname_any)
	_post_b.disabled = _busy or DeckLine.line(deck.get("deck", []), int(deck.get("block", -1))) == ""


func _qname_any(q8: String) -> String:
	var reg := get_node_or_null("/root/Registry")
	if reg == null:
		return q8
	var hits: Array = []
	for t in reg.all():
		if DeckLine.code_of(String(t["address"])) == q8:
			hits.append(t)
	return String(hits[0].get("name", q8)).trim_suffix(" QING") if hits.size() == 1 else q8


## Pure: the deck section.
static func deck_text(r: Dictionary) -> String:
	var s := "[color=#e8b04a]YOUR DECK[/color]\n"
	if r.is_empty():
		return s + "Reading your bars over every QING… (one Multicall)"
	if not bool(r.get("ok", false)):
		return s + String(r.get("error", "—"))
	var d: Array = r["deck"]
	if d.is_empty():
		return s + ("No YUE yet: your bars start with your first Su." if r.get("no_yue", false) else "No bars yet: one Su at any QING deals you its card.")
	s += "%d card%s at block %s (YUE.Bar, strongest first):\n" % [d.size(), "" if d.size() == 1 else "s", TokenFormat.group(str(int(r["block"])))]
	for i in mini(d.size(), 24):
		var c: Dictionary = d[i]
		s += "  %s[color=#8e97a9]%s[/color]  RAVEN %2d · EAGLE %2d%s\n" % ["" if i < DeckLine.MAX else "[color=#5d6578]",
			String(c["name"]).trim_suffix(" QING").left(26).rpad(27), int(c["floors"][0]), int(c["floors"][1]),
			"" if i < DeckLine.MAX else "[/color]"]
	if d.size() > 24:
		s += "  … and %d more\n" % (d.size() - 24)
	s += "[color=#8e97a9]%s[/color]\n" % ("The line carries all %d." % d.size() if d.size() <= DeckLine.MAX else
		"The line carries your strongest %d and says you hold %d." % [DeckLine.MAX, d.size()])
	s += "[color=#ffd9a8]ROOM LINE[/color]  " + DeckLine.line(d, int(r["block"]))
	return s


## Pure: the decks posted here and their checks. `qn`: code → a QING name.
static func checks_text(cs: Array, qn: Callable = Callable()) -> String:
	var s := "[color=#e8b04a]DECKS POSTED IN THIS ROOM[/color]\n"
	if cs.is_empty():
		return s + "None in the lines read so far."
	for x in cs:
		var l: Dictionary = x["line"]
		var p := DeckLine.parse(String(l.get("text", "")))
		var who := String(l.get("name", "")) if String(l.get("name", "")) != "" else BarDeck.short(String(l.get("wallet", "—")))
		var head := "%s · line block %s · deck block %s · %d of %d cards" % [who, TokenFormat.group(str(int(l.get("block", -1)))),
			TokenFormat.group(str(int(p.get("block", -1)))), (p.get("cards", []) as Array).size(), int(p.get("n", 0))]
		match String(x["state"]):
			"reading":
				s += "— %s · checking…\n" % head
			"failed":
				s += "— %s · %s\n" % [head, String(x["res"].get("why", "—"))]
			_:
				var r: Dictionary = x["res"]
				s += "%s %s%s\n" % ["[color=#7ee08a]✓[/color]" if r["ok"] else "[color=#ff6b7a]✗[/color]", head,
					"" if String(r.get("why", "")) == "" else " · " + String(r["why"])]
				var marks: Array = []
				for row in r["rows"]:
					var nm := String(qn.call(row["code"])) if qn.is_valid() else String(row["code"])
					marks.append("%s %s %d·%d" % [row["mark"], nm.left(14), int(row["claimed"][0]), int(row["claimed"][1])])
				s += "   [color=#8e97a9]%s[/color]\n" % "  ".join(marks)
	return s


func _watch_feed() -> void:
	var cf := get_node_or_null("/root/ChatFeed")
	if cf == null or qing == "":
		return
	var f = cf.feed_for(qing)
	if f == null:
		return
	if not f.lines_changed.is_connected(_on_lines):
		f.lines_changed.connect(_on_lines)
	_on_lines(f.lines)


func _on_lines(lines: Array) -> void:
	for l in lines:
		if not ChatLines.is_chain_shaped(l) or DeckLine.parse(String(l.get("text", ""))).is_empty():
			continue
		var k := ChatLines.key(l)
		if _seen.has(k):
			continue
		_seen[k] = true
		checks.append({"line": l, "state": "reading", "res": {}})
	_refresh_deck()
	_check_next()


var _checking := false


func _check_next() -> void:
	if _checking:
		return
	for x in checks:
		if x["state"] != "reading":
			continue
		_checking = true
		var l: Dictionary = x["line"]
		var w := String(l.get("wallet", ""))
		if w == "":
			var cf := get_node_or_null("/root/ChatFeed")
			var f = cf.feed_for(qing) if cf else null
			if f:
				await f.resolve_wallets([l])
			w = String(l.get("wallet", ""))
		var p := DeckLine.parse(String(l.get("text", "")))
		if w == "":
			x["state"] = "failed"
			x["res"] = {"why": "who sent it: —"}
		else:
			var r: Dictionary = await BarsRead.deck_of(w, int(p["block"]))
			if not bool(r["ok"]):
				x["state"] = "failed"
				x["res"] = {"why": String(r["error"])}
			else:
				x["state"] = "ok"
				x["res"] = DeckLine.check(p, r["deck"], int(l.get("block", -1)))
		_checking = false
		if not is_inside_tree():
			return
		_refresh_deck()
		_check_next()
		return


func _post_deck() -> void:
	var text := DeckLine.line(deck.get("deck", []), int(deck.get("block", -1)))
	if text == "" or _busy or qing == "":
		return
	var blocker := ChatController._signer_blocker()
	if blocker == "":
		blocker = ChatController._identity_blocker()
	if blocker != "":
		_status.text = blocker
		AccessSteps.popup(self, "fair_post", {"qing": qing, "room_name": qing_name})
		return
	_busy = true
	_refresh_deck()
	_status.text = "Approve the room line in your wallet window… (simulate → sign → receipt → read back)"
	var r: Dictionary = await TableBook.post(qing, text, "Bars Duel · post my deck")
	_busy = false
	if not is_inside_tree():
		return
	if not bool(r.get("ok", false)):
		_status.text = "Not posted (%s): %s" % [r.get("stage", "?"), r.get("message", "cancelled")]
		if AccessSteps.goal_for_failure(r, "fair_post") != "":
			AccessSteps.popup(self, "fair_post", {"qing": qing, "room_name": qing_name})
	else:
		_status.text = "Posted in block %s and read back. Anyone can check it against the chain." % TokenFormat.group(str(int(r["block"])))
		var line: Dictionary = r.get("line", {})
		if not line.is_empty():
			_on_lines([line])
	_refresh_deck()


# --- plumbing ----------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


static func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func _caption(parent: Control, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


static func _rich(parent: Control) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_SMALL)
	r.add_theme_font_override("normal_font", DeepFieldTheme.mono_font())
	parent.add_child(r)
	return r
