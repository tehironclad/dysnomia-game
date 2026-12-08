class_name WarReady
extends RefCounted
## Ready for WORLD (Phase 14.5, LEARNINGS §81): would a Code today take an empty cell for you somewhere? WORLD is not
## deployed, so this asks the two calls Code makes first, as the chain answers them NOW, from your wallet (tx.origin):
## CHEON.Su(QING) (your roll, Charge) and META.Beat(QING.Waat()) (panics without the four holdings; Yeo = your reach).
## At launch every cell is 0 and Code takes a cell when Charge ≥ its value, but Charge 0 returns first: so you are ready
## at a QING when Beat does not panic and Su's Charge is ≥ 1 (WorldRules.code at the centre of an empty board).
## Read-only: one Multicall3 eth_call from the wallet, at one block, over your top QINGs by Hypobar (Session.bars).
## Never a guess: a QING whose calls did not run is "—", and with none read the level is unknown, not "no".
## Also words the WORLD launch alert (Alerts): once per WORLD address on this computer.

const TOP := 3  ## your QINGs probed: the most Hypobar first (the cells you would push hardest)


## Pure: your QINGs to probe, most Hypobar first. bars: {qing: [hypo, epi]} (Session.bars).
static func pick(bars: Dictionary, n: int = TOP) -> Array:
	var qs: Array = bars.keys()
	qs.sort_custom(func(a, b):
		var c := BigInt.cmp(bars[a][0], bars[b][0])
		return c > 0 if c != 0 else String(a) < String(b))
	return qs.slice(0, n)


## Pure: one QING's row from its two results. beat/su: Multicall results ({ok, data} or a chunk_error), decoded here.
## → {qing, name, read: bool, beat_ok, su_ok, charge, yeo, kind ("none"|"one"|"roll"), why}
static func row(qing: String, name: String, beat: Dictionary, su: Dictionary) -> Dictionary:
	var r := {"qing": qing, "name": name, "read": false, "beat_ok": false, "su_ok": false,
		"charge": PackedInt64Array(), "yeo": PackedInt64Array(), "kind": "", "why": "—"}
	if beat.has("chunk_error") or su.has("chunk_error") or beat.is_empty() or su.is_empty():
		return r
	r["read"] = true
	var bv = Multicall.value(beat, ["uint256", "uint256", "uint256", "uint256"])
	r["beat_ok"] = bv != null
	if bv != null:
		r["yeo"] = BigInt.from_hex(bv[3])
	var sv = Multicall.value(su, ["uint256", "uint256", "uint256"])
	r["su_ok"] = sv != null
	if sv != null:
		r["charge"] = BigInt.from_hex(sv[0])
		r["kind"] = WorldRules.charge_kind(r["charge"])
	if not r["beat_ok"]:
		r["why"] = "Beat panics here (the four holdings): Code would revert"
	elif not r["su_ok"]:
		r["why"] = "Su reverts here: Code would revert"
	elif r["kind"] == "none":
		r["why"] = "your roll is 0 (no Fomalhaute on your LAU): Code would do nothing"
	elif r["kind"] == "one":
		r["why"] = "roll 1 (none of this QING's token on your LAU): an empty cell only"
	else:
		r["why"] = "a roll below your LAU's Fomalhaute"
	return r


## Pure: is this row ready (an empty cell at the centre would be taken)? Through WorldRules.code itself.
static func row_ready(r: Dictionary) -> bool:
	if not bool(r.get("read", false)) or not bool(r.get("su_ok", false)):
		return false
	var out := WorldRules.code({"qing_ok": true, "beat_ok": bool(r["beat_ok"]), "di": 0, "dj": 0, "charge": r["charge"],
		"hypobar": PackedInt64Array(), "yeo": r["yeo"], "dione": PackedInt64Array(), "deimos": PackedInt64Array(),
		"cell": PackedInt64Array()})
	return String(out["result"]) == "taken"


## Pure: the verdict over the rows. ready: true (one QING is ready) / false (all read, none ready) / null (unread, or
## no QING read). note: the row line for the ladder ("ready at X · reach ±Y · roll kind" or the first reason).
static func verdict(rows: Array, block: int) -> Dictionary:
	if rows.is_empty():
		return {"ready": null, "note": "no QING of yours read yet", "best": {}, "block": block}
	var any_read := false
	var first_why := ""
	for r in rows:
		if not bool(r.get("read", false)):
			continue
		any_read = true
		if row_ready(r):
			var reach := TokenFormat.group(BigInt.to_decimal(r["yeo"]))
			var kind := "roll 1, empty cells only" if String(r["kind"]) == "one" else "a real roll"
			return {"ready": true, "best": r, "block": block,
				"note": "ready at %s · reach ±%s · %s · block %s" % [String(r["name"]), reach, kind, TokenFormat.group(str(block))]}
		if first_why == "":
			first_why = "%s: %s" % [String(r["name"]), String(r["why"])]
	if not any_read:
		return {"ready": null, "note": "—", "best": {}, "block": block}
	return {"ready": false, "best": {}, "block": block, "note": "%s · block %s" % [first_why, TokenFormat.group(str(block))]}


## Read-only: the probe at your top QINGs. Session.bars + the registry's Waat; one Multicall3 from the wallet at the head.
## → verdict() + {rows}. {} when there is nothing to ask (no wallet, no bars).
static func probe(wallet: String, bars: Dictionary) -> Dictionary:
	if wallet == "" or bars.is_empty():
		return {}
	var qs := pick(bars)
	var calls: Array = []
	var names: Array = []
	var asked: Array = []
	for q in qs:
		var t: Dictionary = Registry.get_territory(String(q))
		var waat := String(t.get("waat", ""))
		if waat == "":
			continue
		asked.append(String(q))
		names.append(String(t.get("name", NetProto.short_wallet(String(q)))))
		calls.append(Multicall.make_call(Contracts.META, Moves.BEAT, [waat]))
		calls.append(Multicall.make_call(Contracts.CHEON, Moves.SU, [String(q)]))
	if asked.is_empty():
		return {"ready": null, "note": "—", "best": {}, "block": -1, "rows": []}
	var head := await Chain.refresh_head()
	if head < 0:
		return {"ready": null, "note": "—", "best": {}, "block": -1, "rows": []}
	var res: Array = await Chain.multicall.run(calls, wallet, head)
	var rows: Array = []
	for i in asked.size():
		var b: Dictionary = res[2 * i] if res.size() > 2 * i else {}
		var s: Dictionary = res[2 * i + 1] if res.size() > 2 * i + 1 else {}
		rows.append(row(String(asked[i]), String(names[i]), b, s))
	var v := verdict(rows, head)
	v["rows"] = rows
	return v


## Pure: the WORLD launch alert, once per WORLD address on this computer. seen = the address announced before.
## {} = nothing to say (no address, or already announced).
static func launch_alert(world: String, block: int, seen: String) -> Dictionary:
	var a := world.to_lower()
	if a == "" or a == seen.to_lower():
		return {}
	var at := ("block %s" % TokenFormat.group(str(block))) if block >= 0 else "block —"
	return {"text": "WORLD is deployed at %s · verified on-chain (World watch, %s). The war table reads the board; Code waits for the launch checks." % [NetProto.short_wallet(a), at],
		"ref": a, "go": {}, "note": at}


## Pure: the war table's muster line from your party (Net.party, cleaned by NetParty.clean), this QING, you, whether the
## server keeps marks ("muster"), and the cell you picked. → {in_party, mark: Vector2i | null, line, can_mark, can_send,
## why}. A mark is coordination between friends, never a claim: the line always says so.
static func muster_state(pt: Dictionary, here: String, me: String, can_send: bool, cell: Vector2i) -> Dictionary:
	var out := {"in_party": false, "mark": null, "line": "", "can_mark": false, "can_send": can_send, "why": ""}
	if pt.is_empty() or (pt.get("members", []) as Array).size() < 2:
		out["line"] = "MUSTER · no party: arrive with friends (or Join me) to share a target cell."
		return out
	if String(pt.get("qing", "")).to_lower() != here.to_lower():
		var nm := String(Registry.get_territory(String(pt["qing"])).get("name", NetProto.short_wallet(String(pt["qing"]))))
		out["line"] = "MUSTER · your party is at %s: a mark is shared in the party's own QING." % nm
		return out
	out["in_party"] = true
	var mk: Dictionary = pt.get("mark", {})
	var n := (pt["members"] as Array).size()
	if mk.is_empty():
		out["line"] = "MUSTER · party of %d · no mark yet: pick a cell and mark it (a target between friends, not a claim)." % n
	else:
		var m := Vector2i(int(mk["di"]), int(mk["dj"]))
		out["mark"] = m
		var who := "you" if String(mk["by"]) == me.to_lower() else NetParty._name_of(pt, String(mk["by"]))
		out["line"] = "⚑ MUSTER · %s marked %s · party of %d · a target, not a claim: only a Code's receipt holds a cell." % [who, NetParty.cell_words(m.x, m.y), n]
	if not can_send:
		out["why"] = "This game server keeps no marks (no \"muster\"), or you are offline."
	elif out["mark"] is Vector2i and out["mark"] == cell:
		out["why"] = "Already the party's mark."
	else:
		out["can_mark"] = true
		out["why"] = "Tells your party: %s. Nothing is sent to the chain." % NetParty.cell_words(cell.x, cell.y)
	return out
