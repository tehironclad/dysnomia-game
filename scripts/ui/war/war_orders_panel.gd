class_name WarOrdersPanel
extends Control
## The war's orders (WP 38.1–38.3; rules in WarCalls and Bounties, reads in WarOrdersRead). `/orders`, `/call`, `/bounty`, the
## war table's "Calls & bounties…" (with its aimed cell) and the front door's button:
##   post a call to arms or a bounty at a cell of the town whose room you are in (one room line each, through the chat's own
##   write path: simulate → sign → receipt → re-read); every open call and bounty on the moon with Go; your claimed bounties
##   with Pay (the token's transfer to the claimer's wallet named by the claims index, never by chat: simulated from your
##   wallet, signed, the receipt's Transfer log checked, the claimer's balance re-read); WAR's CO2. Esc closes.

const W := 960.0
const H := 600.0
const GOLD := Color("#e7c36b")
const ICE := Color("#9be7ff")

var read := {}
var preview := false
var cell := Vector2i(0, 0)
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _busy := false

var _head: Label
var _here: Label
var _cell_edit: LineEdit
var _words: LineEdit
var _amount: LineEdit
var _token: OptionButton
var _list: VBoxContainer
var _status: Label
var _buttons: Array = []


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
	v.add_theme_constant_override("separation", 7)
	card.add_child(v)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_head.text = "CALLS & BOUNTIES · the war's orders"
	v.add_child(_head)
	var rule := Label.new()
	rule.theme_type_variation = "MutedLabel"
	rule.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.custom_minimum_size = Vector2(W - 40, 0)
	rule.text = ("A CALL TO ARMS marks one cell of this town for your side for ≈ 6 h: it is answered when you, or anyone fighting for your " +
		"side, takes it (a proven take). A BOUNTY promises VITUS or H2O to whoever takes the cell next (≈ 1 day): you pay them " +
		"yourself, a plain transfer; it shows PAID once that transfer is read on the chain. Each is one room line here (gas only). " +
		"Ours: nothing is held or awarded on chain.")
	v.add_child(rule)
	_here = Label.new()
	_here.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_here.add_theme_color_override("font_color", GOLD)
	v.add_child(_here)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 8)
	v.add_child(r1)
	_cell_edit = LineEdit.new()
	_cell_edit.placeholder_text = "cell: 2,-1"
	_cell_edit.custom_minimum_size = Vector2(110, 0)
	r1.add_child(_cell_edit)
	_words = LineEdit.new()
	_words.placeholder_text = "a few words for your side (optional)"
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(_words)
	_buttons.append(_btn(r1, "⚔ Call to arms", _call))
	_buttons.append(_btn(r1, "Call off mine", func(): _post(WarCalls.line_off())))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	v.add_child(r2)
	var lb := Label.new()
	lb.text = "Bounty on that cell:"
	r2.add_child(lb)
	_amount = LineEdit.new()
	_amount.placeholder_text = "amount: 0.5"
	_amount.custom_minimum_size = Vector2(200, 0)
	r2.add_child(_amount)
	_token = OptionButton.new()
	_token.add_item("H2O")
	_token.add_item("VITUS")
	r2.add_child(_token)
	_buttons.append(_btn(r2, "💰 Post the bounty", _bounty))
	_buttons.append(_btn(r2, "Withdraw mine there", func(): _cell_then(func(c): _post(Bounties.line_off(c.x, c.y)))))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	_status = Label.new()
	_status.theme_type_variation = "MutedLabel"
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_status)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.pressed.connect(close)
	v.add_child(close_b)


func _btn(parent: Control, words: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.pressed.connect(f)
	parent.add_child(b)
	return b


static func open_for(tree: SceneTree, at := Vector2i(0, 0), draft := "") -> WarOrdersPanel:
	var old := tree.root.get_node_or_null("WarOrdersLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 97  # over the war table (95)
	layer.name = "WarOrdersLayer"
	var p := WarOrdersPanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin(at, draft)
	return p


func begin(at := Vector2i(0, 0), draft := "") -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	cell = at
	_cell_edit.text = "%d,%d" % [at.x, at.y]
	_words.text = draft
	_status.text = "Reading the war's orders from the chain…"
	_refresh()
	_read()


## A screenshot's PREVIEW: a given read, nothing posted or paid.
func show_state(p_read: Dictionary) -> void:
	preview = true
	read = p_read
	_refresh()


func _read(force := false) -> void:
	var r: Dictionary = await WarOrdersRead.read(force)
	if not is_inside_tree() or preview:
		return
	read = r
	_refresh()


static func _town(q: String) -> String:
	var t: Dictionary = Registry.get_territory(q)
	return String(t.get("name", NetProto.short_wallet(q)))


func _here_qing() -> String:
	return String(ChatFeed.current.qing).to_lower() if ChatFeed.current != null and ChatFeed.current.mode != "void" else ""


func _refresh() -> void:
	var hq := _here_qing()
	_here.text = ("HERE: %s · the war table's cells, centre 0,0, ±%d each way" % [_town(hq), WorldRules.BOARD_HALF]) if hq != "" \
		else "Open a town's room to post an order there (the chat bar, %s)." % ControlsHelp.key_of("chat")
	for b in _buttons:
		(b as Button).disabled = preview or hq == "" or _busy
	for c in _list.get_children():
		c.queue_free()
	if not bool(read.get("ok", false)):
		if not read.is_empty():
			_status.text = "The orders did not read (%s). Try again in a minute." % String(read.get("error", "—"))
		return
	var head := int(read.get("block", 0))
	var me := String(Session.wallet).to_lower()
	var my_side := String((read.get("sides", {}) as Dictionary).get(me, {}).get("side", "")) if me != "" else ""
	var calls: Array = read.get("calls", [])
	var bounties: Array = read.get("bounties", [])
	_section("CALLS TO ARMS · open", GOLD)
	var oc := WarCalls.open(calls)
	oc.sort_custom(func(a, b): return (String(a["side"]) == my_side and String(b["side"]) != my_side))
	if oc.is_empty():
		_line("none open: call one at a cell above", "", null)
	for c in oc.slice(0, 12):
		var mine := String(c["side"]) == my_side and my_side != ""
		_line(("YOUR SIDE · " if mine else "") + WarCalls.line(c, _town(String(c["qing"])), head), String(c["qing"]), SideWar.color_of(String(c["side"])) if SideWar.is_side(String(c["side"])) else null)
	var done := calls.filter(func(c): return String(c["status"]) == "answered").slice(0, 4)
	if not done.is_empty():
		_section("ANSWERED", ICE)
		for c in done:
			_line(WarCalls.line(c, _town(String(c["qing"])), head), String(c["qing"]), null)
	_section("BOUNTIES", GOLD)
	var shown := 0
	var backed: Dictionary = read.get("backed", {})
	for i in bounties.size():
		var o: Dictionary = bounties[i]
		var st := String(o["status"])
		var mine := String(o["poster"]) == me and me != ""
		if not (st in ["open", "claimed"] or (st == "paid" and shown < 8)):
			continue
		shown += 1
		var row := _line(Bounties.line(o, _town(String(o["qing"])), head, backed.get(i)), String(o["qing"]), null)
		if mine and st == "claimed":
			var pb := Button.new()
			pb.text = "Pay %s" % Bounties.worth(o["wei"], String(o["token"]))
			pb.disabled = preview or _busy
			pb.pressed.connect(_check_pay.bind(o))
			row.add_child(pb)
	if shown == 0:
		_line("none: post one at a cell above", "", null)
	var co2 = read.get("co2")
	_status.text = "Read at block %s%s · CO2 on the moon: %s (WAR.CO2(): every struck raid adds to it, for everyone). Sides are today's." % [
		NetEvents.grouped(head), " (partly: some reads failed, shown as unread)" if bool(read.get("partial", false)) else "",
		"—" if co2 == null else TokenFormat.group(BigInt.to_decimal(BigInt.coerce(co2)))]


func _section(t: String, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.add_theme_color_override("font_color", col)
	_list.add_child(l)


func _line(t: String, q: String, col) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = t
	l.tooltip_text = t
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if col is Color:
		l.add_theme_color_override("font_color", (col as Color).lerp(Color.WHITE, 0.35))
	h.add_child(l)
	if q != "" and q != _here_qing() and not preview:
		var b := Button.new()
		b.text = "Go"
		b.pressed.connect(func(): close(); Warp.to(get_tree(), q))
		h.add_child(b)
	_list.add_child(h)
	return h


func _cell_then(f: Callable) -> void:
	var c = WarCalls.cell_of_text(_cell_edit.text)
	if c == null:
		_status.text = "A cell is two numbers, -%d to %d: 2,-1 (the war table names the cell you aim at)." % [WorldRules.BOARD_HALF, WorldRules.BOARD_HALF]
		return
	f.call(c)


func _call() -> void:
	_cell_then(func(c): _post(WarCalls.line_for(c.x, c.y, _words.text)))


func _bounty() -> void:
	_cell_then(func(c):
		var wei := Bounties.amount_wei(_amount.text.strip_edges())
		if wei.is_empty():
			_status.text = "An amount: digits and one point, at most 18 decimals, more than 0 (0.5, or 0.000000000000001 for VITUS dust)."
			return
		_post(Bounties.line_for(c.x, c.y, wei, "h2o" if _token.selected == 0 else "vitus")))


func _post(line: String) -> void:
	if preview:
		return
	var why: String = ChatFeed.post_line(line)
	if why != "":
		_status.text = why
		return
	HousesRead.invalidate()
	WarOrdersRead.invalidate()
	_status.text = "\"%s\" is in your outbox: sign it in your wallet. It stands once its receipt is read; this list reads it again then." % line


# --- Paying a claimed bounty -------------------------------------------------------------------------------------------

func _token_addr(tok: String) -> String:
	return String(World.point("WORLD", "vitus")) if tok == "vitus" else String(World.point("WAR", "h2o"))


func _check_pay(o: Dictionary) -> void:
	if _busy or preview:
		return
	var plan := Bounties.pay_plan(o, Session.wallet, _token_addr(String(o["token"])))
	if not bool(plan["ok"]):
		_status.text = String(plan["why"])
		return
	_busy = true
	_refresh()
	_status.text = "Checking the payment (simulated from your wallet)…"
	var data := Abi.encode_call(String(plan["sig"]), plan["args"])
	var sim: Dictionary = await Wallet.simulate(String(plan["to"]), data, Session.wallet)
	_busy = false
	if not is_inside_tree():
		return
	if not sim.get("ok", false):
		_refresh()
		_status.text = "The payment would revert: %s (your wallet must hold the amount)." % String(Abi.revert_of(sim).get("message", "unknown"))
		return
	_refresh()
	_status.text = "Checked: %s from your wallet to %s, the wallet whose take claimed it (block %s). Pay, then sign in your wallet." % [
		Bounties.worth(o["wei"], String(o["token"])), String(plan["payee"]), NetEvents.grouped(int(o["claim_block"]))]
	var b := Button.new()
	b.text = "Pay now: " + Bounties.worth(o["wei"], String(o["token"]))
	b.pressed.connect(_pay.bind(o, plan, data))
	_list.add_child(b)
	_list.move_child(b, 0)


func _pay(o: Dictionary, plan: Dictionary, data: String) -> void:
	if _busy:
		return
	_busy = true
	_refresh()
	var label := String(plan["label"])
	var res: Dictionary = await Wallet.send(label, String(plan["to"]), data)
	if not res["ok"]:
		_busy = false
		_refresh()
		_status.text = "Not paid: %s" % String(res.get("error", "the wallet did not send it"))
		return
	var v := HoldingsMoves.verify_transfer(res["receipt"], String(plan["to"]), Session.wallet, String(plan["payee"]), o["wei"])
	if not v["ok"]:
		_busy = false
		Wallet.report_failure(label, "verify", "Mined in block %d, but: %s" % [res["block"], v["message"]])
		_refresh()
		_status.text = "Mined in block %d, but the receipt does not show the payment: %s" % [res["block"], v["message"]]
		return
	var rb: Dictionary = await Chain.rpc.call_decoded(String(plan["to"]), "balanceOf(address)", [String(plan["payee"])], ["uint256"], "", res["block"])
	_busy = false
	WarOrdersRead.invalidate()
	_read(true)
	_status.text = "Paid in block %d: %s to %s (the Transfer log checked in the receipt). They hold %s now." % [res["block"],
		Bounties.worth(o["wei"], String(o["token"])), NetProto.short_wallet(String(plan["payee"])),
		Bounties.worth(BigInt.from_hex(rb["values"][0]), String(o["token"])) if rb.get("ok", false) else "—"]


func close() -> void:
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer is CanvasLayer and layer.name == "WarOrdersLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
