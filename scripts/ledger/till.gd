class_name Till
extends RefCounted
## The town's till (WP 20.10, LEARNINGS §126). A QING holds tokens: cover charges paid in its asset, Fuel (Fornax), fair
## tickets (AFFECTION), gifts, its own token. Her contracts let its OWNERS take them out: QING.Withdraw(address what,
## uint256 amount) (0x884edad9) moves `amount` of `what` from the QING to the caller and logs
##   Withdrawal(uint64 Soul, uint64 Aura, address Token, uint256 amount)   (nothing indexed; topic 0xe92387fe…4001)
## with the withdrawer's Soul and Aura (Aura = wallet mod MotzkinPrime: SoulBook checks who). Her owners: CHO, the room
## token's owner and whoever they add. A QING's creator is staff, not an owner; anyone else reverts
## OwnableUnauthorizedAccount(origin, sender, QING) (seen simulated, 2026-12-09). Read live that day: 173 Withdrawals
## from 35 of her QINGs, most of them the room's own token, the largest 51,520.7 AFFECTION out of one at block 27,510,545.
## So the game shows the till to everyone (its rows, from the logs; what it holds, from balanceOf at one block) and offers
## Withdraw only where a simulate from your wallet passes; the receipt must carry the QING's Withdrawal for exactly that
## token and amount, and the balance is read back. Unread is "—", never "nothing withdrawn". Pure.

const SIG := "Withdraw(address,uint256)"
const ROWS_SHOWN := 8  ## ours: the board's lines
const ZERO := "0x0000000000000000000000000000000000000000"


## One log → {block, log_index, tx, soul, aura, token, wei (decimal), qing}, or {} if it is not this QING's Withdrawal.
static func parse(log: Dictionary, qing: String) -> Dictionary:
	var addr := String(log.get("address", "")).to_lower()
	if qing != "" and addr != qing.to_lower():
		return {}
	var ts: Array = log.get("topics", [])
	if ts.size() != 1 or String(ts[0]).to_lower() != Contracts.TOPIC_QING_WITHDRAWAL:
		return {}
	var data := Abi.strip0x(String(log.get("data", "")))
	if data.length() < 256:
		return {}
	var v := Abi.decode(["uint64", "uint64", "address", "uint256"], "0x" + data)
	return {"block": String(log.get("blockNumber", "0x0")).hex_to_int(), "log_index": String(log.get("logIndex", "0x0")).hex_to_int(),
		"tx": String(log.get("transactionHash", "")), "soul": BigInt.to_decimal(BigInt.from_hex(v[0])),
		"aura": BigInt.to_decimal(BigInt.from_hex(v[1])), "token": String(v[2]).to_lower(),
		"wei": BigInt.to_decimal(BigInt.from_hex(v[3])), "qing": addr}


## This QING's withdrawals, newest first, de-duplicated.
static func rows(logs: Array, qing: String) -> Array:
	var out: Array = []
	var seen := {}
	for lg in logs:
		var k := LogScanner.log_key(lg)
		if seen.has(k):
			continue
		seen[k] = true
		var r := parse(lg, qing)
		if not r.is_empty():
			out.append(r)
	out.sort_custom(func(a, b): return a["block"] > b["block"] or (a["block"] == b["block"] and a["log_index"] > b["log_index"]))
	return out


## Totals per token (decimal strings), in order of first appearance in `rows`.
static func totals(rs: Array) -> Array:
	var by := {}
	var order: Array = []
	for r in rs:
		var t := String(r["token"])
		if not by.has(t):
			by[t] = BigInt.zero()
			order.append(t)
		by[t] = BigInt.add(by[t], BigInt.from_decimal(String(r["wei"])))
	var out: Array = []
	for t in order:
		out.append({"token": t, "wei": BigInt.to_decimal(by[t]), "count": rs.filter(func(r): return r["token"] == t).size()})
	return out


## The tokens whose balance the till shows: the room's own token, its asset (the cover's token), Fornax (Fuel),
## AFFECTION (tickets, the round), then any other token a past withdrawal named. Unique, lower case.
static func tokens(qing: String, asset: String, rs: Array) -> Array:
	var out: Array = []
	for t in [qing, asset, Contracts.FORNAX, Contracts.AFFECTION]:
		var a := String(t).to_lower()
		if a.length() == 42 and a != ZERO and not out.has(a):
			out.append(a)
	for r in rs:
		var a := String(r["token"])
		if not out.has(a):
			out.append(a)
	return out


## A token's name on the board: its symbol as read, else the game's own name for it, else the short address.
static func name_of(token: String, meta: Dictionary, qing: String = "") -> String:
	var m: Dictionary = meta.get(token, {})
	var s := String(m.get("symbol", ""))
	if s != "":
		return s
	if token == qing.to_lower():
		return "the room's token"
	match token:
		Contracts.FORNAX: return "Fornax"
		Contracts.AFFECTION: return "AFFECTION"
	return AccessGates.short(token)


static func decimals_of(token: String, meta: Dictionary) -> int:
	return int(meta.get(token, {}).get("decimals", 18))


## One row on the board: "block 27,510,545  51,520.7471 AFFECTION  · Soul 430955…  (→ 0xb644…d465 ✓)".
static func row_line(r: Dictionary, meta: Dictionary, qing: String, who: String = "") -> String:
	var amt := TokenFormat.wei_to_tokens(BigInt.from_decimal(String(r["wei"])), decimals_of(String(r["token"]), meta))
	var soul := String(r["soul"])
	return "block %s  %s %s  · Soul %s%s" % [TokenFormat.group(str(r["block"])), amt, name_of(String(r["token"]), meta, qing),
		soul.left(6) + "…" if soul.length() > 8 else soul, ("  " + who) if who != "" else ""]


## The till's board text (the post office's wall, the Venue's till): read = TillRead.read's result.
## `rows_max` and `wall` (the post office wall: fewer rows, the rule in a few words) keep it on its board.
static func board_text(read: Dictionary, qing_name: String, whos: Dictionary = {}, rows_max: int = ROWS_SHOWN, wall: bool = false) -> String:
	var head := "THE TILL · %s" % qing_name.to_upper()
	if read.is_empty():
		return head + "\nreading the QING's Withdrawal logs…"
	if not bool(read.get("ok", false)):
		return head + "\n— (%s)" % String(read.get("error", "not read"))
	var q := String(read.get("qing", ""))
	var meta: Dictionary = read.get("meta", {})
	var rs: Array = read.get("rows", [])
	var lines: Array = [head]
	var held: Array = []
	for h in read.get("holdings", []):
		if h.get("wei") == null:
			held.append("%s —" % name_of(String(h["token"]), meta, q))
		elif String(h["wei"]) != "0":
			held.append("%s %s" % [TokenFormat.wei_to_tokens(BigInt.from_decimal(String(h["wei"])), decimals_of(String(h["token"]), meta)), name_of(String(h["token"]), meta, q)])
	lines.append("In it now: %s  (balanceOf, block %s)" % [", ".join(held) if not held.is_empty() else "none of these tokens", TokenFormat.group(str(read.get("block", -1)))])
	if rs.is_empty():
		lines.append("No Withdrawal logged by this QING up to block %s." % TokenFormat.group(str(read.get("block", -1))))
	else:
		lines.append("%d withdrawal%s, newest first (QING Withdrawal logs):" % [rs.size(), "" if rs.size() == 1 else "s"])
		for i in mini(rs.size(), rows_max):
			lines.append("  " + row_line(rs[i], meta, q, String(whos.get(String(rs[i]["soul"]), ""))))
		if rs.size() > rows_max:
			lines.append("  … and %d more" % (rs.size() - rows_max))
	if wall:
		lines.append("Only its owners withdraw: Venue at the Room's door.")
	else:
		lines.append("Only its owners can withdraw (CHO, the room token's owner, whom they add): Venue at the Room's door.")
	return "\n".join(lines)


## Whether the simulate from the wallet passed (an eth_call result from Chain.rpc): {may: true} / {may: false, why} /
## {may: null, why} (not asked, or no answer: never read as "no").
static func verdict(sim: Dictionary) -> Dictionary:
	if sim.is_empty():
		return {"may": null, "why": "not checked"}
	if bool(sim.get("ok", false)):
		return {"may": true, "why": ""}
	if String(sim.get("kind", "")) != "revert" and not String(sim.get("data", "")).begins_with("0x"):
		return {"may": null, "why": "the check didn't read (%s)" % String(Abi.revert_of(sim).get("message", "no answer"))}
	var rev := Abi.revert_of(sim)
	if String(rev.get("name", "")) == "OwnableUnauthorizedAccount":
		return {"may": false, "why": "you are not one of its owners (OwnableUnauthorizedAccount)"}
	return {"may": false, "why": "it would revert: %s" % String(rev.get("message", "unknown"))}


## The write: {ok, sig, args, wei (decimal), label} or {ok: false, error}. `text` = an amount in whole tokens or "all".
static func plan(qing: String, token: String, text: String, decimals: int, balance: PackedInt64Array, token_name: String) -> Dictionary:
	if qing.length() != 42 or token.length() != 42:
		return {"ok": false, "error": "No QING or token."}
	var wei := HoldingsMoves.amount_wei(text, decimals, balance)
	if wei.is_empty() or BigInt.is_zero(wei):
		return {"ok": false, "error": "Type an amount up to what the till holds (or \"all\")."}
	return {"ok": true, "sig": SIG, "args": [token.to_lower(), BigInt.to_decimal(wei)], "wei": BigInt.to_decimal(wei),
		"label": "Withdraw %s %s from the till" % [TokenFormat.wei_to_tokens(wei, decimals), token_name]}


## The tokens your wallet may withdraw (a simulate of Withdraw(token, its whole balance) passed): [{token, wei, name}].
static func may_tokens(read: Dictionary) -> Array:
	var out: Array = []
	var q := String(read.get("qing", ""))
	for h in read.get("holdings", []):
		if h.get("may") == true and h.get("wei") != null and String(h["wei"]) != "0":
			out.append({"token": String(h["token"]), "wei": String(h["wei"]), "name": name_of(String(h["token"]), read.get("meta", {}), q)})
	return out


## Why there is no Withdraw (the Venue's status line): "" when some token may be withdrawn.
static func why_not(read: Dictionary, wallet: String) -> String:
	if not bool(read.get("ok", false)):
		return "The till didn't read: no Withdraw is offered."
	if not may_tokens(read).is_empty():
		return ""
	if wallet.length() != 42:
		return "Connect a wallet: Withdraw is offered only where a simulate from your wallet passes."
	var held := false
	for h in read.get("holdings", []):
		if h.get("wei") != null and String(h["wei"]) != "0":
			held = true
			if h.get("may") == false:
				return "No Withdraw for you: %s (simulated from your wallet at block %s; nothing sent)." % [String(h["why"]), TokenFormat.group(str(read.get("block", -1)))]
	if not held:
		return "The till holds none of these tokens: nothing to withdraw."
	return "Whether you may withdraw didn't read (—): no Withdraw is offered."


## The Venue's typed line: "all", "12.5", "all fornax", "3 AFFECTION" → {ok, token, name, text} among may_tokens(read);
## a line without a token's name takes the only one there is.
static func pick(line: String, read: Dictionary) -> Dictionary:
	var may := may_tokens(read)
	if may.is_empty():
		return {"ok": false, "error": "Nothing here your wallet may withdraw."}
	var words := line.strip_edges().split(" ", false)
	if words.is_empty():
		return {"ok": false, "error": "Type an amount (or \"all\"), and the token's name if there are several."}
	var amount := String(words[0])
	var want := " ".join(words.slice(1)).strip_edges().to_lower()
	if want == "":
		if may.size() > 1:
			return {"ok": false, "error": "Which token? Name one: %s." % ", ".join(may.map(func(m): return String(m["name"])))}
		return {"ok": true, "token": String(may[0]["token"]), "name": String(may[0]["name"]), "text": amount}
	for m in may:
		if want == String(m["name"]).to_lower() or want == String(m["token"]):
			return {"ok": true, "token": String(m["token"]), "name": String(m["name"]), "text": amount}
	return {"ok": false, "error": "\"%s\" is not one you may withdraw here (%s)." % [want, ", ".join(may.map(func(m): return String(m["name"])))]}


## The receipt's proof: the QING's own Withdrawal for exactly this token and amount, with your Aura, and the token's
## Transfer from the QING to you. {ok, why, soul}.
static func verify(receipt: Dictionary, qing: String, token: String, wei: String, wallet: String) -> Dictionary:
	if receipt.is_empty():
		return {"ok": false, "why": "no receipt"}
	if String(receipt.get("status", "")) != "0x1":
		return {"ok": false, "why": "the transaction failed (status %s)" % String(receipt.get("status", "—"))}
	var found := {}
	var paid := false
	for lg in receipt.get("logs", []):
		var r := parse(lg, qing)
		if not r.is_empty() and r["token"] == token.to_lower() and r["wei"] == wei:
			found = r
		var ts: Array = lg.get("topics", [])
		if String(lg.get("address", "")).to_lower() == token.to_lower() and ts.size() == 3 \
				and String(ts[0]).to_lower() == Contracts.TOPIC_TRANSFER \
				and _topic_addr(String(ts[1])) == qing.to_lower() and _topic_addr(String(ts[2])) == wallet.to_lower() \
				and BigInt.to_decimal(BigInt.from_hex(String(lg.get("data", "0x0")))) == wei:
			paid = true
	if found.is_empty():
		return {"ok": false, "why": "no Withdrawal of that token and amount from this QING in the receipt"}
	if String(found["aura"]) != SoulBook.aura_of(wallet):
		return {"ok": false, "why": "the Withdrawal's Aura is not your wallet's"}
	if not paid:
		return {"ok": false, "why": "no Transfer of it from the QING to your wallet in the receipt"}
	return {"ok": true, "why": "", "soul": String(found["soul"])}


static func _topic_addr(t: String) -> String:
	var h := Abi.strip0x(t).to_lower()
	return "0x" + h.right(40) if h.length() >= 40 else ""
