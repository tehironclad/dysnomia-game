class_name SideRead
extends RefCounted
## Raven against Eagle's reads (WP 32.1; SideWar is the pure half). Every land holder's side = the side their own bars lean
## to (Moiety.of_bars) over every QING and keep: CHAN.Yan(wallet) → YUE, then YUE.Bar(QING) for each, all at one block.
## A holder is read again when they took land after their side's block (a Code is a Su: it moved their bars) or after
## STALE_S. Sides are kept in user://cache/index/sides.json with their blocks (a cache: losing it costs reads, never a fact).
## Closed seasons' side crowns read the holders' sides AT the season's last block; a node that cannot answer for that block
## leaves the crown unread ("—"), never a side read today. Before WORLD is live: {ok: false, live: false}.

const CACHE_S := 120.0
const STALE_S := 1800.0
const FILE := "sides"
const VERSION := 2  ## 2: crowns carry counts per side (houses, WP 33.1)

static var _cache := {}
static var _at := -1.0e9
static var _reading := false
## wallet → {side, hypo, epi, block, at (unix s when read)}
static var _sides := {}
## season → SideWar.crown result
static var _crowns := {}
static var _loaded_key := ""


static func cached() -> Dictionary:
	return _cache


static func invalidate() -> void:
	_at = -1.0e9


## The side of one wallet as last read ({} unknown): for name tags, the war table.
## WP 33.1: the side it fights for (its standing house, its chosen moiety, else its bars), {} while the houses or its bars
## are unread. bars: a Moiety.of_bars result to use when this wallet holds no land (yours, from Session.bars).
static func side_known(wallet: String, bars = null) -> Dictionary:
	var w := wallet.to_lower()
	var c = _cache.get("sides", {}).get(w)
	if c is Dictionary:
		return c
	var hr: Dictionary = HousesRead.cached()
	if not bool(hr.get("ok", false)):
		return {}
	var s = _sides.get(w)
	if not (s is Dictionary) and bars is Dictionary:
		s = bars
	if s is Dictionary:
		var d: Dictionary = (s as Dictionary).duplicate()
		d["bars_side"] = String(d.get("side", ""))
		d["side"] = Houses.side_of(hr["result"], w, String(d.get("side", "")))
		return d
	var chosen := Houses.side_of(hr["result"], w, "")
	return {"side": chosen} if chosen != "" else {}


## {ok, live, tally (SideWar.tally), sides (wallet → Moiety.of_bars), block (newest side read), oldest (oldest side read),
## head (the claims index's block), crowns ([SideWar.crown] for closed seasons), partial, error}.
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
	_cache = r
	_at = Time.get_ticks_msec() / 1000.0 if bool(r.get("ok", false)) else -1.0e9
	return r


static func _read() -> Dictionary:
	var lr: Dictionary = await LandRushRead.read()
	if not bool(lr.get("ok", false)):
		return {"ok": false, "live": bool(lr.get("live", false)), "error": String(lr.get("error", "the land rush did not read"))}
	var world_node = Engine.get_main_loop().root.get_node_or_null("/root/World")
	var key := String(world_node.address_of("WORLD")) if world_node != null else ""
	_load(key)
	var rows := WorldClaims.rows()
	var head := int(lr.get("head", -1))
	# The newest take per holder: a side older than it is read again.
	var newest := {}
	for r in rows:
		var w := String(r["wallet"]).to_lower()
		newest[w] = maxi(int(newest.get(w, -1)), int(r["block"]))
	var now := Time.get_unix_time_from_system()
	var due: Array = []
	for w in newest:
		var s = _sides.get(w)
		if not (s is Dictionary) or int(s.get("block", -1)) < int(newest[w]) or now - float(s.get("at", 0.0)) > STALE_S:
			due.append(w)
	var err := ""
	if not due.is_empty():
		var bn: Dictionary = await Chain.rpc.block_number()
		if not bn.get("ok", false):
			err = "the head block did not read"
		else:
			var got: Dictionary = await read_sides(due, int(bn["block"]))
			for w in got:
				if got[w] is Dictionary:
					var d: Dictionary = got[w]
					d["at"] = now
					_sides[w] = d
			if got.size() < due.size():
				err = "%d of %d sides did not read" % [due.size() - got.size(), due.size()]
	# WP 33.1: the houses. Unread house lines would put a house's members on their bars' side: a guess, so the war waits ("—").
	var hr: Dictionary = await HousesRead.read()
	if not bool(hr.get("ok", false)):
		_save(key)
		return {"ok": false, "live": true, "error": "the houses' lines did not read (%s)" % String(hr.get("error", "—"))}
	var houses: Dictionary = hr["result"]
	SideWar.names = {}
	for hk in houses.get("houses", {}):
		SideWar.names[Houses.PREFIX + String(hk)] = String(houses["houses"][hk]["name"])
	var sides := {}
	var lo := -1
	var hi := -1
	for w in newest:
		var chosen := Houses.side_of(houses, w, "")
		if _sides.has(w):
			var d: Dictionary = (_sides[w] as Dictionary).duplicate()
			d["bars_side"] = String(d["side"])
			d["side"] = Houses.side_of(houses, w, String(d["side"]))
			sides[w] = d
			var b := int(_sides[w]["block"])
			hi = maxi(hi, b)
			lo = b if lo < 0 else mini(lo, b)
		elif chosen != "":
			sides[w] = {"side": chosen, "bars_side": null}  # bars unread, but the side was chosen by a line: known
	var centres := _centres(rows)
	# Closed seasons: their crowns, read once (sides at the season's last block).
	var crowns: Array = []
	if not bool(lr.get("partial", false)) and not rows.is_empty():
		var first := Season.index(int(rows[0]["block"]))
		for r in rows:
			first = mini(first, Season.index(int(r["block"])))
		for season in range(first, Season.index(head)):
			if not _crowns.has(season):
				var hs := SideWar.holders_at(rows, season)
				var at := (season + 1) * Season.SEASON_BLOCKS - 1
				var got2: Dictionary = await read_sides(hs, at)
				var then := HousesRead.result_before(hr.get("lines", []), at + 1)  # the houses as they stood at the close
				var eff := {}
				for w2 in got2:
					var d2: Dictionary = (got2[w2] as Dictionary).duplicate()
					d2["side"] = Houses.side_of(then, w2, String(d2["side"]))
					eff[w2] = d2
				for w2 in hs:
					if not eff.has(w2) and Houses.side_of(then, w2, "") != "":
						eff[w2] = {"side": Houses.side_of(then, w2, "")}
				var c := SideWar.crown(rows, season, eff, centres)
				if not c.is_empty() and int(c["unread"]) == 0:
					_crowns[season] = c  # only a complete crown is kept: an unread one is asked again
				else:
					crowns.append(c)
					continue
			crowns.append(_crowns[season])
	_save(key)
	return {"ok": true, "live": true, "tally": SideWar.tally(rows, sides, centres), "sides": sides, "block": hi, "oldest": lo,
		"head": head, "crowns": crowns, "houses": houses, "houses_partial": bool(hr.get("partial", false)),
		"partial": bool(lr.get("partial", false)) or err != "" or bool(hr.get("partial", false)), "error": err}


## Each wallet's side at `block`: wallet → Moiety.of_bars ({side, hypo, epi, block}); a wallet whose reads failed is left
## out (unread). Two Multicall3 passes: Yan for every wallet, then Bar(QING) at every QING and keep for every YUE.
static func read_sides(wallets: Array, block: int) -> Dictionary:
	var out := {}
	if wallets.is_empty():
		return out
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
			out[String(wallets[i])] = Moiety.of_bars({}, block)  # no YUE: no bars, even
		else:
			yues[String(wallets[i])] = y
	var qings: Array = []
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
	if reg != null:
		for t in reg.all():
			qings.append(String(t["address"]))
		for k in reg.keeps():
			var a := String(k.get("address", "")) if k is Dictionary else String(k)
			if a != "" and not qings.has(a):
				qings.append(a)
	if qings.is_empty():
		return out
	var ws: Array = yues.keys()
	var c2: Array = []
	for w in ws:
		for q in qings:
			c2.append(Multicall.make_call(yues[w], "Bar(address)", [q]))
	var r2: Array = await Chain.multicall.run(c2, "", block)
	for wi in ws.size():
		var bars := {}
		var ok := true
		for qi in qings.size():
			var v2 = Multicall.value(r2[wi * qings.size() + qi], ["uint256", "uint256"])
			if v2 == null:
				ok = false
				break
			var hb := BigInt.from_hex(v2[0])
			var eb := BigInt.from_hex(v2[1])
			if not BigInt.is_zero(hb) or not BigInt.is_zero(eb):
				bars[qings[qi]] = [hb, eb]
		if ok:
			out[String(ws[wi])] = Moiety.of_bars(bars, block)
	return out


static func _centres(rows: Array) -> Dictionary:
	var centres := {}
	var reg = Engine.get_main_loop().root.get_node_or_null("/root/Registry")
	if reg == null:
		return centres
	for r in rows:
		var q := String(r["qing"])
		if not centres.has(q):
			var t: Dictionary = reg.get_territory(q)
			var ck := LandRush.centre_key(String(t.get("lat_word", "")), String(t.get("lon_word", "")))
			if ck != "":
				centres[q] = ck
	return centres


# --- the cache on disk ---------------------------------------------------------------------------------

static func _load(key: String) -> void:
	if key == _loaded_key:
		return
	_loaded_key = key
	_sides = {}
	_crowns = {}
	var d = from_json(_read_file(), key)
	if d.is_empty():
		return
	_sides = d["sides"]
	_crowns = d["crowns"]


static func _read_file():
	var p := IndexCache.path_of(FILE)
	if not FileAccess.file_exists(p):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(p))


static func _save(key: String) -> void:
	if key == "":
		return
	DirAccess.make_dir_recursive_absolute(IndexCache.DIR)
	var f := FileAccess.open(IndexCache.path_of(FILE), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(to_json(key, _sides, _crowns)))


## Pure: the file's shape (BigInts as hex; a side "" is even).
static func to_json(key: String, sides: Dictionary, crowns: Dictionary) -> Dictionary:
	var s := {}
	for w in sides:
		var v: Dictionary = sides[w]
		s[w] = {"side": String(v["side"]), "hypo": BigInt.to_hex(v["hypo"]), "epi": BigInt.to_hex(v["epi"]),
			"block": int(v["block"]), "at": float(v.get("at", 0.0))}
	var c := {}
	for season in crowns:
		c[str(season)] = crowns[season]
	return {"version": VERSION, "key": key, "sides": s, "crowns": c}


## Pure: back from the file; {} when it is another WORLD's or another version.
static func from_json(d, key: String) -> Dictionary:
	if not (d is Dictionary) or int(d.get("version", -1)) != VERSION or String(d.get("key", "")) != key or key == "":
		return {}
	var sides := {}
	for w in (d.get("sides", {}) as Dictionary):
		var v = d["sides"][w]
		if not (v is Dictionary) or not Moiety.GLYPH.has(String(v.get("side", ""))) and String(v.get("side", "")) != "":
			continue
		sides[String(w)] = {"side": String(v["side"]), "hypo": BigInt.from_hex(String(v.get("hypo", "0x0"))),
			"epi": BigInt.from_hex(String(v.get("epi", "0x0"))), "block": int(v.get("block", -1)), "at": float(v.get("at", 0.0))}
	var crowns := {}
	for season in (d.get("crowns", {}) as Dictionary):
		var c = d["crowns"][season]
		if c is Dictionary:
			var cc: Dictionary = c.duplicate()
			for k in ["season", "unread", "block"]:
				cc[k] = int(cc.get(k, 0))
			var counts := {}
			for ck in (cc.get("counts", {}) as Dictionary):
				counts[String(ck)] = int(cc["counts"][ck])
			cc["counts"] = counts
			cc["side"] = String(cc.get("side", ""))
			crowns[int(season)] = cc
	return {"sides": sides, "crowns": crowns}
