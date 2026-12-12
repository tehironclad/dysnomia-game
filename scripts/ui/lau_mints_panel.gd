class_name LauMintsPanel
extends VBoxContainer
## Basilica (ΒΑΣΙΛΙΚΗ) and DO (搞), LEARNINGS §103: what you hold of each (Session.player, one Multicall, one block),
## whether your LAU's one Basilica is minted, the QINGs made over your LAUs and whether DO has paid for each, and the
## two moves: Mint (Basilica.Mint()) and Take (DO.Take(QING)). Above them, your LAU's own QING (WP 20.13, LauQing): MAP.New(lau)
## as an eth_call names it, or says it has none, and then "Found it" makes it (MAP's NewQing log checked in the receipt, the
## registry caught up, the lookup re-read) and DO's Take for it follows. Each goes by the game's rule: simulate (Wallet.send's
## eth_call from your wallet: a refusal stops it there) → sign → receipt (its own Transfer log from 0x0 to your LAU is
## checked) → re-read Minters at the receipt's block, then Session.refresh. Nothing here is sent from a preview.

signal minted(token: String, block: int)

const ROWS_SHOWN := 5  ## DO rows before the list scrolls

var _head: Label
var _b_hold: Label
var _b_state: Label
var _b_go: Button
var _d_hold: Label
var _d_state: Label
var _d_list: VBoxContainer
var _d_scroll: ScrollContainer
var _status: Label
var _q_state: Label
var _q_found: Button
var _q_visit: Button
var _lq: Dictionary = {}  ## LauQing.lookup for your current LAU ({} = not read yet)
var _q_reading := false
var _q_armed := false
var _busy := false
var _do: Dictionary = {}  ## the last LauMintsRead.read result ({} = not read yet)
var _reading := false
var preview := false  ## a tool's shot: nothing is read and nothing can be sent


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 6)
	custom_minimum_size = Vector2(560, 0)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "BASILICA · ΒΑΣΙΛΙΚΗ   AND   DO · 搞"
	add_child(title)
	_head = _muted("Two tokens wired to the game's CHO (each one's Cho() returns it). Each pays ONE token to your LAU, once: Basilica once per LAU, DO once per QING made over a LAU you own. Each move is checked from your wallet before you sign.")
	add_child(HSeparator.new())
	add_child(_section("YOUR LAU'S QING"))
	_q_state = _muted("")
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	add_child(qrow)
	_q_found = Button.new()
	_q_found.text = "Found it"
	_q_found.custom_minimum_size = Vector2(200, 34)
	_q_found.tooltip_text = "MAP.New(your LAU): checked first from your wallet; %s. You become its staff, your LAU's owner an owner." % LauQing.GAS_NOTE
	_q_found.pressed.connect(_on_found)
	qrow.add_child(_q_found)
	_q_visit = Button.new()
	_q_visit.custom_minimum_size = Vector2(200, 34)
	_q_visit.pressed.connect(_on_visit)
	qrow.add_child(_q_visit)
	add_child(HSeparator.new())
	add_child(_section("BASILICA  ΒΑΣΙΛΙΚΗ"))
	_b_hold = _mono()
	_b_state = _muted("")
	_b_go = Button.new()
	_b_go.text = "Mint 1 ΒΑΣΙΛΙΚΗ to your LAU"
	_b_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_b_go.custom_minimum_size = Vector2(260, 34)
	_b_go.pressed.connect(_on_mint)
	add_child(_b_go)
	add_child(HSeparator.new())
	add_child(_section("DO  搞"))
	_d_hold = _mono()
	_d_state = _muted("")
	_d_scroll = ScrollContainer.new()
	_d_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_d_scroll.custom_minimum_size = Vector2(560, 0)
	add_child(_d_scroll)
	_d_list = VBoxContainer.new()
	_d_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_list.add_theme_constant_override("separation", 4)
	_d_scroll.add_child(_d_list)
	_status = _muted("")


func _ready() -> void:
	Session.changed.connect(refresh)
	Wallet.tx_stage.connect(_on_stage)
	refresh()
	if not preview:
		read_lq()
		read_do()


func _section(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "DisplayLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	l.text = t
	return l


func _muted(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	l.text = t
	add_child(l)
	return l


func _mono() -> Label:
	var l := Label.new()
	l.theme_type_variation = "MonoLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.text_direction = Control.TEXT_DIRECTION_LTR
	add_child(l)
	return l


## The three places as read: "wallet 1 · LAU 36.7574 · YUE — (block N)".
static func hold_line(ps: PlayerState, key: String) -> String:
	if ps == null or not ps.ok:
		return "wallet — · LAU — · YUE —"
	var parts: Array = []
	for p in HoldingsMoves.PLACES:
		var have: bool = ps.holdings.has(key) and ps.holdings[key].has(p) and bool(ps.holdings_read.get(key, {}).get(p, true))
		parts.append("%s %s" % [String(HoldingsMoves.LABEL[p]), TokenFormat.wei_to_tokens(ps.balance(key, p)) if have else "—"])
	return "%s   (block %d)" % ["  ·  ".join(parts), ps.block]


func refresh() -> void:
	var ps: PlayerState = Session.player
	if Session.wallet == "":
		_b_hold.text = "wallet — · LAU — · YUE —"
		_b_state.text = "Connect a wallet (the wallet chip): both are read from it."
		_d_hold.text = _b_hold.text
		_d_state.text = ""
		_b_go.disabled = true
		_fill_lq()
		_fill_do()
		return
	_b_hold.text = hold_line(ps, "basilica")
	_d_hold.text = hold_line(ps, "do")
	var b := LauMints.basilica(ps)
	_b_state.text = String(b["line"])
	_b_state.add_theme_color_override("font_color", Color("#64e3a8") if b["state"] == "minted" else (Color("#ffd27a") if b["can"] else DeepFieldTheme.MUTED))
	_b_go.visible = b["state"] != "minted"
	_b_go.disabled = _busy or preview or not bool(b["can"])
	_fill_lq()
	_fill_do()


## MAP.New(your current LAU) as an eth_call from your wallet, at the head: the QING it names, or none yet.
func read_lq() -> void:
	var ps: PlayerState = Session.player
	if _q_reading or Session.wallet == "" or ps == null or not ps.has_lau():
		return
	_q_reading = true
	_lq = {}
	_fill_lq()
	var r: Dictionary = await LauQingRead.read(Session.wallet, ps.lau)
	_q_reading = false
	if not is_inside_tree() or preview:
		return
	_lq = r
	_fill_lq()


## A tool's shot (PREVIEW): the QING section drawn from a given lookup.
func show_lq_preview(lq: Dictionary) -> void:
	preview = true
	_lq = lq
	refresh()


func _fill_lq() -> void:
	_fill_lq_state()
	if preview and not _lq.is_empty():
		_q_state.text = "PREVIEW (a tool's shot, not read) · " + _q_state.text


func _fill_lq_state() -> void:
	var ps: PlayerState = Session.player
	_q_found.visible = false
	_q_visit.visible = false
	if Session.wallet == "":
		_q_state.text = "—"
		return
	if ps == null or not ps.ok:
		_q_state.text = "Your LAU's QING: — (not read)"
		return
	if not ps.has_lau():
		_q_state.text = "MAP makes one QING per token; your LAU would be one, and this wallet has none yet (the Void forges one)."
		return
	if _lq.is_empty() or String(_lq.get("lau", "")) != ps.lau.to_lower():
		_q_state.text = "Asking MAP about your LAU %s…" % AccessGates.short(ps.lau) if _q_reading or preview else "Your LAU's QING: —"
		return
	var st := String(_lq["state"])
	match st:
		"has":
			var t: Dictionary = Registry.get_territory(String(_lq["qing"]))
			var nm := String(t.get("name", ""))
			_q_state.text = "Your LAU %s has its QING: %s %s (MAP.New would revert QingAlreadyExists naming it, block %d)." % [
				AccessGates.short(ps.lau), nm if nm != "" else "a QING not in this computer's registry yet,", AccessGates.short(String(_lq["qing"])), int(_lq["block"])]
			_q_state.add_theme_color_override("font_color", Color("#64e3a8"))
			_q_visit.visible = true
			_q_visit.text = "Go to %s" % (nm if nm != "" else "it")
			_q_visit.disabled = preview or t.is_empty()
		"none":
			_q_state.text = ("Your LAU %s has no QING yet (MAP.New checked from your wallet at block %d). Found it: MAP makes \"[your LAU's name] QING\", " +
				"you its staff and your LAU's owner an owner; %s, gas only. Then DO pays 1 搞 for it, below.") % [AccessGates.short(ps.lau), int(_lq["block"]), LauQing.GAS_NOTE]
			_q_state.add_theme_color_override("font_color", Color("#ffd27a"))
			_q_found.visible = true
			_q_found.text = "Yes, found it (sign)" if _q_armed else "Found it"
			_q_found.disabled = _busy or preview
		"blocked":
			_q_state.text = "MAP makes no QING for your LAU: %s (block %d)." % [String(_lq["why"]), int(_lq["block"])]
			_q_state.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
		_:
			_q_state.text = "Your LAU's QING: — (%s)" % String(_lq.get("why", "not read"))
			_q_state.add_theme_color_override("font_color", DeepFieldTheme.MUTED)


func _on_visit() -> void:
	if String(_lq.get("qing", "")) != "" and Registry.has_territory(String(_lq["qing"])):
		Warp.to(get_tree(), String(_lq["qing"]))


## Two clicks; then simulate → sign → receipt (MAP's NewQing for your LAU) → the registry catches up → MAP.New re-read.
func _on_found() -> void:
	var ps: PlayerState = Session.player
	if _busy or preview or ps == null or not ps.has_lau():
		return
	var plan := LauQing.found_plan(_lq, ps.lau)
	if not plan["ok"]:
		_say(String(plan["error"]), Color("#ffd27a"))
		return
	if Wallet.address == "" or Wallet.address != Session.wallet:
		_say("Connect the session's wallet to sign (the wallet chip).", Color("#ffd27a"))
		return
	if not _q_armed:
		_q_armed = true
		_say("Found your LAU's QING? MAP.New(%s) deploys it (%s). Click again to sign." % [AccessGates.short(ps.lau), LauQing.GAS_NOTE], Color("#ffd27a"))
		_fill_lq()
		return
	_q_armed = false
	_busy = true
	refresh()
	var lau := ps.lau
	var res: Dictionary = await Wallet.send(String(plan["label"]), String(plan["to"]), Abi.encode_call(String(plan["sig"]), plan["args"]))
	if not res["ok"]:
		_busy = false
		refresh()
		_say("%s: %s" % [String(res.get("stage", "failed")), String(res.get("message", ""))], Color("#ff8fa0"))
		return
	var blk := int(res["block"])
	var v := LauQing.verify_found(res["receipt"], lau)
	if not v["ok"]:
		_say("Mined in block %d, but: %s. Re-reading…" % [blk, v["message"]], Color("#ff8fa0"))
	else:
		_say("Confirmed in block %d: MAP founded your LAU's QING %s (its NewQing log checked in the receipt). Catching the registry up…" % [
			blk, AccessGates.short(String(v["qing"]))], Color("#64e3a8"))
	await Registry.catch_up()
	LauQingRead.forget(lau)
	_busy = false
	await read_lq()
	if String(_lq.get("state", "")) == "has" and (not v["ok"] or String(_lq["qing"]) == String(v["qing"])):
		var nm := String(Registry.get_territory(String(_lq["qing"])).get("name", AccessGates.short(String(_lq["qing"]))))
		_say("Re-read at block %d: MAP names %s as your LAU's QING. DO pays 1 搞 for it below; go there to set its door (you are its staff)." % [
			int(_lq["block"]), nm], Color("#64e3a8"))
	else:
		_say("Re-read: MAP's answer is %s. Read again in a moment; nothing more was sent." % LauQing.card_line(_lq).trim_prefix("QING   "), DeepFieldTheme.MUTED)
	Session.refresh()
	read_do()
	refresh()


## Reads every LAU you own, the QINGs over them and DO.Minters for each (LauMintsRead).
func read_do() -> void:
	if _reading or Session.wallet == "":
		return
	_reading = true
	_do = {}
	_fill_do()
	var r: Dictionary = await LauMintsRead.read(Session.wallet, Registry.all())
	_reading = false
	if not is_inside_tree():
		return
	_do = r
	_fill_do()


## A tool's shot (PREVIEW): the panel drawn from given reads, nothing read or sent.
func show_preview(do_read: Dictionary) -> void:
	preview = true
	_do = do_read
	refresh()


func _fill_do() -> void:
	for n in _d_list.get_children():
		n.queue_free()
	var ps: PlayerState = Session.player
	if Session.wallet == "":
		return
	if _do.is_empty():
		_d_state.text = "Finding the LAUs you own and the QINGs made over them…" if _reading or preview else "—"
		return
	if not _do.get("ok", false):
		_d_state.text = "— (%s)" % String(_do.get("error", "the read failed"))
		return
	var rows: Array = _do.get("rows", [])
	var laus: Array = _do.get("laus", [])
	var open_n := 0
	for r in rows:
		if int(r.get("minted", -1)) == 0:
			open_n += 1
	if laus.is_empty():
		_d_state.text = "No LAU owned by this wallet (OwnershipUpdate logs, proven by Saat(2)) at block %d: DO pays for QINGs made over your LAUs." % int(_do.get("block", -1))
	elif rows.is_empty():
		_d_state.text = "You own %d LAU%s; no QING in the registry is made over %s (Asset() = your LAU) at block %d, so DO has nothing to pay you for." % [
			laus.size(), "" if laus.size() == 1 else "s", "it" if laus.size() == 1 else "any of them", int(_do.get("block", -1))]
	else:
		_d_state.text = "%d QING%s made over your %d LAU%s, read at block %d: %d taken, %d not yet. Take sends 1 搞 to your current LAU; DO checks it first (from anyone else it reverts FuckOff)." % [
			rows.size(), "" if rows.size() == 1 else "s", laus.size(), "" if laus.size() == 1 else "s", int(_do.get("block", -1)),
			rows.size() - open_n - _unread(rows), open_n]
	for r in rows:
		_d_list.add_child(_do_row(r, ps))
	var row_h := 34
	_d_scroll.custom_minimum_size.y = mini(rows.size(), ROWS_SHOWN) * (row_h + 4)


static func _unread(rows: Array) -> int:
	var n := 0
	for r in rows:
		if int(r.get("minted", -1)) < 0:
			n += 1
	return n


func _do_row(r: Dictionary, ps: PlayerState) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.custom_minimum_size = Vector2(0, 34)
	var name := Label.new()
	name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	name.text = String(r.get("name", "")) if String(r.get("name", "")) != "" else AccessGates.short(String(r["qing"]))
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.custom_minimum_size = Vector2(190, 0)
	name.clip_text = true
	h.add_child(name)
	var over := Label.new()
	over.theme_type_variation = "MutedLabel"
	over.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	over.text = "over %s" % String(r.get("lau_label", "—"))
	over.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	over.clip_text = true
	over.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(over)
	var m := int(r.get("minted", -1))
	if m == 0:
		var b := Button.new()
		b.text = "Take 1 搞"
		b.custom_minimum_size = Vector2(110, 30)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = _busy or preview or ps == null or not ps.has_lau()
		b.tooltip_text = "DO.Take(%s): checked first from your wallet; pays 1 搞 to your current LAU." % String(r["qing"])
		b.pressed.connect(_on_take.bind(String(r["qing"]), String(r.get("name", ""))))
		h.add_child(b)
	else:
		var s := Label.new()
		s.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		s.text = "taken ✓" if m == 1 else "—"
		s.add_theme_color_override("font_color", Color("#64e3a8") if m == 1 else DeepFieldTheme.MUTED)
		s.custom_minimum_size = Vector2(110, 0)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(s)
	return h


func _on_mint() -> void:
	var plan := LauMints.basilica_plan(Session.player)
	if not plan["ok"]:
		_say(String(plan["error"]), Color("#ffd27a"))
		return
	await _write(plan, Contracts.BASILICA, String(plan["lau"]), "")


func _on_take(qing: String, qing_name: String) -> void:
	var ps: PlayerState = Session.player
	var m := -1
	for r in _do.get("rows", []):
		if String(r["qing"]) == qing:
			m = int(r.get("minted", -1))
	var plan := LauMints.do_plan(qing, m, ps.lau if ps != null and ps.has_lau() else "")
	if not plan["ok"]:
		_say(String(plan["error"]), Color("#ffd27a"))
		return
	plan["label"] = "%s: %s" % [LauMints.DO_LABEL, qing_name if qing_name != "" else AccessGates.short(qing)]
	await _write(plan, Contracts.DO, String(plan["lau"]), qing)


## simulate → sign → receipt (Transfer 0x0 → your LAU) → Minters re-read at the receipt's block → Session.refresh.
func _write(plan: Dictionary, token: String, lau: String, qing: String) -> void:
	if _busy or preview:
		return
	if Wallet.address == "" or Wallet.address != Session.wallet:
		_say("Connect the session's wallet to sign (the wallet chip).", Color("#ffd27a"))
		return
	_busy = true
	refresh()
	var res: Dictionary = await Wallet.send(String(plan["label"]), String(plan["to"]), Abi.encode_call(String(plan["sig"]), plan["args"]))
	if not res["ok"]:
		_busy = false
		refresh()
		_say("%s: %s" % [String(res.get("stage", "failed")), String(res.get("message", ""))], Color("#ff8fa0"))
		return
	var blk := int(res["block"])
	var v := LauMints.verify(res["receipt"], token, lau)
	var who := lau if qing == "" else qing
	var after: int = await LauMintsRead.minted_at(token, who, blk)
	var sym := LauMints.BASILICA_SYMBOL if token == Contracts.BASILICA else LauMints.DO_SYMBOL
	if not v["ok"]:
		_say("Mined in block %d, but: %s (Minters re-read %s)." % [blk, v["message"], "—" if after < 0 else str(after)], Color("#ff8fa0"))
	else:
		_say("Confirmed in block %d: 1 %s minted to your LAU %s (the Transfer log checked in the receipt; Minters re-read = %s at that block). Re-reading…" % [
			blk, sym, AccessGates.short(lau), "—" if after < 0 else str(after)], Color("#64e3a8"))
		if qing != "":
			for r in _do.get("rows", []):
				if String(r["qing"]) == qing:
					r["minted"] = after
		minted.emit(token, blk)
	_busy = false
	Session.refresh()
	refresh()


func _on_stage(label: String, stage: String, _info: Dictionary) -> void:
	if _busy and (label.begins_with(LauMints.BASILICA_LABEL) or label.begins_with(LauMints.DO_LABEL) or label == LauQing.LABEL):
		if stage in ["simulate", "sign", "pending"]:
			_say("%s · %s…" % [label, stage], DeepFieldTheme.MUTED)


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
