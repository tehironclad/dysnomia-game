class_name VenueActions
extends CanvasLayer
## Three more things to do on chain at a territory (2026-11-30; LEARNINGS §34):
## - FUEL, at the Fornax well: an ERC-20 transfer of Fornax to the QING. Ω per Su here is
##   ⌊Fornax(QING) / Entropy⌋ for everyone (§4), so fuel raises every player's Su. The amount
##   is cut from the chain: exactly what lifts Ω by k (k·E − Fornax(QING) mod E). The owners can
##   withdraw it (GWAT is false on every MAP territory): the panel says so.
## - TIP, at a tower: 1 Ⓐ to the tower's builder. The payee is the board's wallet (YUE.Bar over
##   known players), never a name from chat, the server or the site (LEARNINGS §22).
## - VENUE, at the Room's door, for bouncers (QING.bouncer(wallet) read with from = wallet): set
##   the cover charge (in the room's asset token) or guest-list a LAU for a day.
## Every write: simulate (eth_call from the wallet) → sign → the receipt → re-read.

signal opened
signal closed
signal fuelled(block: int)

var territory: Dictionary = {}
var qing := ""
var state: TerritoryState
var hud: HudV2
var action: ActionPanel
var access: AccessSteps
var is_bouncer := false      ## QING.bouncer(wallet), read for the session's wallet
var bouncer_block := -1
var _busy := false
var _bouncer_wallet := ""


func setup(q: Dictionary, p_state: TerritoryState, p_hud: HudV2) -> void:
	territory = q
	qing = String(q["address"]).to_lower()
	state = p_state
	hud = p_hud
	layer = 20
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	action = ActionPanel.new()
	stack.add_child(action)
	access = AccessSteps.embed(stack)
	access.custom_minimum_size = Vector2(560, 0)
	action.closed.connect(func():
		access.visible = false
		if not action.is_open():
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			closed.emit())
	Session.changed.connect(check_bouncer)
	check_bouncer()


func is_open() -> bool:
	return action.is_open()


func _tname() -> String:
	return String(territory.get("name", qing))


func _open(title: String) -> void:
	access.visible = false
	action.set_input("", "")
	action.set_secondary("", false, Callable())
	action.show_panel(title)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	opened.emit()


func _signer_blocker() -> String:
	if Wallet.address == "":
		return "View only: connect this wallet to sign (the steps below)."
	if Wallet.address != Session.wallet:
		return "The connected wallet differs from the session's."
	if not Wallet.is_connected_to_chain():
		return "Switch the wallet to PulseChain (369)."
	return ""


# --- Pure rules -----------------------------------------------------------------------

## Fornax (wei) that lifts Ω here by `k`: k·E − (Fornax(QING) mod E); E = the QING's Entropy.
static func fuel_amount(fornax_qing: PackedInt64Array, entropy: PackedInt64Array, k: int) -> PackedInt64Array:
	if BigInt.is_zero(entropy) or k <= 0:
		return PackedInt64Array()
	var rem: PackedInt64Array = BigInt.divmod(fornax_qing, entropy)[1]
	return BigInt.sub(BigInt.mul_small(entropy, k), rem)


## Ω = ⌊Fornax(QING) / E⌋.
static func omega_of(fornax_qing: PackedInt64Array, entropy: PackedInt64Array) -> PackedInt64Array:
	if BigInt.is_zero(entropy):
		return PackedInt64Array()
	return BigInt.div(fornax_qing, entropy)


## A whole-token cover as wei for a token with `decimals`; "" for a bad number.
static func cover_wei(whole_text: String, decimals: int) -> String:
	var t := whole_text.strip_edges()
	if t == "" or not t.is_valid_int() or int(t) < 0 or decimals < 0 or decimals > 36:
		return ""
	return BigInt.to_decimal(BigInt.mul(BigInt.from_decimal(t), BigInt.from_decimal("1" + "0".repeat(decimals))))


static func is_address(s: String) -> bool:
	return NetProto.clean_wallet(s) != ""


# --- FUEL -------------------------------------------------------------------------------

func open_fuel() -> void:
	_open("FUEL · raise Ω at %s" % _tname())
	if Session.wallet == "":
		action.set_body("Fornax sent to this QING raises Ω (Hypobar per Su) for every player here: Ω = ⌊Fornax held by the QING ÷ its Entropy⌋.\n\nConnect a wallet to fuel it (the steps below).")
		access.update_for("Connect a wallet first.", "identity", {"title": "Fuel %s" % _tname()})
		return
	if not state.fornax.has_value() or BigInt.is_zero(state.entropy):
		action.set_body("This QING's Fornax or Entropy is not read yet (—). Try again in a moment.")
		return
	var fq := BigInt.coerce(state.fornax.value)
	var e := state.entropy
	var head := await Chain.refresh_head()
	var wb: Dictionary = await Chain.rpc.call_decoded(Contracts.FORNAX, "balanceOf(address)", [Session.wallet], ["uint256"], "", head)
	if not action.is_open():
		return
	if not wb["ok"]:
		action.set_body("Your Fornax balance could not be read (RPC). Try again.")
		return
	var mine := BigInt.from_hex(wb["values"][0])
	var lines: PackedStringArray = []
	lines.append("Ω here now: %s Hypobar per Su (Fornax held by the QING %s ÷ Entropy %s), the same for everyone." % [
		TokenFormat.group(BigInt.to_decimal(omega_of(fq, e))), TokenFormat.wei_to_tokens(fq), TokenFormat.group(BigInt.to_decimal(e))])
	lines.append("Your wallet holds %s Fornax (block %d)." % [TokenFormat.wei_to_tokens(mine), head])
	lines.append("")
	lines.append("The owners of this QING can withdraw what it holds (GWAT is false on every MAP territory): fuel is a gift to the land, not a deposit.")
	action.set_body("\n".join(lines))
	var k1 := fuel_amount(fq, e, 1)
	var k5 := fuel_amount(fq, e, 5)
	var sb := _signer_blocker()
	var can1 := sb == "" and BigInt.cmp(mine, k1) >= 0
	var can5 := sb == "" and BigInt.cmp(mine, k5) >= 0
	action.set_status(sb if sb != "" else ("+1 Ω costs %s Fornax · +5 Ω costs %s Fornax (exact: what lifts the floor)." % [TokenFormat.wei_to_tokens(k1), TokenFormat.wei_to_tokens(k5)]))
	action.set_primary("Fuel +1 Ω (%s Fornax)" % TokenFormat.wei_to_tokens(k1), can1, _do_fuel.bind(k1, fq, e))
	action.set_secondary("Fuel +5 Ω (%s Fornax)" % TokenFormat.wei_to_tokens(k5), can5, _do_fuel.bind(k5, fq, e))
	if sb != "":
		access.update_for(sb, "identity", {"title": "Fuel %s" % _tname()})


func _do_fuel(amount: PackedInt64Array, fq_before: PackedInt64Array, e: PackedInt64Array) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Fuel", false, Callable())
	action.set_secondary("", false, Callable())
	var label := "Fuel %s" % _tname()
	var data := Abi.encode_call("transfer(address,uint256)", [qing, BigInt.to_decimal(amount)])
	var sim: Dictionary = await Wallet.simulate(Contracts.FORNAX, data, Session.wallet)
	if not sim.get("ok", false):
		_busy = false
		var rev := Abi.decode_revert(String(sim.get("data", "")))
		action.set_status("The transfer would revert: %s" % String(rev.get("message", "unknown")), Color("#ff8fa0"))
		return
	action.track(label)
	var res: Dictionary = await Wallet.send(label, Contracts.FORNAX, data)
	_busy = false
	if not res["ok"]:
		return
	var r: Dictionary = await Chain.rpc.call_decoded(Contracts.FORNAX, "balanceOf(address)", [qing], ["uint256"], "", res["block"])
	if r["ok"]:
		var fq := BigInt.from_hex(r["values"][0])
		action.set_status("Confirmed in block %d. The QING holds %s Fornax now: Ω here %s → %s Hypobar per Su, for everyone." % [
			res["block"], TokenFormat.wei_to_tokens(fq), TokenFormat.group(BigInt.to_decimal(omega_of(fq_before, e))),
			TokenFormat.group(BigInt.to_decimal(omega_of(fq, e)))], Color("#64e3a8"))
		hud.ticker("FUELLED · Ω here %s → %s · block %d" % [TokenFormat.group(BigInt.to_decimal(omega_of(fq_before, e))),
			TokenFormat.group(BigInt.to_decimal(omega_of(fq, e))), res["block"]], Color("#ffb070"))
		fuelled.emit(int(res["block"]))
	state.refresh()


# --- TIP ---------------------------------------------------------------------------------

func open_tip(wallet: String, name: String) -> void:
	var w := NetProto.clean_wallet(wallet)
	if w == "":
		return
	_open("TIP · %s Ⓐ to %s" % [Prices.TIP, name])
	action.set_body("A tip of %s Ⓐ (AFFECTION) to the wallet that built this tower: %s.\nThe payee is the board's wallet (YUE.Bar over known players), read from the chain.\n\nAn ERC-20 transfer from your wallet; it needs %s Ⓐ on the wallet (or on your LAU, moved first)." % [
		Prices.TIP, w, Prices.TIP])
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Tip %s Ⓐ" % Prices.TIP, sb == "", _do_tip.bind(w, name))
	if sb != "":
		access.update_for(sb, "identity", {"title": "Tip %s" % name})


func _do_tip(w: String, name: String) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Tip", false, Callable())
	var label := "Tip %s" % name
	action.track(label)
	var res: Dictionary = await ArcadePay.transfer_to(w, label, Prices.wei(Prices.TIP))
	_busy = false
	if not res.get("ok", false):
		return
	action.set_status("Confirmed in block %d: %s Ⓐ to %s (the Transfer log checked in the receipt)." % [res["block"], Prices.TIP, name], Color("#64e3a8"))
	hud.ticker("TIPPED · %s Ⓐ to %s · block %d" % [Prices.TIP, name, res["block"]], Color("#64e3a8"))
	var net := get_node_or_null("/root/Net")
	if net and net.get("activity") != null:
		net.activity.add_local({"k": "paid", "w": Session.wallet, "n": "", "w2": w, "n2": name, "stake": Prices.TIP, "t": int(Time.get_unix_time_from_system())})


# --- VENUE (bouncers) -------------------------------------------------------------------

## QING.bouncer(wallet), read with from = wallet (it looks at tx.origin, msg.sender and the LAU).
func check_bouncer() -> void:
	var w := Session.wallet
	if w == "" or w == _bouncer_wallet:
		return
	_bouncer_wallet = w
	var r: Dictionary = await Chain.rpc.call_decoded(qing, "bouncer(address)", [w], ["uint256"], w)
	if not is_inside_tree() or Session.wallet != w:
		return
	is_bouncer = r.get("ok", false) and not BigInt.is_zero(BigInt.from_hex(r["values"][0]))
	bouncer_block = Chain.head_block


func open_venue() -> void:
	_open("VENUE · %s" % _tname())
	if Session.wallet == "":
		action.set_body("A room's bouncers set its cover charge and its guest list: its staff, the wallet that created it, holders of 25 CROWS (unless the room switched CROWS off), and holders of 1/BouncerDivisor of its token.\n\nConnect a wallet to see whether you are one.")
		return
	if not is_bouncer:
		action.set_body("You are not a bouncer here (QING.bouncer(%s) read false%s).\n\nBouncers: the room's staff, its creator, holders of 25 CROWS (unless switched off here), or holders of 1/%s of its token's supply." % [
			AccessGates.short(Session.wallet), (" at block %d" % bouncer_block) if bouncer_block > 0 else "", "BouncerDivisor"])
		return
	var cover := state.cover_charge.display(func(v): return TokenFormat.wei_to_tokens(BigInt.coerce(v)))
	var asset := String(state.asset.value) if state.asset.has_value() else ""
	var dec := 18
	var sym := "token"
	if asset != "":
		var rd: Dictionary = await Chain.rpc.call_decoded(asset, "decimals()", [], ["uint256"], "")
		if rd.get("ok", false):
			dec = int(BigInt.to_int(BigInt.from_hex(rd["values"][0])))
		var rs: Dictionary = await Chain.rpc.call_decoded(asset, "symbol()", [], ["string"], "")
		if rs.get("ok", false) and String(rs["values"][0]) != "":
			sym = String(rs["values"][0])
	if not action.is_open():
		return
	action.set_body("You are a bouncer here (QING.bouncer read true, block %d).\n\nCover charge now: %s %s (a day's admission, paid in the room's asset %s).\n\nType a whole number of %s and set the cover, or a LAU address and guest-list it for a day. Each is simulated from your wallet, then signed; the chain is read back." % [
		bouncer_block, cover, sym, AccessGates.short(asset) if asset != "" else "—", sym])
	var input := action.set_input("cover in %s, or a LAU address 0x…" % sym, "")
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Set the cover", sb == "", func(): _do_cover(input.text, dec, sym))
	action.set_secondary("Guest-list this LAU for a day", sb == "", func(): _do_guest(input.text))


func _do_cover(text: String, dec: int, sym: String) -> void:
	var wei := cover_wei(text, dec)
	if wei == "":
		action.set_status("Type a whole number of %s (0 opens the room)." % sym, Color("#ffd27a"))
		return
	await _venue_write("setCoverCharge(uint256)", [wei], "Set the cover at %s" % _tname(), func(block: int) -> String:
		var r: Dictionary = await Chain.rpc.call_decoded(qing, "CoverCharge()", [], ["uint256"], "", block)
		return ("Cover charge now %s %s (block %d)." % [TokenFormat.wei_to_tokens(BigInt.from_hex(r["values"][0])), sym, block]) if r["ok"] else "Set; CoverCharge could not be re-read.")


func _do_guest(text: String) -> void:
	var lau := NetProto.clean_wallet(text)
	if lau == "":
		action.set_status("Type the LAU's address (0x and 40 hex digits): admission is keyed to the LAU, not the wallet.", Color("#ffd27a"))
		return
	await _venue_write("setGuestlist(address)", [lau], "Guest-list at %s" % _tname(), func(block: int) -> String:
		var r: Dictionary = await Chain.rpc.call_decoded(qing, "Admitted(address)", [lau], ["uint256"], "", block)
		return ("Admitted(%s) reads %s at block %d." % [AccessGates.short(lau), "true" if r["ok"] and not BigInt.is_zero(BigInt.from_hex(r["values"][0])) else "false", block]))


func _venue_write(sig: String, args: Array, label: String, reread: Callable) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Working…", false, Callable())
	action.set_secondary("", false, Callable())
	var data := Abi.encode_call(sig, args)
	var sim: Dictionary = await Wallet.simulate(qing, data, Session.wallet)
	if not sim.get("ok", false):
		_busy = false
		var rev := Abi.decode_revert(String(sim.get("data", "")))
		action.set_status("It would revert: %s" % String(rev.get("message", "unknown")), Color("#ff8fa0"))
		return
	action.track(label)
	var res: Dictionary = await Wallet.send(label, qing, data)
	_busy = false
	if not res["ok"]:
		return
	var line: String = await reread.call(int(res["block"]))
	action.set_status("Confirmed in block %d. %s" % [res["block"], line], Color("#64e3a8"))
	hud.ticker("%s · block %d" % [label.to_upper(), res["block"]], Color("#64e3a8"))
	state.refresh()
