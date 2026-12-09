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
##   the cover charge (in the room's asset token), guest-list a LAU for a day or end an admission,
##   add or drop staff (staff are bouncers), set the bouncer divisor (venue_command parses the line).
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
var swap_opener: Callable  ## WP 21.5: opens the Swap Hall's panel on Fornax (set by the territory)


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
	access = AccessSteps.embed_fitted(stack, [action])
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


## What a bouncer typed (LEARNINGS §35): "12" → the cover (whole `sym`), "0x…" → guest-list that LAU
## for a day, "remove 0x…" → end an admission, "staff 0x…" / "unstaff 0x…" → add or drop staff
## (staff are bouncers), "divisor N" (1–65535) → 1/N of the room's token makes a holder a bouncer.
## {kind: cover|guest|remove|staff|unstaff|divisor, arg} or {kind: "", error}.
static func venue_command(text: String, decimals: int) -> Dictionary:
	var t := text.strip_edges()
	var words := t.split(" ", false)
	if words.is_empty():
		return {"kind": "", "error": "Type a cover charge, a LAU address, staff/unstaff 0x…, remove 0x…, or divisor N."}
	var head := String(words[0]).to_lower()
	if words.size() == 1:
		if is_address(head):
			return {"kind": "guest", "arg": NetProto.clean_wallet(head)}
		var wei := cover_wei(head, decimals)
		if wei != "":
			return {"kind": "cover", "arg": wei}
		return {"kind": "", "error": "A cover is a whole number of the room's token (0 opens the room); a LAU is 0x and 40 hex digits."}
	if words.size() != 2:
		return {"kind": "", "error": "One thing at a time: a number, an address, staff/unstaff/remove 0x…, or divisor N."}
	var arg := String(words[1])
	match head:
		"staff", "unstaff", "remove":
			if not is_address(arg):
				return {"kind": "", "error": "%s needs an address (0x and 40 hex digits)." % head}
			return {"kind": head, "arg": NetProto.clean_wallet(arg)}
		"divisor":
			if not arg.is_valid_int() or int(arg) < 1 or int(arg) > 65535:
				return {"kind": "", "error": "The divisor is a whole number from 1 to 65535 (uint16); 32 is the default."}
			return {"kind": "divisor", "arg": arg}
	return {"kind": "", "error": "Unknown form \"%s\": staff, unstaff, remove or divisor." % head}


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
	# The town's next rising and what fuel buys in Su (WP 21.5, FuelOffer): a small lift often buys none.
	var rise := TownRise.of(BigInt.coerce(state.total_hypobar.value) if state.total_hypobar.has_value() else null, omega_of(fq, e))
	var offers := FuelOffer.offers(rise, fq, e)
	var lines: PackedStringArray = []
	lines.append("Ω here now: %s Hypobar per Su (the QING's %s Fornax ÷ Entropy %s), the same for everyone." % [
		TokenFormat.group(BigInt.to_decimal(omega_of(fq, e))), TokenFormat.wei_to_tokens(fq), TokenFormat.group(BigInt.to_decimal(e))])
	lines.append("The next rising: %s." % TownRise.line(rise, _tname()))
	lines.append("%s · %s" % [FuelOffer.lift_line(rise, 1), FuelOffer.lift_line(rise, 5)])
	for o in offers:
		lines.append(FuelOffer.line(o, rise))
	lines.append("Your wallet holds %s Fornax (block %d). Fuel is a gift to the land, not a deposit: GWAT is false on every MAP territory." % [
		TokenFormat.wei_to_tokens(mine), head])
	action.set_body("\n".join(lines))
	var k1 := fuel_amount(fq, e, 1)
	var k5 := fuel_amount(fq, e, 5)
	var sb := _signer_blocker()
	action.set_status(sb if sb != "" else ("+1 Ω costs %s Fornax · +5 Ω costs %s Fornax (exact: what lifts the floor)." % [TokenFormat.wei_to_tokens(k1), TokenFormat.wei_to_tokens(k5)]))
	# The buttons: the offers in Su first (most Su first); else the +1 / +5 Ω lifts. Short of Fornax: buy it at the Swap Hall.
	var picks: Array = []
	for o in offers:
		picks.append([FuelOffer.button(o), o["fornax"]])
	if picks.size() < 2:
		picks.append(["Fuel +1 Ω (%s Fornax)" % TokenFormat.wei_to_tokens(k1), k1])
	if picks.size() < 2:
		picks.append(["Fuel +5 Ω (%s Fornax)" % TokenFormat.wei_to_tokens(k5), k5])
	var can0: bool = sb == "" and BigInt.cmp(mine, picks[0][1]) >= 0
	var can1: bool = sb == "" and BigInt.cmp(mine, picks[1][1]) >= 0
	action.set_primary(picks[0][0], can0, _do_fuel.bind(picks[0][1], fq, e))
	if sb == "" and not can0 and swap_opener.is_valid():
		action.set_secondary("Buy Fornax at the Swap Hall…", true, func():
			action.close()
			swap_opener.call())
	else:
		action.set_secondary(picks[1][0], can1, _do_fuel.bind(picks[1][1], fq, e))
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
		var rev := Abi.revert_of(sim)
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
		var total = BigInt.coerce(state.total_hypobar.value) if state.total_hypobar.has_value() else null
		var was := TownRise.of(total, omega_of(fq_before, e))
		var now := TownRise.of(total, omega_of(fq, e))
		action.set_status("Confirmed in block %d. The QING holds %s Fornax now: Ω here %s → %s Hypobar per Su, for everyone. The next rising: %s → %s." % [
			res["block"], TokenFormat.wei_to_tokens(fq), TokenFormat.group(BigInt.to_decimal(omega_of(fq_before, e))),
			TokenFormat.group(BigInt.to_decimal(omega_of(fq, e))), TownRise.su_words(int(was["su"])), TownRise.su_words(int(now["su"]))], Color("#64e3a8"))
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
	action.set_secondary("Give a gift…", Session.wallet != "", open_gift.bind(w, name))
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


# --- GIFT (WP 15.12, Gift, LEARNINGS §93) ------------------------------------------------

## A gift to the LAU of the wallet that built this tower (the board's wallet, from the chain). The LAU is read here,
## at a block, and shown in full with the wallet; the amount is typed, checked (simulated), then given.
func open_gift(wallet: String, name: String) -> void:
	var w := NetProto.clean_wallet(wallet)
	if w == "":
		return
	_open("GIFT · to %s" % name)
	if Session.wallet == "":
		action.set_body("A gift of AFFECTION or Fornax to the LAU of the wallet that built this tower.\n\nConnect a wallet first (the steps below).")
		access.update_for("Connect a wallet first.", "identity", {"title": "A gift for %s" % name})
		return
	var head := await Chain.refresh_head()
	var calls := [Multicall.make_call(Contracts.CHO, "GetUserTokenAddress(address)", [w]),
		Multicall.make_call(Contracts.AFFECTION, "balanceOf(address)", [Session.wallet]),
		Multicall.make_call(Contracts.FORNAX, "balanceOf(address)", [Session.wallet])]
	var r: Array = await Chain.multicall.run(calls, Session.wallet, head)
	if not action.is_open():
		return
	var la = Multicall.value(r[0], ["address"]) if r.size() == 3 else null
	if la == null:
		action.set_body("This player's LAU could not be read (RPC, block %d): no gift without it. Try again in a moment." % head)
		return
	var lau := String(la[0]).to_lower()
	if Gift.zero_address(lau):
		action.set_body("%s has no LAU (CHO.GetUserTokenAddress read at block %d): a gift goes to a LAU, so there is nothing to give to yet.\n\nA tip (1 Ⓐ to the wallet) still works." % [w, head])
		return
	var bal := {}
	for i in [1, 2]:
		var v = Multicall.value(r[i], ["uint256"])
		bal["affection" if i == 1 else "fornax"] = BigInt.from_hex(v[0]) if v != null else PackedInt64Array()
	var un := ""
	var r2: Array = await Chain.multicall.run([Multicall.make_call(lau, "Username()")], Session.wallet, head)
	if not action.is_open():
		return
	var u = Multicall.value(r2[0], ["string"]) if r2.size() == 1 else null
	if u != null:
		un = NetProto.clean_text(String(u[0]), NetProto.NAME_MAX_CHARS)
	var have := func(k: String) -> String:
		return TokenFormat.wei_to_tokens(bal[k]) if not bal[k].is_empty() else "—"
	action.set_body("To the LAU of the wallet that built this tower (the board's, read from the chain):\nwallet %s\nLAU    %s%s · block %d\nThe only payee: check both in your wallet's popup.\n\nYou hold %s Ⓐ · %s Fornax. Type the exact amount (at most %d): Check simulates it, nothing moves until you give and sign. A gift cannot be taken back." % [
		w, lau, ("  \"%s\"" % un) if un != "" else "", head, have.call("affection"), have.call("fornax"), Prices.GIFT_MAX])
	var input := action.set_input("25  ·  25 Ⓐ  ·  2.5 fornax", "")
	var sb := _signer_blocker()
	action.set_status(sb)
	var check := func(): _check_gift(input.text, w, name, lau, bal)
	action.set_primary("Check", sb == "", check)
	input.text_changed.connect(func(_t): if not _busy: action.set_primary("Check", _signer_blocker() == "", check))
	if sb != "":
		access.update_for(sb, "identity", {"title": "A gift for %s" % name})


func _check_gift(text: String, w: String, name: String, lau: String, bal: Dictionary) -> void:
	if _busy:
		return
	var p := Gift.parse(text)
	if p.has("why"):
		action.set_status(String(p["why"]), Color("#ffd27a"))
		return
	var token := String(p["token"])
	var wei: PackedInt64Array = p["wei"]
	var my_lau := String(Session.player.lau) if Session.player != null and Session.player.has_lau() else ""
	var plan := Gift.plan(token, wei, Session.wallet, w, lau, my_lau)
	if not plan["ok"]:
		action.set_status(String(plan["why"]), Color("#ffd27a"))
		return
	var held: PackedInt64Array = bal.get(token, PackedInt64Array())
	if not held.is_empty() and BigInt.cmp(held, wei) < 0:
		action.set_status("Your wallet holds %s: not enough for %s. (\"Where to keep it\" moves tokens from your LAU to the wallet.)" % [
			Gift.amount_text(token, held), Gift.amount_text(token, wei)], Color("#ffd27a"))
		return
	_busy = true
	action.set_primary("Checking…", false, Callable())
	var data := Abi.encode_call(String(plan["sig"]), plan["args"])
	var sim: Dictionary = await Wallet.simulate(String(plan["to"]), data, Session.wallet)
	_busy = false
	if not action.is_open():
		return
	if not sim.get("ok", false):
		var rev := Abi.revert_of(sim)
		action.set_status("The transfer would revert: %s" % String(rev.get("message", "unknown")), Color("#ff8fa0"))
		action.set_primary("Check", true, _check_gift.bind(text, w, name, lau, bal))
		return
	action.set_status("Checked (simulated from your wallet): %s from your wallet to LAU %s (of %s). Give it, then sign in your wallet." % [
		Gift.amount_text(token, wei), lau, w], Color("#9fe8ff"))
	action.set_primary("Give %s" % Gift.amount_text(token, wei), true, _do_gift.bind(plan, data, token, wei, name))


func _do_gift(plan: Dictionary, data: String, token: String, wei: PackedInt64Array, name: String) -> void:
	if _busy:
		return
	_busy = true
	action.set_primary("Giving…", false, Callable())
	var label := String(plan["label"])
	var lau := String(plan["lau"])
	action.track(label)
	var res: Dictionary = await Wallet.send(label, String(plan["to"]), data)
	if not res["ok"]:
		_busy = false
		return
	var v := HoldingsMoves.verify_transfer(res["receipt"], String(plan["to"]), Session.wallet, lau, wei)
	if not v["ok"]:
		_busy = false
		Wallet.report_failure(label, "verify", "Mined in block %d, but: %s" % [res["block"], v["message"]])
		action.set_status("Mined in block %d, but the receipt does not show the gift: %s" % [res["block"], v["message"]], Color("#ff8fa0"))
		return
	var rb: Dictionary = await Chain.rpc.call_decoded(String(plan["to"]), "balanceOf(address)", [lau], ["uint256"], "", res["block"])
	_busy = false
	var now := Gift.amount_text(token, BigInt.from_hex(rb["values"][0])) if rb.get("ok", false) else "—"
	action.set_status("Given in block %d: %s to %s's LAU (the Transfer log checked in the receipt). Their LAU holds %s now." % [
		res["block"], Gift.amount_text(token, wei), name, now], Color("#64e3a8"))
	hud.ticker("🎁 GIFT · %s to %s · block %d" % [Gift.amount_text(token, wei), name, res["block"]], Color("#64e3a8"))
	var net := get_node_or_null("/root/Net")
	if net and net.get("activity") != null:
		net.activity.add_local({"k": "gift", "w": Session.wallet, "lau": lau, "to": name + "'s LAU",
			"amount": Gift.amount_text(token, wei), "block": int(res["block"])})
	if net and net.has_method("send_chat") and net.has_method("is_online") and net.is_online():
		net.send_chat(Gift.line(String(res["hash"])))  # free; every game that hears it reads the receipt itself
	Session.refresh()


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
	action.set_secondary("The till…", true, open_till)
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
	var divisor := "—"
	var rdv: Dictionary = await Chain.rpc.call_decoded(qing, "BouncerDivisor()", [], ["uint256"], "")
	if rdv.get("ok", false):
		divisor = BigInt.to_decimal(BigInt.from_hex(rdv["values"][0]))
	if not action.is_open():
		return
	action.set_body("You are a bouncer here (QING.bouncer read true, block %d).\n\nCover charge now: %s %s (a day's admission, paid in the room's asset %s). Bouncer divisor: %s (1/%s of the token's supply makes a holder a bouncer).\n\nType one of:  a whole number of %s (the cover; 0 opens the room)  ·  a LAU address (guest-listed for a day)  ·  remove 0x… (ends an admission)  ·  staff 0x… / unstaff 0x… (staff are bouncers)  ·  divisor N (1–65535).\nEach is simulated from your wallet, then signed; the chain is read back." % [
		bouncer_block, cover, sym, AccessGates.short(asset) if asset != "" else "—", divisor, divisor, sym])
	var input := action.set_input("12  ·  0x…  ·  remove 0x…  ·  staff 0x…  ·  unstaff 0x…  ·  divisor 32", "")
	var sb := _signer_blocker()
	action.set_status(sb)
	action.set_primary("Apply", sb == "", func(): _apply_venue(input.text, dec, sym))


func _apply_venue(text: String, dec: int, sym: String) -> void:
	var cmd := venue_command(text, dec)
	if cmd["kind"] == "":
		action.set_status(String(cmd["error"]), Color("#ffd27a"))
		return
	var arg := String(cmd["arg"])
	var t := _tname()
	match String(cmd["kind"]):
		"cover":
			await _venue_write("setCoverCharge(uint256)", [arg], "Set the cover at %s" % t, func(block: int) -> String:
				var r: Dictionary = await Chain.rpc.call_decoded(qing, "CoverCharge()", [], ["uint256"], "", block)
				return ("Cover charge now %s %s (block %d)." % [TokenFormat.wei_to_tokens(BigInt.from_hex(r["values"][0])), sym, block]) if r["ok"] else "Set; CoverCharge could not be re-read.")
		"guest":
			await _venue_write("setGuestlist(address)", [arg], "Guest-list at %s" % t, _admitted_line.bind(arg))
		"remove":
			await _venue_write("removeGuest(address)", [arg], "Remove a guest at %s" % t, _admitted_line.bind(arg))
		"staff", "unstaff":
			var on: bool = cmd["kind"] == "staff"
			await _venue_write("setStaff(address,bool)", [arg, on], ("Add staff at %s" if on else "Drop staff at %s") % t, func(block: int) -> String:
				# No Staff view on the QING: bouncer(address) read as that address says whether it is one now.
				var r: Dictionary = await Chain.rpc.call_decoded(qing, "bouncer(address)", [arg], ["uint256"], arg, block)
				return ("bouncer(%s) reads %s at block %d." % [AccessGates.short(arg), ("true" if not BigInt.is_zero(BigInt.from_hex(r["values"][0])) else "false") if r["ok"] else "—", block]))
		"divisor":
			await _venue_write("setBouncerDivisor(uint16)", [arg], "Set the bouncer divisor at %s" % t, func(block: int) -> String:
				var r: Dictionary = await Chain.rpc.call_decoded(qing, "BouncerDivisor()", [], ["uint256"], "", block)
				return ("BouncerDivisor reads %s at block %d." % [BigInt.to_decimal(BigInt.from_hex(r["values"][0])) if r["ok"] else "—", block]))


# --- WP 20.10: the till (Till, TillRead; LEARNINGS §126) -------------------------------------------------

## What the QING holds and who took what out, for everyone; Withdraw only where a simulate from your wallet passes.
func open_till() -> void:
	_open("THE TILL · %s" % _tname())
	action.set_secondary("Venue…", true, open_venue)
	action.set_body("Reading the till: this QING's Withdrawal logs, what it holds (balanceOf at one block), and whether your wallet may withdraw (a simulate from it; nothing is sent)…")
	var asset := String(state.asset.value) if state and state.asset.has_value() else String(territory.get("asset", ""))
	var w := Session.wallet
	var r: Dictionary = await TillRead.read(qing, asset, w, true)
	if not action.is_open() or Session.wallet != w:
		return
	_till_shown(r)


func _till_shown(r: Dictionary) -> void:
	action.set_body(Till.board_text(r, _tname()) + "\n\nHer contracts: QING.Withdraw(token, amount) moves it from the QING to the caller; only its owners may (CHO, the room token's owner and whom they add; its creator is staff, not an owner). Each withdrawal logs Withdrawal(Soul, Aura, Token, amount).")
	var why := Till.why_not(r, Session.wallet)
	if why != "":
		action.set_status(why, Color("#ffd27a") if bool(r.get("ok", false)) else Color("#ff8fa0"))
		return
	var may := Till.may_tokens(r)
	var names: Array = may.map(func(m): return "%s %s" % [TokenFormat.wei_to_tokens(BigInt.from_decimal(String(m["wei"])), Till.decimals_of(String(m["token"]), r.get("meta", {}))), m["name"]])
	var input := action.set_input("all  ·  12.5  ·  all %s" % String(may[0]["name"]).to_lower(), "")
	var sb := _signer_blocker()
	action.set_status(sb if sb != "" else "A simulate from your wallet passed for: %s (block %d). Type an amount (or \"all\")%s; it is simulated again, then signed; the receipt must carry the QING's Withdrawal." % [
		", ".join(names), int(r.get("block", -1)), "" if may.size() == 1 else " and the token's name"], Color("#64e3a8") if sb == "" else Color("#ffd27a"))
	action.set_primary("Withdraw", sb == "", func(): _withdraw(input.text, r))


func _withdraw(text: String, r: Dictionary) -> void:
	var p := Till.pick(text, r)
	if not bool(p.get("ok", false)):
		action.set_status(String(p["error"]), Color("#ffd27a"))
		return
	var token := String(p["token"])
	var bal := BigInt.zero()
	for h in r.get("holdings", []):
		if String(h["token"]) == token and h.get("wei") != null:
			bal = BigInt.from_decimal(String(h["wei"]))
	var plan := Till.plan(qing, token, String(p["text"]), Till.decimals_of(token, r.get("meta", {})), bal, String(p["name"]))
	if not bool(plan.get("ok", false)):
		action.set_status(String(plan["error"]), Color("#ffd27a"))
		return
	if _busy:
		return
	_busy = true
	action.set_primary("Working…", false, Callable())
	var data := Abi.encode_call(Till.SIG, plan["args"])
	var sim: Dictionary = await Wallet.simulate(qing, data, Session.wallet)
	if not sim.get("ok", false):
		_busy = false
		action.set_status("It would revert: %s" % String(Abi.revert_of(sim).get("message", "unknown")), Color("#ff8fa0"))
		return
	var label := String(plan["label"])
	action.track(label)
	var res: Dictionary = await Wallet.send(label, qing, data)
	_busy = false
	TillRead.forget(qing)
	if not res["ok"]:
		return
	var v := Till.verify(res.get("receipt", {}), qing, token, String(plan["wei"]), Session.wallet)
	var rb: Dictionary = await Chain.rpc.call_decoded(token, "balanceOf(address)", [qing], ["uint256"], "", int(res["block"]))
	var left := TokenFormat.wei_to_tokens(BigInt.from_hex(rb["values"][0]), Till.decimals_of(token, r.get("meta", {}))) if rb.get("ok", false) else "—"
	if bool(v["ok"]):
		action.set_status("Withdrawn in block %d: the QING's Withdrawal is in the receipt. The till now holds %s %s (block %d)." % [res["block"], left, p["name"], res["block"]], Color("#64e3a8"))
		hud.ticker("%s · block %d" % [label.to_upper(), res["block"]], Color("#64e3a8"))
	else:
		action.set_status("Mined in block %d, but %s. The till now holds %s %s." % [res["block"], v["why"], left, p["name"]], Color("#ff8fa0"))
	state.refresh()


func _admitted_line(block: int, lau: String) -> String:
	var r: Dictionary = await Chain.rpc.call_decoded(qing, "Admitted(address)", [lau], ["uint256"], "", block)
	return "Admitted(%s) reads %s at block %d." % [AccessGates.short(lau), ("true" if not BigInt.is_zero(BigInt.from_hex(r["values"][0])) else "false") if r["ok"] else "—", block]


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
		var rev := Abi.revert_of(sim)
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
