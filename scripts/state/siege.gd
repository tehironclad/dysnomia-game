class_name Siege
extends RefCounted
## A party's siege (Phase 14.6, LEARNINGS §81): the turn order of a party (NetParty, up to three) at its marked cell.
## The order is ours: the party's members in the server's order (who arrived first), each takes a turn to Code at the
## mark (a TAKE), then each raids with WAR.Faa (a RAID): 2 × members turns, then the siege is over. A turn counts only
## when its transaction's receipt, read from the chain by THIS machine, shows it: sent by that member (from), to WORLD
## (a take) or WAR (a raid), status 1, at this QING and, for a take, at the marked cell (the calldata). The game server
## only passes tx hashes between members (NetParty C_PARTY_TURN); it never decides a turn. A take's outcome is "taken"
## when the receipt holds VITUS's mint (WorldCells.capture_in), else "no take" (the roll fell short, or was 0).
## Before WORLD is deployed nothing can be proven: every turn waits, and a reported tx is shown as unchecked.
## Pure, except `prove` (reads a transaction and its receipt).

const KINDS := ["take", "raid"]


## Pure: the turns. party: NetParty.clean()'d ({members: [{w, n}], mark?}). → [{i, w, n, kind}] (2 × members).
static func turns(party: Dictionary) -> Array:
	var ms: Array = party.get("members", [])
	var out: Array = []
	if ms.size() < 2:
		return out
	for kind in KINDS:
		for m in ms:
			out.append({"i": out.size(), "w": String(m["w"]).to_lower(), "n": String(m.get("n", "")), "kind": kind})
	return out


## Pure: where the siege stands. proofs: verified turns [{w, kind, result, block, tx}] in any order (prove()'s ok ones).
## Each turn takes the first proof of its member and kind at or after the block of the turn before it; a proof out of
## turn is kept aside ("out of turn": real, but not counted). → {turns: [turn + {state: done|now|waiting, proof}],
## now: index of the turn to play (-1 = over), out: [proofs not counted], line}
static func state(party: Dictionary, proofs: Array) -> Dictionary:
	var ts := turns(party)
	var sorted := proofs.duplicate()
	sorted.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) if int(a["block"]) != int(b["block"]) else String(a["tx"]) < String(b["tx"]))
	var used := {}
	var last_block := -1
	var now := -1
	for t in ts:
		t["state"] = "waiting"
		t["proof"] = {}
		if now >= 0:
			continue
		for p in sorted:
			if used.has(String(p["tx"])):
				continue
			if String(p["w"]).to_lower() == t["w"] and String(p["kind"]) == t["kind"] and int(p["block"]) >= last_block:
				used[String(p["tx"])] = true
				t["state"] = "done"
				t["proof"] = p
				last_block = int(p["block"])
				break
		if t["state"] != "done":
			t["state"] = "now"
			now = int(t["i"])
	var out: Array = sorted.filter(func(p): return not used.has(String(p["tx"])))
	var line := ""
	if ts.is_empty():
		line = "no siege: a party of two or three plays one"
	elif now < 0:
		line = "the siege is over: every turn proven by its receipt"
	else:
		var t: Dictionary = ts[now]
		line = "turn %d of %d: %s · %s" % [now + 1, ts.size(), who(t), "Code at the mark" if t["kind"] == "take" else "WAR.Faa"]
	return {"turns": ts, "now": now, "out": out, "line": line}


static func who(t: Dictionary) -> String:
	return String(t["n"]) if String(t.get("n", "")) != "" else NetProto.short_wallet(String(t["w"]))


## Pure: a turn's row for the panel.
static func row_text(t: Dictionary, mark_words: String) -> String:
	var what := ("take · Code at %s" % mark_words) if t["kind"] == "take" else "raid · WAR.Faa here"
	var s := "%d. %s · %s" % [int(t["i"]) + 1, who(t), what]
	match String(t["state"]):
		"done":
			var p: Dictionary = t["proof"]
			s += "  ✓ %s · tx %s… · block %s" % [String(p["result"]), String(p["tx"]).left(10), TokenFormat.group(str(p["block"]))]
		"now":
			s += "  ← now"
	return s


## Pure: does a transaction + its receipt prove a turn? tx: eth_getTransactionByHash's result; rc: the receipt.
## ctx: {qing, world, war, vitus, member, cell_args: [arg0, arg1] (signed hex, the mark's Code arguments)}.
## → {ok, w, kind, result, block, tx} or {ok: false, why}.
static func judge(tx: Dictionary, rc: Dictionary, ctx: Dictionary) -> Dictionary:
	if tx.is_empty() or rc.is_empty():
		return {"ok": false, "why": "not found on the chain (yet)"}
	var from := String(tx.get("from", "")).to_lower()
	if from != String(ctx.get("member", "")).to_lower():
		return {"ok": false, "why": "sent by another wallet"}
	if String(rc.get("status", "")) != "0x1":
		return {"ok": false, "why": "the transaction failed (status 0)"}
	var to := String(tx.get("to", "")).to_lower()
	var input := String(tx.get("input", "")).to_lower()
	var block := String(rc.get("blockNumber", "0x0")).hex_to_int()
	var qing := String(ctx.get("qing", "")).to_lower()
	var world := String(ctx.get("world", "")).to_lower()
	var war := String(ctx.get("war", "")).to_lower()
	if world != "" and to == world:
		if not input.begins_with(Contracts.SELECTORS["Code(int256,int256,address)"]) or input.length() < 10 + 64 * 3:
			return {"ok": false, "why": "a WORLD call that is not Code"}
		var a: Array = ctx.get("cell_args", [])
		if a.size() < 2 or input.substr(10, 64) != BigInt.signed_to_word(a[0]).to_lower() or input.substr(74, 64) != BigInt.signed_to_word(a[1]).to_lower():
			return {"ok": false, "why": "a Code at another cell, not the party's mark"}
		if "0x" + input.substr(138 + 24, 40) != qing:
			return {"ok": false, "why": "a Code for another QING"}
		var cap := WorldCells.capture_in(rc, String(ctx.get("vitus", "")))
		return {"ok": true, "w": from, "kind": "take", "result": "taken" if not cap.is_empty() else "no take", "block": block,
			"tx": String(rc.get("transactionHash", tx.get("hash", "")))}
	if war != "" and to == war:
		if not input.begins_with(Contracts.SELECTORS["Faa(address,uint256)"]) or input.length() < 10 + 64 * 2:
			return {"ok": false, "why": "a WAR call that is not Faa"}
		if "0x" + input.substr(10 + 24, 40) != qing:
			return {"ok": false, "why": "a raid on another QING"}
		return {"ok": true, "w": from, "kind": "raid", "result": "raided", "block": block,
			"tx": String(rc.get("transactionHash", tx.get("hash", "")))}
	return {"ok": false, "why": "not a call to WORLD or WAR"}


## Reads a reported tx and its receipt, then judge(). Before WORLD is verified live there is nothing to check against.
static func prove(tx_hash: String, ctx: Dictionary) -> Dictionary:
	if String(ctx.get("world", "")) == "":
		return {"ok": false, "why": "WORLD is not deployed: nothing to check this against"}
	var t: Dictionary = await Chain.rpc.request("eth_getTransactionByHash", [tx_hash])
	var r: Dictionary = await Chain.rpc.get_receipt(tx_hash)
	if not t.get("ok", false) or not r.get("ok", false):
		return {"ok": false, "why": "— (the read failed)"}
	var tv = t.get("result")
	var rv = r.get("result")
	return judge(tv if tv is Dictionary else {}, rv if rv is Dictionary else {}, ctx)
