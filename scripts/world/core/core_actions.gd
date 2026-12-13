class_name CoreActions
extends CanvasLayer
## The live moves at a territory (WP 5.1, 5.3, 5.4, 5.5). Each one is
## preview (simulated from the wallet, pinned to a block) → sign → receipt
## verified from the chain → state re-read; success is reported from the
## re-read, never from the wallet page.
##
## - Su at the pylons (CHEON.Su): the bar delta is checked by reading
##   YUE.Bar(QING) at the receipt's block.
## - The Room and the Void are places now (scripts/places): the door leads
##   into the QING's hall, the monolith into the Void (ChatController).
## - Beat at the Heart (META.Beat(Waat)): gated by readiness, so a wallet that
##   would panic sees the diagnosis instead of a doomed transaction.

signal opened
signal closed
## A confirmed Su, measured: YUE.Bar(QING) before (the preview's block) and as
## re-read at the receipt's block (the diegetic loop celebrates these numbers).
signal su_measured(hypo_before: PackedInt64Array, hypo_after: PackedInt64Array, d_epi: PackedInt64Array, block: int)
## A confirmed Beat (receipt status 1, read from the chain).
signal beat_confirmed(block: int)

var territory: Dictionary = {}
var qing := ""
var state: TerritoryState
var core: TerritoryCore
var hud: HudV2
var phenomena: Phenomena
var monolith: VoidMonolith
var lattice: WorldLattice
var action: ActionPanel
## The path forward under a move that can't be signed yet (AccessSteps).
var access: AccessSteps
## Your wagon (Wagon, LEARNINGS §68): the four Beat holdings as wheels, under the Beat panel.
var wagon_view: WagonView
var _busy := false


func setup(q: Dictionary, p_state: TerritoryState, p_core: TerritoryCore, p_hud: HudV2, p_phen: Phenomena, p_mono: VoidMonolith) -> void:
	territory = q
	qing = String(q["address"]).to_lower()
	state = p_state
	core = p_core
	hud = p_hud
	phenomena = p_phen
	monolith = p_mono
	layer = 20
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	action = ActionPanel.new()
	stack.add_child(action)
	var wp := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.031, 0.055, 0.94)
	sb.border_color = DeepFieldTheme.HAIRLINE_STRONG
	sb.set_border_width_all(1)
	sb.set_content_margin_all(10)
	wp.add_theme_stylebox_override("panel", sb)
	wagon_view = WagonView.new()
	wp.add_child(wagon_view)
	wp.visible = false
	stack.add_child(wp)
	wagon_view.fix.connect(_fix_wheel)
	access = AccessSteps.embed_fitted(stack, [action, wp])  # scrolls rather than running off the window
	access.custom_minimum_size = Vector2(560, 0)
	action.closed.connect(_on_closed)
	action.closed.connect(func(): access.visible = false)
	action.closed.connect(func(): wagon_view.get_parent().visible = false)
	Session.changed.connect(_on_session_wagon)
	Wallet.tx_stage.connect(func(_l, stage, _i):
		if stage == "failed": Cues.play(self, "fail")
		elif stage == "confirmed": Cues.play(self, "confirm"))


func is_open() -> bool:
	return action.is_open()


func _on_closed() -> void:
	if not is_open():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		closed.emit()


func _open_action(title: String) -> void:
	access.visible = false
	wagon_view.get_parent().visible = false
	action.show_panel(title)
	opened.emit()


func _tname() -> String:
	return String(territory.get("name", qing))


## Can this session sign? (A --session view or a different wallet cannot.)
func _signer_blocker() -> String:
	if Wallet.address == "":
		return "View only: connect this wallet to sign (the steps below)."
	if Wallet.address != Session.wallet:
		return "The connected wallet differs from the session's."
	if not Wallet.is_connected_to_chain():
		return "Switch the wallet to PulseChain (369)."
	return ""


func _identity_blocker(need_yue: bool) -> String:
	if Session.wallet == "":
		return "Connect a wallet first (the steps below): previews are simulated from your own wallet."
	var ps: PlayerState = Session.player
	if ps == null:
		return "Reading your identity… try again in a moment."
	if ps.error != "":
		return "Couldn't read your identity from the chain: %s. Check the RPC in Settings, or try again." % ps.error
	if not ps.has_lau():
		return "No LAU yet: Enter the Void at the front door to create your identity."
	if need_yue and not ps.has_yue():
		return "No YUE yet: wake it (SEI.Start) at the front door."
	return ""


# --- Su ---------------------------------------------------------------------

## WP 30.1: a plain Su reverts at a keep (KeepBook.SU_REVERTS; a Code's Su runs): "" elsewhere.
func _keep_blocker() -> String:
	return KeepBook.SU_REVERTS if bool(territory.get("keep", false)) else ""


func open_su() -> void:
	_open_action("SU · react with %s" % _tname())
	if _keep_blocker() != "":
		action.set_body(_keep_blocker())
		return
	var omega := state.omega.display(func(v): return TokenFormat.group(BigInt.to_decimal(BigInt.coerce(v))))
	var ib := _identity_blocker(true)
	if ib != "":
		action.set_body("Ω here: %s Hypobar per Su (Fornax held here ÷ Entropy, the same for everyone).\n\n%s" % [omega, ib])
		access.update_for(ib, "su", {"qing": qing, "title": "Su at %s" % _tname()})
		return
	var ps: PlayerState = Session.player
	var p: Dictionary = await Moves.su_preview(Session.wallet, ps.yue, qing)
	if not action.is_open():
		return
	if not p["ok"]:
		action.set_body(p["message"] + _hint(p))
		return
	action.set_body("\n".join(p["lines"]) + "\n\nSimulated from your wallet at block %d." % p["block"])
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Sign Su", sb == "", _do_su.bind(p))
	var ch := stoke_choices()  # WP 21.2: the rising (or a rank) in one signature
	if not ch.is_empty():
		action.set_secondary("Stoke ×%d: %s" % [ch[0]["n"], ch[0]["why"]], true, open_stoke.bind(int(ch[0]["n"])))
	access.update_for(sb, "su", {"qing": qing, "title": "Su at %s" % _tname()})


func _do_su(p: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Sign Su", false, Callable())
	var label := "Su at %s" % _tname()
	action.track(label)
	var res: Dictionary = await Wallet.send(label, p["to"], p["data"])
	_busy = false
	if not res["ok"]:
		return
	var ps: PlayerState = Session.player
	var r: Dictionary = await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [qing], ["uint256", "uint256"], "", res["block"])
	var lever: Array = []  ## [hypo before, after, epi before, after] for the card below
	if r["ok"]:
		var hb := BigInt.from_hex(r["values"][0])
		var eb := BigInt.from_hex(r["values"][1])
		var v: Dictionary = p["values"]
		var dh := BigInt.sub(hb, v["hypo_before"]) if BigInt.cmp(hb, v["hypo_before"]) >= 0 else PackedInt64Array()
		var de := BigInt.sub(eb, v["epi_before"]) if BigInt.cmp(eb, v["epi_before"]) >= 0 else PackedInt64Array()
		action.set_status("Confirmed in block %d. Your bars here, read at that block: %s Hypobar (+%s) · %s Epibar (+%s)." % [
			res["block"], TokenFormat.group(BigInt.to_decimal(hb)), TokenFormat.group(BigInt.to_decimal(dh)),
			TokenFormat.group(BigInt.to_decimal(eb)), TokenFormat.group(BigInt.to_decimal(de))], Color("#64e3a8"))
		hud.ticker("YOUR SU · +%s Hypobar · block %d" % [TokenFormat.group(BigInt.to_decimal(dh)), res["block"]], Color("#64e3a8"))
		su_measured.emit(v["hypo_before"], hb, de, int(res["block"]))
		lever = [v["hypo_before"], hb, v["epi_before"], eb]
	else:
		action.set_status("Mined in block %d (status 1), but the bar re-read failed: —. It will show on the next refresh." % res["block"], Color("#ffd27a"))
	core.cascade(0.7)
	Cues.play(self, "cascade")
	_stamp_journey(res)
	state.refresh()
	Session.refresh()
	# Why they moved (WP 9.2): the two Fornax balances behind Omega and Omicron, at the receipt's block.
	if not lever.is_empty():
		var fx: Array = await BarLever.read_fornax(Session.wallet, ps.lau, qing, int(res["block"]))
		if action.is_open():
			action.set_body("\n".join(BarLever.card(_tname(), int(res["block"]), [lever[0], lever[1]], [lever[2], lever[3]], fx[0], fx[1])))


# --- Stoke (WP 21.2) -------------------------------------------------------------

## The town's next rising from this territory's state (TownRise; unread → state "unread").
func _rise() -> Dictionary:
	return TownRise.of(BigInt.coerce(state.total_hypobar.value) if state.total_hypobar.has_value() else null,
		BigInt.coerce(state.omega.value) if state.omega.has_value() else null)


## The stoke's N's worth offering here now (Stoke.choices: the rising, passing the player above you), best first.
func stoke_choices() -> Array:
	var me := {}
	if Session.wallet != "" and state.total_hypobar.has_value() and state.omega.has_value():
		me = PlayLoop.rank_of(state.board, Session.wallet.to_lower(), BigInt.coerce(state.omega.value))
	return Stoke.choices(_rise(), _tname(), me)


## N Su in one signature: simulated from your wallet (Moves.stoke_preview), then Sign. n < 0: the first choice.
func open_stoke(n: int = -1) -> void:
	var ch := stoke_choices()
	if n < 0:
		n = int(ch[0]["n"]) if not ch.is_empty() else Stoke.FEW
	n = clampi(n, 1, Stoke.MAX)
	_open_action("STOKE · %d Su at %s" % [n, _tname()])
	action.set_secondary("", false, Callable())
	if _keep_blocker() != "":
		action.set_body(_keep_blocker())
		return
	var ib := _identity_blocker(true)
	if ib != "":
		action.set_body("A stoke is %d Su here in one signature.\n\n%s" % [n, ib])
		access.update_for(ib, "su", {"qing": qing, "title": "Stoke at %s" % _tname()})
		return
	var ps: PlayerState = Session.player
	var p: Dictionary = await Moves.stoke_preview(Session.wallet, ps.yue, qing, n, _rise())
	if not action.is_open():
		return
	if not p["ok"]:
		action.set_body(p["message"] + _hint(p))
		return
	var why := ""
	for c in ch:
		if int(c["n"]) == n:
			why = "Why %d: %s.\n" % [n, c["why"]]
	action.set_body(why + "\n".join(p["lines"]) + "\n\nSimulated from your wallet at block %d." % p["block"])
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Sign %d Su" % n, sb == "", _do_stoke.bind(p))
	action.set_secondary("One Su instead", true, open_su)
	for c in ch:  # the next other choice, one click away
		if int(c["n"]) != n:
			action.set_secondary("×%d: %s" % [c["n"], c["why"]], true, open_stoke.bind(int(c["n"])))
			break
	access.update_for(sb, "su", {"qing": qing, "title": "Stoke at %s" % _tname()})


func _do_stoke(p: Dictionary) -> void:
	if _busy:
		return
	var n := int(p["n"])
	var bad := Stoke.verify(String(p["to"]), String(p["data"]), qing, n)  # checked again right before the wallet sees it
	if bad != "":
		action.set_status("Refused before your wallet saw it: %s (the game's bug, not yours)." % bad, Color("#ff7a7a"))
		return
	_busy = true
	action.set_primary("Sign %d Su" % n, false, Callable())
	action.set_secondary("", false, Callable())
	var label := "Stoke ×%d at %s" % [n, _tname()]
	action.track(label)
	var res: Dictionary = await Wallet.send(label, p["to"], p["data"])  # the mined tx must equal this request (Wallet.tx_mismatch)
	_busy = false
	if not res["ok"]:
		return
	var ps: PlayerState = Session.player
	var k := Stoke.reactions(res.get("receipt", {}), ps.yue, Session.wallet)
	var r: Dictionary = await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [qing], ["uint256", "uint256"], "", res["block"])
	var proof := "%d Su: %d YUE reaction%s in the receipt" % [n, k, "" if k == 1 else "s"]
	if r["ok"]:
		var hb := BigInt.from_hex(r["values"][0])
		var eb := BigInt.from_hex(r["values"][1])
		var v: Dictionary = p["values"]
		var dh := BigInt.sub(hb, v["hypo_before"]) if BigInt.cmp(hb, v["hypo_before"]) >= 0 else PackedInt64Array()
		var de := BigInt.sub(eb, v["epi_before"]) if BigInt.cmp(eb, v["epi_before"]) >= 0 else PackedInt64Array()
		action.set_status("Confirmed in block %d (%s). Your bars here, read at that block: %s Hypobar (+%s) · %s Epibar (+%s)." % [
			res["block"], proof, TokenFormat.group(BigInt.to_decimal(hb)), TokenFormat.group(BigInt.to_decimal(dh)),
			TokenFormat.group(BigInt.to_decimal(eb)), TokenFormat.group(BigInt.to_decimal(de))], Color("#64e3a8") if k == n else Color("#ffd27a"))
		hud.ticker("YOUR STOKE · %d Su · +%s Hypobar · block %d" % [n, TokenFormat.group(BigInt.to_decimal(dh)), res["block"]], Color("#64e3a8"))
		su_measured.emit(v["hypo_before"], hb, de, int(res["block"]))
	else:
		action.set_status("Mined in block %d (status 1, %s), but the bar re-read failed: —. It will show on the next refresh." % [res["block"], proof], Color("#ffd27a"))
	core.cascade(1.0)
	Cues.play(self, "cascade")
	_stamp_journey(res)
	state.refresh()
	Session.refresh()


## The journey (WP 13.3): this Su's receipt stamps the next stop when this QING is it.
func _stamp_journey(res: Dictionary) -> void:
	var r := JourneyBook.on_su(Session.wallet, qing, res)
	if not r["stamped"]:
		return
	var j: Dictionary = r["journey"]
	var i: int = r["index"]
	var msg := "🛞 STOP %d OF %d STAMPED · %s · block %d" % [i + 1, (j["stops"] as Array).size(), _tname(), res["block"]]
	if Journey.done(j):
		msg += " · the last stop: a Beat here ends the trail"
	else:
		var e := Journey.event(j, i)
		if not e.is_empty():
			msg += " · on the road: %s" % e["title"]
	hud.ticker(msg, Color("#ffd27a"))


func _hint(p: Dictionary) -> String:
	if p.has("revert"):
		var nm := String(p["revert"].get("name", ""))
		if Contracts.ERROR_HINTS.has(nm):
			return "\n\n" + String(Contracts.ERROR_HINTS[nm])
	return ""


# --- Beat ---------------------------------------------------------------------

func open_beat() -> void:
	_open_action("BEAT · the Heart of %s" % _tname())
	var ib := _identity_blocker(true)
	if ib != "":
		action.set_body(ib)
		access.update_for(ib, "beat", {"qing": qing}, {"front_door": func(): access._to_front_door("identity")})
		return
	var rd: Readiness = Session.readiness
	_show_wagon()
	if rd == null:
		action.set_body("Reading your four holdings…")
		return
	if not (rd.state == "ready" or rd.state == "fragile"):
		action.set_body("Not ready to Beat: %s\n\nProbe: [CHEON.Su(Phobos), META.Beat(Phobos Waat)] from your wallet at block %d. Your wagon below shows which wheel is off." % [rd.reason, rd.block])
		action.set_status("No transaction offered: it would revert.", Color("#ffd27a"))
		access.update_for(rd.reason, "beat", {"qing": qing})
		return
	var p: Dictionary = await Moves.beat_preview(Session.wallet, String(territory["waat"]))
	if not action.is_open():
		return
	if not p["ok"]:
		action.set_body(p["message"] + _hint(p))
		return
	action.set_body("\n".join(p["lines"]) + "\n\nSimulated from your wallet at block %d.%s" % [p["block"],
		"\nReadiness is FRAGILE: " + rd.fragile_reason if rd.state == "fragile" else ""])
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Sign Beat", sb == "", _do_beat.bind(p))
	access.update_for(sb, "beat", {"qing": qing})


## The wagon under the Beat panel, from what Session has read (one probe, one block).
func _show_wagon() -> void:
	var w := Wagon.of(Session.readiness, Session.player, Session.wallet)
	wagon_view.show_wagon(w)
	wagon_view.get_parent().visible = true
	_show_insect(w)


func _on_session_wagon() -> void:
	if action.is_open() and wagon_view.get_parent().visible:
		var w := Wagon.of(Session.readiness, Session.player, Session.wallet)
		wagon_view.show_wagon(w)
		_show_insect(w)


## WP 20.8: her instar ladder on the wheels (Instars). RING.Eta() is read (from your wallet, at the wagon's block) only
## when all four wheels are sound: below that it decides nothing.
func _show_insect(w: Dictionary) -> void:
	var beat = Session.moves.beat if Session.moves != null else null
	var wallet := Session.wallet
	var b := int(w.get("block", -1))
	var eta := InstarRead.cached(wallet, b)
	wagon_view.show_insect(Instars.of(w, eta, beat))
	if eta.is_empty() and wallet != "" and Wagon.count(w.get("wheels", []))["sound"] == 4:
		eta = await InstarRead.read(wallet, b)
		if is_inside_tree() and Session.wallet == wallet:
			wagon_view.show_insect(Instars.of(w, eta, beat))


## A wheel's fix: the game's own panels, preset to the token (ReactorMoves); they keep the write rule.
func _fix_wheel(key: String, kind: String) -> void:
	if kind == "all":  # WP 16.1: every wheel's exact steps in one panel
		WagonShopPanel.open_over(self)
		return
	if kind == "place":
		ReactorMoves.open_holdings(self, key)
	else:
		ReactorMoves.open_swap(self, key)


func _do_beat(p: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Sign Beat", false, Callable())
	var label := "Beat at %s" % _tname()
	action.track(label)
	var res: Dictionary = await Wallet.send(label, p["to"], p["data"])
	_busy = false
	if not res["ok"]:
		return
	core.pulse()
	Cues.play(self, "beat")
	Acts.set_flag(Session.wallet, "beat")
	hud.ticker("YOUR BEAT · %s · block %d" % [_tname(), res["block"]], Color("#64e3a8"))
	action.set_status("The Heart beat: mined in block %d, status 1." % res["block"], Color("#64e3a8"))
	MoveLog.add_beat(Session.wallet, String(res.get("hash", "")), int(res["block"]))  # a Beat leaves no log: its receipt is the proof
	if Session.moves != null:
		Session.moves.beat = {"tx": String(res.get("hash", "")).to_lower(), "block": int(res["block"])}
	beat_confirmed.emit(int(res["block"]))
	if not JourneyBook.on_beat(Session.wallet, qing, int(res["block"])).is_empty():
		hud.ticker("🛞 THE END OF THE TRAIL · a Beat at %s · block %d" % [_tname(), res["block"]], Color("#ffd27a"))
	state.refresh()
	Session.refresh()


# --- WORLD (latent): the range preview --------------------------------------------

## Pure: the centre cell's exact call, as the site builds it: Code(word0, word1,
## QING) with the Compliment words as int256 (order to confirm on the first
## real Code, by simulating both).
static func code_call(q: Dictionary) -> Dictionary:
	var w0 := BigInt.word_to_signed_hex(String(q.get("lon_word", "")))
	var w1 := BigInt.word_to_signed_hex(String(q.get("lat_word", "")))
	var addr := String(q["address"]).to_lower()
	return {"word0": w0, "word1": w1, "qing": addr,
		"text": "WORLD.Code(%s, %s, %s)" % [_signed_dec(w0), _signed_dec(w1), addr],
		"data": Abi.encode_call("Code(int256,int256,address)", [w0, w1, addr])}


## A long decimal shortened for a panel line: its first and last digits and how many there are (the exact value rides in the
## call itself; never rounded, never a float).
static func _short_dec(d: String) -> String:
	var neg := d.begins_with("-")
	var m := d.trim_prefix("-")
	if m.length() <= 16:
		return d
	return "%s%s…%s (%d digits)" % ["−" if neg else "", m.left(6), m.right(4), m.length()]


static func _signed_dec(h: String) -> String:
	var neg := h.begins_with("-")
	return ("-" if neg else "") + BigInt.to_decimal(BigInt.from_hex(h.trim_prefix("-")))


## The war table (Phase 14.2): a siege here previewed with your real numbers; nothing is sent.
func open_war(cell: Dictionary = {}) -> void:
	if action != null and action.is_open():
		action.close()
	var t := WarTable.open(get_tree().root, territory, state)
	if cell.has("lat") and cell.has("lon"):  # WP 29.1: a lost cell's "Win it back"
		t.focus_args(String(cell["lat"]), String(cell["lon"]))
	elif cell.has("di") and cell.has("dj"):  # WP 29.3: the cell you stand on
		t.focus_cell(int(cell["di"]), int(cell["dj"]))


func open_world() -> void:
	_open_action("WORLD · range preview at %s" % _tname())
	var lines: PackedStringArray = [World.headline()]
	for e in World.evidence.slice(0, 3):
		lines.append("  " + e)
	lines.append("  Site world-watch (corroboration only): %s" % World.site.display())
	lines.append("")
	var cc := code_call(territory)
	lines.append("Centre cell (this territory's Compliment words, int256):")
	lines.append("  word0 %s · word1 %s" % [_short_dec(_signed_dec(cc["word0"])), _short_dec(_signed_dec(cc["word1"]))])
	var order := String(WorldRules.LAUNCH.get("order", ""))
	lines.append("The exact call: Code(int256,int256,address) %s… · %s" % [String(cc["data"]).left(10),
		("argument order %s, confirmed by the launch smoke at block %s" % [order, TokenFormat.group(str(int(WorldRules.LAUNCH["block"])))])
		if order != "" else "argument order to confirm on the first real Code by simulating both"])
	action.set_body("\n".join(lines) + "\n\nReading your Beat and Su here…")
	var g := WorldMoves.gate(World.is_live(), World.address_of("WORLD"), WorldRules.LAUNCH)
	action.set_primary("Open the war table", true, open_war)
	action.set_status(("Code: on the war table. " if g["ok"] else "Code (disabled): ") + String(g["why"]), Color("#ffd27a"))
	var ib := _identity_blocker(true)
	if ib != "":
		action.set_body("\n".join(lines) + "\n\n" + ib)
		return
	var ps: PlayerState = Session.player
	var bt: Dictionary = await Moves.beat_preview(Session.wallet, String(territory["waat"]))
	var su: Dictionary = await Moves.su_preview(Session.wallet, ps.yue, qing)
	if not action.is_open():
		return
	lines.append("")
	lines.append("What a Code here would do for you now (simulated from your wallet):")
	if bt["ok"]:
		for l in bt["lines"].slice(0, 4):
			lines.append("  " + l)
	else:
		lines.append("  Beat: " + String(bt["message"]) + "  → a Code would revert.")
	if su["ok"]:
		var ch: PackedInt64Array = su["values"]["charge"]
		lines.append("  Su charge here: %s%s" % [TokenFormat.group(BigInt.to_decimal(ch)),
			"  → Code runs Su first and does nothing at charge 0 (gas spent, no claim)." if BigInt.is_zero(ch)
			else "  → a claim takes a cell when this charge ≥ the cell's value; empty cells fall to 1."])
	else:
		lines.append("  Su: " + String(su["message"]))
	lines.append("Range check: |lat − qlat| ≤ Yeo and |lon − qlon| ≤ Yeo (a square).")
	action.set_body("\n".join(lines))
	if bt["ok"] and lattice != null:
		var yeo := BigInt.from_hex(bt["values"]["yeo"])
		action.set_secondary("Hide my range" if lattice.range_visible() else "Show my range on the ground", true, func():
			lattice.show_range(yeo, not lattice.range_visible())
			action.set_secondary("Hide my range" if lattice.range_visible() else "Show my range on the ground", true, action._action2))
