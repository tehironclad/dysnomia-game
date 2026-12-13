class_name LandRushRead
extends RefCounted
## The land rush's read (WP 28.1; LandRush is the pure half): the chain's own claims index (WorldClaims.refresh: VITUS's
## mint logs from the WORLD's creation block, each new transaction read once), then LandRush.board over every proven take.
## The index keeps what it has read, so a refresh only reads what is new. Before WORLD is live there is nothing to read:
## {ok: false, live: false}. A failed index read is {ok: false, error}: "—", never an empty board. At most every CACHE_S.

const CACHE_S := 120.0

static var _cache := {}
static var _at := -1.0e9
static var _reading := false


static func cached() -> Dictionary:
	return _cache


## WP 29.1: the land watch saw a new take: the next read builds the board again.
static func invalidate() -> void:
	_at = -1.0e9


static func fresh() -> bool:
	return _reading or (not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S)


## {ok, live, board (LandRush.board), head (the block the index read to), partial (more takes to read), error}.
static func read() -> Dictionary:
	if fresh() and not _reading:
		return _cache
	while _reading:
		await Engine.get_main_loop().process_frame
	if fresh():
		return _cache
	_reading = true
	var r := await _read()
	_reading = false
	_cache = r
	# "Not live" is never kept: World watch may not have checked yet (the front door asks at once); a live read is kept CACHE_S.
	_at = Time.get_ticks_msec() / 1000.0 if bool(r.get("live", false)) else -1.0e9
	if bool(r.get("partial", false)):
		_at -= CACHE_S - 10.0  # WP 30.4: a partial board is read again in ~10 s, not 120
	return r


static func _read() -> Dictionary:
	var world_node = Engine.get_main_loop().root.get_node_or_null("/root/World")
	if world_node == null or not world_node.is_live():
		return {"ok": false, "live": false, "error": "WORLD is not live"}
	var world := String(world_node.address_of("WORLD"))
	var vitus := String(world_node.point("WORLD", "vitus"))
	if world == "" or vitus == "":
		return {"ok": false, "live": true, "error": "WORLD's VITUS is not read yet"}
	var ix: Dictionary = await WorldClaims.refresh(world, vitus, world_node.deployed_block())
	if not ix.get("ok", false):
		return {"ok": false, "live": true, "error": String(ix.get("why", "the claims index did not read"))}
	var head := int(ix.get("scanned_to", -1))
	var rows := WorldClaims.rows()
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
	var centres := {}  # WP 29.4: each town's seat (its centre cell)
	for r in rows:
		var q := String(r["qing"])
		if reg != null and not centres.has(q):
			var t: Dictionary = reg.get_territory(q)
			var ck := LandRush.centre_key(String(t.get("lat_word", "")), String(t.get("lon_word", "")))
			if ck != "":
				centres[q] = ck
	return {"ok": true, "live": true, "board": LandRush.board(rows, head, centres), "head": head,
		"crowns": LandRush.crowns(rows, head, centres) if not bool(ix.get("partial", false)) else [],  # WP 30.2; 30.4: never from a partial read
		"partial": bool(ix.get("partial", false)), "error": ""}
