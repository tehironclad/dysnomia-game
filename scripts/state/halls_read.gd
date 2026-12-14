class_name HallsRead
extends RefCounted
## The houses' halls over the moon (WP 37.1): HousesRead's standing houses, then each member's towns (Yan, then Bar at every
## registry QING and keep, at one block, in Multicall3 passes) → HouseHalls.halls. Shared 10 min. {ok, halls, block, partial,
## error}; a member whose reads failed is left out (partial), never counted as towerless.

const CACHE_S := 600.0

static var _cache := {}
static var _at := -1.0e9
static var _reading := false


static func cached() -> Dictionary:
	return _cache


static func read(force := false) -> Dictionary:
	while _reading:
		await Engine.get_main_loop().process_frame
	var now := Time.get_ticks_msec() / 1000.0
	if not force and not _cache.is_empty() and now - _at < CACHE_S:
		return _cache
	_reading = true
	var r: Dictionary = await _read()
	_reading = false
	if bool(r.get("ok", false)):
		_cache = r
		_at = now
	return r


static func _read() -> Dictionary:
	var hr: Dictionary = await HousesRead.read()
	if not bool(hr.get("ok", false)):
		return {"ok": false, "error": "the houses' lines: " + String(hr.get("error", "—"))}
	var res: Dictionary = hr["result"]
	var wallets: Array = []
	for k in res.get("houses", {}):
		if Houses.stands(res, k):
			for w in res["houses"][k]["members"]:
				wallets.append(String(w))
	if wallets.is_empty():
		return {"ok": true, "halls": [], "block": -1, "partial": bool(hr.get("partial", false)), "error": ""}
	var block: int = await Chain.refresh_head()
	if block <= 0:
		return {"ok": false, "error": "the chain's head: —"}
	var towns := await towns_of(wallets, block)
	return {"ok": true, "halls": HouseHalls.halls(res, towns), "block": block,
		"partial": towns.size() < wallets.size() or bool(hr.get("partial", false)), "error": ""}


## wallet → {qing: true} for the QINGs (and keeps) where it has Hypobar, at `block`; a wallet whose reads failed is left out.
static func towns_of(wallets: Array, block: int) -> Dictionary:
	var out := {}
	var c1: Array = []
	for w in wallets:
		c1.append(Multicall.make_call(Contracts.CHAN, "Yan(address)", [String(w)]))
	var r1: Array = await Chain.multicall.run(c1, "", block)
	var yues := {}
	for i in wallets.size():
		var v = Multicall.value(r1[i], ["address"])
		if v == null:
			continue
		var y := String(v[0]).to_lower()
		if y == "0x0000000000000000000000000000000000000000":
			out[String(wallets[i]).to_lower()] = {}
		else:
			yues[String(wallets[i]).to_lower()] = y
	var qings: Array = []
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
	if reg != null:
		for t in reg.all():
			qings.append(String(t["address"]).to_lower())
		for k in reg.keeps():
			var a := (String(k.get("address", "")) if k is Dictionary else String(k)).to_lower()
			if a != "" and not qings.has(a):
				qings.append(a)
	if qings.is_empty() or yues.is_empty():
		return out
	var ws: Array = yues.keys()
	var c2: Array = []
	for w in ws:
		for q in qings:
			c2.append(Multicall.make_call(yues[w], "Bar(address)", [q]))
	var r2: Array = await Chain.multicall.run(c2, "", block)
	for wi in ws.size():
		var here := {}
		var ok := true
		for qi in qings.size():
			var v2 = Multicall.value(r2[wi * qings.size() + qi], ["uint256", "uint256"])
			if v2 == null:
				ok = false
				break
			if not BigInt.is_zero(BigInt.from_hex(v2[0])):
				here[qings[qi]] = true
		if ok:
			out[ws[wi]] = here
	return out
