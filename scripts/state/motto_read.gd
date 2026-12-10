class_name MottoRead
extends RefCounted
## Reads a town's motto (WP 23.1, Motto). One windowed eth_getLogs of the room's lines from Motto.FROM_BLOCK to the head
## (no batches), the 📜 lines kept; each speaker's Soul → wallet (SoulBook: CHO.GetAddressBySoul, checked by the line's
## Aura); then each 📜 line's weight = its speaker's YUE.Bar(this QING) Hypobar at THAT line's block (TournamentRead.bars_at,
## one Multicall per block). A weight never changes once read (a block's state is fixed), so it is kept per line in
## user://mottos.cfg. Anything not read stays out of `weights`, and the replay says "—" from there (Motto.replay).

const PATH := "user://mottos.cfg"
const CACHE_S := 120.0
const LINES_MAX := 80  ## 📜 lines measured in one read (the rest wait for the next)

static var _weights := {}   ## _k(qing, key) → decimal string
static var _loaded := false
static var _cache := {}     ## qing → {result, lines, head, at}
static var _reading := {}


static func cached(qing: String) -> Dictionary:
	return _cache.get(qing.to_lower(), {})


static func fresh(qing: String) -> bool:
	var c := cached(qing)
	return _reading.has(qing.to_lower()) or (not c.is_empty() and Time.get_ticks_msec() / 1000.0 - float(c["at"]) < CACHE_S)


## → {ok, error, head, lines (the 📜 room lines), result (Motto.replay)}. `force` reads again inside CACHE_S.
static func read(qing: String, force := false) -> Dictionary:
	var q := qing.to_lower()
	if not force and fresh(q) and not cached(q).is_empty():
		return cached(q)
	_reading[q] = true
	var out := await _read(q)
	_reading.erase(q)
	if bool(out["ok"]):
		out["at"] = Time.get_ticks_msec() / 1000.0
		_cache[q] = out
	return out


static func _read(q: String) -> Dictionary:
	var out := {"ok": false, "error": "", "head": -1, "lines": [], "result": {}}
	var head: int = await Chain.refresh_head()
	if head < 0:
		out["error"] = "the chain's head: —"
		return out
	out["head"] = head
	var lines: Array = []
	if head >= Motto.FROM_BLOCK:
		var sc: Dictionary = await Chain.logs.scan(q, [Contracts.TOPIC_ROOM_CHAT], Motto.FROM_BLOCK, head)
		if not bool(sc["ok"]):
			out["error"] = "the room's lines from block %d: —" % Motto.FROM_BLOCK
			return out
		for lg in sc["logs"]:
			var l := ChatLog.parse_room(lg)
			if not l.is_empty() and String(l.get("qing", "")) == q and not Motto.parse(String(l["text"])).is_empty():
				lines.append(l)
	out["lines"] = Motto.sorted(lines)
	await measure(q, out["lines"])
	out["result"] = Motto.replay(out["lines"], weights_for(q, out["lines"]))
	out["ok"] = true
	return out


## The kept weights for these lines (BigInt), unread ones missing.
static func weights_for(q: String, lines: Array) -> Dictionary:
	_load()
	var w := {}
	for l in lines:
		var k := _k(q, Motto.key_of(l))
		if _weights.has(k):
			w[Motto.key_of(l)] = BigInt.from_decimal(String(_weights[k]))
	return w


## Reads the weights not kept yet: Souls → wallets, then each block's bars.
static func measure(q: String, lines: Array) -> void:
	_load()
	var todo: Array = []
	for m in Motto.to_measure(lines):
		if not _weights.has(_k(q, String(m["key"]))):
			todo.append(m)
	if todo.is_empty():
		return
	todo = todo.slice(0, LINES_MAX)
	var pairs: Array = []
	var aura := {}
	for l in lines:
		aura[String(l.get("soul", ""))] = String(l.get("aura", ""))
	for m in todo:
		pairs.append([String(m["soul"]), String(aura.get(String(m["soul"]), ""))])
	await SoulBook.resolve(pairs)
	var by_block := {}  # block → [[key, wallet]]
	for m in todo:
		var e := SoulBook.cached(String(m["soul"]))
		if String(e.get("state", "")) != "known" or (typeof(e.get("aura_ok")) == TYPE_BOOL and not bool(e["aura_ok"])):
			continue  # unread, no player, or an Aura that does not match: no weight
		var b := int(m["block"])
		if not by_block.has(b):
			by_block[b] = []
		by_block[b].append([String(m["key"]), String(e["wallet"])])
	var changed := false
	for b in by_block:
		var wallets: Array = []
		for kw in by_block[b]:
			if not wallets.has(kw[1]):
				wallets.append(kw[1])
		var r: Dictionary = await TournamentRead.bars_at(q, wallets, int(b))
		if not bool(r["ok"]):
			continue
		var hypo := {}
		for row in r["rows"]:
			hypo[String(row["wallet"])] = BigInt.to_decimal(row["hypobar"])
		for kw in by_block[b]:
			_weights[_k(q, String(kw[0]))] = String(hypo.get(String(kw[1]), "0"))  # no row: no bars here at that block
			changed = true
	if changed:
		_save()


## The kept key: the QING, the tx and the log index (letters and digits only, for the config file).
static func _k(q: String, key: String) -> String:
	return "%s_%s" % [q, key.replace("#", "_")]


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var c := ConfigFile.new()
	if c.load(PATH) == OK and c.has_section("w"):
		for k in c.get_section_keys("w"):
			_weights[k] = String(c.get_value("w", k, ""))


static func _save() -> void:
	if Levels.tool_run():
		return  # tool runs keep nothing on this computer
	var c := ConfigFile.new()
	for k in _weights:
		c.set_value("w", k, _weights[k])
	c.save(PATH)
