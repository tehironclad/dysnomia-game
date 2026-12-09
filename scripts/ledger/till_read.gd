class_name TillRead
extends RefCounted
## Reads the town's till (WP 20.10, LEARNINGS §126; rules in Till): the QING's own Withdrawal logs (one eth_getLogs on its
## address, else LogScanner's windows), then one Multicall3 call at the head block for each token's symbol, decimals and balanceOf(QING),
## then, with a wallet, Withdraw(token, its whole balance) simulated from that wallet for each token the till holds
## (eth_call one at a time: no batches; nothing is sent). A failed read is "—", never "nothing withdrawn" or "empty".

const FALLBACK_FROM := 22_000_000  ## before the first LAU (22,815,864) and every QING

static var _cache := {}  ## qing → {at_ms, read} (the post office and the Venue share a read for a minute)
const KEEP_MS := 60_000


## {ok, qing, block, rows, meta: {token: {symbol, decimals}}, holdings: [{token, wei (decimal) | null, may, why}], error}
static func read(qing: String, asset: String, wallet: String = "", fresh := false) -> Dictionary:
	qing = qing.to_lower()
	if qing.length() != 42:
		return {"ok": false, "error": "no QING"}
	var key := "%s|%s" % [qing, wallet.to_lower()]
	var c: Dictionary = _cache.get(key, {})
	if not fresh and not c.is_empty() and Time.get_ticks_msec() - int(c["at_ms"]) < KEEP_MS:
		return c["read"]
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "qing": qing, "error": "the head block could not be read"}
	var logs = await _logs(qing, head)
	if logs == null:
		return {"ok": false, "qing": qing, "block": head, "error": "the QING's Withdrawal logs could not be read"}
	var rs := Till.rows(logs, qing)
	var toks := Till.tokens(qing, asset, rs)
	var calls: Array = []
	for t in toks:
		calls.append(Multicall.make_call(t, "symbol()"))
		calls.append(Multicall.make_call(t, "decimals()"))
		calls.append(Multicall.make_call(t, "balanceOf(address)", [qing]))
	var res: Array = await Chain.multicall.run(calls, "", head)
	var meta := {}
	var holdings: Array = []
	for i in toks.size():
		var t: String = toks[i]
		var m := {}
		var sv = Multicall.value(res[i * 3], ["string"]) if i * 3 < res.size() and res[i * 3] != null else null
		if sv != null:
			m["symbol"] = String(sv[0])
		var dv = Multicall.value(res[i * 3 + 1], ["uint8"]) if i * 3 + 1 < res.size() and res[i * 3 + 1] != null else null
		if dv != null:
			m["decimals"] = int(BigInt.to_int(BigInt.from_hex(dv[0])))
		meta[t] = m
		var bv = Multicall.value(res[i * 3 + 2], ["uint256"]) if i * 3 + 2 < res.size() and res[i * 3 + 2] != null else null
		holdings.append({"token": t, "wei": BigInt.to_decimal(BigInt.from_hex(bv[0])) if bv != null else null, "may": null, "why": "not checked"})
	var out := {"ok": true, "qing": qing, "block": head, "rows": rs, "meta": meta, "holdings": holdings}
	if wallet.length() == 42:
		for h in holdings:
			if h["wei"] == null or String(h["wei"]) == "0":
				continue
			var data := Abi.encode_call(Till.SIG, [String(h["token"]), String(h["wei"])])
			var sim: Dictionary = await Chain.rpc.eth_call(qing, data, wallet.to_lower(), "0x%x" % head)
			var v := Till.verdict(sim)
			h["may"] = v["may"]
			h["why"] = v["why"]
	_cache[key] = {"at_ms": Time.get_ticks_msec(), "read": out}
	return out


static func forget(qing: String) -> void:
	for k in _cache.keys():
		if String(k).begins_with(qing.to_lower()):
			_cache.erase(k)


static func _logs(qing: String, head: int):
	var topics := [Contracts.TOPIC_QING_WITHDRAWAL]
	var r: Dictionary = await Chain.rpc.get_logs(qing, topics, 0, head)
	if r.get("ok", false) and r.get("result") is Array:
		return r["result"]
	var sc: Dictionary = await Chain.logs.scan(qing, topics, FALLBACK_FROM, head)  # windows, halved where a node refuses
	return sc["logs"] if bool(sc.get("ok", false)) else null
