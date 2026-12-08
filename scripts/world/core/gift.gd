class_name Gift
extends RefCounted
## A gift for a friend (WP 15.12, LEARNINGS §93, docs/SECURITY_AUDIT.md "Gifts"): an exact amount of AFFECTION or
## Fornax from your wallet to another player's LAU. Pure rules; `VenueActions.open_gift` runs the write.
## - The payee is a WALLET from the chain's board (a tower here: YUE.Bar over known players, each YUE confirmed by
##   CHAN.Yan); its LAU is read from the chain (CHO.GetUserTokenAddress) at a block. Never an address from chat, the
##   game server or the site; never typed.
## - The token is one of two constants; the amount is typed, parsed exactly (no floats), > 0 and ≤ Prices.GIFT_MAX.
## - The write is one ERC-20 `transfer(LAU, amount)` from the wallet: simulated, signed, the mined transaction read
##   back by Wallet.send, then the token's Transfer(wallet → LAU, amount) log in the receipt, then the LAU re-read.
## - The announcement is a free server line "🎁 gift <tx>". It carries no number and no name: every game that hears it
##   reads the receipt and shows only what the receipt proves (`proof`), from the speaker's verified wallet only.

const TOKENS := {
	"affection": {"address": Contracts.AFFECTION, "name": "AFFECTION", "unit": "Ⓐ"},
	"fornax": {"address": Contracts.FORNAX, "name": "Fornax", "unit": "Fornax"},
}
const DECIMALS := 18
const LINE_HEAD := "🎁 gift "
const FRESH_BLOCKS := 360  ## an announcement counts only for a gift mined this recently (~1 h of 10 s blocks)
## Words that name a token in the typed line (the amount first: "25", "25 a", "2.5 fornax").
const WORDS := {"": "affection", "a": "affection", "ⓐ": "affection", "affection": "affection", "aff": "affection",
	"f": "fornax", "fornax": "fornax"}


## The largest gift, in wei.
static func max_wei() -> PackedInt64Array:
	return BigInt.mul_small(BigInt.from_decimal(Prices.UNIT_WEI), Prices.GIFT_MAX)


## A typed line → {token, wei} or {why}. Never a float: digits only, at most 18 decimals.
static func parse(text: String) -> Dictionary:
	var parts := text.strip_edges().to_lower().split(" ", false)
	if parts.is_empty():
		return {"why": "Type an amount: 25 (Ⓐ) or 2.5 fornax."}
	if parts.size() > 2:
		return {"why": "One amount and one token: 25, 25 Ⓐ or 2.5 fornax."}
	var word: String = parts[1] if parts.size() == 2 else ""
	if not WORDS.has(word):
		return {"why": "Gifts are AFFECTION (Ⓐ) or Fornax only."}
	var num: String = parts[0]
	if num == "all" or num == "everything":
		return {"why": "Type the exact amount: a gift never takes \"all\"."}
	for c in num:
		if not "0123456789.".contains(c):
			return {"why": "\"%s\" is not an amount: digits and one point only." % num}
	var big := BigInt.mul_small(max_wei(), 1000000)  # parse first, then bound: a clear reason for each
	var wei := HoldingsMoves.amount_wei(num, DECIMALS, big)
	if wei.is_empty() or BigInt.is_zero(wei):
		return {"why": "\"%s\" is not an amount: digits, one point, at most 18 decimals, more than 0." % num}
	if BigInt.cmp(wei, max_wei()) > 0:
		return {"why": "At most %d in one gift; for more, use your wallet itself." % Prices.GIFT_MAX}
	return {"token": String(WORDS[word]), "wei": wei}


static func zero_address(a: String) -> bool:
	return Abi.strip0x(a).replace("0", "") == ""


## The write: {ok, to (the token), sig, args, label, lau} or {ok: false, why}. `payee_lau` must come from
## CHO.GetUserTokenAddress(payee) read on the chain; `my_lau` is the sender's own (a gift to yourself is a move).
static func plan(token: String, wei: PackedInt64Array, sender: String, payee: String, payee_lau: String, my_lau: String) -> Dictionary:
	if not TOKENS.has(token):
		return {"ok": false, "why": "Gifts are AFFECTION (Ⓐ) or Fornax only."}
	if wei.is_empty() or BigInt.is_zero(wei) or BigInt.cmp(wei, max_wei()) > 0:
		return {"ok": false, "why": "The amount must be more than 0 and at most %d." % Prices.GIFT_MAX}
	var s := NetProto.clean_wallet(sender)
	var p := NetProto.clean_wallet(payee)
	var lau := NetProto.clean_wallet(payee_lau)
	if s == "":
		return {"ok": false, "why": "Connect a wallet first."}
	if p == "" or p == s:
		return {"ok": false, "why": "A gift goes to another player."}
	if lau == "" or zero_address(lau):
		return {"ok": false, "why": "This player has no LAU (read on the chain): a gift goes to a LAU."}
	if lau == NetProto.clean_wallet(my_lau) or lau == s:
		return {"ok": false, "why": "That is your own LAU: \"Where to keep it\" moves your tokens."}
	var tk: Dictionary = TOKENS[token]
	return {"ok": true, "to": String(tk["address"]), "sig": "transfer(address,uint256)", "args": [lau, BigInt.to_decimal(wei)],
		"lau": lau, "label": "Gift %s %s to %s's LAU" % [TokenFormat.wei_to_tokens(wei), String(tk["unit"]), NetProto.short_wallet(p)]}


## The free server line that announces a gift: the transaction hash and nothing else.
static func line(tx: String) -> String:
	return LINE_HEAD + tx.to_lower()


## The hash in a "🎁 gift 0x…" line, or "".
static func parse_line(text: String) -> String:
	var t := text.strip_edges()
	if not t.begins_with(LINE_HEAD):
		return ""
	var h := t.substr(LINE_HEAD.length()).strip_edges().to_lower()
	if h.length() != 66 or not h.begins_with("0x"):
		return ""
	for c in h.substr(2):
		if not "0123456789abcdef".contains(c):
			return ""
	return h


## What a receipt proves about a gift announced by `speaker` (the server-verified wallet that said the line):
## {ok, token, from, to, wei, block} for a successful transaction FROM the speaker with a gift token's
## Transfer(speaker → to) log, mined within FRESH_BLOCKS of `head` (-1: not checked); {ok: false} otherwise.
## Nothing from the line's text is used but the hash.
static func proof(receipt: Dictionary, tx: String, speaker: String, head: int = -1) -> Dictionary:
	var sp := NetProto.clean_wallet(speaker)
	if sp == "" or receipt.is_empty():
		return {"ok": false}
	if String(receipt.get("transactionHash", "")).to_lower() != tx.to_lower():
		return {"ok": false}
	if String(receipt.get("status", "")).to_lower() not in ["0x1", "1"]:
		return {"ok": false}
	if NetProto.clean_wallet(String(receipt.get("from", ""))) != sp:
		return {"ok": false}  # someone else's transaction: not this speaker's gift
	for lg in receipt.get("logs", []):
		var addr := String(lg.get("address", "")).to_lower()
		var token := ""
		for k in TOKENS:
			if String(TOKENS[k]["address"]) == addr:
				token = k
		var topics: Array = lg.get("topics", [])
		if token == "" or topics.size() < 3 or String(topics[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if String(topics[1]).to_lower().right(40) != Abi.strip0x(sp):
			continue
		var wei := BigInt.from_hex(String(lg.get("data", "0x0")))
		if BigInt.is_zero(wei):
			continue
		var block_hex := String(receipt.get("blockNumber", "0x0"))
		var block := block_hex.hex_to_int() if block_hex.begins_with("0x") else int(block_hex)
		if head >= 0 and (block <= 0 or head - block > FRESH_BLOCKS):
			return {"ok": false, "stale": true}  # an old gift announced again is not news
		return {"ok": true, "token": token, "from": sp, "to": "0x" + String(topics[2]).to_lower().right(40), "wei": wei, "block": block}
	return {"ok": false}


## How a recipient is named in a line: always its address, with the name its Username() reads when there is one (a
## contract can answer Username() with any name: the address keeps a look-alike from passing as someone's LAU).
static func recipient_text(lau: String, username: String, mine: bool) -> String:
	if mine:
		return "your LAU"
	var u := NetProto.clean_text(username, NetProto.NAME_MAX_CHARS)
	return ("%s's LAU (%s)" % [u, NetProto.short_wallet(lau)]) if u != "" else ("LAU %s" % NetProto.short_wallet(lau))


## "25 Ⓐ" / "2.5 Fornax".
static func amount_text(token: String, wei: PackedInt64Array) -> String:
	return "%s %s" % [TokenFormat.wei_to_tokens(wei), String(TOKENS.get(token, {}).get("unit", ""))]


# --- WP 16.2: a gift to you -------------------------------------------------------------------------

## The gift tokens' addresses (one eth_getLogs covers both).
static func token_addresses() -> Array:
	var out: Array = []
	for k in TOKENS:
		out.append(String(TOKENS[k]["address"]).to_lower())
	return out


## eth_getLogs topics for every Transfer TO `lau` (`incoming` keeps the gifts).
static func topics_to(lau: String) -> Array:
	return [Contracts.TOPIC_TRANSFER, null, "0x" + Abi.strip0x(lau).to_lower().lpad(64, "0")]


## Raw Transfer logs → the gifts to `lau`: a gift token's Transfer to the LAU, amount > 0, from anyone but you (your
## wallet: your own wallet → LAU moves; the LAU itself) and the zero address (a mint is nobody's gift). Chain order,
## each log once: [{token, from, wei (decimal), block, tx, key}]. Then `from_people` drops contracts (AwayRead.people_only),
## and the chain names each giver (CHO, Username).
static func incoming(logs: Array, lau: String, wallet: String) -> Array:
	var me := NetProto.clean_wallet(wallet)
	var to := NetProto.clean_wallet(lau)
	var out: Array = []
	if to == "":
		return out
	var seen := {}
	for lg in logs:
		var addr := String(lg.get("address", "")).to_lower()
		var token := ""
		for k in TOKENS:
			if String(TOKENS[k]["address"]).to_lower() == addr:
				token = k
		var topics: Array = lg.get("topics", [])
		if token == "" or topics.size() < 3 or String(topics[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if "0x" + String(topics[2]).to_lower().right(40) != to:
			continue
		var from := "0x" + String(topics[1]).to_lower().right(40)
		if from == me or from == to or zero_address(from):
			continue
		var wei := BigInt.from_hex(String(lg.get("data", "0x0")))
		if BigInt.is_zero(wei):
			continue
		var key := LogScanner.log_key(lg)
		if seen.has(key):
			continue
		seen[key] = true
		var bh := String(lg.get("blockNumber", "0x0"))
		out.append({"token": token, "from": from, "wei": BigInt.to_decimal(wei), "block": bh.hex_to_int() if bh.begins_with("0x") else int(bh),
			"tx": String(lg.get("transactionHash", "")).to_lower(), "key": key})
	return out


## A sender's eth_getCode → whether it is a person's wallet: no code (an EOA), or an EIP-7702 delegation ("0xef0100" +
## address: still a person's key). Anything else is a contract (a pool, a router, a distributor paying many LAUs in one
## transaction): its transfer is a fact of the chain but nobody's gift. null (an unread code) is neither.
static func is_person_code(code) -> Variant:
	if code == null:
		return null
	var c := Abi.strip0x(String(code)).to_lower()
	return c == "" or c.begins_with("ef0100")


## Keeps the gifts whose sender is a person (`people`: from → true person | false contract | absent unread). Returns
## {gifts, held_from}: `held_from` = the first block with an unread sender (-1: none), so the cursor stays before it and
## that block is read again next time; gifts at or after it wait for then.
static func from_people(gifts: Array, people: Dictionary) -> Dictionary:
	var held := -1
	for x in gifts:
		if not people.has(String(x["from"])):
			held = int(x["block"]) if held < 0 else mini(held, int(x["block"]))
	var out: Array = []
	for x in gifts:
		if held >= 0 and int(x["block"]) >= held:
			continue
		if people.get(String(x["from"]), false) == true:
			out.append(x)
	return {"gifts": out, "held_from": held}


## How a giver is named: "name · 0xabcd…1234" from their chain record (NetNames), "0xabcd…1234 (no LAU)" when the read
## says they have none, the short address alone when it is unread.
static func giver_text(from: String, rec: Dictionary) -> String:
	var t := NetNames.tag(from, false, rec)
	return t + " (no LAU)" if String(rec.get("state", "")) == "none" else t
