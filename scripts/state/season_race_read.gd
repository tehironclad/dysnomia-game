class_name SeasonRaceRead
extends RefCounted
## The season race's reads (WP 21.4; SeasonRace is the pure half). Every town with bars (DevelopmentSnapshot: shipped +
## this computer's) plus any asked for, each town's total over the known players (YUE.Bar(q).Hypobar) at three blocks:
## the last season's first block, this season's first block and now. 30 towns × 57 players is ~1,710 calls a block, six
## Multicall3 chunks. A past block's totals never change, so they are read once per player list (both ends of a season's
## gain over the SAME players); only now is read again, at most every CACHE_S. A town with a failed call at a block is
## unread there ("—"), and read again next time. Also the two seasons' names (their first blocks' hashes, Season.name_of).
## The known players are a floor (Players): towns' totals over players outside the list are not seen.

const CACHE_S := 300.0

static var _cache := {}
static var _at := -1.0e9
static var _reading := false
static var _past := {}  ## "<block>|<players' key>" → {address → total or null}


static func cached() -> Dictionary:
	return _cache


## The last read is younger than CACHE_S (or one is under way).
static func fresh() -> bool:
	return _reading or (not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S)


## {ok, head, start, prev_start, now: rows, last: rows (the ended season), name, last_name, error}. `extra`: addresses to
## include beside the snapshot's towns (the one you stand in).
static func read(extra: Array = []) -> Dictionary:
	var now_s := Time.get_ticks_msec() / 1000.0
	if not _cache.is_empty() and now_s - _at < CACHE_S and _covers(extra):
		return _cache
	while _reading:
		await Engine.get_main_loop().process_frame
	if not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S and _covers(extra):
		return _cache
	_reading = true
	var r := await _read(extra)
	_reading = false
	if r["ok"]:
		_cache = r
		_at = Time.get_ticks_msec() / 1000.0
	return r


static func _covers(extra: Array) -> bool:
	var have := {}
	for t in _cache.get("towns", []):
		have[String(t["address"])] = true
	for a in extra:
		if not have.has(String(a).to_lower()):
			return false
	return true


static func _read(extra: Array) -> Dictionary:
	var head := await Chain.refresh_head()
	if head <= 0:
		return {"ok": false, "error": "the head block could not be read"}
	var start := Season.start(head)
	var prev := maxi(0, start - Season.SEASON_BLOCKS)
	var seen := {}
	var towns: Array = []
	for a in DevelopmentSnapshot.addresses() + extra:
		var q := String(a).to_lower()
		if q == "" or seen.has(q):
			continue
		seen[q] = true
		var t: Dictionary = Registry.get_territory(q)
		towns.append({"address": q, "name": String(t.get("name", DevelopmentSnapshot.lookup(q).get("name", q.left(10))))})
	var players: Array = []
	for p in Players.all():
		if String(p.get("yue", "")) != "":
			players.append(p)
	if towns.is_empty() or players.is_empty():
		return {"ok": false, "error": "no towns or no known players"}
	var at_prev: Dictionary = await _past_totals(towns, players, prev)
	var at_start: Dictionary = await _past_totals(towns, players, start)
	var at_head: Dictionary = await _totals(towns, players, head)
	var names := await _names([start, prev])
	return {"ok": true, "head": head, "start": start, "prev_start": prev, "towns": towns, "players": players.size(),
		"now": SeasonRace.rows(towns, at_start, at_head), "last": SeasonRace.rows(towns, at_prev, at_start),
		"name": String(names.get(start, "")), "last_name": String(names.get(prev, ""))}


## A past block's totals: kept per (block, player list); only towns unread there (new, or a failed read) are read.
static func _past_totals(towns: Array, players: Array, block: int) -> Dictionary:
	var yues: Array = []
	for p in players:
		yues.append(String(p["yue"]).to_lower())
	var key := "%d|%d" % [block, "|".join(yues).hash()]
	var have: Dictionary = _past.get(key, {})
	var need: Array = []
	for t in towns:
		if have.get(String(t["address"])) == null:
			need.append(t)
	if not need.is_empty():
		var got := await _totals(need, players, block)
		for a in got:
			have[a] = got[a]
		_past[key] = have
	return have


## address → total at `block` (BigInt), null for a town any of whose calls failed. A YUE with no code yet at that block
## answers empty: no bar then (0); a revert is a failure, never a 0.
static func _totals(towns: Array, players: Array, block: int) -> Dictionary:
	var per := players.size()
	var calls: Array = []
	for t in towns:
		for p in players:
			calls.append(Multicall.make_call(String(p["yue"]), "Bar(address)", [t["address"]]))
	var res: Array = await Chain.multicall.run(calls, "", block)
	var out := {}
	for i in towns.size():
		var t := PackedInt64Array()
		var ok := true
		for j in per:
			var r = res[i * per + j]
			if r == null or r.has("chunk_error") or not r["ok"]:
				ok = false
				break
			if String(r["data"]).length() < 2 + 64:
				continue
			var v = Multicall.value(r, ["uint256", "uint256"])
			if v == null:
				ok = false
				break
			t = BigInt.add(t, BigInt.from_hex(v[0]))
		out[String(towns[i]["address"])] = t if ok else null
	return out


## The seasons' names from their first blocks' hashes (Season.names keeps them for the HUD clock too).
static func _names(blocks: Array) -> Dictionary:
	var out := {}
	for b in blocks:
		var i := Season.index(int(b))
		if Season.names.has(i):
			out[b] = Season.names[i]
			continue
		var r: Dictionary = await Chain.rpc.get_block(int(b))
		if r.get("ok", false) and r.get("result") is Dictionary:
			var nm := Season.name_of(String(r["result"].get("hash", "")))
			if nm != "":
				Season.names[i] = nm
				out[b] = nm
	return out


## Your own Hypobar at `qing` at the season's first block and at `head` (YUE.Bar, one call each): [before, after], a
## null for a failed read; a YUE with no code yet at the first block had no bar then (0).
static func mine(yue: String, qing: String, start: int, head: int) -> Array:
	var out: Array = []
	for b in [start, head]:
		var r: Dictionary = await Chain.rpc.eth_call(yue, Abi.encode_call("Bar(address)", [qing]), "", b)
		if not r["ok"]:
			out.append(null)
			continue
		var d := String(r["result"])
		if d.length() < 2 + 128:
			out.append(PackedInt64Array() if d.length() <= 2 else null)
			continue
		out.append(BigInt.from_hex("0x" + d.substr(2, 64)))
	return out
