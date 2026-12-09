class_name TownRise
extends RefCounted
## The town's next rising (WP 21.1, docs/DESIGN_SEASONS_2026-12-09.md). Pure; every number is BigInt.
##
## A town's tier is its Hypobar total: Σ YUE.Bar(QING).Hypobar over known players, a floor (Development.TIERS: Outpost
## ≥ 1, Settlement 10⁴, Town 10⁶, City 10⁸, Capital 10⁹). A Su here adds Ω = ⌊Fornax(QING) ÷ Entropy⌋ to it, the same
## for everyone (LEARNINGS §4). So the next rising is ⌈(threshold − total) ÷ Ω⌉ Su away; where Ω is 0 a Su adds nothing
## and the town "needs fuel" (Fornax sent to the QING, which its owner can withdraw). Unread is "—", never a guess.
##
## Her words (TSVOS Vol. 5, Plate VI): Hypobar is a town's "Motivation". The phrasing of the lines is ours.

## of(): the state of the town's next rising.
##   state: "unread" (total or Ω not read) | "top" (a Capital) | "no_fuel" (Ω = 0) | "ok"
##   tier, next (tier indexes), threshold, gap, omega (BigInt), su (int; -1 unless "ok")
static func of(total, omega) -> Dictionary:
	var out := {"state": "unread", "tier": -1, "next": -1, "threshold": PackedInt64Array(), "gap": PackedInt64Array(),
		"omega": PackedInt64Array(), "su": -1, "total": PackedInt64Array()}
	if total == null:
		return out
	var t := BigInt.coerce(total)
	out["total"] = t
	out["tier"] = Development.tier_of(t)
	var nxt := Development.next_threshold(int(out["tier"]))
	if nxt == "":
		out["state"] = "top"
		return out
	var th := BigInt.from_decimal(nxt)
	out["next"] = int(out["tier"]) + 1
	out["threshold"] = th
	out["gap"] = BigInt.sub(th, t) if BigInt.cmp(th, t) > 0 else PackedInt64Array()
	if omega == null:
		return out  # the gap is known, the cost is not: still "unread"
	var om := BigInt.coerce(omega)
	out["omega"] = om
	if BigInt.is_zero(om):
		out["state"] = "no_fuel"
		return out
	out["state"] = "ok"
	out["su"] = su_for(out["gap"], om)
	return out


## Pure: ⌈gap ÷ Ω⌉ as an int (a huge count clamps to 1 << 62; 0 when the gap is 0; -1 at Ω = 0).
static func su_for(gap: PackedInt64Array, omega: PackedInt64Array) -> int:
	if BigInt.is_zero(omega):
		return -1
	if BigInt.is_zero(gap):
		return 0
	var n := BigInt.div(BigInt.sub(BigInt.add(gap, omega), BigInt.from_int(1)), omega)
	return BigInt.to_int(n) if BigInt.fits_int(n) else 1 << 62


## Pure: the Su the rising would take if fuel raised Ω by `extra` (Ω units: +k Ω costs k × Entropy wei of Fornax).
static func su_with(r: Dictionary, extra: PackedInt64Array) -> int:
	if String(r["state"]) not in ["ok", "no_fuel"]:
		return -1
	return su_for(r["gap"], BigInt.add(r["omega"], extra))


## Pure: the extra Ω that brings the rising within `su` Su: ⌈gap ÷ su⌉ − Ω (empty when it already is).
static func fuel_for(r: Dictionary, su: int) -> PackedInt64Array:
	if String(r["state"]) not in ["ok", "no_fuel"] or su <= 0:
		return PackedInt64Array()
	var s := BigInt.from_int(su)
	var need := BigInt.div(BigInt.sub(BigInt.add(r["gap"], s), BigInt.from_int(1)), s)
	return BigInt.sub(need, r["omega"]) if BigInt.cmp(need, r["omega"]) > 0 else PackedInt64Array()


## Pure: the plain-words line, first-hour safe ("HoneyPot rises to a Town in 9 Su").
static func line(r: Dictionary, town: String) -> String:
	var who := town if town != "" else "This town"
	match String(r["state"]):
		"top":
			return "%s is a Capital: the top" % who
		"no_fuel":
			return "%s needs fuel to rise to %s" % [who, a_tier(int(r["next"]))]
		"ok":
			var n := int(r["su"])
			return "%s rises to %s in %s" % [who, a_tier(int(r["next"])), su_words(n)]
	return "%s: next rising —" % who


## Pure: the numbers behind the line, with their source ("555,211 Hypobar to go · Ω 63,372 a Su · known players").
static func detail(r: Dictionary) -> String:
	match String(r["state"]):
		"top":
			return "%s Hypobar · known players (a floor)" % TokenFormat.group(BigInt.to_decimal(r["total"]))
		"no_fuel":
			return "%s Hypobar to go · Ω 0 here: a Su adds nothing until Fornax is sent to the QING (its owner can withdraw it)" % \
				TokenFormat.group(BigInt.to_decimal(r["gap"]))
		"ok":
			return "%s Hypobar to go · Ω %s a Su (the same for everyone) · known players (a floor)" % [
				TokenFormat.group(BigInt.to_decimal(r["gap"])), TokenFormat.group(BigInt.to_decimal(r["omega"]))]
	return "Σ YUE.Bar(QING) or Ω not read"


## Pure: the sign's title under the Heart, short enough to read across the plaza ("RISES TO A TOWN IN 9 SU"); the town's
## name is on the Room's own sign below it.
static func sign_title(r: Dictionary) -> String:
	match String(r["state"]):
		"top":
			return "A CAPITAL: THE TOP"
		"no_fuel":
			return "NEEDS FUEL TO RISE TO %s" % a_tier(int(r["next"])).to_upper()
		"ok":
			return "RISES TO %s IN %s" % [a_tier(int(r["next"])).to_upper(), su_words(int(r["su"])).to_upper()]
	return "NEXT RISING —"


## Pure: the sign's small line under the Heart ("555,211 Hypobar to go · Ω 63,372 a Su · block 28,265,538"), "—" unread.
static func sign_line(r: Dictionary, block: int) -> String:
	var blk := (" · block %s" % TokenFormat.group(str(block))) if block > 0 else ""
	match String(r["state"]):
		"top":
			return "%s Hypobar%s" % [TokenFormat.group(BigInt.to_decimal(r["total"])), blk]
		"no_fuel":
			return "%s Hypobar to go · Ω 0: a Su adds nothing%s" % [TokenFormat.group(BigInt.to_decimal(r["gap"])), blk]
		"ok":
			return "%s Hypobar to go · Ω %s a Su%s" % [TokenFormat.group(BigInt.to_decimal(r["gap"])),
				TokenFormat.group(BigInt.to_decimal(r["omega"])), blk]
	return "—"


## Pure: the compass's mark at the Core ("▲9"; "▲" alone past 999 Su or at the top; "" unless it rises by Su).
static func compass_mark(r: Dictionary) -> String:
	if String(r["state"]) != "ok":
		return ""
	return ("▲%d" % int(r["su"])) if int(r["su"]) <= 999 else "▲"


## Pure: what the next tier builds here ("At a Town: city lights along the coast"), "" at the top or unread.
static func gives(r: Dictionary) -> String:
	var n := int(r.get("next", -1))
	if n < 1 or n >= Development.TIERS.size():
		return ""
	return "At %s: %s." % [a_tier(n), String(Development.TIERS[n]["what"])]


## Pure: "a Town", "an Outpost".
static func a_tier(t: int) -> String:
	var n := Development.tier_name(t)
	return ("an " if "AEIOU".contains(n.left(1)) else "a ") + n


static func su_words(n: int) -> String:
	if n < 0:
		return "—"
	if n >= 1 << 62:
		return "too many Su"
	return "%s Su" % TokenFormat.group(str(n))


## Pure: the tier a town rose to between two totals (its index), or -1 when it did not cross one.
static func crossed(before, after) -> int:
	if before == null or after == null:
		return -1
	var a := Development.tier_of(BigInt.coerce(before))
	var b := Development.tier_of(BigInt.coerce(after))
	return b if b > a else -1


## Pure: the towns a Su can raise, closest to rising first (WP 21.7: where Explore and NEXT point). `towns`: [{address,
## name, total}]; `omegas`: address → Ω or null (unread: left out). [{address, name, rise}], only state "ok".
static func closest(towns: Array, omegas: Dictionary) -> Array:
	var out: Array = []
	for t in towns:
		var a := String(t["address"]).to_lower()
		var om = omegas.get(a)
		if om == null or t.get("total") == null:
			continue
		var r := of(t["total"], om)
		if String(r["state"]) == "ok":
			out.append({"address": a, "name": String(t.get("name", "")), "rise": r})
	out.sort_custom(func(x, y):
		var sx := int(x["rise"]["su"])
		var sy := int(y["rise"]["su"])
		return sx < sy if sx != sy else String(x["address"]) < String(y["address"]))
	return out
