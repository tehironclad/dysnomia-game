class_name TownDrive
extends RefCounted
## The drive (WP 24.1, LEARNINGS §149): who is raising this town toward its next tier. Pure; every number is BigInt.
##
## A town's next rising (TownRise) is ⌈gap ÷ Ω⌉ Su away, and any Su here counts toward it, whoever signs it. The drive
## shows that work as shared: since the block the town reached its CURRENT tier (its rising, Risings; Wild: from
## Risings.LOW_BLOCK), each known player's Hypobar here now less theirs at that block, read at both blocks (bars only grow,
## so it is never negative). The rows are the helpers, most added first; their sum is how far the town has come since.
## A town's rising then names its raiser (the Su that crossed the line, Risings) AND the helpers of the drive before it.
##
## Ours: the drive, its board and its words. Hers: Hypobar is a town's Motivation (TSVOS Vol. 5, Plate VI). The totals are
## over KNOWN players (a floor, as every total in the game). Unread is "—", never a guess: no start block (the current
## tier's rising not found) or a failed read at either block gives no board.

const TOP := 5

## of(): the drive toward the next tier.
##   rise: TownRise.of(total, Ω);  start: the block the current tier was reached (-1 = not known);
##   before / now: wallet → Hypobar here (BigInt) at `start` and at the head; null = that read failed.
## {state: "ok" | "unread" | "top", tier, next, since, rows: [{wallet, added, permille}], helpers, added (BigInt),
##  progress (‰ of the way from this tier's line to the next), su_left}
static func of(rise: Dictionary, start: int, before, now) -> Dictionary:
	var out := {"state": "unread", "tier": int(rise.get("tier", -1)), "next": int(rise.get("next", -1)), "since": start,
		"rows": [], "helpers": 0, "added": PackedInt64Array(), "progress": -1, "su_left": int(rise.get("su", -1))}
	if String(rise.get("state", "unread")) == "top":
		out["state"] = "top"
		return out
	if start < 0 or before == null or now == null or int(rise.get("tier", -1)) < 0 or int(rise.get("next", -1)) < 0:
		return out
	var rows: Array = []
	var sum := PackedInt64Array()
	for w in (now as Dictionary):
		var n := BigInt.coerce(now[w])
		var b := BigInt.coerce((before as Dictionary).get(w, PackedInt64Array()))
		if BigInt.cmp(n, b) <= 0:
			continue  # nothing added since (bars only grow: never less)
		var add := BigInt.sub(n, b)
		rows.append({"wallet": String(w).to_lower(), "added": add, "permille": 0})
		sum = BigInt.add(sum, add)
	rows.sort_custom(func(x, y):
		var c := BigInt.cmp(x["added"], y["added"])
		return c > 0 or (c == 0 and String(x["wallet"]) < String(y["wallet"])))
	for r in rows:
		r["permille"] = _permille(r["added"], sum)
	out["rows"] = rows
	out["helpers"] = rows.size()
	out["added"] = sum
	var lo := Risings.threshold(int(rise["tier"])) if int(rise["tier"]) >= 1 else PackedInt64Array()
	var hi := BigInt.coerce(rise["threshold"])
	var total := BigInt.coerce(rise["total"])
	if BigInt.cmp(hi, lo) > 0:
		out["progress"] = clampi(_permille(BigInt.sub(total, lo) if BigInt.cmp(total, lo) > 0 else PackedInt64Array(), BigInt.sub(hi, lo)), 0, 1000)
	out["state"] = "ok"
	return out


## Pure: ⌊part × 1000 ÷ whole⌋ (0 when the whole is 0).
static func _permille(part: PackedInt64Array, whole: PackedInt64Array) -> int:
	if BigInt.is_zero(whole):
		return 0
	var q := BigInt.div(BigInt.mul_small(part, 1000), whole)
	return BigInt.to_int(q) if BigInt.fits_int(q) else 1000


## Pure: the block the drive starts at: the block the town reached its current tier (`book`: Risings' {tier: record}).
## Wild (tier 0) drives from Risings.LOW_BLOCK (before any Dysnomia contract). -1 when that rising isn't known.
static func start_of(book: Dictionary, tier: int) -> int:
	if tier < 0:
		return -1
	if tier == 0:
		return Risings.LOW_BLOCK
	var r = book.get(tier)
	if r is Dictionary and int(r.get("block", -1)) > 0:
		return int(r["block"])
	return -1


## Pure: you in the drive: {rank (1-based, 0 = not helping), added (BigInt)}.
static func mine(d: Dictionary, me: String) -> Dictionary:
	var rows: Array = d.get("rows", [])
	for i in rows.size():
		if String(rows[i]["wallet"]) == me.to_lower() and me != "":
			return {"rank": i + 1, "added": rows[i]["added"]}
	return {"rank": 0, "added": PackedInt64Array()}


## Pure: the sign's short line under the rising ("3 raising it since block 26,913,426"), "" when unread or nobody.
static func sign_line(d: Dictionary) -> String:
	if String(d.get("state", "")) != "ok":
		return ""
	var n := int(d["helpers"])
	if n == 0:
		return "nobody has added to it since block %s: be the first" % TokenFormat.group(str(int(d["since"])))
	return "%d raising it since block %s" % [n, TokenFormat.group(str(int(d["since"])))]


## Pure: the NOW line's company (" · with 2 others", " · 3 raising it", " · be the first"); "" when unread or at the top.
static func now_suffix(d: Dictionary, me: String) -> String:
	if String(d.get("state", "")) != "ok":
		return ""
	var n := int(d["helpers"])
	var mine_rank := int(mine(d, me)["rank"])
	if n == 0:
		return " · be the first"
	if mine_rank > 0:
		return " · you and %d other%s" % [n - 1, "" if n - 1 == 1 else "s"] if n > 1 else " · you alone so far"
	return " · %d raising it" % n


## Pure: the board's lines ("THE DRIVE TO A TOWN · 43 %" / "since block N:" + one line a helper: "1. <name> +128,000
## (66 %)"), at most `top` helpers then "+N more"; `name_of`: wallet → shown name. [] when unread or at the top.
static func board(d: Dictionary, name_of: Callable, me: String = "", top: int = TOP) -> Array:
	if String(d.get("state", "")) != "ok":
		return []
	var out: Array = ["THE DRIVE TO %s%s" % [TownRise.a_tier(int(d["next"])).to_upper(),
		(" · %d %%" % (int(d["progress"]) / 10)) if int(d["progress"]) >= 0 else ""],
		"since block %s:" % TokenFormat.group(str(int(d["since"])))]
	var rows: Array = d["rows"]
	if rows.is_empty():
		out.append("nobody yet: any Su here counts")
		return out
	var n := mini(rows.size(), maxi(1, top))
	for i in n:
		var r: Dictionary = rows[i]
		var who := "you" if String(r["wallet"]) == me.to_lower() and me != "" else String(name_of.call(String(r["wallet"])))
		out.append("%d. %s +%s (%s)" % [i + 1, who, TokenFormat.group(BigInt.to_decimal(r["added"])), share(int(r["permille"]))])
	if rows.size() > n:
		out.append("+%d more" % (rows.size() - n))
	return out


## Pure: a share in words ("50 %", "<1 %" for a real but small part).
static func share(permille: int) -> String:
	return ("%d %%" % (permille / 10)) if permille >= 10 else "<1 %"


## Pure: the rising moment's helpers line ("with <a>, <b> and 2 more"), from the drive read just before the town rose;
## the raiser (`by`) is named by Risings and left out here. "" when nobody else helped.
static func helpers_line(d: Dictionary, by: String, name_of: Callable, me: String = "") -> String:
	var names: Array = []
	for r in d.get("rows", []):
		var w := String(r["wallet"])
		if w == by.to_lower():
			continue
		names.append("you" if w == me.to_lower() and me != "" else String(name_of.call(w)))
	if names.is_empty():
		return ""
	if names.size() <= 2:
		return "with " + " and ".join(names)
	return "with %s, %s and %d more" % [names[0], names[1], names.size() - 2]
