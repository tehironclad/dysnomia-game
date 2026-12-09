class_name Stoke
extends RefCounted
## Stoke (WP 21.2, docs/DESIGN_SEASONS_2026-12-09.md): N Su at one QING in one signature. Pure.
##
## The transaction is Multicall3.aggregate3 of CHEON.Su(qing) N times, each with allowFailure false (one fails, all
## revert), and nothing else in it. N ≤ MAX. Checked on chain 2026-12-09 at HoneyPot:
## - A Su through Multicall3 credits tx.origin, the signer: their Hypobar and Epibar here grow, and each Su's YUE
##   reaction goes YUE → their wallet. Multicall3 is only the envelope.
## - Each Su in a batch adds exactly Ω to Hypobar (9 in a row: 63,372 each). Epibar differs Su to Su (Omicron moves),
##   so the preview takes it from the simulation, never from a formula.
## - Gas: one Su ≈ 823k; through Multicall3 ≈ 841k for the first and ≈ 457k for each one after (warm storage). 25 Su
##   ≈ 11.8M, under the block's 45M.
## The proof after: the receipt's YUE → wallet transfers emitted by the player's YUE (one a Su, LEARNINGS §87) and the
## bars re-read at the receipt's block.

const MAX := 25
const FEW := 5  ## the plain choice when neither the rising nor a rank is within MAX
const TRANSFER := "0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef"


static func su_data(qing: String) -> String:
	return Abi.encode_call(Moves.SU, [qing]).to_lower()


## Pure: the transaction for `n` Su at `qing` ({to, data, n}); n is clamped to 1…MAX.
static func tx(qing: String, n: int) -> Dictionary:
	var k := clampi(n, 1, MAX)
	var calls: Array = []
	var d := su_data(qing)
	for i in k:
		calls.append({"target": Contracts.CHEON, "allow_failure": false, "data": d})
	return {"to": Contracts.MULTICALL3.to_lower(), "data": Multicall.encode(calls).to_lower(), "n": k}


## Pure: "" when (to, data) is exactly a stoke of `n` Su at `qing` (n < 0: any 1…MAX); else why not, in words.
## Run before the wallet sees it and again on what was mined.
static func verify(to: String, data: String, qing: String, n: int = -1) -> String:
	if to.to_lower() != Contracts.MULTICALL3.to_lower():
		return "it does not go to Multicall3"
	var calls := Multicall.decode_calls(data)
	if calls.is_empty():
		return "it is not one canonical Multicall3 batch"
	if calls.size() > MAX:
		return "it holds %d calls, more than %d" % [calls.size(), MAX]
	if n >= 0 and calls.size() != n:
		return "it holds %d Su, not %d" % [calls.size(), n]
	var want := su_data(qing)
	for c in calls:
		if String(c["target"]) != Contracts.CHEON.to_lower():
			return "a call in it goes to %s, not CHEON" % String(c["target"])
		if bool(c["allow_failure"]):
			return "a call in it may fail alone (allowFailure true)"
		if String(c["data"]) != want:
			return "a call in it is not CHEON.Su at this QING"
	return ""


## Pure: the QING a transaction Su'd at, and how many times: {qing, n}. A plain CHEON.Su(q) is n 1; a stoke is n; any
## other transaction is {}. (A Su's logs never name the QING: its calldata does, LEARNINGS §87.)
static func su_of(to: String, input: String) -> Dictionary:
	var t := to.to_lower()
	var d := input.strip_edges().to_lower()
	var sel := Abi.encode_call(Moves.SU, ["0x0000000000000000000000000000000000000000"]).left(10).to_lower()
	if t == Contracts.CHEON.to_lower() and d.length() == 74 and d.begins_with(sel):
		return {"qing": "0x" + d.substr(34, 40), "n": 1}
	if t != Contracts.MULTICALL3.to_lower():
		return {}
	var calls := Multicall.decode_calls(d)
	if calls.is_empty() or calls.size() > MAX:
		return {}
	var first := String(calls[0]["data"])
	if first.length() != 74 or not first.begins_with(sel):
		return {}
	var q := "0x" + first.substr(34, 40)
	return {"qing": q, "n": calls.size()} if verify(t, d, q) == "" else {}


## Pure: how many N to offer, best first: [{n, key, why}].
## - "rise": the Su that raise the town a tier, when that is ≤ MAX (TownRise).
## - "pass": the Su that pass the player above you on this board, when that is ≤ MAX (PlayLoop.rank_of's gap_su).
## - "few": FEW Su when neither is within reach.
## A choice of 1 is left out (that is a plain Su). Equal n's are merged, the rising's words first.
static func choices(rise: Dictionary, town: String, me: Dictionary) -> Array:
	var out: Array = []
	if String(rise.get("state", "")) == "ok":
		var n := int(rise["su"])
		if n >= 2 and n <= MAX:
			out.append({"n": n, "key": "rise", "why": "%s rises to %s" % [town if town != "" else "the town", TownRise.a_tier(int(rise["next"]))]})
	var gap := int(me.get("gap_su", -1))
	if int(me.get("rank", 0)) > 1 and gap >= 2 and gap <= MAX:
		var why := "you pass #%d here" % (int(me["rank"]) - 1)
		var merged := false
		for c in out:
			if int(c["n"]) == gap:
				c["why"] = String(c["why"]) + " · " + why
				merged = true
		if not merged:
			out.append({"n": gap, "key": "pass", "why": why})
	if out.is_empty() and String(rise.get("state", "")) in ["ok", "top"]:
		out.append({"n": FEW, "key": "few", "why": "%d Su in one signature" % FEW})
	out.sort_custom(func(a, b): return int(a["n"]) < int(b["n"]))
	return out


## Pure: the receipt's YUE reactions to `wallet` emitted by its YUE (Transfer YUE → wallet): one per Su.
static func reactions(receipt: Dictionary, yue: String, wallet: String) -> int:
	var y := yue.to_lower()
	var w := wallet.to_lower()
	var k := 0
	for lg in receipt.get("logs", []):
		var topics: Array = lg.get("topics", [])
		if String(lg.get("address", "")).to_lower() != y or topics.size() < 3 or String(topics[0]).to_lower() != TRANSFER:
			continue
		if _addr(String(topics[1])) == y and _addr(String(topics[2])) == w:
			k += 1
	return k


static func _addr(topic: String) -> String:
	var t := topic.to_lower()
	return "0x" + t.right(40) if t.length() >= 42 else ""


## Pure: the simulation's outcome from aggregate3's return data and the bars read before:
## {ok, hypo_after, epi_after, d_hypo, d_epi, n} (BigInt), or {ok: false} on anything unexpected.
static func outcome(return_data: String, hypo_before: PackedInt64Array, epi_before: PackedInt64Array) -> Dictionary:
	var rs := Multicall.decode(return_data)
	if rs.is_empty():
		return {"ok": false}
	for r in rs:
		if not r["ok"]:
			return {"ok": false}
	var last = Multicall.value(rs[rs.size() - 1], ["uint256", "uint256", "uint256"])
	if last == null:
		return {"ok": false}
	var ha := BigInt.from_hex(last[1])
	var ea := BigInt.from_hex(last[2])
	return {"ok": true, "n": rs.size(), "hypo_after": ha, "epi_after": ea,
		"d_hypo": BigInt.sub(ha, hypo_before) if BigInt.cmp(ha, hypo_before) >= 0 else PackedInt64Array(),
		"d_epi": BigInt.sub(ea, epi_before) if BigInt.cmp(ea, epi_before) >= 0 else PackedInt64Array()}
