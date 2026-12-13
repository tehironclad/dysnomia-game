class_name RaidLog
extends RefCounted
## WAR's struck raids, indexed from the chain alone (WP 29.6, LEARNINGS §178): a raid that strikes mints H2O (to the
## raider's wallet in Entropy World, to the YUE in Maria's), so a struck raid is found by its mint: H2O's mint logs (one
## eth_getLogs topic filter, chunked), each new transaction read once (never batched) and kept when it is a call to WAR with
## Faa's calldata, status 1, and H2O minted in its receipt. A dry raid mints nothing and is not here: only strikes are news.
## A row: {tx, block, index, wallet, qing, pos (the ladder place, from 1), h2o (hex wei)}. Like WorldClaims, the index lives
## for the session (static) and a refresh only reads what is new.

const MAX_TX_READS := 60

static var _rows := {}  ## tx hash → [rows] ([] = read: no struck raid)
static var _scanned_to := -1
static var _pending: Array = []
static var _key := ""
static var _busy := false


## Pure: Faa's calldata → {qing, pos}; {} when it is not Faa.
static func decode_faa(input: String) -> Dictionary:
	var d := input.to_lower()
	if not d.begins_with(Contracts.SELECTORS["Faa(address,uint256)"]) or d.length() < 10 + 64 * 2:
		return {}
	return {"qing": "0x" + d.substr(10 + 24, 40), "pos": ("0x" + d.substr(74, 64)).hex_to_int()}


## Pure: the struck raids in a transaction and its receipt ([] none): a direct Faa with H2O minted, or a Multicall3 batch
## of Faa calls where every call struck (as many H2O mints as Faa calls: the owner's 10 raids at block 28,294,723), the i-th
## Faa paired with the i-th mint; a batch where some ran dry cannot say which struck, so it proves none (LEARNINGS §178).
static func raid_rows(tx: Dictionary, receipt: Dictionary, war: String, h2o: String) -> Array:
	if WorldClaims._f(receipt, "status") != "0x1":
		return []
	var calls := WorldClaims.calls_to(tx, war, Contracts.SELECTORS["Faa(address,uint256)"])
	if calls.is_empty():
		return []
	var ms := WorldClaims.mints(receipt, h2o)
	var direct := WorldClaims._f(tx, "to").to_lower() == war.to_lower()
	if ms.is_empty() or (not direct and ms.size() != calls.size()):
		return []
	var out: Array = []
	var txi := WorldClaims._f(receipt, "transactionIndex", "0x0").hex_to_int()
	var blk := WorldClaims._f(receipt, "blockNumber", "0x0").hex_to_int()
	for k in (1 if direct else calls.size()):
		var f := decode_faa(String(calls[k]))
		var wei := BigInt.from_hex(String(ms[k]["wei"]))
		if direct:  # a direct raid: every H2O mint in it is its strike
			for j in range(1, ms.size()):
				wei = BigInt.add(wei, BigInt.from_hex(String(ms[j]["wei"])))
		if f.is_empty() or BigInt.is_zero(wei):
			return []
		out.append({"tx": WorldClaims._f(receipt, "transactionHash", WorldClaims._f(tx, "hash")).to_lower(), "block": blk,
			"index": txi * 1000 + k, "wallet": WorldClaims._f(tx, "from").to_lower(), "qing": String(f["qing"]), "pos": int(f["pos"]),
			"h2o": "0x" + BigInt.to_hex(wei)})
	return out


## The first struck raid of a transaction, or {}.
static func raid_row(tx: Dictionary, receipt: Dictionary, war: String, h2o: String) -> Dictionary:
	var rs := raid_rows(tx, receipt, war, h2o)
	return rs[0] if not rs.is_empty() else {}


## Every struck raid so far, oldest first.
static func rows() -> Array:
	var out: Array = []
	for t in _rows:
		out.append_array(_rows[t])
	out.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) < int(b["index"])))
	return out


## Pure: the raids after a cursor ({block, index}; {} = the first look: nothing is news), and the new cursor.
static func since(all: Array, cursor: Dictionary) -> Dictionary:
	var out: Array = []
	for r in all:
		if cursor.is_empty():
			continue
		if int(r["block"]) > int(cursor["block"]) or (int(r["block"]) == int(cursor["block"]) and int(r["index"]) > int(cursor["index"])):
			out.append(r)
	var cur := cursor
	if not all.is_empty():
		var last: Dictionary = all[-1]
		cur = {"block": int(last["block"]), "index": int(last["index"])}
	return {"raids": out.slice(maxi(0, out.size() - LandWatch.MAX_EVENTS)), "cursor": cur}


## Pure: a raid in words. name_of(wallet) → a name; town_of(qing) → a town's name; me: the watching wallet.
static func line(r: Dictionary, name_of: Callable, town_of: Callable, me: String = "") -> String:
	var w := String(r["wallet"])
	var who := "You" if me != "" and w == me.to_lower() else LandWatch._name(name_of, w)
	var town := String(town_of.call(String(r["qing"]))) if town_of.is_valid() else NetProto.short_wallet(String(r["qing"]))
	return "%s struck the ladder at %s (place %d): %s H2O (mint, block %s)" % [who, town, int(r["pos"]),
		TokenFormat.wei_to_tokens(BigInt.from_hex(String(r["h2o"]))), TokenFormat.group(str(int(r["block"])))]


## Brings the index up to the head. {ok, scanned_to, partial, why}.
static func refresh(war: String, h2o: String, from_block: int) -> Dictionary:
	while _busy:
		await Engine.get_main_loop().process_frame
	_busy = true
	var r: Dictionary = await _refresh(war, h2o, from_block)
	_busy = false
	return r


static func _refresh(war: String, h2o: String, from_block: int) -> Dictionary:
	if war == "" or h2o == "":
		return {"ok": false, "why": "WAR is not deployed"}
	var k := war.to_lower() + "|" + h2o.to_lower()
	if k != _key:
		_key = k
		_rows = {}
		_pending = []
		_scanned_to = maxi(WorldClaims.FROM_BLOCK, from_block) - 1
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "why": "chain head unavailable"}
	if head > _scanned_to:
		var r: Dictionary = await Chain.logs.scan(h2o, [Contracts.TOPIC_TRANSFER, WorldClaims.ZERO_TOPIC], _scanned_to + 1, head)
		for l in r.get("logs", []):
			var h := String(l.get("transactionHash", "")).to_lower()
			if h != "" and not _rows.has(h) and not _pending.has(h):
				_pending.append(h)
		_scanned_to = int(r.get("scanned_to", _scanned_to))
		if not r.get("ok", false):
			return {"ok": false, "scanned_to": _scanned_to, "why": "the H2O mint logs did not read past block %d" % _scanned_to}
	var reads := 0
	while not _pending.is_empty() and reads < MAX_TX_READS:
		var h := String(_pending[0])
		var t: Dictionary = await Chain.rpc.request("eth_getTransactionByHash", [h])
		var rc: Dictionary = await Chain.rpc.get_receipt(h)
		reads += 1
		if not t.get("ok", false) or not rc.get("ok", false) or not (t.get("result") is Dictionary) or not (rc.get("result") is Dictionary):
			break
		_pending.pop_front()
		_rows[h] = raid_rows(t["result"], rc["result"], war, h2o)
	return {"ok": true, "scanned_to": _scanned_to, "partial": not _pending.is_empty(), "why": ""}
