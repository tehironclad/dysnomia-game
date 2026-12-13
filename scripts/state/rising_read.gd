class_name RisingRead
extends RefCounted
## Finds a town's risings on the chain (WP 21.3; Risings is the pure half). For each tier the town has reached that the
## book lacks: halve the block range on the known players' total (one Multicall of their YUE.Bar(qing) at each block
## read, ~25 reads from LOW_BLOCK, a few from a recent read), then read that block's transactions for the Su that did
## it. Each found rising is kept (Risings.keep). Any failed read stops it: nothing is guessed, nothing half-kept.


## The known players' total at `block` (BigInt), or null when a read failed. A YUE with no code yet at that block
## answers empty: it had no bar then (0). A call that reverts is a failure, never a 0.
static func total_at(calls: Array, block: int):
	var res: Array = await Chain.multicall.run(calls, "", block)
	var t := PackedInt64Array()
	for r in res:
		if r == null or r.has("chunk_error") or not r["ok"]:
			return null
		var d := String(r["data"])
		if d.length() < 2 + 64:
			continue  # no code at that block: no bar
		var v = Multicall.value(r, ["uint256", "uint256"])
		if v == null:
			return null
		t = BigInt.add(t, BigInt.from_hex(v[0]))
	return t


## Fills `qing`'s missing risings up to the tier of `total_now` (read at `head`). `floor_block`: a block where the total
## is known to be below the first missing tier (a recent read's block), else Risings.LOW_BLOCK. `players`: Players.all().
## Returns {ok, found: [records], why}; `book` (Risings.load_book) gains each found rising.
static func fill(qing: String, total_now, head: int, players: Array, book: Dictionary, floor_block: int = Risings.LOW_BLOCK,
		book_path: String = Risings.PATH) -> Dictionary:
	var want := Risings.missing(total_now, book)
	if want.is_empty():
		return {"ok": true, "found": [], "why": ""}
	if head <= 0 or players.is_empty():
		return {"ok": false, "found": [], "why": "no head block or no known players"}
	var calls: Array = []
	var known := {}  # wallet → its YUE
	for p in players:
		calls.append(Multicall.make_call(String(p["yue"]), "Bar(address)", [qing]))
		known[String(p["wallet"]).to_lower()] = String(p["yue"]).to_lower()
	var found: Array = []
	for t in want:
		var th := Risings.threshold(int(t))
		var lo := maxi(floor_block, Risings.LOW_BLOCK)
		if book.has(int(t) - 1):
			lo = maxi(lo, int(book[int(t) - 1]["block"]) - 1)
		var at_lo = await total_at(calls, lo)
		if at_lo == null:
			return {"ok": false, "found": found, "why": "read at block %d failed" % lo}
		if BigInt.cmp(at_lo, th) >= 0:
			if lo == Risings.LOW_BLOCK:
				return {"ok": false, "found": found, "why": "already at %s by block %d" % [Development.tier_name(int(t)), lo]}
			lo = Risings.LOW_BLOCK  # the floor was too high: from the start
			at_lo = await total_at(calls, lo)
			if at_lo == null or BigInt.cmp(at_lo, th) >= 0:
				return {"ok": false, "found": found, "why": "read at block %d failed" % lo}
		var hi := head
		var at_hi = await total_at(calls, hi)
		if at_hi == null or BigInt.cmp(at_hi, th) < 0:
			return {"ok": false, "found": found, "why": "the total at block %d is not past the line" % hi}
		while true:
			var m := Risings.mid(lo, hi)
			if m < 0:
				break
			var v = await total_at(calls, m)
			if v == null:
				return {"ok": false, "found": found, "why": "read at block %d failed" % m}
			if BigInt.cmp(v, th) >= 0:
				hi = m
			else:
				lo = m
		var blk: Dictionary = await Chain.rpc.request("eth_getBlockByNumber", ["0x%x" % hi, true])
		if not blk.get("ok", false) or not (blk.get("result") is Dictionary):
			return {"ok": false, "found": found, "why": "block %d could not be read" % hi}
		var txs: Array = blk["result"].get("transactions", [])
		var sus := Risings.su_in(txs, qing, known)
		if sus.is_empty():
			sus = await _relayed(txs, qing, known)
		var r := Risings.record(int(t), hi, sus)
		Risings.keep(qing, r, book_path)
		book[int(t)] = r
		found.append(r)
	return {"ok": true, "found": found, "why": ""}


## A Su made through a contract (Risings.relayed_candidates): each candidate's receipt, the sender's YUE reactions. A
## receipt that can't be read names no one (the rising keeps "raiser —").
static func _relayed(txs: Array, qing: String, known: Dictionary) -> Array:
	var out: Array = []
	for c in Risings.relayed_candidates(txs, qing, known, []):
		var rc: Dictionary = await Chain.rpc.request("eth_getTransactionReceipt", [String(c["hash"])])
		if not rc.get("ok", false) or not (rc.get("result") is Dictionary):
			continue
		var s := Risings.relayed(c, rc["result"], String(known.get(String(c["from"]), "")))
		if not s.is_empty():
			out.append(s)
	return out
