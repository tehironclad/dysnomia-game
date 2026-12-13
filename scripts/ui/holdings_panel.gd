class_name HoldingsPanel
extends VBoxContainer
## "Where to keep it" (LEARNINGS §35): your tokens on wallet / LAU / YUE as read (one Multicall, one
## block: Session.player), the Yuan weight each place carries, plain-words advice (HoldingsMoves.advice,
## every line from a rule), and a move: token · direction · amount → the write rule (simulate → sign →
## receipt → the token's own Transfer log → Session.refresh re-reads everything at the receipt's block).
## A move to the YUE is one way: the button asks twice. Nothing here is written from a preview. Below: who may draw from
## your YUE (YueKeysView, WP 20.1).

signal moved(block: int)

var _block: Label
var _grid: GridContainer
var _advice: Label
var _token: OptionButton
var _dir: OptionButton
var _amount: LineEdit
var _go: Button
var _status: Label
var _cells := {}
var _busy := false
var _armed := false  ## a one-way move's second click
var keys: YueKeysView  ## WP 20.1: who may draw from your YUE (LEARNINGS §117)
## WP 28.6: one more token handed in (a QING's own, for a WORLD roll): {token, name, wallet, lau (BigInt or null), block}.
var _extra := {}
const EXTRA := "extra"  ## its key in the token menu


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "WHERE TO KEEP IT"
	add_child(title)
	_block = Label.new()
	_block.theme_type_variation = "MutedLabel"
	_block.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_block.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_block.custom_minimum_size = Vector2(400, 0)
	add_child(_block)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 14)
	add_child(_grid)
	for h in ["token", "wallet ×1", "LAU ×10", "YUE ×40", "Yuan"]:
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.text = h
		_grid.add_child(l)
	_advice = Label.new()
	_advice.theme_type_variation = "MutedLabel"
	_advice.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_advice.custom_minimum_size = Vector2(400, 0)
	add_child(_advice)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	_token = OptionButton.new()
	for k in HoldingsMoves.MOVABLE:
		_token.add_item(String(HoldingsMoves.MOVABLE[k]))
		_token.set_item_metadata(_token.item_count - 1, k)
	_token.item_selected.connect(func(_i): _disarm())
	row.add_child(_token)
	_dir = OptionButton.new()
	for d in HoldingsMoves.DIRECTIONS:
		_dir.add_item(HoldingsMoves.direction_label(d))
	_dir.item_selected.connect(func(_i): _disarm())
	row.add_child(_dir)
	_amount = LineEdit.new()
	_amount.placeholder_text = "amount, or all"
	_amount.custom_minimum_size = Vector2(110, 0)
	_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount.text_changed.connect(func(_t): _disarm())
	row.add_child(_amount)
	_go = Button.new()
	_go.text = "Move"
	_go.custom_minimum_size = Vector2(90, 36)
	_go.pressed.connect(_on_move)
	row.add_child(_go)
	_status = Label.new()
	_status.theme_type_variation = "MutedLabel"
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(400, 0)
	add_child(_status)
	add_child(HSeparator.new())
	keys = YueKeysView.new()
	add_child(keys)


## Selects a token (HoldingsMoves.MOVABLE key) and a direction (HoldingsMoves.DIRECTIONS index): her places open it
## preset to the move at hand (ReactorMoves.open_holdings). Your pack's typed verbs (WP 17.1, PackParser) also fill the
## amount as typed and say what was read from the words: nothing is signed until Move (the YUE still asks twice).
func preset(key: String, dir_i: int, amount := "", note := "") -> void:
	for i in _token.item_count:
		if String(_token.get_item_metadata(i)) == key:
			_token.select(i)
	_dir.select(clampi(dir_i, 0, _dir.item_count - 1))
	_disarm()
	_amount.text = amount
	if note != "":
		_say(note, Color("#9be7ff"))


## What the panel holds now (tests, the pack's note): {token, dir, amount}.
func selection() -> Dictionary:
	return {"token": _selected_token(), "dir": _dir.selected, "amount": _amount.text}


func _ready() -> void:
	Session.changed.connect(refresh)
	Wallet.tx_stage.connect(_on_stage)
	refresh()


func refresh() -> void:
	var ps: PlayerState = Session.player
	for c in _cells.values():
		c.queue_free()
	_cells.clear()
	if Session.wallet == "" or ps == null:
		_block.text = "Connect a wallet to see where your tokens sit." if Session.wallet == "" else "Reading…"
		_advice.text = ""
		_go.disabled = true
		return
	_block.text = ("Read at block %d, one Multicall: wallet %s · LAU %s · YUE %s. Yuan = wallet + 10·LAU + 40·YUE (CHOA.Yuan)." % [
		ps.block, AccessGates.short(ps.wallet), AccessGates.short(ps.lau) if ps.has_lau() else "none", AccessGates.short(ps.yue) if ps.has_yue() else "none"]) if ps.ok else "The read failed (%s): nothing is known (—)." % ps.error
	for r in HoldingsMoves.rows(ps):
		for col in ["name", "wallet", "lau", "yue", "yuan"]:
			var l := Label.new()
			l.theme_type_variation = "MonoLabel"
			l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			l.text = String(r[col])
			if col != "name" and l.text == "—":
				l.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
			_grid.add_child(l)
			_cells["%s.%s" % [r["key"], col]] = l
	if not _extra.is_empty():  # WP 28.6: the token handed in, read at its own block
		var ew = _extra.get("wallet")
		var el = _extra.get("lau")
		for t in [String(_extra["name"]), _fmt(ew), _fmt(el), "—", "—"]:
			var l := Label.new()
			l.theme_type_variation = "MonoLabel"
			l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			l.text = t
			_grid.add_child(l)
			_cells["%s.%d" % [EXTRA, _cells.size()]] = l
	var adv := HoldingsMoves.advice(ps)
	_advice.text = "\n".join(adv) if not adv.is_empty() else "Every holding sits where its rule wants it."
	_go.disabled = not ps.ok or _busy


static func _fmt(v) -> String:
	return "—" if v == null else TokenFormat.wei_to_tokens(BigInt.coerce(v))


## WP 28.6: hand the panel one more token (wallet ⇄ LAU only), with its balances read at `block` (null = unread).
func set_extra(token: String, name: String, wallet_bal, lau_bal, block: int) -> void:
	_extra = {"token": token.to_lower(), "name": name, "wallet": wallet_bal, "lau": lau_bal, "block": block}
	var have := false
	for i in _token.item_count:
		if String(_token.get_item_metadata(i)) == EXTRA:
			_token.set_item_text(i, name)
			have = true
	if not have:
		_token.add_item(name)
		_token.set_item_metadata(_token.item_count - 1, EXTRA)
	refresh()


func _disarm() -> void:
	if _armed:
		_armed = false
		_go.text = "Move"
		_status.text = ""


func _selected_token() -> String:
	return String(_token.get_item_metadata(_token.selected)) if _token.selected >= 0 else ""


func _on_move() -> void:
	if _busy:
		return
	var ps: PlayerState = Session.player
	var key := _selected_token()
	var d: Array = HoldingsMoves.DIRECTIONS[_dir.selected]
	var extra := key == EXTRA and not _extra.is_empty()
	var name: String = String(_extra["name"]) if extra else String(HoldingsMoves.MOVABLE.get(key, key))
	var bal = (_extra.get(d[0]) if extra else (ps.balance(key, d[0]) if ps != null else null))
	var amount := HoldingsMoves.amount_wei(_amount.text, 18, BigInt.coerce(bal) if bal != null else PackedInt64Array())
	if BigInt.is_zero(amount):
		_say("Type an amount up to what sits on your %s (%s %s), or \"all\"." % [HoldingsMoves.LABEL[d[0]], _fmt(bal), name], Color("#ffd27a"))
		return
	var plan := HoldingsMoves.plan_token(String(_extra["token"]), name, d[0], d[1], amount, ps) if extra else HoldingsMoves.plan(key, d[0], d[1], amount, ps)
	if not plan["ok"]:
		_say(String(plan["error"]), Color("#ffd27a"))
		return
	if Wallet.address == "" or Wallet.address != Session.wallet:
		_say("Connect the session's wallet to sign (the wallet chip).", Color("#ffd27a"))
		return
	if plan["one_way"] and not _armed:
		_armed = true
		_go.text = "Yes, one way"
		_say("ONE WAY: %s %s sent to your YUE never comes back to you, and is for sale to anyone through Hung at the territory's rate. Click again to sign it." % [
			TokenFormat.wei_to_tokens(amount), name], Color("#ff8fa0"))
		return
	_armed = false
	_go.text = "Move"
	_busy = true
	_go.disabled = true
	var token := String(_extra["token"]) if extra else HoldingsMoves.address_of(key)
	var data := Abi.encode_call(String(plan["sig"]), plan["args"])
	var res: Dictionary = await Wallet.send(String(plan["label"]), String(plan["to"]), data)
	if not res["ok"]:
		_busy = false
		_go.disabled = false
		_say("%s: %s" % [String(res.get("stage", "failed")), String(res.get("message", ""))], Color("#ff8fa0"))
		return
	var v := HoldingsMoves.verify_transfer(res["receipt"], token, String(plan["log_from"]), String(plan["log_to"]), amount)
	if not v["ok"]:
		_say("Mined in block %d, but: %s" % [res["block"], v["message"]], Color("#ff8fa0"))
	else:
		_say("Confirmed in block %d: %s %s moved %s → %s (the Transfer log checked in the receipt). Re-reading…" % [
			res["block"], TokenFormat.wei_to_tokens(v["value"]), name, HoldingsMoves.LABEL[d[0]], HoldingsMoves.LABEL[d[1]]], Color("#64e3a8"))
		if extra:
			_extra["wallet"] = null  # unread until the opener reads it again: never a guessed balance
			_extra["lau"] = null
		moved.emit(int(res["block"]))
	_busy = false
	_go.disabled = false
	Session.refresh()


func _on_stage(label: String, stage: String, _info: Dictionary) -> void:
	if _busy and (label.begins_with("Move ") or label.begins_with("Send ")):
		if stage in ["simulate", "sign", "pending"]:
			_say("%s · %s…" % [label, stage], DeepFieldTheme.MUTED)


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
