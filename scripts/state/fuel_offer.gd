class_name FuelOffer
extends RefCounted
## Fuel the town (WP 21.5, docs/DESIGN_SEASONS_2026-12-09.md). Pure; every number is BigInt.
##
## Fuel is Fornax sent to the QING. A Su here adds Ω = ⌊Fornax(QING) ÷ Entropy⌋ (LEARNINGS §4), so fuel shortens the
## town's next rising for everyone: lifting Ω by k costs k × Entropy − (Fornax(QING) mod Entropy) wei
## (VenueActions.fuel_amount). A small lift often buys no Su at all (HoneyPot, 2026-12-09: Ω 63,372 → 63,377 still takes
## 9 Su to Town), so the offers are in Su: one Su fewer, within one stoke (Stoke.MAX), one Su. The owners can withdraw
## what the QING holds (GWAT is false on every MAP territory): every offer says so on the same line.

const OWNER := "its owners can withdraw it"


## Pure: Fornax (wei) that lifts Ω by `extra` (BigInt): extra × E − (Fornax(QING) mod E). Empty for E = 0 or no lift.
static func fornax_for(fornax_qing: PackedInt64Array, entropy: PackedInt64Array, extra: PackedInt64Array) -> PackedInt64Array:
	if BigInt.is_zero(entropy) or BigInt.is_zero(extra):
		return PackedInt64Array()
	var rem: PackedInt64Array = BigInt.divmod(fornax_qing, entropy)[1]
	return BigInt.sub(BigInt.mul(entropy, extra), rem)


## Pure: the offers for a town's rising `r` (TownRise.of), most Su first: [{su, extra (Ω), fornax (wei), why}].
##   ok, su > MAX: within one stoke (MAX Su), then one Su. ok, 2 ≤ su ≤ MAX: one Su fewer, then one Su (when different).
##   no_fuel: within one stoke, then one Su. Otherwise (one Su already raises it, the top, unread): none.
static func offers(r: Dictionary, fornax_qing: PackedInt64Array, entropy: PackedInt64Array) -> Array:
	var st := String(r["state"])
	if st not in ["ok", "no_fuel"] or BigInt.is_zero(entropy):
		return []
	var targets: Array = []
	var su := int(r["su"])
	if st == "no_fuel" or su > Stoke.MAX:
		targets = [[Stoke.MAX, "one stoke"], [1, "one Su"]]
	elif su >= 2:
		targets = [[su - 1, "one Su fewer"]]
		if su - 1 != 1:
			targets.append([1, "one Su"])
	var out: Array = []
	for t in targets:
		var extra := TownRise.fuel_for(r, int(t[0]))
		if BigInt.is_zero(extra):
			continue
		out.append({"su": int(t[0]), "extra": extra, "fornax": fornax_for(fornax_qing, entropy, extra), "why": String(t[1])})
	return out


## Pure: one offer as a line: "8 Su to a Town (one Su fewer): +6,030 Ω · 0.0969 Fornax · its owners can withdraw it".
static func line(o: Dictionary, r: Dictionary) -> String:
	return "%s to %s (%s): +%s Ω · %s Fornax · %s" % [TownRise.su_words(int(o["su"])), TownRise.a_tier(int(r["next"])),
		String(o["why"]), TokenFormat.group(BigInt.to_decimal(o["extra"])), TokenFormat.wei_to_tokens(o["fornax"]), OWNER]


## Pure: a button's words: "Fuel: 8 Su (0.0969 Fornax)".
static func button(o: Dictionary) -> String:
	return "Fuel: %s (%s Fornax)" % [TownRise.su_words(int(o["su"])), TokenFormat.wei_to_tokens(o["fornax"])]


## Pure: what +k Ω alone does to the rising: "+1 Ω: still 9 Su" / "+5 Ω: 9 → 8 Su" / "+1 Ω: 46,832,361 Su (from none)".
static func lift_line(r: Dictionary, k: int) -> String:
	var st := String(r["state"])
	if st not in ["ok", "no_fuel"]:
		return "+%d Ω: —" % k
	var after := TownRise.su_with(r, BigInt.from_int(k))
	if st == "no_fuel":
		return "+%d Ω: %s to %s (a Su adds nothing now)" % [k, TownRise.su_words(after), TownRise.a_tier(int(r["next"]))]
	var before := int(r["su"])
	if after == before:
		return "+%d Ω: still %s" % [k, TownRise.su_words(before)]
	return "+%d Ω: %s → %s" % [k, TownRise.su_words(before), TownRise.su_words(after)]


## Pure: the towns stuck at Ω 0 with bars ("needs fuel"), closest to rising first. `towns`: [{address, name, total}];
## `omegas`: address → Ω (BigInt) or null (unread: left out, never called stuck).
static func stuck(towns: Array, omegas: Dictionary) -> Array:
	var out: Array = []
	for t in towns:
		var a := String(t["address"]).to_lower()
		var om = omegas.get(a)
		if om == null or t.get("total") == null:
			continue
		var r := TownRise.of(t["total"], om)
		if String(r["state"]) == "no_fuel" and not BigInt.is_zero(r["total"]):
			out.append({"address": a, "name": String(t.get("name", "")), "rise": r})
	out.sort_custom(func(x, y):
		var c := BigInt.cmp(x["rise"]["gap"], y["rise"]["gap"])
		return c < 0 if c != 0 else String(x["address"]) < String(y["address"]))
	return out


## Pure: "Qingston · a Town · needs fuel to rise to a City".
static func stuck_line(s: Dictionary) -> String:
	var r: Dictionary = s["rise"]
	return "%s · %s · needs fuel to rise to %s" % [String(s["name"]), TownRise.a_tier(int(r["tier"])), TownRise.a_tier(int(r["next"]))]
