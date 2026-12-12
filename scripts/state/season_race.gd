class_name SeasonRace
extends RefCounted
## The season's race (WP 21.4, docs/DESIGN_SEASONS_2026-12-09.md). Pure; SeasonRaceRead does the reads.
##
## A town's Motivation this season (her word for Hypobar, TSVOS Vol. 5 Plate VI) is the Hypobar it gained since the
## season's first block (Season: 100,000 blocks): its total over known players read at that block and at now, each
## read at its block. Bars only grow, so it is never negative. Measured 2026-12-09 (season from block 28,200,000):
## RatKing +4,378,170, Zürich +406,245, TehSun +51,234, Illinois Coin +52; every other town 0.
## Nothing is awarded on chain and nothing resets: the standings are read, and an ended season's winner flies a
## pennant drawn from those reads, the same for everyone. Unread is "—", never 0.


## Pure: the standings. `towns`: [{address, name}]; `before`/`after`: address → total (BigInt) or null (unread).
## [{address, name, gained (BigInt or null), before, after, rank}], most gained first; rank 1… for a town that gained,
## 0 for none; unread rows last, gained null.
static func rows(towns: Array, before: Dictionary, after: Dictionary) -> Array:
	var read: Array = []
	var unread: Array = []
	for t in towns:
		var a := String(t["address"]).to_lower()
		var b0 = before.get(a)
		var b1 = after.get(a)
		var r := {"address": a, "name": String(t.get("name", "")), "before": b0, "after": b1, "gained": null, "rank": 0}
		if b0 == null or b1 == null:
			unread.append(r)
			continue
		var g0 := BigInt.coerce(b0)
		var g1 := BigInt.coerce(b1)
		r["gained"] = BigInt.sub(g1, g0) if BigInt.cmp(g1, g0) > 0 else PackedInt64Array()
		read.append(r)
	read.sort_custom(func(x, y):
		var c := BigInt.cmp(x["gained"], y["gained"])
		return c > 0 if c != 0 else String(x["address"]) < String(y["address"]))
	var k := 0
	for r in read:
		if not BigInt.is_zero(r["gained"]):
			k += 1
			r["rank"] = k
	return read + unread


## Pure: the row for `address` ({} when it is not in the race).
static func of_town(rws: Array, address: String) -> Dictionary:
	var a := address.to_lower()
	for r in rws:
		if String(r["address"]) == a:
			return r
	return {}


## Pure: the leader of an ended season ({} when no town gained, or nothing was read).
static func winner(rws: Array) -> Dictionary:
	for r in rws:
		if int(r["rank"]) == 1:
			return r
	return {}


## Pure: one standing: "#1 RatKing QING +4,378,170"; a town that gained nothing "— Wild QING +0"; unread "· X —".
## `max_name` > 0 trims a long name with "…" (the wall's board).
static func line(r: Dictionary, max_name: int = 0) -> String:
	var nm := short_name(String(r["name"]), max_name)
	if r["gained"] == null:
		return "· %s —" % nm
	var rk := ("#%d" % int(r["rank"])) if int(r["rank"]) > 0 else "—"
	return "%s %s +%s" % [rk, nm, TokenFormat.group(BigInt.to_decimal(r["gained"]))]


## Pure: `n` cut to `max_name` characters with "…" (0: whole).
static func short_name(n: String, max_name: int) -> String:
	return n if max_name <= 0 or n.length() <= max_name else n.left(max_name - 1) + "…"


## Pure: the Core's board: the top `n` that gained, then this town's line when it is not among them.
static func board(rws: Array, here: String, n: int = 5, max_name: int = 0) -> Array:
	var out: Array = []
	var shown := false
	for r in rws:
		if int(r["rank"]) <= 0 or out.size() >= n:
			continue
		out.append(line(r, max_name))
		shown = shown or String(r["address"]) == here.to_lower()
	if out.is_empty():
		out.append(none_line(rws))
	var me := of_town(rws, here)
	if not shown and not me.is_empty():
		out.append("HERE " + line(me, max_name))
	return out


## Pure: what to say when no town ranks. Unread is never "no gain": "—" when no town was read, a floor when some were
## not, the plain words only when every town was read. `when`: "yet this season" / "last season".
static func none_line(rws: Array, when: String = "yet this season") -> String:
	var unread := 0
	for r in rws:
		if r["gained"] == null:
			unread += 1
	if rws.is_empty() or unread == rws.size():
		return "— (no town could be read at the season's blocks)"
	if unread > 0:
		return "no town read has gained %s (%d unread: —)" % [when, unread]
	return "no town has gained %s" % when


## Pure: the neighbours across the borders (`sides`: "n"/"e"/"s"/"w" → address), in N, E, S, W order: a line each for one
## that gained ("N #2 Zürich QING +406,245") or wasn't read ("S —"), then the rest on one line ("E W +0").
static func neighbours(rws: Array, sides: Dictionary, max_name: int = 0) -> Array:
	var out: Array = []
	var still: Array = []
	for side in ["n", "e", "s", "w"]:
		if not sides.has(side):
			continue
		var r := of_town(rws, String(sides[side]))
		if r.is_empty() or r["gained"] == null:
			out.append(side.to_upper() + " " + (line(r, max_name) if not r.is_empty() else "—"))
		elif int(r["rank"]) > 0:
			out.append(side.to_upper() + " " + line(r, max_name))
		else:
			still.append(side.to_upper())
	if not still.is_empty():
		out.append(" ".join(still) + " +0")
	return out


## Pure: your share of this town's Motivation, in per mille (0…1000): your own Hypobar gained here ÷ the town's. -1 when
## either is unread or the town gained nothing.
static func share(mine_before, mine_after, gained) -> int:
	if mine_before == null or mine_after == null or gained == null or BigInt.is_zero(BigInt.coerce(gained)):
		return -1
	var m0 := BigInt.coerce(mine_before)
	var m1 := BigInt.coerce(mine_after)
	var d := BigInt.sub(m1, m0) if BigInt.cmp(m1, m0) > 0 else PackedInt64Array()
	var pm := BigInt.div(BigInt.mul(d, BigInt.from_int(1000)), BigInt.coerce(gained))
	return mini(1000, BigInt.to_int(pm)) if BigInt.fits_int(pm) else 1000


## Pure: "12.3%" from per mille; "—" for -1.
static func share_text(pm: int) -> String:
	return "—" if pm < 0 else "%d.%d%%" % [pm / 10, pm % 10]


## Pure: the board's title: "THE SEASON · season 282 · Quiet Lattice · ≈ 6.2 days left" (10 s a block, an estimate).
static func title(head: int, name: String) -> String:
	var left := Season.blocks_left(head)
	return "THE SEASON · season %d%s · ≈ %.1f days left" % [Season.index(head), (" · " + name) if name != "" else "", left * 10.0 / 86400.0]
