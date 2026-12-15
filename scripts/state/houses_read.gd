class_name HousesRead
extends RefCounted
## The houses' reads (WP 33.1; Houses is the pure half). Room lines (CHOA.Chat's LogEvent) from Houses.FROM_BLOCK to the head
## with NO address filter, a window of WINDOW blocks at a time (as The Wire reads them: rpc.pulsechain.com answers 60,480 at
## once; publicnode refuses an address-less read), kept only from registry QINGs and keeps (anyone can emit the event), only
## the ⚑ lines and the war's ⚔ and 💰 orders (`kept`). Each speaker's Soul → wallet by SoulBook (CHO.GetAddressBySoul at a block; an Aura that does not match counts
## nothing). The lines read are kept in user://cache/index/houses.json, so a launch reads only what is new.
## → {ok, result (Houses.replay), lines, head, partial (speakers or blocks not read), error}. "—" on a failed read.

const WINDOW := 30000
const CACHE_S := 120.0
const FILE := "houses"
const KEY := "28302600:v2"  ## Houses.FROM_BLOCK and what is kept (v2: the war's orders too): a new key reads again from the start

static var _cache := {}
static var _at := -1.0e9
static var _reading := false
static var _scanned_to := -1
static var _lines := {}   ## "tx#log_index" → {qing, soul, aura, text, block, log_index, tx}
static var _loaded := false


static func cached() -> Dictionary:
	return _cache


static func invalidate() -> void:
	_at = -1.0e9


static func read(force := false) -> Dictionary:
	if not force and not _reading and not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S:
		return _cache
	while _reading:
		await Engine.get_main_loop().process_frame
	if not force and not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S:
		return _cache
	_reading = true
	var r := await _read()
	_reading = false
	if bool(r.get("ok", false)):
		_cache = r
		_at = Time.get_ticks_msec() / 1000.0
	return r


static func _read() -> Dictionary:
	_load()
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "the chain's head: —"}
	var from := maxi(Houses.FROM_BLOCK, _scanned_to + 1)
	var scan_ok := true
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
	while from <= head:
		var to := mini(head, from + WINDOW - 1)
		var g: Dictionary = await Chain.rpc.get_logs(null, [Contracts.TOPIC_ROOM_CHAT], from, to)
		if not bool(g.get("ok", false)) or not (g.get("result") is Array):
			scan_ok = false
			break
		for lg in g["result"]:
			var q := String(lg.get("address", "")).to_lower()
			if reg == null or (not reg.has_territory(q) and not reg.is_keep(q)):
				continue
			var l := ChatLog.parse_room(lg)
			if l.is_empty() or not kept(String(l["text"])):
				continue
			_lines["%s#%d" % [String(l["tx"]).to_lower(), int(l["log_index"])]] = {"qing": q, "soul": String(l["soul"]),
				"aura": String(l["aura"]), "text": String(l["text"]), "block": int(l["block"]), "log_index": int(l["log_index"]), "tx": String(l["tx"]).to_lower()}
		_scanned_to = to
		from = to + 1
	_save()
	# speakers
	var pairs: Array = []
	for k in _lines:
		pairs.append([String(_lines[k]["soul"]), String(_lines[k]["aura"])])
	await SoulBook.resolve(pairs)
	var rows: Array = []
	var unread := 0
	for k in _lines:
		var l: Dictionary = _lines[k]
		var e := SoulBook.cached(String(l["soul"]))
		if String(e.get("state", "")) != "known":
			if String(e.get("state", "")) != "none":
				unread += 1
			continue
		if typeof(e.get("aura_ok")) == TYPE_BOOL and not bool(e["aura_ok"]):
			continue  # a line whose Aura does not match its Soul's wallet counts nothing
		rows.append({"wallet": String(e["wallet"]).to_lower(), "block": int(l["block"]), "log_index": int(l["log_index"]), "text": String(l["text"]),
			"qing": String(l["qing"]), "tx": String(l["tx"])})
	var res := Houses.replay(rows)
	return {"ok": true, "result": res, "lines": rows, "head": head, "scanned_to": _scanned_to,
		"partial": not scan_ok or unread > 0, "unread": unread,
		"error": "" if scan_ok else "the room lines from block %d: —" % (_scanned_to + 1)}


## The lines this scan keeps: houses (⚑), and since WP 38 the war's orders (⚔ calls to arms, 💰 bounties).
static func kept(text: String) -> bool:
	return not Houses.parse(text).is_empty() or not WarCalls.parse(text).is_empty() or not Bounties.parse(text).is_empty()


## The house lines before a block, replayed (a closed season's houses at its last block).
static func result_before(lines: Array, end_block: int) -> Dictionary:
	return Houses.replay(lines.filter(func(l): return int(l["block"]) < end_block))


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var kept := IndexCache.load_for(FILE, KEY)
	if kept.is_empty():
		return
	_scanned_to = int(kept["scanned_to"])
	for k in kept["rows"]:
		var list: Array = kept["rows"][k]
		if not list.is_empty() and list[0] is Dictionary:
			var l: Dictionary = list[0]
			l["block"] = int(l.get("block", 0))
			l["log_index"] = int(l.get("log_index", 0))
			_lines[k] = l


static func _save() -> void:
	var rows := {}
	for k in _lines:
		rows[k] = [_lines[k]]
	IndexCache.save(FILE, KEY, _scanned_to, rows, [])
