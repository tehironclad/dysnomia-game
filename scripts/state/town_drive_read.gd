class_name TownDriveRead
extends RefCounted
## Reads the drive (WP 24.1, TownDrive): each known player's YUE.Bar(qing).Hypobar at the block the town reached its
## current tier and at the head, one Multicall3 call each. A YUE with no code at the start block answers empty: no bar then
## (0). A failed or reverted call is a failure, never a 0: the drive is then unread ("—"). The start block's bars are
## mined history, kept for the session; the head's are kept CACHE_S.

const CACHE_S := 60.0

static var _past := {}   ## "qing|block" → {wallet: BigInt}
static var _now := {}    ## qing → {at (s), head, bars}


## Every known player's Hypobar at `qing` at `block` ({wallet: BigInt}, those with none left out), or null on a failed read.
static func bars_at(qing: String, players: Array, block: int):
	if players.is_empty():
		return {}
	var calls: Array = []
	for p in players:
		calls.append(Multicall.make_call(String(p["yue"]), "Bar(address)", [qing]))
	var res: Array = await Chain.multicall.run(calls, "", block)
	if res.size() != players.size():
		return null
	var out := {}
	for i in res.size():
		var r = res[i]
		if r == null or r.has("chunk_error") or not r["ok"]:
			return null
		if String(r["data"]).length() < 2 + 64:
			continue  # no code at that block: no bar then
		var v = Multicall.value(r, ["uint256", "uint256"])
		if v == null:
			return null
		var hb := BigInt.from_hex(v[0])
		if not BigInt.is_zero(hb):
			out[String(players[i]["wallet"]).to_lower()] = hb
	return out


## The drive at `qing` (TownDrive.of) for `rise` (TownRise.of at the head), its start from `book` (Risings.load_book).
static func read(qing: String, rise: Dictionary, book: Dictionary, head: int) -> Dictionary:
	var q := qing.to_lower()
	if String(rise.get("state", "unread")) == "top":
		return TownDrive.of(rise, -1, null, null)
	var start := TownDrive.start_of(book, int(rise.get("tier", -1)))
	if start < 0 or head <= 0:
		return TownDrive.of(rise, -1, null, null)
	var players: Array = Players.all()
	var key := "%s|%d" % [q, start]
	var before = _past.get(key)
	if before == null:
		before = await bars_at(q, players, start)
		if before != null:
			_past[key] = before
	var c: Dictionary = _now.get(q, {})
	var now = null
	if not c.is_empty() and (int(c["head"]) == head or Time.get_ticks_msec() / 1000.0 - float(c["at"]) < CACHE_S):
		now = c["bars"]
	else:
		now = await bars_at(q, players, head)
		if now != null:
			_now[q] = {"at": Time.get_ticks_msec() / 1000.0, "head": head, "bars": now}
	return TownDrive.of(rise, start, before, now)
