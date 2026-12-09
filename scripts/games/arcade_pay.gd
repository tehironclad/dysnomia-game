class_name ArcadePay
extends RefCounted
## Arcade credits and tickets. Since 2026-12-09 (LEARNINGS §115) a play is MINTED, not spent:
## buy() has the wallet call AFFECTION.Upsilon(code, false) (MintTicket), one of AFFECTION's own
## permissionless ops, which mints Prices.MINTED Ⓐ into AFFECTION's own reserve. The player pays gas
## only; no Ⓐ leaves the wallet and the QING receives nothing. The code (the call's uint64) names the
## item, the plays and this QING's tag, so the chain itself says what the ticket was for.
##
## The pipeline is the game's write rule: Wallet.send simulates the call from the wallet, has it
## signed, reads the receipt from the chain and reads the mined transaction back (it must equal the
## request: so its input IS the code asked for); MintTicket.check proves the ticket from that receipt
## + input; AFFECTION's reserve (balanceOf(AFFECTION)) is re-read at the receipt's block. Only then is
## the credit recorded (locally, keyed by the tx hash); starting a game spends it. A credit belongs to
## the QING its code names.
##
## Ticket strips (buy): one call buys several plays (Prices.STRIP_PLAYS, gas once); the ledger keeps one
## entry per call with the play indices spent; play i is seeded by TicketCode.seed_tx(tx, i).
## Older tickets (AFFECTION.transfer to the QING, TicketCode in the amount) stay valid everywhere
## (MintTicket.of); transfer_to_qing remains for payments by nature: a round for the house, a tip.

static var FEE_WEI: String = Prices.wei(Prices.PLAY)  ## one play (Prices: the price table)
const SYMBOL := Prices.SYMBOL  # AFFECTION.symbol() on chain
const LEDGER := "user://arcade_credits.cfg"
## What an arcade cabinet takes: a plain 1 Ⓐ credit (the old ones too) or an arcade strip's play.
const ARCADE_ITEMS := [TicketCode.GENERAL, TicketCode.ARCADE]


static func fee_text() -> String:
	return Prices.play_text()


static func fmt(wei: PackedInt64Array) -> String:
	return "%s %s" % [TokenFormat.wei_to_tokens(wei), SYMBOL]


## AFFECTION.balanceOf(holder) at `block` (default latest): {ok, balance, block} or {ok:false, error}.
static func read_balance(holder: String, block = "latest") -> Dictionary:
	var r: Dictionary = await Chain.rpc.call_decoded(Contracts.AFFECTION, "balanceOf(address)", [holder], ["uint256"], "", block)
	if not r["ok"]:
		return {"ok": false, "error": "AFFECTION.balanceOf could not be read"}
	return {"ok": true, "balance": BigInt.coerce(r["values"][0]), "block": block}


## Finds AFFECTION's Transfer(from → to, value ≥ FEE) in a receipt read from
## the chain. {ok, value} or {ok:false, message}. Pure: no network.
static func verify_receipt(receipt: Dictionary, from: String, to: String, fee_wei: String = FEE_WEI) -> Dictionary:
	var want_from := Abi.strip0x(from).to_lower()
	var want_to := Abi.strip0x(to).to_lower()
	for lg in receipt.get("logs", []):
		if String(lg.get("address", "")).to_lower() != Contracts.AFFECTION:
			continue
		var topics: Array = lg.get("topics", [])
		if topics.size() < 3 or String(topics[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if String(topics[1]).to_lower().right(40) != want_from or String(topics[2]).to_lower().right(40) != want_to:
			continue
		var value := BigInt.from_hex(String(lg.get("data", "0x0")))
		if BigInt.cmp(value, BigInt.from_decimal(fee_wei)) < 0:
			return {"ok": false, "message": "The transfer moved only %s; this costs %s." % [fmt(value), fmt(BigInt.from_decimal(fee_wei))]}
		return {"ok": true, "value": value}
	return {"ok": false, "message": "The receipt has no AFFECTION Transfer from the wallet to the QING."}


## Mints one credit at `qing` (buy GENERAL 1). {ok, hash, block, reserve, …} or the failure from
## Wallet.send / verification ({ok:false, stage, message}).
static func pay(qing: String, place_name: String) -> Dictionary:
	return await buy(qing, "A play at %s (%s)" % [place_name, fee_text()], TicketCode.GENERAL, 1)


## Buys `plays` plays of `item` (TicketCode) at `qing` by minting: mint() (simulate → sign → receipt →
## the mined call read back → MintTicket.check → AFFECTION's reserve re-read), then the ledger gets one
## entry with `plays` plays. {ok, hash, block, from, reserve, minted, ticket: {tx, block, item, plays}}
## or {ok:false, stage, message}.
static func buy(qing: String, label: String, item: int, plays: int = 1) -> Dictionary:
	var r := await mint(qing, label, item, plays)
	if not r["ok"]:
		if String(r.get("stage", "")) in ["receipt", "verify"]:  # signed and sent: the Ledger re-reads it (recover)
			r["message"] = String(r.get("message", "")) + " If it was mined, the game counts it by itself once the chain answers; or type /ticket with its hash."
		return r
	add_credit(r["from"], qing.to_lower(), r["hash"], r["block"], item, plays)
	r["ticket"] = {"tx": r["hash"], "block": r["block"], "item": item, "plays": plays}
	print("[Pay] %s · %s recorded (%s)" % [label, describe(item, plays), r["hash"]])
	return r


## A mint ticket without a credit (a ride: it is used at once). The same write rule as buy().
## {ok, from, hash, block, reserve (AFFECTION's own balance at that block, null if unread), minted
## (BigInt or null), qing_balance: null (the QING receives nothing)} or {ok:false, stage, message}.
static func mint(qing: String, label: String, item: int, plays: int = 1) -> Dictionary:
	qing = qing.to_lower()
	var wallet := Wallet.address
	var data := MintTicket.calldata(qing, item, plays)
	print("[Pay] %s · AFFECTION.Upsilon(%d, false) from %s" % [label, MintTicket.encode(qing, item, plays), wallet if wallet != "" else "(no wallet)"])
	var res: Dictionary = await Wallet.send(label, Contracts.AFFECTION, data)
	if not res["ok"]:
		return res
	# Wallet.send read the mined transaction back and it equals the request: its input is `data`.
	var rc: Dictionary = (res["receipt"] as Dictionary).duplicate()
	rc["input"] = data
	var v := MintTicket.check(rc, wallet, qing)
	if not v["ok"] or int(v["item"]) != item or int(v["plays"]) != plays:
		return Wallet.report_failure(label, "verify", "Mined in block %d, but it is not %s: %s" % [res["block"], describe(item, plays),
			String(v.get("why", "")) if not v["ok"] else "its code says otherwise"])
	var after := await read_balance(Contracts.AFFECTION, res["block"])
	print("[Pay] %s · minted and verified in block %d (%s; %s)" % [label, res["block"], res["hash"], MintTicket.minted_text(v["minted"])])
	return {"ok": true, "from": wallet, "hash": res["hash"], "block": res["block"], "reserve": after.get("balance", null),
		"minted": v["minted"], "qing_balance": null, "mint": true}


## The fair tickets in this computer's ledger for `wallet` at any of `qings` (address → anything): the oldest
## as {tx, block, qing, item, source}; {} when none. Each was proven from its receipt when bought (MintTicket);
## the call stands on the chain for anyone to read (MoveLog: a mint leaves no Transfer to search for).
static func first_fair(wallet: String, qings: Dictionary) -> Dictionary:
	var best := {}
	if wallet == "":
		return best
	var c := _load()
	var prefix := wallet.to_lower() + "@"
	for k in (c.get_section_keys("credits") if c.has_section("credits") else PackedStringArray()):
		if not String(k).begins_with(prefix):
			continue
		var q := String(k).substr(prefix.length())
		if not qings.has(q):
			continue
		for e in c.get_value("credits", k, []):
			if not TicketCode.is_fair(_item(e)):
				continue
			if best.is_empty() or int(e.get("block", 0)) < int(best["block"]):
				best = {"tx": String(e["tx"]), "block": int(e.get("block", 0)), "qing": q, "item": _item(e), "source": "this computer's receipt"}
	return best


## The fair game codes (1..7) of single and per-game tickets in this computer's ledger at `qing`: FairProgress's rule (c).
static func fair_codes(wallet: String, qing: String) -> Array:
	var out: Array = []
	if wallet == "":
		return out
	for e in _load().get_value("credits", _key(wallet, qing), []):
		var k := _item(e)
		if k >= 1 and k <= 7 and not out.has(k):
			out.append(k)
	out.sort()
	return out


## "a strip of 10 plays of any fair game" / "one play of the Upsilon Rocket"
static func describe(item: int, plays: int) -> String:
	return ("a strip of %d plays of %s" % [plays, TicketCode.item_text(item)]) if plays > 1 else "one play of %s" % TicketCode.item_text(item)


## FEE Ⓐ from the connected wallet to `qing`, through the write rule: Wallet.send
## (simulate → sign → receipt from the chain), then AFFECTION's own Transfer log
## found in that receipt, then the QING's balance re-read at the receipt's block.
## {ok, from, hash, block, qing_balance (null if the re-read failed)} or
## {ok:false, stage, message}. Sunny's "round for the house" uses it without a credit.
## `fee_wei` defaults to FEE_WEI; the fair's tickets add their game's code in the last wei
## (FairProgress.fee_wei), so the transfer itself says which stall it paid for.
## The same pipeline to any address (a tip to a player's wallet, VenueActions): the payee is the
## caller's, read from the chain, never from chat or the server.
static func transfer_to(to: String, label: String, fee_wei: String = FEE_WEI) -> Dictionary:
	return await transfer_to_qing(to, label, fee_wei)


static func transfer_to_qing(qing: String, label: String, fee_wei: String = FEE_WEI) -> Dictionary:
	qing = qing.to_lower()
	var wallet := Wallet.address
	print("[Pay] %s · AFFECTION.transfer(%s, %s wei) from %s" % [label, qing, fee_wei, wallet if wallet != "" else "(no wallet)"])
	var funds := await ensure_funds(fee_wei, label)
	if not funds["ok"]:
		return funds
	var data := Abi.encode_call("transfer(address,uint256)", [qing, fee_wei])
	var res: Dictionary = await Wallet.send(label, Contracts.AFFECTION, data)
	if not res["ok"]:
		return res
	var v := verify_receipt(res["receipt"], wallet, qing, fee_wei)
	if not v["ok"]:
		return Wallet.report_failure(label, "verify", "Mined in block %d, but: %s" % [res["block"], v["message"]])
	var after := await read_balance(qing, res["block"])
	print("[Pay] %s · paid and verified: %s wei in block %d (%s)" % [label, BigInt.to_decimal(v["value"]), res["block"], res["hash"]])
	return {"ok": true, "from": wallet, "hash": res["hash"], "block": res["block"], "qing_balance": after.get("balance", null), "value": v["value"]}


const TOPUP_WEI := "10000000000000000000"  # moved from the LAU when the wallet is short: 10 plays


## The wallet must hold the fee itself (AFFECTION.transfer spends msg.sender's
## balance; ERC20InsufficientBalance otherwise). Many players keep their Ⓐ on
## their LAU, so when the wallet is short and the session's LAU holds enough,
## this moves up to TOPUP_WEI with LAU.Withdraw(AFFECTION, amount) (the LAU's
## owner only; the LAU transfers to its owner) through the same write rule, and
## checks AFFECTION's Transfer(LAU → wallet) in the receipt. {ok} or {ok:false, stage:"funds", message}.
static func ensure_funds(fee_wei: String = FEE_WEI, label: String = "Payment") -> Dictionary:
	var wallet := Wallet.address
	if wallet == "":
		return {"ok": true}  # Wallet.send reports the missing wallet
	var fee := BigInt.from_decimal(fee_wei)
	var wb := await read_balance(wallet)
	if not wb["ok"]:
		print("[Pay] %s · the wallet's balance could not be read; the simulation decides" % label)
		return {"ok": true}  # can't tell: the simulation decides
	if BigInt.cmp(wb["balance"], fee) >= 0:
		return {"ok": true}
	var ps = Session.player
	var lau: String = ps.lau if ps != null and ps.has_lau() else ""
	if lau == "":
		return Wallet.report_failure(label, "funds", "This wallet holds %s and has no LAU to draw from; this costs %s." % [fmt(wb["balance"]), fmt(fee)])
	var lb := await read_balance(lau)
	var need := BigInt.sub(fee, wb["balance"])
	if not lb["ok"]:
		return Wallet.report_failure(label, "funds", "This wallet holds %s; your LAU's balance could not be read. This costs %s." % [fmt(wb["balance"]), fmt(fee)])
	if BigInt.cmp(lb["balance"], need) < 0:
		return Wallet.report_failure(label, "funds", "This wallet holds %s and your LAU %s holds %s; this costs %s." % [
			fmt(wb["balance"]), _lau_label(ps), fmt(lb["balance"]), fmt(fee)])
	print("[Pay] %s · the wallet holds %s; moving some from the LAU first" % [label, fmt(wb["balance"])])
	var amount := BigInt.from_decimal(TOPUP_WEI)
	if BigInt.cmp(lb["balance"], amount) < 0:
		amount = lb["balance"]
	if BigInt.cmp(amount, need) < 0:
		amount = need
	var data := Abi.encode_call("Withdraw(address,uint256)", [Contracts.AFFECTION, BigInt.to_decimal(amount)])
	var res: Dictionary = await Wallet.send("Move %s from your LAU %s to this wallet (for %s plays)" % [fmt(amount), _lau_label(ps), fee_text()], lau, data)
	if not res["ok"]:
		res["stage"] = "funds · " + String(res.get("stage", ""))
		return res
	var v := verify_receipt(res["receipt"], lau, wallet, BigInt.to_decimal(amount))
	if not v["ok"]:
		return Wallet.report_failure(label, "funds", "Withdraw mined in block %d, but: %s" % [res["block"], v["message"]])
	return {"ok": true, "moved": amount, "block": res["block"]}


static func _lau_label(ps) -> String:
	var n := String(ps.lau_name) if ps != null else ""
	return n if n != "" else ArcadeScores.short(String(ps.lau)) if ps != null else ""


# --- The local credit ledger (one entry per verified payment) ---------------
# An entry: {tx, block, item, plays, spent: [play indices]}. Entries written before strips are
# {tx, block, used: bool}: one GENERAL play (index -1), spent when used.

static func _load() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(LEDGER)
	return c


static func _key(wallet: String, qing: String) -> String:
	return "%s@%s" % [wallet.to_lower(), qing.to_lower()]


static func _item(e: Dictionary) -> int:
	return int(e.get("item", TicketCode.GENERAL))


static func _plays(e: Dictionary) -> int:
	return maxi(1, int(e.get("plays", 1)))


## The play indices spent ([-1] for a spent single ticket).
static func _spent(e: Dictionary) -> Array:
	if e.has("spent"):
		return Array(e["spent"])
	return [-1] if e.get("used", false) else []


static func _left(e: Dictionary) -> int:
	return _plays(e) - _spent(e).size()


## The next unspent play index of an entry: -1 for a single ticket, else 0..plays-1; -2 if none.
static func _next_index(e: Dictionary) -> int:
	var spent := _spent(e)
	if _plays(e) <= 1:
		return -2 if spent.has(-1) else -1
	for i in _plays(e):
		if not spent.has(i):
			return i
	return -2


static func add_credit(wallet: String, qing: String, tx: String, block: int, item: int = TicketCode.GENERAL, plays: int = 1) -> void:
	var c := _load()
	var list: Array = c.get_value("credits", _key(wallet, qing), [])
	for e in list:
		if String(e["tx"]) == tx:
			return
	list.append({"tx": tx, "block": block, "item": item, "plays": plays, "spent": []})
	c.set_value("credits", _key(wallet, qing), list)
	c.save(LEDGER)


## Unspent plays at this QING for this wallet, of these items (default: what a cabinet takes).
static func credits(wallet: String, qing: String, items: Array = ARCADE_ITEMS) -> int:
	if wallet == "":
		return 0
	var n := 0
	for e in _load().get_value("credits", _key(wallet, qing), []):
		if items.has(_item(e)):
			n += maxi(0, _left(e))
	return n


## The entries of these items with plays left, oldest first: [{tx, block, item, plays, left, next}].
static func strips(wallet: String, qing: String, items: Array = ARCADE_ITEMS) -> Array:
	var out: Array = []
	if wallet == "":
		return out
	for e in _load().get_value("credits", _key(wallet, qing), []):
		if items.has(_item(e)) and _left(e) > 0:
			out.append({"tx": String(e["tx"]), "block": int(e.get("block", 0)), "item": _item(e), "plays": _plays(e),
				"left": _left(e), "next": _next_index(e)})
	return out


## Spends one play: the oldest unspent of these items, or (tx given) that transfer's next play.
## {tx, block, item, plays, index (-1 = a single ticket), seed_tx, left (after)} or {} if none.
static func use_credit(wallet: String, qing: String, items: Array = ARCADE_ITEMS, tx: String = "") -> Dictionary:
	var c := _load()
	var list: Array = c.get_value("credits", _key(wallet, qing), [])
	for e in list:
		if tx != "" and String(e["tx"]) != tx:
			continue
		if tx == "" and not items.has(_item(e)):
			continue
		var idx := _next_index(e)
		if idx == -2:
			continue
		var spent := _spent(e)
		spent.append(idx)
		e["spent"] = spent
		e.erase("used")
		if not e.has("plays"):
			e["plays"] = 1
			e["item"] = TicketCode.GENERAL
		c.set_value("credits", _key(wallet, qing), list)
		c.save(LEDGER)
		return {"tx": String(e["tx"]), "block": int(e.get("block", 0)), "item": _item(e), "plays": _plays(e),
			"index": idx, "seed_tx": TicketCode.seed_tx(String(e["tx"]), idx), "left": _left(e)}
	return {}


## A strip found on the chain (FairProgress: Transfer logs wallet → QING), bought on any computer:
## added here if missing. Then every play the room shows posted (a 🎪 line naming tx#index) is
## marked spent, so the plays left are derivable from the chain, not only from this computer.
static func sync_strip(wallet: String, qing: String, tx: String, block: int, item: int, plays: int, posted: Array) -> void:
	add_credit(wallet, qing, tx, block, item, plays)
	var c := _load()
	var list: Array = c.get_value("credits", _key(wallet, qing), [])
	var changed := false
	for e in list:
		if String(e["tx"]) != tx:
			continue
		var spent := _spent(e)
		for i in posted:
			if int(i) >= 0 and int(i) < _plays(e) and not spent.has(int(i)):
				spent.append(int(i))
				changed = true
		e["spent"] = spent
	if changed:
		c.set_value("credits", _key(wallet, qing), list)
		c.save(LEDGER)


## The seed hex of a credit from use_credit (older callers' credits: the tx itself).
static func seed_tx(credit: Dictionary) -> String:
	return String(credit.get("seed_tx", credit.get("tx", "")))


# --- Tickets that must never be lost (2026-12-09) ---------------------------------------------------
# A ticket is a call that stands on the chain. If the game could not finish checking it when it was
# minted (a slow node, the read-back failing, the game closed while waiting), the play is still owed.
# Every hash this machine signed is in the Ledger's book; recover() re-reads each one not yet credited
# or ruled out, proves it with MintTicket (the receipt + the call's input, from this wallet, a ticket
# code), finds the QING its tag names and records the credit. claim() does the same for a hash the
# player gives (a ticket minted on another computer, or found in their wallet's activity). Nothing is
# credited without its receipt; a read that fails leaves the hash to be tried again.

const CHECKED := "checked"  ## section: hashes read and found not to be tickets of this wallet (never re-read)
const CHECKED_KEEP := 200


## Pure: the QING whose tag is `tag` among `addresses`; `hint` wins when it matches; "" when none or
## when two QINGs share the tag and the hint is neither.
static func qing_of_tag(tag: int, addresses: Array, hint: String = "") -> String:
	if tag <= 0:
		return ""
	if hint != "" and MintTicket.tag_of(hint) == tag:
		return hint.to_lower()
	var found := ""
	for a in addresses:
		var s := String(a).to_lower()
		if MintTicket.tag_of(s) != tag:
			continue
		if found != "" and found != s:
			return ""  # two QINGs share the tag: only the hint could say which
		found = s
	return found


## Pure: is `tx` already in this computer's ledger for `wallet` (at any QING)?
static func has_ticket(wallet: String, tx: String) -> bool:
	if wallet == "" or tx == "":
		return false
	var c := _load()
	var prefix := wallet.to_lower() + "@"
	var h := tx.to_lower()
	for k in (c.get_section_keys("credits") if c.has_section("credits") else PackedStringArray()):
		if not String(k).begins_with(prefix):
			continue
		for e in c.get_value("credits", k, []):
			if String(e.get("tx", "")).to_lower() == h:
				return true
	return false


static func was_checked(tx: String) -> bool:
	return _load().get_value(CHECKED, "hashes", []).has(tx.to_lower())


static func _mark_checked(tx: String) -> void:
	var c := _load()
	var list: Array = c.get_value(CHECKED, "hashes", [])
	if list.has(tx.to_lower()):
		return
	list.append(tx.to_lower())
	c.set_value(CHECKED, "hashes", list.slice(maxi(0, list.size() - CHECKED_KEEP)))
	c.save(LEDGER)


## Pure: what a proven ticket receipt credits. `rc` is the receipt with the call's input attached
## (FairBoard.ticket_receipt), `wallet` the player's, `addresses` the QINGs known (Registry), `hint`
## the QING the player stands in. {ok, qing, item, plays, block} or {ok:false, final, why}: final = the
## receipt says it is no ticket of this wallet (never read again); else a read to try again.
static func ticket_of(rc, wallet: String, addresses: Array, hint: String = "") -> Dictionary:
	if not (rc is Dictionary) or (rc as Dictionary).is_empty():
		return {"ok": false, "final": false, "why": "no receipt yet: not mined, or the node did not answer (—)"}
	var r: Dictionary = rc
	if String(r.get("to", "")).to_lower() != Contracts.AFFECTION:
		return {"ok": false, "final": true, "why": "not a call to AFFECTION, so not a ticket"}
	if Abi.strip0x(String(r.get("from", ""))).to_lower() != Abi.strip0x(wallet).to_lower():
		return {"ok": false, "final": true, "why": "minted by another wallet (%s)" % ArcadeScores.short(String(r.get("from", "")))}
	if String(r.get("status", "")) != "0x1":
		return {"ok": false, "final": true, "why": "the transaction reverted: no ticket"}
	if not MintTicket.is_mint(r):
		if not r.has("input"):
			return {"ok": false, "final": false, "why": "its call could not be read back (—)"}
		if hint != "":  # an older transfer ticket pays the QING itself: only the QING here can be asked
			var old := MintTicket.of(r, wallet, hint)
			if old["ok"]:
				return {"ok": true, "qing": hint.to_lower(), "item": int(old["item"]), "plays": int(old["plays"]), "block": int(old["block"])}
		return {"ok": false, "final": true, "why": "not a ticket call (AFFECTION.Upsilon with a ticket code)"}
	var d := MintTicket.decode(MintTicket.code_in(String(r["input"])))
	if not d["ok"]:
		return {"ok": false, "final": true, "why": "an Upsilon call without a ticket code"}
	var q := qing_of_tag(int(d["tag"]), addresses, hint)
	if q == "":
		return {"ok": false, "final": false, "why": "a ticket for a QING this game does not know yet (tag %08x)" % int(d["tag"])}
	var v := MintTicket.check(r, wallet, q)
	if not v["ok"]:
		return {"ok": false, "final": true, "why": String(v["why"])}
	return {"ok": true, "qing": q, "item": int(v["item"]), "plays": int(v["plays"]), "block": int(v["block"])}


## The QINGs the game knows (the Registry autoload), for tags.
static func _known_qings() -> Array:
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry") if Engine.get_main_loop() is SceneTree else null
	var out: Array = []
	if reg != null:
		for t in reg.all():
			out.append(String(t.get("address", "")).to_lower())
	return out


## Reads `tx` from the chain and records its ticket for `wallet` if it is one. `hint` = the QING here.
## {ok, qing, item, plays, block, tx, already} or {ok:false, final, why}.
static func claim(tx: String, wallet: String, hint: String = "") -> Dictionary:
	var h := tx.strip_edges().to_lower()
	if not Wallet.is_tx_hash(h):
		return {"ok": false, "final": true, "why": "that is not a transaction hash (0x + 64 hex)"}
	if wallet == "":
		return {"ok": false, "final": false, "why": "no wallet connected: a ticket belongs to the wallet that minted it"}
	if has_ticket(wallet, h):
		return {"ok": true, "already": true, "tx": h, "why": "already in your tickets on this computer"}
	var got: Dictionary = await FairBoard.ticket_receipt(h)
	if not got.get("ok", false):
		return {"ok": false, "final": false, "why": "the chain could not be read just now (—); try again"}
	var t := ticket_of(got.get("result", null), wallet, _known_qings(), hint)
	if not t["ok"]:
		if bool(t.get("final", false)):
			_mark_checked(h)
		return t
	add_credit(wallet, String(t["qing"]), h, int(t["block"]), int(t["item"]), int(t["plays"]))
	t["tx"] = h
	t["already"] = false
	print("[Pay] ticket %s claimed from the chain: %s at %s, block %d" % [h, describe(int(t["item"]), int(t["plays"])), t["qing"], int(t["block"])])
	return t


## Every hash in `hashes` not yet credited nor ruled out, claimed in turn. Returns the tickets newly
## recorded ([{tx, qing, item, plays, block}]).
static func recover(wallet: String, hashes: Array, hint: String = "") -> Array:
	var found: Array = []
	for x in hashes:
		var h := String(x).to_lower()
		if not Wallet.is_tx_hash(h) or has_ticket(wallet, h) or was_checked(h):
			continue
		var t := await claim(h, wallet, hint)
		if t.get("ok", false) and not bool(t.get("already", false)):
			found.append(t)
	return found
