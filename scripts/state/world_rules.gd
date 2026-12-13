class_name WorldRules
extends RefCounted
## WORLD as her source listing reads (Phase 14.1, LEARNINGS §81). Pure: nothing here reads or writes the chain.
## WORLD is NOT deployed (deployer nonce 712); these are the rules from her contract listing
## (entropy-ai-pulse dysnomia-knowledge.js "worldContract", WORLD_LAUNCH_REVIEW §5), so the game can preview a siege with
## your real Su/Beat numbers today and swap in the real contract at launch (WP 6.3). What the listing leaves open is
## marked OPEN and confirmed by the launch kit: the argument order, the ledger's push rules, the zero-Dione mint.
##
## WORLD.Code(Latitude, Longitude, Cause), step by step:
##   1–3. Cause must be a QING on MAP (assert).
##   5.   (Charge, Hypobar, _) = CHEON.Su(Cause): +1 YUE, your bars here grow. Hypobar = YOUR total here after it.
##   6.   (Dione, _, Deimos, Yeo) = META.Beat(QING.Waat()): panics without the four holdings (the whole call reverts).
##   7–8. The cell must be within Yeo of the QING's centre on both words (a square): else OutOfRange (reverts).
##   9.   Charge == 0: returns. No revert: gas spent, Su and Beat happened, nothing coded.
##   10.  Charge ≥ the cell's value: the value grows by your Hypobar, Dione VITUS is minted to your YUE, your creator
##        credit at that latitude grows by Deimos. Otherwise nothing is coded (no revert: Su and Beat still happened).
## There is no owner per cell on chain: a cell is a value (Bun), credits are per (latitude, coder, QING) (Buzz). "Who
## holds it" in the game = the last successful Code there, read from its receipt (a VITUS mint), never assumed.
## Charge is the dice: modExp(QI, MAI, Fomalhaute on your LAU), so a roll in [0, Fomalhaute) that changes every block;
## exactly 1 when you hold none of this QING's token on your LAU; 0 without Fomalhaute on the LAU (LEARNINGS §4).

const BOARD_HALF := 8  ## the war table shows the 17 × 17 cells round the centre (WP 30.5: was 9 × 9; a real town's land
## reached ±7 by 2026-12-13: 167 cells at Zürich QING in a diamond round its centre)
## The launch-day answers (tools/world_launch_smoke.gd, LaunchSmoke), set by hand once a person has read a run, with its
## block. "" = not settled: order "" means Code(lon_word, lat_word), the order CoreActions.code_call has always used.
## Set 2026-12-13 from the smoke's run against Entropy World (eWORLD 0xa2f3…aa9e, pinned in assets/data/world_launch.json),
## from the wallet 0x18f6…3111 at Zürich QING; nothing was sent (LEARNINGS §167).
const LAUNCH := {"block": 28293644, "order": "swapped", "push": "as-read", "mark": "high-water", "noop": "reverts"}


static func _b(v) -> PackedInt64Array:
	if v is PackedInt64Array:
		return v
	if v == null:
		return PackedInt64Array()
	return BigInt.coerce(v)


## Pure: what kind of die a Charge is. "none" (0: Code does nothing), "one" (exactly 1: none of this QING's token on
## your LAU, so you can only take an empty cell), "roll" (a pseudo-random value below your LAU's Fomalhaute).
static func charge_kind(charge) -> String:
	var c := _b(charge)
	if BigInt.is_zero(c):
		return "none"
	if BigInt.cmp(c, BigInt.from_int(1)) == 0:
		return "one"
	return "roll"


## Pure: the share of rolls in [0, ceiling) that are ≥ value (a cell's value), IF the roll is spread evenly over that
## range: our assumption about modExp, never a chain fact, and labelled so wherever it is shown. -1 = unknown ceiling.
static func roll_share(ceiling, value) -> float:
	var f := _b(ceiling)
	var v := _b(value)
	if BigInt.is_zero(f):
		return -1.0
	if BigInt.cmp(v, f) >= 0:
		return 0.0
	if BigInt.is_zero(v):
		return 1.0
	# (f - v) / f, as floats from logs: both can be 200+ bits.
	var d := BigInt.sub(f, v)
	return clampf(pow(10.0, BigInt.log10(d) - BigInt.log10(f)), 0.0, 1.0)


## Pure: is an offset (cells from the centre, on word0 and word1) within ±Yeo? A square, as the contract checks it.
static func in_range_offset(di: int, dj: int, yeo) -> bool:
	var y := _b(yeo)
	return BigInt.cmp(BigInt.from_int(absi(di)), y) <= 0 and BigInt.cmp(BigInt.from_int(absi(dj)), y) <= 0


## Pure: |a − b| for two signed values (int, "-0x…", "123"…), as a magnitude.
static func signed_gap(a, b) -> PackedInt64Array:
	var pa := BigInt.from_signed(a)
	var pb := BigInt.from_signed(b)
	var ma: PackedInt64Array = pa[1]
	var mb: PackedInt64Array = pb[1]
	if bool(pa[0]) != bool(pb[0]):
		return BigInt.add(ma, mb)
	return BigInt.sub(ma, mb) if BigInt.cmp(ma, mb) >= 0 else BigInt.sub(mb, ma)


## Pure: the contract's range check on full int256 coordinates.
static func in_range(lat, lon, qlat, qlon, yeo) -> bool:
	var y := _b(yeo)
	return BigInt.cmp(signed_gap(lat, qlat), y) <= 0 and BigInt.cmp(signed_gap(lon, qlon), y) <= 0


## Pure: how many cells of the board your reach covers each way (≤ BOARD_HALF) and whether it goes past the board.
static func reach_on_board(yeo) -> Dictionary:
	var y := _b(yeo)
	if BigInt.cmp(y, BigInt.from_int(BOARD_HALF)) > 0:
		return {"cells": BOARD_HALF, "beyond": true}
	return {"cells": BigInt.to_int(y) if not BigInt.is_zero(y) else 0, "beyond": false}


## Pure: one Code at a cell. inp:
##   qing_ok: bool (Cause is a QING), beat_ok: bool (Beat does not panic), di, dj (offset from the centre),
##   charge, hypobar (your total here after the Su), yeo, dione, deimos, cell (its value now; 0 at launch).
## → {result: revert|no-op|taken|held, why, steps: [String], cell_after, vitus, credit}
## inp may name where VITUS lands (`mint_to`, words): "your YUE" as published; Entropy World mints to "your wallet".
static func code(inp: Dictionary) -> Dictionary:
	var steps: PackedStringArray = []
	var cell := _b(inp.get("cell", PackedInt64Array()))
	var out := {"result": "", "why": "", "steps": steps, "cell_after": cell, "vitus": PackedInt64Array(), "credit": PackedInt64Array()}
	if not bool(inp.get("qing_ok", true)):
		out["result"] = "revert"
		out["why"] = "not a QING on MAP: the call reverts"
		return out
	var charge := _b(inp.get("charge"))
	steps.append("Su here: +1 YUE, your bars grow; your roll (Charge) %s" % _n(charge))
	if not bool(inp.get("beat_ok", true)):
		out["result"] = "revert"
		out["why"] = "Beat panics (the four holdings): the whole call reverts, gas spent"
		steps.append("Beat: panics → revert")
		return out
	var yeo := _b(inp.get("yeo"))
	steps.append("Beat: reach (Yeo) ±%s" % _n(yeo))
	if not in_range_offset(int(inp.get("di", 0)), int(inp.get("dj", 0)), yeo):
		out["result"] = "revert"
		out["why"] = "out of reach: OutOfRange, the call reverts"
		steps.append("range check: out of reach → revert")
		return out
	steps.append("range check: within reach")
	if BigInt.is_zero(charge):
		out["result"] = "no-op"
		out["why"] = "your roll is 0: Code returns, gas spent, nothing coded (Su and Beat still happened)"
		steps.append("roll 0 → returns")
		return out
	if BigInt.cmp(charge, cell) >= 0:
		var hyp := _b(inp.get("hypobar"))
		out["result"] = "taken"
		out["cell_after"] = BigInt.add(cell, hyp)
		out["vitus"] = _b(inp.get("dione"))
		out["credit"] = _b(inp.get("deimos"))
		out["why"] = "roll %s ≥ cell %s: taken" % [_n(charge), _n(cell)]
		steps.append("roll ≥ cell %s → the cell grows by your %s Hypobar to %s" % [_n(cell), _n(hyp), _n(out["cell_after"])])
		steps.append("+%s VITUS to %s · +%s creator credit at this latitude" % [_n(out["vitus"]), String(inp.get("mint_to", "your YUE")), _n(out["credit"])])
		return out
	out["result"] = "held"
	out["why"] = "roll %s < cell %s: the cell holds (no revert: gas spent, Su and Beat still happened)" % [_n(charge), _n(cell)]
	steps.append("roll < cell %s → nothing coded" % _n(cell))
	return out


static func _n(v) -> String:
	return TokenFormat.group(BigInt.to_decimal(_b(v)))


# --- The ledger, as her listing reads it -------------------------------------------------------------------------
# _world[lat][lon][caude] (Bun), _cauda[caude] → latitudes, _creation[lat] → coders, _creators[lat][coder][caude] (Buzz).
# OPEN: when the listing says "push to _creation if new" we push a coder the first time their credit for this QING at
# that latitude leaves 0, and a latitude to _cauda[caude] the first time it is coded for that QING. The launch kit
# checks this against Tail on the real contract before the game relies on it.

static func ledger() -> Dictionary:
	return {"world": {}, "cauda": {}, "creation": {}, "creators": {}, "vitus": {}}


static func _ck(lat, lon, caude) -> String:
	return "%s|%s|%s" % [str(lat), str(lon), String(caude).to_lower()]


static func _bk(lat, coder, caude) -> String:
	return "%s|%s|%s" % [str(lat), String(coder).to_lower(), String(caude).to_lower()]


## Pure: a cell's value (Bun) in a ledger.
static func cell(L: Dictionary, lat, lon, caude) -> PackedInt64Array:
	return L["world"].get(_ck(lat, lon, caude), PackedInt64Array())


## Applies one Code to a ledger (a simulation: for tests, drills and, after launch, replaying the indexed claims).
## inp as code(); the cell value is taken from the ledger. Returns code()'s outcome.
static func apply(L: Dictionary, coder: String, lat, lon, caude: String, inp: Dictionary) -> Dictionary:
	var i := inp.duplicate()
	i["cell"] = cell(L, lat, lon, caude)
	var o := code(i)
	if o["result"] != "taken":
		return o
	L["world"][_ck(lat, lon, caude)] = o["cell_after"]
	var c := coder.to_lower()
	L["vitus"][c] = BigInt.add(L["vitus"].get(c, PackedInt64Array()), o["vitus"])
	var q := caude.to_lower()
	var lats: Array = L["cauda"].get(q, [])
	if not lats.has(str(lat)):
		lats.append(str(lat))
	L["cauda"][q] = lats
	var bk := _bk(lat, c, q)
	var before: PackedInt64Array = L["creators"].get(bk, PackedInt64Array())
	if BigInt.is_zero(before) and not BigInt.is_zero(o["credit"]):
		var coders: Array = L["creation"].get(str(lat), [])
		coders.append(c)
		L["creation"][str(lat)] = coders
	L["creators"][bk] = BigInt.add(before, o["credit"])
	return o


## Pure: the QING's creator ladder, flattened as Tail walks it: for each latitude coded for it, each coder at that
## latitude (any QING's), with their credit FOR THIS QING (0 for a coder who only coded another QING there).
static func ladder(L: Dictionary, caude: String) -> Array:
	var q := caude.to_lower()
	var out: Array = []
	for lat in L["cauda"].get(q, []):
		for c in L["creation"].get(lat, []):
			out.append({"lat": lat, "coder": c, "buzz": L["creators"].get(_bk(lat, c, q), PackedInt64Array())})
	return out


## Pure: WORLD.Tail(Caude, Position): the credit at a ladder position (0 past the end or for another QING's coder).
## Positions count from 1 (WP 14.7, the launch kit's bug 13: Maria's Tail reads `_creation[lat][Position - 1]`, so 0
## underflows there and reads 0 in the kit's copies); ladder index i is position i + 1.
static func tail(L: Dictionary, caude: String, position: int) -> PackedInt64Array:
	var l := ladder(L, caude)
	if position < 1 or position > l.size():
		return PackedInt64Array()
	return l[position - 1]["buzz"]
