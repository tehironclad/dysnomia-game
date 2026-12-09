class_name MintTicket
extends RefCounted
## A play paid by MINTING, not by spending (LEARNINGS §115). Pure: no network.
##
## A ticket is the player's own call of AFFECTION.Upsilon(code, false), one of AFFECTION's own
## permissionless ops (LEARNINGS §1, §14): it runs AFFECTION's Faung through MATH and mints
## Prices.MINTED Ⓐ into AFFECTION's own reserve. The player pays gas only and keeps their Ⓐ; no
## token moves to the QING or to anyone. Measured with trace_call at block 28,260,7xx from a wallet
## that holds nothing: every uint64 tried (0, 1001, 2^63-1, 2^64-1) succeeds, 20,130 gas used, and
## AFFECTION's totalSupply (slot 2) rises by exactly 1e18.
##
## The uint64 says what the ticket bought, so the CHAIN says it (in the call's own calldata):
##   bits 48..63  MAGIC 0x5449 ("TI", version 1; the top bit stays 0)
##   bits 16..47  the QING's tag: its address's first 32 bits (the 8 hex digits after 0x)
##   bits  8..15  plays: 1 a single ticket, 2..99 a strip (TicketCode.MAX_PLAYS)
##   bits  0..7   item: TicketCode's items (fair games 1..7, any 8, rocket 9, arcade 10, golf 11…)
## The second argument is false (Upsilon's phi twist is the pub's drink, BarTab).
##
## Proof (check): the receipt read from the chain has status 1, from = the signer and to = AFFECTION;
## the transaction's input (read from the chain, attached as receipt["input"]) is Upsilon with a v1
## code naming this QING's tag. The mint itself (Transfer(0x0 → AFFECTION) in the receipt) is shown
## when present and never required: AFFECTION stops minting at its cap (1,111,111,111 Ⓐ), and the
## call still stands as the ticket then. Seeds are unchanged: play i of tx is TicketCode.seed_tx(tx, i).
## Older tickets (AFFECTION.transfer to the QING, TicketCode in the amount) still verify: of() reads both.

const OP := "Upsilon(uint64,bool)"
const SELECTOR := "0xdf4c7406"  ## Contracts.SELECTORS[OP]; tests/golden/selectors.json
const TRANSFER_SELECTOR := "0xa9059cbb"  ## transfer(address,uint256): the older tickets
const MAGIC := 0x5449
const ZERO_TOPIC := "0x0000000000000000000000000000000000000000000000000000000000000000"


## The QING's tag: the first 32 bits of its address (0 for an address that isn't one).
static func tag_of(qing: String) -> int:
	var h := Abi.strip0x(qing).to_lower()
	if h.length() != 40 or not h.is_valid_hex_number():
		return 0
	return h.left(8).hex_to_int()


## The uint64 code (fits a signed int: the top bit is 0).
static func encode(qing: String, item: int, plays: int = 1) -> int:
	assert(item >= 0 and item < 100 and plays >= 1 and plays <= TicketCode.MAX_PLAYS)
	return (MAGIC << 48) | (tag_of(qing) << 16) | (plays << 8) | item


## {ok, tag, item, plays, strip}: ok false when it isn't a v1 ticket code.
static func decode(code: int) -> Dictionary:
	var out := {"ok": false, "tag": 0, "item": -1, "plays": 0, "strip": false}
	if code < 0 or (code >> 48) != MAGIC:
		return out
	var item := code & 0xff
	var plays := (code >> 8) & 0xff
	if item >= 100 or plays < 1 or plays > TicketCode.MAX_PLAYS:
		return out
	return {"ok": true, "tag": (code >> 16) & 0xffffffff, "item": item, "plays": plays, "strip": plays > 1}


## The call to sign: AFFECTION.Upsilon(code, false).
static func calldata(qing: String, item: int, plays: int = 1) -> String:
	return Abi.encode_call(OP, [encode(qing, item, plays), false])


## The code in a transaction's input, -1 when the input isn't Upsilon(uint64, false-or-true) with
## a uint64 argument (the 32-byte word's upper 24 bytes must be zero) and a clean bool.
static func code_in(input: String) -> int:
	var s := input.strip_edges().to_lower()
	if not s.begins_with(SELECTOR) or s.length() != 10 + 128:
		return -1
	var w := s.substr(10, 64)
	var b := s.substr(74, 64)
	if not w.is_valid_hex_number() or w.left(48) != "0".repeat(48):
		return -1
	if b != "0".repeat(64) and b != "0".repeat(63) + "1":
		return -1
	var low := w.right(16)
	if "89abcdef".contains(low.left(1)):
		return -1  # above 2^63: never one of ours (MAGIC keeps the top bit 0)
	return low.hex_to_int()


## Did this receipt mint Ⓐ into AFFECTION's reserve (Transfer(0x0 → AFFECTION) from AFFECTION)? The amount, or null.
static func minted(receipt: Dictionary):
	var a := Contracts.AFFECTION.to_lower()
	for lg in receipt.get("logs", []):
		if String(lg.get("address", "")).to_lower() != a:
			continue
		var t: Array = lg.get("topics", [])
		if t.size() >= 3 and String(t[0]).to_lower() == Contracts.TOPIC_TRANSFER and String(t[1]).to_lower() == ZERO_TOPIC \
				and String(t[2]).to_lower().right(40) == Abi.strip0x(a):
			return BigInt.from_hex(String(lg.get("data", "0x0")))
	return null


## Is this receipt (with its input attached, or without) a mint-ticket call? Pure.
static func is_mint(receipt: Dictionary) -> bool:
	return String(receipt.get("input", "")).to_lower().begins_with(SELECTOR)


## A mint ticket's proof. {ok, why, item, plays, strip, block, minted (BigInt wei or null), kind "mint", mint true}.
static func check(receipt: Dictionary, signer: String, qing: String) -> Dictionary:
	var out := {"ok": false, "why": "", "kind": "mint", "mint": true}
	if receipt.is_empty():
		out["why"] = "no receipt for that ticket"
		return out
	if String(receipt.get("status", "")) != "0x1":
		out["why"] = "ticket transaction reverted"
		return out
	if String(receipt.get("to", "")).to_lower() != Contracts.AFFECTION:
		out["why"] = "the ticket's call did not go to AFFECTION"
		return out
	if Abi.strip0x(String(receipt.get("from", ""))).to_lower() != Abi.strip0x(signer).to_lower():
		out["why"] = "the ticket was minted by another wallet"
		return out
	if not receipt.has("input"):
		out["why"] = "the ticket's call could not be read: —"
		return out
	var code := code_in(String(receipt["input"]))
	var d := decode(code)
	if code < 0 or not d["ok"]:
		out["why"] = "not a ticket call (Upsilon with a ticket code)"
		return out
	if int(d["tag"]) != tag_of(qing):
		out["why"] = "a ticket for another QING"
		return out
	out.merge(d, true)
	out["ok"] = true
	out["block"] = String(receipt.get("blockNumber", "0x0")).hex_to_int()
	out["minted"] = minted(receipt)
	return out


## Either kind of ticket in one receipt, for this QING from this signer. Pure.
##   a mint ticket (check above), or
##   an older AFFECTION.transfer ticket: Transfer(signer → QING) whose amount TicketCode decodes.
## {ok, why, kind "mint"|"transfer", item, plays, strip, block, d (the decode; covers() takes it)}.
## A transfer ticket that paid below its price is ok here with d for Prices.covers to judge.
static func of(receipt: Dictionary, signer: String, qing: String) -> Dictionary:
	if receipt.is_empty():
		return {"ok": false, "why": "no receipt for that ticket"}
	if String(receipt.get("status", "0x1")) != "0x1":
		return {"ok": false, "why": "ticket transaction reverted"}
	if is_mint(receipt):
		var m := check(receipt, signer, qing)
		if m["ok"]:
			m["d"] = {"ok": true, "item": m["item"], "plays": m["plays"], "strip": m["strip"], "mint": true}
		return m
	var want_from := Abi.strip0x(signer).to_lower()
	var want_to := Abi.strip0x(qing).to_lower()
	for lg in receipt.get("logs", []):
		if String(lg.get("address", "")).to_lower() != Contracts.AFFECTION:
			continue
		var t: Array = lg.get("topics", [])
		if t.size() < 3 or String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if String(t[2]).to_lower().right(40) != want_to:
			continue
		if String(t[1]).to_lower().right(40) != want_from:
			return {"ok": false, "why": "the ticket was paid by another wallet"}
		var d := TicketCode.decode(BigInt.from_hex(String(lg.get("data", "0x0"))))
		return {"ok": true, "why": "", "kind": "transfer", "item": int(d["item"]), "plays": int(d["plays"]),
			"strip": bool(d["strip"]), "block": String(receipt.get("blockNumber", "0x0")).hex_to_int(), "d": d}
	if String(receipt.get("to", "")).to_lower() == Contracts.AFFECTION and not receipt.has("input"):
		return {"ok": false, "why": "the ticket's call could not be read: —"}
	return {"ok": false, "why": "the ticket paid nothing to this QING"}


## "a mint call (gas only) · +1 Ⓐ into AFFECTION's reserve" or "…the reserve was full" for a result's line.
static func minted_text(m) -> String:
	if m == null:
		return "no mint in its receipt (AFFECTION's cap?)"
	return "+%s %s into AFFECTION's reserve" % [TokenFormat.wei_to_tokens(m), Prices.SYMBOL]
