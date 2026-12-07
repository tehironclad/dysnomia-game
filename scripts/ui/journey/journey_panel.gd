class_name JourneyPanel
extends PanelContainer
## Your journey, open (F8 `journey`; WP 13.3, Journey, LEARNINGS §73). No journey: three routes from here along her
## trigrams (Journey.suggest), each "Set out". Under way: the stops (✓ block and tx from your Su's receipt, → the next, a
## warp to it), the road after each stamped stop (its trail event, decided by the stamp's block hash, and your cards to face
## it with), your wagon (Wagon.short: the Beat at the end needs all four wheels), and the trail log as one room line.
## Nothing here signs anything but the post; the stamps come from the Su you sign at each pylon.

signal closed

static var _ref: WeakRef = null

var _head: Label
var _sub: Label
var _body: VBoxContainer
var _info: Label
var _preview := {}   ## a PREVIEW journey (tools only): drawn, never kept
var _preview_note := ""


static func open(host: Node) -> JourneyPanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "JourneyLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := JourneyPanel.new()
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
		(_ref.get_ref() as JourneyPanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(Color("#ffd27a"), 0.97)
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
	_sub = _muted(box, "")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(940, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	_info = _muted(box, "")


func _ready() -> void:
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("journey")):
		get_viewport().set_input_as_handled()
		close()


## Tools: draw `j` as a PREVIEW (nothing kept, nothing posted).
func preview(j: Dictionary, note: String) -> void:
	_preview = j
	_preview_note = note
	refresh()


func _wallet() -> String:
	return String(Session.wallet)


func _here() -> String:
	return String(GameManager.territory_address).to_lower()


func _journey() -> Dictionary:
	return _preview if not _preview.is_empty() else JourneyBook.current(_wallet())


func refresh() -> void:
	for c in _body.get_children():
		c.queue_free()
	var j := _journey()
	_head.text = "YOUR JOURNEY" + ("  ·  PREVIEW" if not _preview.is_empty() else "")
	_sub.text = "A route of %d–%d QINGs. A Su you sign at each stop's pylon stamps it (its receipt: block and tx). The road after each stamped stop brings a trail event, decided by that stamp's block hash: face it with one of your cards (your bars at a QING, as tower floors), each card once a journey. A Beat at the last stop, with all four wheels on, ends the trail. The events are ours, a game on the road, never chain events." % [Journey.MIN_STOPS, Journey.MAX_STOPS]
	if Journey.is_practice(j):
		_sub.text = "PRACTICE · a route of %d–%d QINGs, free. Arriving at each stop stamps it (the block when you land). The road after each stop brings a trail event, decided by that block's hash: face it with a card from the house's hand (%d of Dysnomia's cards, the territories' totals as tower floors), each card once. Nothing is signed, posted or counted on your report card; a real journey is the same road with a Su at each stop." % [Journey.MIN_STOPS, Journey.MAX_STOPS, Journey.PRACTICE_HAND]
	if j.is_empty():
		_plan()
	else:
		_trail(j)
	_info.text = _preview_note if _preview_note != "" else "Your journeys are yours, kept on this machine. %s closes." % ControlsHelp.key_of("journey")


# --- No journey: routes from here -----------------------------------------------------------------------------------------

func _plan() -> void:
	if _wallet() == "":
		_line(_body, "No wallet: practise a route for free. A real journey is stamped by your own Su receipts.", Color("#ffd27a"))
	_muted(_body, "Practise: arriving at each stop stamps it (the block when you land), the house deals you %d of Dysnomia's cards for the road, and nothing is signed, posted or counted on your report card." % Journey.PRACTICE_HAND)
	var here := _here()
	var rec: Dictionary = Registry.get_territory(here) if here != "" else {}
	if rec.is_empty():
		_line(_body, "Plan from a territory: routes start where you stand. —", Color("#9aa3b5"))
		return
	var yi := Journey.yi_of(rec)
	var tri := QingdomLand.trigrams(yi if yi >= 0 else null)
	_line(_body, "FROM %s · her hexagram here: %s" % [_nm(here), ("upper %s, lower %s" % [String(tri["upper"]).split(":")[1],
		String(tri["lower"]).split(":")[1]]) if not tri.is_empty() else "—"], Color("#ffd27a"))
	_muted(_body, "Routes (ours) along her trigrams: each next stop's lower trigram is the last stop's upper, the most developed first.")
	var routes := Journey.suggest({"address": here, "name": _nm(here), "yi": yi}, _rows(), 4, 3)
	if routes.is_empty():
		_line(_body, "No route: this land's hexagram is unread (—).", Color("#9aa3b5"))
		return
	for r in routes:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_body.add_child(row)
		var go := Button.new()
		go.text = "Set out"
		go.disabled = _wallet() == "" or not _preview.is_empty()
		var stops: Array = r["stops"]
		go.pressed.connect(func(): _set_out(stops))
		row.add_child(go)
		var pr := Button.new()
		pr.text = "Practise"
		pr.tooltip_text = "Free: arriving stamps each stop; the house's cards face the road; nothing signed or posted."
		pr.disabled = not _preview.is_empty()
		pr.pressed.connect(func(): _set_out(stops, true))
		row.add_child(pr)
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text_direction = Control.TEXT_DIRECTION_LTR  # a right-to-left name keeps the line left to right
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text = "%s\n%s · %s" % [" → ".join(stops.map(func(s): return _nm(s["qing"]) + _tier_tag(s["qing"]))), r["why"],
			"%d stops" % stops.size()]
		row.add_child(l)


func _rows() -> Array:
	var out: Array = []
	for q in Registry.all():
		var a := String(q.get("address", "")).to_lower()
		var d := DevelopmentSnapshot.lookup(a)
		out.append({"address": a, "name": String(q.get("name", "")), "yi": Journey.yi_of(q),
			"tier": int(DevelopmentSnapshot.apply(d)["tier"]) if not d.is_empty() else -1})
	return out


func _set_out(stops: Array, practice: bool = false) -> void:
	var j := Journey.plan(_wallet(), stops, int(Chain.head_block), practice)
	if j.is_empty():
		return
	JourneyBook.save_current(_wallet(), j)
	refresh()
	if practice:  # you stand at the first stop: arriving is now
		_info.text = "Reading the block here…"
		var r := await JourneyArrival.stamp_here(self, _wallet(), _here())
		if is_inside_tree():
			_info.text = ("Stop 1 reached in block %d." % int(r["block"])) if r["stamped"] else "Stop 1 not stamped yet: %s" % r["why"]
			refresh()


# --- Under way --------------------------------------------------------------------------------------------------------------

func _trail(j: Dictionary) -> void:
	var stops: Array = j["stops"]
	var stamps: Array = j["stamps"]
	_line(_body, "%s · planned at block %s" % [Journey.summary(j), str(j["planned_block"]) if int(j["planned_block"]) >= 0 else "—"],
		Color("#ffd27a"))
	var practice := Journey.is_practice(j)
	var deck: Array
	if not _preview.is_empty():
		deck = _preview.get("_deck", [])
	elif practice:
		deck = Journey.practice_hand(j, _house())
	else:
		deck = BarDeck.of_bars(Session.bars, Session.bars_block, _names())
	for i in stops.size():
		var s: Dictionary = stops[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_body.add_child(row)
		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text_direction = Control.TEXT_DIRECTION_LTR  # a right-to-left name keeps the line left to right
		row.add_child(l)
		if i < stamps.size():
			l.text = ("✓ %d  %s · arrived in block %d (practice)" % [i + 1, _nm(s["qing"]), int(stamps[i]["block"])]) if practice else \
				"✓ %d  %s · Su in block %d · tx %s" % [i + 1, _nm(s["qing"]), int(stamps[i]["block"]), AccessGates.short(String(stamps[i]["tx"]))]
			l.add_theme_color_override("font_color", Color("#64e3a8"))
		elif i == stamps.size():
			var here: bool = String(s["qing"]) == _here()
			var how := ("you are here: the stop is stamped by the next block" if here else "next: warp there; arriving stamps it") if practice \
				else ("you are here: sign a Su at the pylon to stamp it" if here else "next: warp there, then a Su at its pylon")
			l.text = "→ %d  %s · %s" % [i + 1, _nm(s["qing"]), how]
			l.add_theme_color_override("font_color", Color("#ffd27a"))
			if not here:
				var w := Button.new()
				w.text = "Warp there"
				w.disabled = not _preview.is_empty()
				var q := String(s["qing"])
				w.pressed.connect(func():
					close()
					Warp.to(get_tree(), q))
				row.add_child(w)
		else:
			l.text = "·  %d  %s" % [i + 1, _nm(s["qing"])]
			l.add_theme_color_override("font_color", Color("#9aa3b5"))
		if i < stops.size() - 1:
			_road(j, i, deck)
	if Journey.done(j) and practice:
		_line(_body, "THE END OF THE TRAIL (practice) · every stop reached. A real journey is the same road, a Su at each stop and a Beat at the end.", Color("#ffd27a"))
	elif Journey.done(j):
		var rd: Readiness = Session.readiness
		var wagon := Wagon.short(Wagon.of(rd, Session.player, _wallet())) if _preview.is_empty() else "—"
		_line(_body, "THE END OF THE TRAIL · %s" % ("a Beat in block %d ✓" % int(j["beat"]["block"]) if not (j["beat"] as Dictionary).is_empty()
			else "a Beat at %s ends it. Your wagon: %s" % [_nm(stops[-1]["qing"]), wagon]), Color("#ffd27a"))
	var ln := Journey.line(j)
	if ln != "":
		_muted(_body, "The trail log, as one room line (anyone can replay it from the stops' block hashes):\n" + ln)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_body.add_child(bar)
	if ln != "":
		var post := Button.new()
		post.text = "Post the trail to this room"
		post.disabled = not _preview.is_empty()
		post.tooltip_text = "One room line, signed like any post (simulated first)."
		post.pressed.connect(func():
			var why := ChatFeed.submit(ln)
			_info.text = why if why != "" else "Posting the trail: watch the chat dock for the receipt.")
		bar.add_child(post)
	if Journey.done(j):
		var fin := Button.new()
		fin.text = "File it (start another)"
		fin.disabled = not _preview.is_empty()
		fin.pressed.connect(func():
			JourneyBook.finish(_wallet())
			refresh())
		bar.add_child(fin)
	else:
		var ab := Button.new()
		ab.text = "Abandon"
		ab.disabled = not _preview.is_empty()
		ab.pressed.connect(func():
			JourneyBook.finish(_wallet(), true)
			refresh())
		bar.add_child(ab)


## The road after stop i: its event, its state, and the cards to face it with.
func _road(j: Dictionary, i: int, deck: Array) -> void:
	var st := Journey.leg_state(j, i)
	if st == "pending":
		_muted(_body, "      the road: decided when this stop is stamped")
		return
	var e := Journey.event(j, i)
	var what := "%s (block %d's hash)" % [e["title"], int(e["block"])]
	if st == "clear":
		_line(_body, "      the road: %s" % what, Color("#9aa3b5"))
		return
	var need := "%s %d floors" % [["RAVEN", "EAGLE", "RAVEN or EAGLE"][int(e["stat"])], int(e["target"])]
	var f: Dictionary = (j["faced"] as Dictionary).get(str(i), {})
	match st:
		"passed", "failed":
			_line(_body, "      the road: %s · needs %s · %s with %s (%d) %s" % [what, need, "passed" if st == "passed" else "not passed",
				f.get("name", "") if String(f.get("name", "")) != "" else _nm(f["card"]), int(f.get("floor", 0)), "✓" if st == "passed" else "✗"],
				Color("#64e3a8") if st == "passed" else Color("#ff8a7a"))
		"missed":
			_line(_body, "      the road: %s · needs %s · missed (the next stop was stamped first)" % [what, need], Color("#ff8a7a"))
		"open":
			_line(_body, "      the road: %s · needs %s" % [what, need], Color("#ffd27a"))
			_muted(_body, "      " + String(e["words"]))
			_cards(j, i, deck)


func _cards(j: Dictionary, i: int, deck: Array) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	_body.add_child(row)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(40, 0)
	row.add_child(pad)
	if deck.is_empty():
		var why := ("The house's cards are unmeasured here: —" if Journey.is_practice(j) else BarDeck.blocker(_wallet(), Session.bars_block, 0))
		_muted(row, why if why != "" else "No cards: —")
		return
	if Journey.is_practice(j):
		_muted(row, "the house's hand:")
	var used := Journey.used_cards(j)
	var e := Journey.event(j, i)
	var best := Journey.best_card(j, i, deck)
	var shown := 0
	for c in deck:
		if used.has(String(c["qing"])) or shown >= 8:
			continue
		shown += 1
		var b := Button.new()
		var fl := Journey.card_floor(c, int(e["stat"]))
		b.text = "%s%s  %d" % ["★ " if c == best else "", String(c["name"]), fl]
		b.tooltip_text = "RAVEN %d · EAGLE %d floors (%s at %s, block %d)" % [int(c["floors"][0]), int(c["floors"][1]),
			"the territory's totals" if Journey.is_practice(j) else "your bars", String(c["name"]), int(c["block"])]
		b.disabled = not _preview.is_empty()
		b.pressed.connect(func():
			var r := Journey.face(JourneyBook.current(_wallet()), i, c)
			if r["ok"]:
				JourneyBook.save_current(_wallet(), r["journey"])
			_info.text = (("Passed: %s reaches the mark." if r["pass"] else "Not passed: %s falls short.") % String(c["name"])) if r["ok"] else String(r["why"])
			refresh())
		row.add_child(b)


# --- Bits --------------------------------------------------------------------------------------------------------------------

## Dysnomia's deck (the house's: DevelopmentSnapshot's measured territories), for a practice hand.
func _house() -> Array:
	var recs := {}
	var names := {}
	for a in DevelopmentSnapshot.addresses():
		recs[a] = DevelopmentSnapshot.lookup(a)
		names[a] = String(Registry.get_territory(a).get("name", ""))
	return BarDeck.of_snapshot(recs, names)


func _names() -> Dictionary:
	var out := {}
	for q in Session.bars:
		out[String(q).to_lower()] = String(Registry.get_territory(String(q)).get("name", ""))
	return out


func _nm(q: String) -> String:
	var n := String(Registry.get_territory(q).get("name", "")) if q != "" else ""
	return "\u2068%s\u2069" % n if n != "" else BarDeck.short(q)  # isolated: a right-to-left name keeps the line's order


func _tier_tag(q: String) -> String:
	var d := DevelopmentSnapshot.lookup(q)
	return "" if d.is_empty() else " (%s)" % Development.tier_name(int(DevelopmentSnapshot.apply(d)["tier"]))


func _line(parent: Control, text: String, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_direction = Control.TEXT_DIRECTION_LTR  # a right-to-left name keeps the line left to right
	l.custom_minimum_size = Vector2(900, 0)
	l.text = text
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _muted(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_direction = Control.TEXT_DIRECTION_LTR  # a right-to-left name keeps the line left to right
	l.custom_minimum_size = Vector2(900, 0)
	l.text = text
	parent.add_child(l)
	return l
