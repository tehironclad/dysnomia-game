class_name FurnaceMap
extends RefCounted
## Her furnaces across Dysnomia (LEARNINGS §65): what a stoke (CHEON.Su) adds to your Hypobar at each QING, Ω =
## ⌊Fornax held by the QING ÷ its Entropy⌋ (LEARNINGS §4), the same for everyone there, so a player can see where a Su pays
## most and which furnaces their Fuel would light. One Multicall3 at one block over every QING (Fornax.balanceOf), kept two
## minutes; an unread QING has no entry (shown "—"), a read zero is a cold furnace. Used by the Field's Furnace colour, the
## Field's card and the levels panel's picks.

const TTL_MS := 120000

static var _cache := {}       ## {ok, block, by: {address: Ω (PackedInt64Array)}, rows: [{address, name, omega}] hottest first}
static var _at_ms := -1
static var _reading := false


## The last read (empty before the first).
static func cached() -> Dictionary:
	return _cache


## Ω at a QING from the last read, or null when unread.
static func omega_at(address: String):
	var by: Dictionary = _cache.get("by", {})
	var a := address.to_lower()
	return by[a] if by.has(a) else null


## Reads every QING's Fornax at one block (or returns the last read while it is fresh, or while a read runs).
static func read() -> Dictionary:
	if not _cache.is_empty() and _cache.get("ok", false) and Time.get_ticks_msec() - _at_ms < TTL_MS:
		return _cache
	if _reading:
		while _reading:
			await Engine.get_main_loop().process_frame
		return _cache
	_reading = true
	var head: int = await Chain.refresh_head()
	if head < 0:
		_reading = false
		return {"ok": false, "error": "chain head unavailable"} if _cache.is_empty() else _cache
	var terr: Array = Registry.all()
	var calls: Array = []
	for q in terr:
		calls.append(Multicall.make_call(Contracts.FORNAX, "balanceOf(address)", [q["address"]]))
	var res: Array = await Chain.multicall.run(calls, "", head)
	var by := {}
	var rows: Array = []
	for i in terr.size():
		var v = Multicall.value(res[i], ["uint256"]) if i < res.size() and res[i] is Dictionary else null
		var e := String(terr[i].get("entropy", ""))
		if v == null or e == "":
			continue
		var om := omega_of(BigInt.from_hex(v[0]), BigInt.from_decimal(e))
		var a := String(terr[i]["address"]).to_lower()
		by[a] = om
		rows.append({"address": a, "name": String(terr[i].get("name", "")), "omega": om})
	rows.sort_custom(func(x, y): return BigInt.cmp(x["omega"], y["omega"]) > 0)
	_cache = {"ok": not by.is_empty(), "block": head, "by": by, "rows": rows, "error": "" if not by.is_empty() else "no balance answered"}
	_at_ms = Time.get_ticks_msec()
	_reading = false
	return _cache


## Pure: Ω = ⌊Fornax held by the QING ÷ its Entropy⌋ (zero entropy: zero).
static func omega_of(fornax: PackedInt64Array, entropy: PackedInt64Array) -> PackedInt64Array:
	if BigInt.is_zero(entropy):
		return BigInt.from_int(0)
	return BigInt.div(fornax, entropy)


## Pure: how hot a furnace is, 0 (cold: Ω 0) … 1 (Ω ≥ 10^7), by log10.
static func heat(om) -> float:
	if om == null or (om as PackedInt64Array).is_empty() or BigInt.is_zero(om):
		return 0.0
	return clampf((BigInt.log10(om) + 0.3) / 7.3, 0.04, 1.0)


## Pure: a furnace's colour: ash for a cold one, then ember red → orange → white-gold.
static func color_of(om) -> Color:
	if om == null:
		return DeepFieldTheme.DIM
	var t := heat(om)
	if t <= 0.0:
		return Color("#2a2f3c")
	if t < 0.5:
		return Color("#5a1a10").lerp(Color("#ff6a1a"), t * 2.0)
	return Color("#ff6a1a").lerp(Color("#fff0b0"), (t - 0.5) * 2.0)


## The line for a QING's card: "HER FURNACE  Ω 875,634 a stoke (block N)" or "—" / "cold".
static func card_line(address: String) -> String:
	if _cache.is_empty():
		return "HER FURNACE  Ω — a stoke (not read yet: the Furnace colour reads it)"
	var om = omega_at(address)
	if om == null:
		return "HER FURNACE  Ω — a stoke (this QING's Fornax did not answer, block %d)" % int(_cache.get("block", -1))
	if BigInt.is_zero(om):
		return "HER FURNACE  cold: Ω 0 a stoke (no Fornax held here, block %d): Fuel lights it" % int(_cache.get("block", -1))
	return "HER FURNACE  Ω %s Hypobar a stoke · #%d of %d lit · block %d" % [TokenFormat.group(BigInt.to_decimal(om)),
		rank_of(address), lit_count(), int(_cache.get("block", -1))]


## How many furnaces burn (Ω > 0) in the last read.
static func lit_count() -> int:
	var n := 0
	for r in _cache.get("rows", []):
		if not BigInt.is_zero(r["omega"]):
			n += 1
	return n


## A QING's place among the lit furnaces (1 = hottest), or 0.
static func rank_of(address: String) -> int:
	var a := address.to_lower()
	var rows: Array = _cache.get("rows", [])
	for i in rows.size():
		if String(rows[i]["address"]) == a:
			return i + 1 if not BigInt.is_zero(rows[i]["omega"]) else 0
	return 0
