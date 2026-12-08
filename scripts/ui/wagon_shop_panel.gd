class_name WagonShopPanel
extends ExchangePanel
## Fix your wagon (WP 16.1, WagonShop, LEARNINGS §94): the four Beat holdings as wheels on the left, and on the right
## the exact steps that put the off and cracked ones back on, each its own transaction:
##   buy    PLS → the token on PulseX, exact PLS in, amountOutMin = the shortfall (it reverts rather than leave the wheel
##          short); simulated from your wallet, signed, the receipt's Transfer to you checked (PulseX.verify_swap).
##   place  wallet → LAU through the token's own transfer (HoldingsMoves), its Transfer log checked.
## After each step your holdings and the readiness probe are read again (one block) and the steps re-planned: the
## wagon rolls only on the probe's word. No approvals anywhere (buying with PLS needs none).

var ps: PlayerState
var rd: Readiness
var board: Dictionary = {}
var steps: Array = []
var _step_box: VBoxContainer


## Opens over `host`'s tree; returns the panel (its `closed` fires when it is closed).
static func open_over(host: Node) -> WagonShopPanel:
	var layer := CanvasLayer.new()
	layer.layer = 97
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := WagonShopPanel.new()
	center.add_child(p)
	host.get_tree().root.add_child(layer)
	p.setup()
	p.closed.connect(func():
		layer.queue_free()
		Session.refresh())
	p.open()
	return p


func setup() -> void:
	set_titles("FIX YOUR WAGON · THE FOUR HOLDINGS BEAT NEEDS",
		"Beat needs Fomalhaute on your LAU, Fornax on your LAU (more than dust), and some Tethys and some qZů anywhere. Each wheel that is off gets exact steps: buy the shortfall on PulseX with PLS, then put Fomalhaute and Fornax on your LAU. Every step is simulated from your wallet, signed by you, its receipt read, then your holdings re-read.")
	_step_box = VBoxContainer.new()
	_step_box.add_theme_constant_override("separation", 6)
	right.add_child(_step_box)
	finish_layout()
	info.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)  # the frame's mono(12) is under FS_MIN
	button("Read again", reload)


func open() -> void:
	show_panel()
	await reload()


## Reads your holdings, the readiness probe and the four pools (one block each), then plans the steps.
func reload() -> void:
	if busy:
		return
	var w := Session.wallet
	if w == "":
		say("Connect a wallet: the wheels are read from it, its LAU and its YUE.", WARN)
		return
	busy = true
	say("Reading your holdings, the readiness probe and the four PulseX pools…")
	ps = await PlayerState.read(w)
	rd = await Readiness.evaluate(ps) if ps.ok else null
	var toks: Array = []
	for k in Wagon.KEYS:
		toks.append([ReactorMoves.address_of(k), ReactorMoves.NAMES[k]])
	board = await PulseX.read_board(toks, w)
	busy = false
	if not is_inside_tree():
		return
	_render()


func _token(key: String) -> Dictionary:
	for t in board.get("tokens", []):
		if String(t["address"]).to_lower() == ReactorMoves.address_of(key):
			return t
	return {}


func _render() -> void:
	for c in list.get_children():
		c.queue_free()
	for c in _step_box.get_children():
		c.queue_free()
	var wagon := Wagon.of(rd, ps, Session.wallet)
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.text = String(wagon.get("headline", ""))
	list.add_child(head)
	for line in Wagon.lines(wagon).slice(1):
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.text = String(line).get_slice("  →", 0)
		list.add_child(l)
	if ps == null or not ps.ok:
		say("Your holdings did not read (—): no steps rather than a guess.", BAD)
		return
	if not board.get("ok", false):
		say("PulseX's pools did not read (—): %s. No prices rather than a guess." % board.get("error", ""), BAD)
	steps = WagonShop.steps(wagon["wheels"], ps)
	var total := BigInt.zero()
	var priced := true
	for i in steps.size():
		var st: Dictionary = steps[i]
		if String(st["kind"]) == "buy":
			var pr := WagonShop.price(st, _token(String(st["key"]))) if board.get("ok", false) else {"ok": false, "why": "—"}
			st["price"] = pr
			if pr["ok"]:
				total = BigInt.add(total, pr["pls"])
			else:
				priced = false
		_step_row(i, st)
	var grey: int = int(Wagon.count(wagon["wheels"])["grey"])
	if steps.is_empty():
		if wagon.get("rolls", false):
			say("All four wheels are on: the wagon rolls (the readiness probe, block %d)." % rd.block, OK)
		elif grey > 0:
			say("%d wheel%s unread (—): read again before buying anything." % [grey, "" if grey == 1 else "s"], WARN)
		else:
			say("Nothing to buy or move: %s" % String(wagon.get("headline", "")), WARN)
		info.text = ""
		return
	var pls = board.get("pls")
	info.text = "Pools read at %s · your wallet holds %s PLS · these steps spend %s%s PLS (plus gas)." % [blk(int(board.get("block", -1))),
		PulseX.fmt(pls, 18, 4) if pls != null else "—", PulseX.fmt(total, 18, 6), "" if priced else " + the unpriced"]
	if pls != null and BigInt.cmp(pls, total) < 0:
		say("Your wallet holds less PLS than the buys need: the Swap Hall sells tokens for PLS, or top up the wallet.", WARN)
	else:
		say("Do the steps in order. Each is its own transaction; nothing moves until you sign.")


func _step_row(i: int, st: Dictionary) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(460, 0)
	var pr: Dictionary = st.get("price", {})
	l.text = "%d. %s%s" % [i + 1, WagonShop.step_text(st, pr.get("pls", PackedInt64Array()) if pr.get("ok", false) else PackedInt64Array()),
		("  (%s)" % pr["why"]) if String(st["kind"]) == "buy" and not pr.get("ok", false) else ""]
	r.add_child(l)
	var b := Button.new()
	b.text = "Buy" if String(st["kind"]) == "buy" else "Put on LAU"
	b.disabled = Wallet.address == "" or Wallet.address != Session.wallet or (String(st["kind"]) == "buy" and not pr.get("ok", false))
	b.pressed.connect(_run.bind(i))
	r.add_child(b)
	_step_box.add_child(r)


func _run(i: int) -> void:
	if busy or i >= steps.size():
		return
	var st: Dictionary = steps[i]
	busy = true
	var res: Dictionary = {}
	if String(st["kind"]) == "buy":
		res = await _buy(st)
	else:
		res = await _place(st)
	busy = false
	if res.get("ok", false):
		say(String(res["message"]) + " Re-reading your holdings…", OK)
		await reload()
		say(String(res["message"]) + " " + status.text, OK)
	elif String(res.get("message", "")) != "":
		say(String(res["message"]), BAD)


func _buy(st: Dictionary) -> Dictionary:
	var wallet := Wallet.address
	var pr: Dictionary = st["price"]
	var token := ReactorMoves.address_of(String(st["key"]))
	var q := {"kind": "buy", "amount_in": pr["pls"], "min_out": st["wei"], "path": PulseX.path_for("buy", "", token),
		"router": PulseX.router_of(String(pr["v"]))}
	var sim: Dictionary = await SwapPanel._simulate(q, wallet)
	if not sim["ok"]:
		return {"ok": false, "message": "Not sent: the simulation says it would fail: %s" % sim["message"]}
	var label := "Wagon: buy %s" % WagonShop.step_text(st, pr["pls"]).trim_prefix("Buy ").get_slice(" (", 0)
	track(label)
	var res: Dictionary = await Wallet.send(label, String(q["router"]), String(sim["data"]), String(sim["value"]))
	if not res["ok"]:
		return {"ok": false, "message": ""}  # the status line already says where it stopped
	var v := PulseX.verify_swap(res["receipt"], "buy", wallet, "", token)
	if not v["ok"] or BigInt.cmp(v["received"], st["wei"]) < 0:
		return {"ok": false, "message": "Mined in block %d, but the receipt does not show the %s: %s" % [res["block"],
			ReactorMoves.NAMES[st["key"]], v.get("message", "less than the shortfall arrived")]}
	return {"ok": true, "message": "Bought %s %s in block %d (the Transfer to your wallet, checked in the receipt)." % [
		PulseX.fmt(v["received"], 18, 18), ReactorMoves.NAMES[st["key"]], res["block"]]}


func _place(st: Dictionary) -> Dictionary:
	var wallet := Wallet.address
	var key := String(st["key"])
	var p := HoldingsMoves.plan(key, "wallet", "lau", st["wei"], ps)
	if not p["ok"]:
		return {"ok": false, "message": String(p["error"])}
	var data := Abi.encode_call(String(p["sig"]), p["args"])
	var sim: Dictionary = await Wallet.simulate(String(p["to"]), data, wallet)
	if not sim.get("ok", false):
		return {"ok": false, "message": "Not sent: it would revert: %s" % String(Abi.decode_revert(String(sim.get("data", ""))).get("message", "unknown"))}
	track(String(p["label"]))
	var res: Dictionary = await Wallet.send(String(p["label"]), String(p["to"]), data)
	if not res["ok"]:
		return {"ok": false, "message": ""}
	var v := HoldingsMoves.verify_transfer(res["receipt"], ReactorMoves.address_of(key), String(p["log_from"]), String(p["log_to"]), st["wei"])
	if not v["ok"]:
		return {"ok": false, "message": "Mined in block %d, but: %s" % [res["block"], v["message"]]}
	return {"ok": true, "message": "%s: done in block %d (the Transfer log checked)." % [String(p["label"]), res["block"]]}
