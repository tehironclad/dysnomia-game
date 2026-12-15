class_name Bounties
extends RefCounted
## Bounties (WP 38.2, LEARNINGS §192; ours). VITUS (minted by takes) and H2O (minted by struck raids) as the war's own pay:
## a room line in a town's room, "💰 bounty 2,-1 0.5 h2o", promises that amount to whoever TAKES that cell next (a proven
## take, WorldClaims, by anyone but the poster) within WINDOW blocks (≈ 1 day). The first such take CLAIMS it; the poster
## pays with a plain transfer of that token from their wallet to the claimer's wallet; it is PAID only when a Transfer log
## from the poster to the claimer of at least the amount, at or after the take's block, is read on the chain. Honour-bound,
## as the tables' wagers are: nothing holds the poster's tokens. Each open bounty shows whether the poster's wallet holds the
## amount now ("backed"). One bounty a poster a cell (a new line replaces it); "💰 bounty off 2,-1" withdraws it before a take.

const TAG := "💰"
const WINDOW := 8640
const DECIMALS := 18
const TOKENS := ["vitus", "h2o"]
const UNIT := {"vitus": "VITUS", "h2o": "H2O"}


## Pure: a line → {op: "bounty", di, dj, token, wei} | {op: "off", di, dj} | {}.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not t.begins_with(TAG):
		return {}
	var parts := t.substr(TAG.length()).strip_edges().to_lower().split(" ", false)
	if parts.size() < 3 or parts[0] != "bounty":
		return {}
	if parts[1] == "off":
		var co = WarCalls.cell_of_text(parts[2])
		return {"op": "off", "di": co.x, "dj": co.y} if co != null and parts.size() == 3 else {}
	if parts.size() != 4:
		return {}
	var c = WarCalls.cell_of_text(parts[1])
	var tok := parts[3]
	if c == null or not TOKENS.has(tok):
		return {}
	var wei := amount_wei(parts[2])
	if wei.is_empty():
		return {}
	return {"op": "bounty", "di": c.x, "dj": c.y, "token": tok, "wei": wei}


## Pure: "0.5" → wei (digits and one point, at most 18 decimals, more than 0); [] otherwise.
static func amount_wei(num: String) -> PackedInt64Array:
	for ch in num:
		if not "0123456789.".contains(ch):
			return PackedInt64Array()
	return HoldingsMoves.amount_wei(num, DECIMALS, BigInt.pow2(200))


## Pure: the amount as the line writes it (decimal, no grouping, trailing zeros cut).
static func amount_text(wei: PackedInt64Array) -> String:
	var s := BigInt.to_decimal(wei).lpad(DECIMALS + 1, "0")
	var ip := s.substr(0, s.length() - DECIMALS)
	var fp := s.substr(s.length() - DECIMALS).rstrip("0")
	return ip + ("." + fp if fp != "" else "")


static func line_for(di: int, dj: int, wei: PackedInt64Array, token: String) -> String:
	return "%s bounty %d,%d %s %s" % [TAG, di, dj, amount_text(wei), token]


static func line_off(di: int, dj: int) -> String:
	return "%s bounty off %d,%d" % [TAG, di, dj]


## Pure: what a bounty is worth, in words ("0.5 H2O", "2,511,190 wei of VITUS" for dust).
static func worth(wei: PackedInt64Array, token: String) -> String:
	if BigInt.cmp(wei, BigInt.from_int(1000000000000)) < 0:  # under 10^-6 of a token: say the wei
		return "%s wei of %s" % [TokenFormat.group(BigInt.to_decimal(wei)), String(UNIT.get(token, token))]
	return "%s %s" % [TokenFormat.wei_to_tokens(wei, DECIMALS, 6), String(UNIT.get(token, token))]


## Pure: every bounty, newest first. lines/takes/cell_of/head as WarCalls.replay. → [{qing, di, dj, cell, poster, token, wei,
## block, until, tx, status: open|claimed|lapsed|off, claimer, claim_block, claim_tx}]. `paid` marks the payments read.
static func replay(lines: Array, takes: Array, cell_of: Callable, head: int) -> Array:
	var ls := lines.duplicate()
	ls.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["log_index"]) < int(b["log_index"])))
	var ts := takes.duplicate()
	ts.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a.get("index", 0)) < int(b.get("index", 0))))
	var out: Array = []
	var live := {}  ## "poster|qing|di,dj" → index in out
	for l in ls:
		var p := parse(String(l["text"]))
		if p.is_empty():
			continue
		var w := String(l["wallet"]).to_lower()
		var q := String(l["qing"]).to_lower()
		var b := int(l["block"])
		var k := "%s|%s|%d,%d" % [w, q, int(p["di"]), int(p["dj"])]
		if live.has(k):
			var old: Dictionary = out[live[k]]
			old["ended"] = mini(int(old["until"]), b)
			live.erase(k)
		if p["op"] == "off":
			continue
		out.append({"qing": q, "di": int(p["di"]), "dj": int(p["dj"]), "cell": String(cell_of.call(q, int(p["di"]), int(p["dj"]))),
			"poster": w, "token": String(p["token"]), "wei": p["wei"], "block": b, "until": b + WINDOW, "ended": b + WINDOW,
			"tx": String(l.get("tx", "")), "claimer": "", "claim_block": -1, "claim_tx": ""})
		live[k] = out.size() - 1
	for o in out:
		if String(o["cell"]) != "":
			for r in ts:
				var tb := int(r["block"])
				if tb <= int(o["block"]) or tb > int(o["ended"]) or String(r["qing"]).to_lower() != String(o["qing"]):
					continue
				if String(r["wallet"]).to_lower() == String(o["poster"]):
					continue
				if WorldClaims.cell_key(String(r["lat"]), String(r["lon"])) == String(o["cell"]):
					o["claimer"] = String(r["wallet"]).to_lower()
					o["claim_block"] = tb
					o["claim_tx"] = String(r.get("tx", ""))
					break
		if String(o["claimer"]) != "":
			o["status"] = "claimed"
		elif int(o["ended"]) < int(o["until"]):
			o["status"] = "off"
		elif head > int(o["until"]):
			o["status"] = "lapsed"
		else:
			o["status"] = "open"
	out.reverse()
	return out


## Pure: a claimed bounty paid? transfers: [{from, to, wei, block}] of its token (Transfer logs read on the chain).
static func is_paid(o: Dictionary, transfers: Array) -> bool:
	if String(o.get("claimer", "")) == "":
		return false
	for t in transfers:
		if String(t["from"]).to_lower() == String(o["poster"]) and String(t["to"]).to_lower() == String(o["claimer"]) \
				and int(t["block"]) >= int(o["claim_block"]) and BigInt.cmp(BigInt.coerce(t["wei"]), o["wei"]) >= 0:
			return true
	return false


## Pure: the payment's write, only by the poster of a claimed, unpaid bounty: the token's transfer to the CLAIMER's wallet
## (from the claims index: the take's own sender), exactly the amount. token_addr: the token as World watch verified it.
static func pay_plan(o: Dictionary, me: String, token_addr: String) -> Dictionary:
	if String(o.get("status", "")) != "claimed":
		return {"ok": false, "why": "Only a claimed bounty is paid (this one is %s)." % String(o.get("status", "—"))}
	if NetProto.clean_wallet(me) != String(o["poster"]):
		return {"ok": false, "why": "Only its poster pays a bounty."}
	var to := NetProto.clean_wallet(String(o["claimer"]))
	if to == "" or token_addr == "":
		return {"ok": false, "why": "The claimer or the token is not read (—)."}
	return {"ok": true, "to": token_addr, "sig": "transfer(address,uint256)", "args": [to, BigInt.to_decimal(o["wei"])], "payee": to,
		"label": "Pay the bounty: %s to %s" % [worth(o["wei"], String(o["token"])), NetProto.short_wallet(to)]}


## Pure: a bounty in words.
static func line(o: Dictionary, town: String, head: int, backed = null) -> String:
	var st := String(o["status"])
	var state := ""
	match st:
		"open":
			state = "open · %s left%s" % [WarCalls.left_text(int(o["until"]) - head), "" if backed == null else (" · backed" if backed else " · NOT backed now")]
		"claimed":
			state = "claimed by %s at block %s · unpaid" % [NetProto.short_wallet(String(o["claimer"])), NetEvents.grouped(int(o["claim_block"]))]
		"paid":
			state = "claimed by %s · PAID ✓" % NetProto.short_wallet(String(o["claimer"]))
		"lapsed":
			state = "lapsed unclaimed"
		_:
			state = "withdrawn"
	return "%s %s on %d,%d at %s · %s · by %s" % [TAG, worth(o["wei"], String(o["token"])), int(o["di"]), int(o["dj"]), town, state,
		NetProto.short_wallet(String(o["poster"]))]
