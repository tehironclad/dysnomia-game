class_name KeepRead
extends RefCounted
## The keeps' reads (WP 28.4; KeepBook is the pure half): eGWAT's NewQing logs from the WORLD's creation block (Chain.logs,
## windows halved where a node refuses), then for each new keep one Multicall3 run at one block (name, symbol, GWAT(), Asset(),
## HECKE.Compliment(Waat)) and its transaction's sender. Kept: a keep is read once; only new logs are scanned. Before WORLD
## is live, or with no verified GWAT: {ok: false}. Only believed keeps are returned (KeepBook.believed).

const CACHE_S := 120.0

static var _keeps := {}  ## address → keep (with name, symbol, spawner, lat, lon) or {} (read, not believed)
static var _scanned_to := -1
static var _gwat := ""
static var _at := -1.0e9
static var _reading := false
static var _last := {}


static func cached() -> Dictionary:
	return _last


static func fresh() -> bool:
	return _reading or (not _last.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S)


## {ok, keeps: [believed keeps, oldest first], head, error}.
static func read() -> Dictionary:
	if fresh() and not _reading:
		return _last
	while _reading:
		await Engine.get_main_loop().process_frame
	if fresh():
		return _last
	_reading = true
	var r := await _read()
	_reading = false
	_last = r
	_at = Time.get_ticks_msec() / 1000.0 if bool(r.get("ok", false)) else -1.0e9
	return r


static func _read() -> Dictionary:
	var root = Engine.get_main_loop().root
	var world_node = root.get_node_or_null("/root/World")
	var chain = root.get_node_or_null("/root/Chain")
	if world_node == null or chain == null or not world_node.is_live():
		return {"ok": false, "error": "WORLD is not live"}
	var gwat := String(world_node.address_of("GWAT"))
	if gwat == "":
		return {"ok": false, "error": "no verified GWAT"}
	if gwat != _gwat:
		_gwat = gwat
		_keeps.clear()
		_scanned_to = maxi(0, int(world_node.deployed_block())) - 1
	var head: int = await chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "the head did not read"}
	if head > _scanned_to:
		var sc: Dictionary = await chain.logs.scan(gwat, [Contracts.TOPIC_NEW_QING], _scanned_to + 1, head)
		var fresh_keeps: Array = KeepBook.from_logs(sc["logs"], gwat).filter(func(k): return not _keeps.has(k["address"]))
		if not fresh_keeps.is_empty():
			await _read_keeps(chain, fresh_keeps, head)
		_scanned_to = int(sc["scanned_to"])
		if not sc["ok"]:
			return {"ok": false, "error": "eGWAT's logs did not read past block %d" % _scanned_to}
	var out: Array = []
	for a in _keeps:
		if not (_keeps[a] as Dictionary).is_empty():
			out.append(_keeps[a])
	out.sort_custom(func(x, y): return int(x["block"]) < int(y["block"]))
	return {"ok": true, "keeps": out, "head": head, "error": ""}


static func _read_keeps(chain, ks: Array, head: int) -> void:
	var calls: Array = []
	for k in ks:
		var a := String(k["address"])
		calls.append(Multicall.make_call(a, "name()"))
		calls.append(Multicall.make_call(a, "symbol()"))
		calls.append(Multicall.make_call(a, "GWAT()"))
		calls.append(Multicall.make_call(a, "Asset()"))
		calls.append(Multicall.make_call(Contracts.HECKE, "Compliment(uint256)", [k["waat"]]))
		calls.append(Multicall.make_call(a, "Entropy()"))
		calls.append(Multicall.make_call(a, "CoverCharge()"))
		calls.append(Multicall.make_call(a, "BouncerDivisor()"))
	var res: Array = await chain.multicall.run(calls, "", head)
	for i in ks.size():
		var k: Dictionary = ks[i]
		var b := i * 8
		if res.size() < b + 8:
			continue  # unread: read again next time
		var nm = Multicall.value(res[b], ["string"])
		var sy = Multicall.value(res[b + 1], ["string"])
		var gw = Multicall.value(res[b + 2], ["bool"])
		var asset = Multicall.value(res[b + 3], ["address"])
		var comp = Multicall.value(res[b + 4], ["uint256", "uint256"])
		var reads := {"name": String(nm[0]) if nm != null else "", "symbol": String(sy[0]) if sy != null else "",
			"gwat": bool(gw[0]) if gw != null else null, "asset": String(asset[0]) if asset != null else ""}
		if not KeepBook.believed(k, reads):
			_keeps[k["address"]] = {}
			continue
		k["name"] = reads["name"]
		k["symbol"] = reads["symbol"]
		if comp != null:
			var ll := Coords.project(String(comp[0]), String(comp[1]))
			k["lat"] = ll[0]
			k["lon"] = ll[1]
		var t: Dictionary = await chain.rpc.request("eth_getTransactionByHash", [k["tx"]])
		k["spawner"] = String(t["result"].get("from", "")).to_lower() if t.get("ok", false) and t["result"] is Dictionary else ""
		_keeps[k["address"]] = k
		# WP 30.1: the keep as a place you can visit (the Registry's keep list; never in its MAP list)
		var dec := func(v) -> String: return BigInt.to_decimal(BigInt.from_hex(String(v[0]))) if v != null else ""
		var rec := KeepBook.registry_record(k, [String(comp[0]), String(comp[1])] if comp != null else [],
			{"entropy": dec.call(Multicall.value(res[b + 5], ["uint256"])), "cover_charge": dec.call(Multicall.value(res[b + 6], ["uint256"])),
			"bouncer_divisor": dec.call(Multicall.value(res[b + 7], ["uint256"]))})
		var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
		if reg != null and reg.has_method("add_keep"):
			reg.add_keep(rec)
