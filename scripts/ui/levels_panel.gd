class_name LevelsPanel
extends PanelContainer
## The beginning levels (WP 12.1): the ladder (Levels) and the current level's wallet action, as one panel.
##   level 1      Connect (the wallet window)
##   level 2      Get PLS for gas (the balance read; how to get it; Check again)
##   levels 3–7   the five identity steps (OnboardingPanel: forge, bind, name, wake, play; each simulated, signed,
##                its receipt read and the chain re-read)
##   level 8      Get some AFFECTION (optional, offered beside the current step: SwapPanel, PLS → Ⓐ on PulseX)
##   level 9      Join a QING: the territories that pay Hypobar per Su right now (Fornax held ÷ Entropy, one
##                Multicall at one block), and a first Su at the one you pick (simulate → sign → receipt → re-read
##                YUE.Bar(QING))
## LevelsPanel.open(host, note) shows it over anything (the gate in Warp.to, the front door's Levels button).

signal closed

const PICKS := 6

var note := ""
var _head: Label
var _bar: ProgressBar
var _note: Label
var _walk: Button  ## a new wallet can walk the beginning instead (The Nothing)
var _ladder: VBoxContainer
var _work: VBoxContainer
var _out: Label
var _onboarding: OnboardingPanel
var _picks: Array = []        ## [{address, name, omega}] once read
var _picks_state := "idle"    ## idle | reading | ok | failed
var _picks_block := -1
var _busy := false
var _shown_current := ""
var _rows_sig := ""   ## the ladder as last drawn (rebuilt only when it changes)
var _work_sig := ""   ## the work area's inputs as last drawn

static var _ref: WeakRef = null


static func open(host: Node, p_note: String = "") -> LevelsPanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "LevelsLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layer.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var p := LevelsPanel.new()
	p.note = p_note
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
	if _ref != null:
		var p = _ref.get_ref()
		if p != null and is_instance_valid(p):
			p.close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


## Wide enough for the notes (they trim, never overlap): 1100 px, less on a narrow window.
func _fit_width() -> void:
	var vp := get_viewport_rect().size.x if is_inside_tree() else 1280.0
	var w := clampf(vp - 80.0, 640.0, 1100.0)
	if absf(custom_minimum_size.x - w) > 1.0:
		custom_minimum_size = Vector2(w, 0)


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	custom_minimum_size = Vector2(640, 0)
	resized.connect(_fit_width)
	var sb := DeepFieldTheme.accent_style(Color("#f472b6"), 0.96)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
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
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 8)
	box.add_child(_bar)
	_walk = Button.new()
	_walk.text = "Walk it instead: begin in the Nothing"
	_walk.tooltip_text = "The same steps as a place: walk to each lit thing, or type it. Each one is still signed in your wallet."
	_walk.visible = false
	_walk.pressed.connect(func():
		var tree := get_tree()
		close()
		Travel.nothing(tree))
	box.add_child(_walk)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color("#f9a8d4"))
	box.add_child(_note)
	_ladder = VBoxContainer.new()
	_ladder.add_theme_constant_override("separation", 2)
	box.add_child(_ladder)
	box.add_child(HSeparator.new())
	_work = VBoxContainer.new()
	_work.add_theme_constant_override("separation", 6)
	box.add_child(_work)
	_out = Label.new()
	_out.theme_type_variation = "MutedLabel"
	_out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_out)


func _ready() -> void:
	_fit_width()
	Session.changed.connect(refresh_view)
	refresh_view()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func refresh_view() -> void:
	var facts := Levels.facts_now()
	var lad := Levels.ladder(facts)
	var u = Levels.unlocked(facts)
	var mv := Levels.moves_now()
	# WP 22.4: the levels read as the path's six chapters (PlayPath): the one you are in open, the rest one line each.
	var path := PlayPath.of(facts, mv["facts"])
	var ci := int(path["current"])
	var cnt := PlayPath.count(path)
	_head.text = ("CHAPTER %d OF %d · %s" % [ci + 1, path["chapters"].size(), String(path["chapters"][ci]["title"]).to_upper()]) if ci >= 0 \
		else "EVERY CHAPTER DONE"
	_bar.max_value = cnt[1]
	_bar.value = cnt[0]
	_note.text = note
	_note.visible = note != ""
	_walk.visible = Levels.is_new(facts) and not (get_tree().current_scene != null and get_tree().current_scene.scene_file_path == Travel.NOTHING_SCENE)
	var current := ""
	for L in lad:
		if L["state"] == "current" and current == "":
			current = L["id"]
	var rows: Array = lad.duplicate()
	if u == true:
		current = "open"
		rows.append({"sub": true})
		rows.append_array(Levels.moves_ladder(mv["facts"], mv["have"]))
	elif current == "" and u == null:
		current = "checking"
	# Rebuild only what changed (2026-12-06: every Session read rebuilt the whole panel, and it flickered).
	var sig := str(rows)
	if sig != _rows_sig:
		_rows_sig = sig
		for c in _ladder.get_children():
			c.queue_free()
		var have: Dictionary = mv.get("have", {})
		for C in path["chapters"]:
			_ladder.add_child(_chapter_row(C))
			if C["state"] in ["current", "checking"]:
				var goal := Label.new()
				goal.text = String(C["goal"])
				goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				goal.add_theme_color_override("font_color", Color("#f9a8d4"))
				_ladder.add_child(goal)
				for S in C["steps"]:
					var L: Dictionary = S.duplicate()
					L["have"] = String(have.get(S["id"], ""))
					_ladder.add_child(_row(L, 28))
		var src := Label.new()
		src.theme_type_variation = "MutedLabel"
		src.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		src.text = "Each step counted from the chain (a Beat and a journey: from receipts read here); — = not read yet."
		_ladder.add_child(src)
	var work_sig := current + "|" + (sig if current == "open" else str(facts.get("gas")) + str(facts.get("affection")))
	# (Mid-step, the signing panel is never rebuilt under you: only a new step replaces it.)
	var signing := current in ["forge", "bind", "name", "wake", "play"]
	if current != _shown_current or (work_sig != _work_sig and not signing):
		_shown_current = current
		_work_sig = work_sig
		_build_work(current)
	elif current == "join":
		_fill_picks()


## One chapter as a line: ✓ done, → the one you are in, ○ later; its steps done of its steps required.
func _chapter_row(C: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var st: String = C["state"]
	var mark := Label.new()
	mark.custom_minimum_size = Vector2(28, 0)
	mark.text = {"done": "✓", "current": "→", "checking": "—"}.get(st, "○")
	mark.add_theme_color_override("font_color", {"done": Color("#64e3a8"), "current": Color("#f9a8d4")}.get(st, DeepFieldTheme.MUTED))
	h.add_child(mark)
	var t := Label.new()
	t.text = "Chapter %d · %s" % [int(C["n"]), String(C["title"])]
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_color_override("font_color", Color.WHITE if st in ["current", "checking"] else (Color("#c9c4d8") if st == "done" else DeepFieldTheme.MUTED))
	t.tooltip_text = String(C["goal"])
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(t)
	var c := Label.new()
	c.theme_type_variation = "MonoLabel"
	c.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	c.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	c.text = "%d of %d" % [int(C["done"]), int(C["total"])]
	h.add_child(c)
	return h


func _row(L: Dictionary, indent: int = 0) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if indent > 0:
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(indent, 0)
		h.add_child(pad)
	var mark := Label.new()
	mark.custom_minimum_size = Vector2(28, 0)
	var st: String = L["state"]
	mark.text = {"done": "✓", "current": "→", "todo": "○", "optional": "◌", "unknown": "—"}.get(st, "○")
	mark.add_theme_color_override("font_color", {"done": Color("#64e3a8"), "current": Color("#f9a8d4"), "unknown": DeepFieldTheme.MUTED}.get(st, DeepFieldTheme.MUTED))
	h.add_child(mark)
	var t := Label.new()
	t.text = String(L["title"]) if indent > 0 else "%d · %s" % [int(L["n"]), String(L["title"])]
	t.tooltip_text = "level %d of %d" % [int(L["n"]), Levels.LEVELS.size() + Levels.MOVES.size()]
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if st == "current":
		t.add_theme_color_override("font_color", Color.WHITE)
	elif st in ["todo", "optional"]:
		t.add_theme_color_override("font_color", Color("#c9c4d8"))
	h.add_child(t)
	var c := Label.new()
	c.theme_type_variation = "MonoLabel"
	c.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	c.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	c.text = String(L["call"]) + ((" · " + String(L["have"])) if String(L.get("have", "")) != "" else "")
	# A long note gives way to the title (ellipsis; the whole note on hover), never over it.
	t.custom_minimum_size = Vector2(250, 0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = 2.4
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.clip_text = true
	c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.tooltip_text = c.text
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(c)
	return h


## A Beat leaves no log, so a Beat made elsewhere (the site, another machine) is shown by its tx: checked on the chain
## (from = this wallet, to = META, Beat, status 1) and kept (MoveLog.prove_beat).
func _beat_proof() -> Control:
	var box := VBoxContainer.new()
	box.add_child(HSeparator.new())
	var t := Label.new()
	t.text = "YOUR BEAT"
	t.theme_type_variation = "MutedLabel"
	box.add_child(t)
	var why := Label.new()
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.theme_type_variation = "MutedLabel"
	why.text = "META.Beat writes no log, so no scan can find yours. A Beat made here counts from its receipt; one made elsewhere, give its transaction hash and it is checked on the chain."
	box.add_child(why)
	var row := HBoxContainer.new()
	var tx := LineEdit.new()
	tx.placeholder_text = "0x… the Beat's transaction hash"
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tx)
	var go := Button.new()
	go.text = "Check it"
	row.add_child(go)
	box.add_child(row)
	var said := Label.new()
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(said)
	go.pressed.connect(func():
		said.text = "Reading the transaction…"
		said.remove_theme_color_override("font_color")
		var r: Dictionary = await MoveLog.prove_beat(Session.wallet, tx.text)
		if r["ok"]:
			said.text = "✓ A Beat by this wallet, mined in block %s. Kept." % ArcadeScores.grouped(int(r["block"]))
			said.add_theme_color_override("font_color", Color("#64e3a8"))
			if Session.moves != null:
				Session.moves.beat = MoveLog.cached(Session.wallet).get("beat")
			refresh_view()
		else:
			said.text = "✗ " + String(r["why"])
			said.add_theme_color_override("font_color", Color("#ff8fa0")))
	return box


func _build_work(current: String) -> void:
	for c in _work.get_children():
		c.queue_free()
	_onboarding = null
	_out.text = ""
	var info: Dictionary = {}
	for L in Levels.LEVELS:
		if L["id"] == current:
			info = L
	if not info.is_empty():
		var p := Label.new()
		p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.text = String(info["plain"])
		_work.add_child(p)
	match current:
		"gas":
			_work.add_child(_balance_line("Your PLS", _pls_text()))
			var how := Label.new()
			how.theme_type_variation = "MutedLabel"
			how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			how.text = "A LAU (the next step) is a contract of your own, so making it costs more gas than a chat line. Once PLS is in this wallet, press Check again."
			_work.add_child(how)
			var again := Button.new()
			again.text = "Check again"
			again.pressed.connect(func():
				_out.text = "Reading your wallet…"
				Session.refresh())
			_work.add_child(again)
		"connect":
			var b := Button.new()
			b.text = "Connect wallet"
			b.pressed.connect(func():
				_out.text = "A wallet window opened in your browser: approve the connection there." if Wallet.connect_wallet() \
					else "Could not start the local wallet relay (another copy of the game running?).")
			_work.add_child(b)
		"forge", "bind", "name", "wake", "play":
			_onboarding = OnboardingPanel.new()
			_work.add_child(_onboarding)
		"join":
			var hint := Label.new()
			hint.theme_type_variation = "MutedLabel"
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.text = "These pay Hypobar per Su right now (Fornax held there ÷ its Entropy, the same for everyone). A Su anywhere else still gives you a bar (Epibar) once your LAU holds Fornax."
			_work.add_child(hint)
			var list := VBoxContainer.new()
			list.name = "Picks"
			_work.add_child(list)
			_fill_picks()
		"open":
			var ok := Label.new()
			ok.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ok.text = "The qingdom is open: every territory is yours to visit. Your QINGs: %d (where you have a bar, read at block %d)." % [Session.bars.size(), Session.bars_block]
			_work.add_child(ok)
			var next: Dictionary = PlayPath.now()["next"]
			var nx := Label.new()
			nx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nx.add_theme_color_override("font_color", Color("#f9a8d4"))
			nx.text = ("Next, in chapter %d · %s: %s" % [int(next["chapter"]), String(next["title"]), String(next["plain"])]) if not next.is_empty() \
				else "Every step the chain can show is done (or still being read: —)."
			_work.add_child(nx)
			if String(next.get("id", "")) in ["basilica", "do"] and Session.wallet != "":
				var mb := Button.new()
				mb.text = "Basilica & DO…"
				mb.tooltip_text = "Your LAU's ΒΑΣΙΛΙΚΗ and the QINGs over your LAUs at DO: checked before you sign (LEARNINGS §103)."
				mb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				mb.pressed.connect(func(): LauMintsLayer.open(self))
				_work.add_child(mb)
			if Levels.moves_now()["facts"].get("beat") != true and Session.wallet != "":
				_work.add_child(_beat_proof())
		"checking":
			var w := Label.new()
			w.theme_type_variation = "MutedLabel"
			w.text = "Checking your identity on chain… (—)"
			_work.add_child(w)
	# The optional AFFECTION step, offered beside whatever is current once the wallet has gas (it never blocks anything).
	var facts := Levels.facts_now()
	if facts.get("gas") == true and facts.get("affection") != true and current not in ["connect", "gas", "checking"]:
		_work.add_child(HSeparator.new())
		var t := Label.new()
		t.text = "OPTIONAL · GET SOME AFFECTION (Ⓐ)"
		t.add_theme_color_override("font_color", Color("#f9a8d4"))
		_work.add_child(t)
		var why := Label.new()
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.theme_type_variation = "MutedLabel"
		why.text = "Plays are minted (%s), so Ⓐ is for what you give: a round for the house, a tip, a gift, a wager. Swap PLS for it here (PulseX, quoted and simulated before you sign) or at the Swap Hall in any territory." % Prices.play_text()
		_work.add_child(why)
		_work.add_child(_balance_line("Your Ⓐ", _aff_text()))
		var sw := Button.new()
		sw.text = "Swap PLS for Ⓐ…"
		sw.pressed.connect(_open_swap)
		_work.add_child(sw)


func _balance_line(what: String, value: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MonoLabel"
	l.text = "%s: %s" % [what, value]
	return l


## "12.5 PLS · block N", or "—" while unread.
func _pls_text() -> String:
	var ps: PlayerState = Session.player
	if ps == null or not ps.ok or not ps.pls_ok:
		return "—"
	return "%s PLS · block %d" % [TokenFormat.wei_to_tokens(ps.pls, 18, 4), ps.block]


func _aff_text() -> String:
	var ps: PlayerState = Session.player
	if ps == null or not ps.ok or not bool(ps.holdings_read.get("affection", {}).get("wallet", false)):
		return "—"
	var a: PackedInt64Array = ps.holdings.get("affection", {}).get("wallet", PackedInt64Array())
	return "%s Ⓐ in your wallet · block %d" % [TokenFormat.wei_to_tokens(a, 18, 2), ps.block]


## The Swap Hall's own panel (SwapPanel: PulseX, every number read with its block), over the levels, AFFECTION first.
func _open_swap() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 97
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var sp := SwapPanel.new()
	center.add_child(sp)
	get_tree().root.add_child(layer)
	sp.setup("", "the beginning levels", "")
	sp.closed.connect(func():
		layer.queue_free()
		Session.refresh())  # re-read the wallet: the step ticks itself once the chain shows the Ⓐ
	sp.open()


func _fill_picks() -> void:
	var list := _work.get_node_or_null("Picks")
	if list == null:
		return
	if _picks_state == "idle":
		_read_picks()
	for c in list.get_children():
		c.queue_free()
	match _picks_state:
		"reading":
			var l := Label.new()
			l.theme_type_variation = "MutedLabel"
			l.text = "Reading which territories pay Hypobar per Su…"
			list.add_child(l)
		"failed":
			var l2 := Label.new()
			l2.theme_type_variation = "MutedLabel"
			l2.text = "The chain did not answer: —. Try again in a moment."
			list.add_child(l2)
		"ok":
			for pk in _picks:
				var h := HBoxContainer.new()
				var n := Label.new()
				n.text = "%s · %s Hypobar per Su" % [String(pk["name"]), TokenFormat.group(BigInt.to_decimal(pk["omega"]))]
				n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(n)
				var b := Button.new()
				b.text = "Su here"
				b.disabled = _busy
				b.pressed.connect(_su.bind(pk))
				h.add_child(b)
				list.add_child(h)
			var src := Label.new()
			src.theme_type_variation = "MutedLabel"
			src.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			src.text = "Fornax.balanceOf(QING) ÷ QING.Entropy(), read at block %d." % _picks_block
			list.add_child(src)


## The territories paying the most Hypobar per Su right now, from one Multicall at one block.
func _read_picks() -> void:
	_picks_state = "reading"
	var c: Dictionary = await FurnaceMap.read()  # her furnaces: Ω at every QING, one Multicall at one block
	if not c.get("ok", false):
		_picks_state = "failed"
		_fill_picks()
		return
	_picks = (c["rows"] as Array).filter(func(r): return not BigInt.is_zero(r["omega"])).slice(0, PICKS)
	_picks_block = int(c["block"])
	_picks_state = "ok" if not _picks.is_empty() else "failed"
	_fill_picks()


## Level 9: a first Su at the picked territory. Simulated from the wallet, signed, the receipt read, the bar re-read.
func _su(pk: Dictionary) -> void:
	var ps: PlayerState = Session.player
	if _busy or ps == null or not ps.has_yue():
		_out.text = "Your YUE is not read yet (—): wake it first (level 5)."
		return
	_busy = true
	_fill_picks()
	_out.text = "Simulating a Su at %s from your wallet…" % pk["name"]
	var p: Dictionary = await Moves.su_preview(Session.wallet, ps.yue, String(pk["address"]))
	if not p["ok"]:
		_out.text = "Su at %s would revert: %s" % [pk["name"], p["message"]]
		_busy = false
		_fill_picks()
		return
	var res: Dictionary = await Wallet.send("Su at %s" % pk["name"], p["to"], p["data"])
	if res["ok"]:
		var r: Dictionary = await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [String(pk["address"])], ["uint256", "uint256"], "", res["block"])
		if r["ok"]:
			_out.text = "Confirmed in block %d. Your bar at %s, read at that block: %s Hypobar · %s Epibar. %s is yours." % [
				res["block"], pk["name"], TokenFormat.group(BigInt.to_decimal(BigInt.from_hex(r["values"][0]))),
				TokenFormat.group(BigInt.to_decimal(BigInt.from_hex(r["values"][1]))), pk["name"]]
		else:
			_out.text = "Mined in block %d, but the bar re-read failed: —. It shows on the next refresh." % res["block"]
	else:
		_out.text = "Su at %s: %s" % [pk["name"], res["message"]]
	_busy = false
	await Session.refresh()
	refresh_view()
