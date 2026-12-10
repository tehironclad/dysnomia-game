class_name KeepingRead
extends RefCounted
## Reads the blocks that light your keeping lamps (WP 23.2; rules in KeepingLamps). Read-only: three topic-filtered log
## scans over the last ≈ 30 days (your YUE's mints, CHOA's Transfers to your YUE, Fornax and AFFECTION from you), the
## receipts of your newest room lines (up to CHECKS), and this computer's own records (a Beat's receipt, the journey
## book, the Specimen Book, minted tickets). A failed read leaves its lamp unread ("—"), never cold. Kept CACHE_S in memory.

const CACHE_S := 120.0
const CHECKS := 6  ## receipts of your newest room lines read for the room and motto lamps

static var _cache := {}    ## wallet → {at, result}
static var _reading := {}


static func cached(wallet: String) -> Dictionary:
	var c: Dictionary = _cache.get(wallet.to_lower(), {})
	return c.get("result", {})


static func fresh(wallet: String) -> bool:
	var c: Dictionary = _cache.get(wallet.to_lower(), {})
	return not c.is_empty() and Time.get_ticks_msec() / 1000.0 - float(c["at"]) < CACHE_S


## → {ok, error, head, lasts (id → value, KeepingLamps' header), lamps (KeepingLamps.of)}. From Session: wallet, LAU, YUE,
## Soul, the known QINGs; `here` = the QING you are in ("" none), whose motto read (MottoRead's cache) also counts.
static func read(here := "", force := false) -> Dictionary:
	var wallet := String(Session.wallet).to_lower()
	if wallet == "":
		return {"ok": false, "error": "no wallet connected", "lasts": {}, "lamps": {}}
	if not force and fresh(wallet):
		return cached(wallet)
	if _reading.has(wallet):
		while _reading.has(wallet):
			await Engine.get_main_loop().process_frame
		return cached(wallet)
	_reading[wallet] = true
	var r := await _read(wallet, here.to_lower())
	_reading.erase(wallet)
	if bool(r.get("ok", false)):
		_cache[wallet] = {"at": Time.get_ticks_msec() / 1000.0, "result": r}
	return r


static func _read(wallet: String, here: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while (Session.player == null or Session.refreshing) and Time.get_ticks_msec() - t0 < 30000:  # your LAU and YUE first
		await Engine.get_main_loop().process_frame
	var ps: PlayerState = Session.player
	var lau := ps.lau if ps != null and ps.ok else ""
	var yue := ps.yue if ps != null and ps.ok else ""
	var soul := ps.soul if ps != null and ps.ok else ""
	var qings: Dictionary = Session.known_qings()
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "the chain head could not be read", "lasts": {}, "lamps": {}}
	var from := maxi(MoveLog.FROM_BLOCK, head - KeepingLamps.WINDOW)
	var lasts := {}
	var mine: Array = [MoveLog.pad(wallet)] if lau == "" else [MoveLog.pad(wallet), MoveLog.pad(lau)]
	# Su: your YUE's mints to you.
	if yue != "":
		var s: Dictionary = await Chain.logs.scan(yue, [Contracts.TOPIC_TRANSFER, MoveLog.pad(yue), MoveLog.pad(wallet)], from, head)
		if s["ok"]:
			var f := KeepingLamps.newest_log(s["logs"])
			lasts["su"] = f if not f.is_empty() else {"none_since": from}
	# Fuel and the fair: Transfers from you to a QING.
	if not qings.is_empty():
		var fu: Dictionary = await Chain.logs.scan(Contracts.FORNAX, [Contracts.TOPIC_TRANSFER, mine], from, head)
		if fu["ok"]:
			var f := MoveLog.transfer_to_qing(fu["logs"], Contracts.FORNAX, qings, false, true)
			lasts["fuel"] = f if not f.is_empty() else {"none_since": from}
		var fa: Dictionary = await Chain.logs.scan(Contracts.AFFECTION, [Contracts.TOPIC_TRANSFER, mine], from, head)
		var minted := ArcadePay.first_fair(wallet, qings, true)  # minted tickets leave no Transfer: this computer's receipts
		if fa["ok"]:
			var f := MoveLog.transfer_to_qing(fa["logs"], Contracts.AFFECTION, qings, true, true)
			lasts["fair"] = KeepingLamps.newest([f if not f.is_empty() else {"none_since": from}, minted if not minted.is_empty() else null])
		elif not minted.is_empty():
			lasts["fair"] = minted
	# Room lines (and 📜 lines among them): CHOA's Transfers to your YUE, newest first, each proven by its receipt.
	var motto_here := {}
	if here != "":
		motto_here = KeepingLamps.motto_in(MottoRead.cached(here).get("lines", []), soul) if soul != "" else {}
	if yue != "" and not qings.is_empty():
		var s: Dictionary = await Chain.logs.scan(Contracts.CHOA, [Contracts.TOPIC_TRANSFER, MoveLog.pad(Contracts.CHOA), MoveLog.pad(yue)], from, head)
		if s["ok"]:
			var logs: Array = s["logs"]
			logs.sort_custom(func(a, b): return String(a.get("blockNumber", "0x0")).hex_to_int() > String(b.get("blockNumber", "0x0")).hex_to_int())
			var room := {}
			var lines: Array = []
			var all_read := true
			for i in logs.size():
				if i >= CHECKS:
					all_read = false
					break
				var rc := await Chain.rpc.get_receipt(String(logs[i].get("transactionHash", "")))
				if not rc["ok"] or not (rc["result"] is Dictionary):
					all_read = false
					break
				var got := MoveLog.room_in(rc["result"], yue, qings)
				if got.is_empty():
					continue
				if room.is_empty():
					room = got
				for lg in rc["result"].get("logs", []):
					var t: Array = lg.get("topics", [])
					if not t.is_empty() and String(t[0]).to_lower() == Contracts.TOPIC_ROOM_CHAT and qings.has(String(lg.get("address", "")).to_lower()):
						lines.append(ChatLog.parse_room(lg))
			if not room.is_empty():
				lasts["room"] = room
			elif all_read:
				lasts["room"] = {"none_since": from}
			var m := KeepingLamps.motto_in(lines, soul)
			if not m.is_empty():
				lasts["motto"] = m
			elif all_read:
				lasts["motto"] = {"none_since": from}
	if not motto_here.is_empty():
		lasts["motto"] = KeepingLamps.newest([lasts.get("motto"), motto_here])
	# This computer's own records.
	var mv := MoveLog.cached(wallet)
	var beat = mv.get("beat_last", mv.get("beat"))
	if beat is Dictionary and not (beat as Dictionary).is_empty():
		lasts["beat"] = beat  # else unread: a Beat leaves no log, so none here is not "none"
	lasts["journey"] = KeepingLamps.journey_last([JourneyBook.current(wallet)] + JourneyBook.past(wallet))
	lasts["book"] = KeepingLamps.book_last(SpecimenBook.found(wallet))
	return {"ok": true, "error": "", "head": head, "lasts": lasts, "lamps": KeepingLamps.of(lasts, head)}
