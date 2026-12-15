class_name WarOrdersRead
extends RefCounted
## The war's orders, read (WP 38.1–38.3; WarCalls and Bounties are the pure halves). The ⚔ and 💰 room lines come from
## HousesRead's scan (every registry town's room lines since Houses.FROM_BLOCK), the takes from the claims index (LandRushRead
## refreshes WorldClaims), the sides from SideRead (callers and takers who hold no land: their bars over every QING, read at
## the head, then their house). Then, for claimed bounties, the token's Transfer logs from the poster to the claimer since the
## take (paid?); for open ones, the poster's balance now (backed?); and WAR's CO2(). Shared 60 s.
## → {ok, calls, bounties (status "paid" when a payment was read), backed: index → bool, co2 (BigInt or null), block, partial,
## error}. A failed part is "—", never a guess: an unread payment leaves "claimed", an unread balance no "backed" word.

const CACHE_S := 60.0

static var _cache := {}
static var _at := -1.0e9
static var _reading := false
static var _extra_sides := {}  ## wallet → Moiety.of_bars, for callers and takers who hold no land


static func cached() -> Dictionary:
	return _cache


static func invalidate() -> void:
	_at = -1.0e9


static func read(force := false) -> Dictionary:
	while _reading:
		await Engine.get_main_loop().process_frame
	if not force and not _cache.is_empty() and Time.get_ticks_msec() / 1000.0 - _at < CACHE_S:
		return _cache
	_reading = true
	var r: Dictionary = await _read()
	_reading = false
	if bool(r.get("ok", false)):
		_cache = r
		_at = Time.get_ticks_msec() / 1000.0
	return r


## Pure: a town's cell key for a board offset, from its registry words and WORLD's argument order ("" unknown).
static func cell_key_at(t: Dictionary, di: int, dj: int) -> String:
	var lw := String(t.get("lat_word", ""))
	var nw := String(t.get("lon_word", ""))
	if lw == "" or nw == "":
		return ""
	var c := LaunchSmoke.centre_args(String(WorldRules.LAUNCH.get("order", "")), BigInt.word_to_signed_hex(lw), BigInt.word_to_signed_hex(nw))
	var a := WorldCells.cell_args(c, di, dj)
	return WorldClaims.cell_key(String(a[0]), String(a[1]))


static func _read() -> Dictionary:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var world = root.get_node_or_null("/root/World")
	var reg = root.get_node_or_null("/root/Registry")
	if world == null or reg == null or not world.is_live():
		return {"ok": false, "error": "WORLD is not read as live"}
	var lr: Dictionary = await LandRushRead.read()
	if not bool(lr.get("ok", false)):
		return {"ok": false, "error": "the claims: " + String(lr.get("error", "—"))}
	var hr: Dictionary = await HousesRead.read()
	if not bool(hr.get("ok", false)):
		return {"ok": false, "error": "the room lines: " + String(hr.get("error", "—"))}
	var sw: Dictionary = await SideRead.read()
	var head: int = await Chain.refresh_head()
	if head <= 0:
		return {"ok": false, "error": "the chain's head: —"}
	var lines: Array = (hr.get("lines", []) as Array).filter(func(l): return not WarCalls.parse(String(l["text"])).is_empty() \
		or not Bounties.parse(String(l["text"])).is_empty())
	var takes := WorldClaims.rows()
	var houses: Dictionary = hr["result"]
	var sides: Dictionary = (sw.get("sides", {}) as Dictionary).duplicate() if bool(sw.get("ok", false)) else {}
	var partial := bool(lr.get("partial", false)) or bool(hr.get("partial", false)) or not bool(sw.get("ok", false))
	# Callers and takers with no side read yet: their bars at the head, then their house.
	var want := {}
	for l in lines:
		want[String(l["wallet"]).to_lower()] = true
	for t in takes:
		want[String(t["wallet"]).to_lower()] = true
	var due: Array = []
	for w in want:
		if not sides.has(w) and not _extra_sides.has(w):
			due.append(w)
	if not due.is_empty():
		var got: Dictionary = await SideRead.read_sides(due, head)
		for w in got:
			_extra_sides[w] = got[w]
		partial = partial or got.size() < due.size()
	for w in want:
		if not sides.has(w):
			var bars_side := String(_extra_sides[w].get("side", "")) if _extra_sides.has(w) else ""
			var s := Houses.side_of(houses, w, bars_side)
			if _extra_sides.has(w) or s != "":
				sides[w] = {"side": s}
	var cell_of := func(q: String, di: int, dj: int) -> String:
		return cell_key_at(reg.get_territory(q), di, dj)
	var calls := WarCalls.replay(lines, takes, sides, cell_of, head)
	var bounties := Bounties.replay(lines, takes, cell_of, head)
	var tokens := {"vitus": String(world.point("WORLD", "vitus")), "h2o": String(world.point("WAR", "h2o"))}
	# Payments: a Transfer of the token from the poster to the claimer since the take.
	for o in bounties:
		if String(o["status"]) != "claimed" or String(tokens.get(o["token"], "")) == "":
			continue
		var g: Dictionary = await Chain.rpc.get_logs(String(tokens[o["token"]]), [Contracts.TOPIC_TRANSFER, _topic(String(o["poster"])),
			_topic(String(o["claimer"]))], int(o["claim_block"]), head)
		if not bool(g.get("ok", false)) or not (g.get("result") is Array):
			partial = true
			continue
		var ts: Array = []
		for lg in g["result"]:
			var tp: Array = lg.get("topics", [])
			if tp.size() == 3:
				ts.append({"from": "0x" + String(tp[1]).right(40), "to": "0x" + String(tp[2]).right(40),
					"wei": BigInt.from_hex(String(lg.get("data", "0x0"))), "block": String(lg.get("blockNumber", "0x0")).hex_to_int()})
		if Bounties.is_paid(o, ts):
			o["status"] = "paid"
	# Backing: each open bounty's poster's balance of its token now; WAR's CO2.
	var calls3: Array = []
	var idx: Array = []
	for i in bounties.size():
		var o: Dictionary = bounties[i]
		if String(o["status"]) == "open" and String(tokens.get(o["token"], "")) != "":
			calls3.append(Multicall.make_call(String(tokens[o["token"]]), "balanceOf(address)", [String(o["poster"])]))
			idx.append(i)
	var war_addr := String(world.address_of("WAR"))
	if war_addr != "":
		calls3.append(Multicall.make_call(war_addr, "CO2()"))
	var backed := {}
	var co2 = null
	if not calls3.is_empty():
		var res: Array = await Chain.multicall.run(calls3, "", head)
		for k in idx.size():
			var v = Multicall.value(res[k], ["uint256"]) if k < res.size() else null
			if v != null:
				backed[int(idx[k])] = BigInt.cmp(BigInt.from_hex(v[0]), bounties[idx[k]]["wei"]) >= 0
		if war_addr != "" and res.size() == calls3.size():
			var v2 = Multicall.value(res[calls3.size() - 1], ["uint256"])
			if v2 != null:
				co2 = BigInt.from_hex(v2[0])
	return {"ok": true, "calls": calls, "bounties": bounties, "backed": backed, "co2": co2, "block": head, "sides": sides,
		"partial": partial, "error": ""}


static func _topic(w: String) -> String:
	return "0x" + Abi.strip0x(w).to_lower().lpad(64, "0")


## Pure: the war's orders in one line ("ORDERS · 2 calls open · 1 bounty open (0.5 H2O) · CO2 12 · block 28,310,000").
static func summary(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return "ORDERS · — (%s)" % String(r.get("error", "not read"))
	var calls := WarCalls.open(r.get("calls", [])).size()
	var sums := {}
	var n := 0
	for o in r.get("bounties", []):
		if String(o["status"]) == "open":
			n += 1
			var t := String(o["token"])
			sums[t] = BigInt.add(sums[t], o["wei"]) if sums.has(t) else (o["wei"] as PackedInt64Array).duplicate()
	var worth: Array = []
	for t in Bounties.TOKENS:
		if sums.has(t):
			worth.append(Bounties.worth(sums[t], t))
	var co2 = r.get("co2")
	return "ORDERS · %d call%s to arms open · %d bount%s open%s · CO2 %s · block %s" % [calls, "" if calls == 1 else "s", n,
		"y" if n == 1 else "ies", (" (%s)" % ", ".join(worth)) if not worth.is_empty() else "",
		"—" if co2 == null else TokenFormat.group(BigInt.to_decimal(BigInt.coerce(co2))), NetEvents.grouped(int(r.get("block", 0)))]
