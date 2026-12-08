class_name WagonShop
extends RefCounted
## Fix your wagon (WP 16.1, LEARNINGS §94). Pure. From your holdings as read (PlayerState) and the wagon's wheels
## (Wagon.wheels), the exact steps that put each off or cracked wheel back on:
##   buy   the shortfall on PulseX with PLS (exact PLS in, amountOutMin = the shortfall: the swap reverts rather than
##         leave the wheel short). The PLS is worked out from the pool's reserves at one block, plus HEADROOM_BPS.
##   place Fomalhaute / Fornax from your wallet to your LAU (they count only there), exactly the shortfall.
## Tethys and qZů count anywhere, so they stay in the wallet (qZů on the LAU above 3e13 wei shrinks Yeo).
## A grey wheel (unread) gets no step: "—", never a guess. Nothing here reads or writes; WagonShopPanel runs the steps,
## each its own transaction (simulate → sign → receipt → re-read), and the wheels re-read after each.

const MILLI := "1000000000000000"      ## Readiness.MILLI: 0.001 token, the line a holding must reach
const ROUND_NEED := "100000000000000"  ## a round qZů total: buy 0.0001 more (the amount bought is never round itself)
const HEADROOM_BPS := 300              ## PLS paid over the reserves' price (the pool moves; the minimum out still holds)


## Pure: how much of `key` is missing (wei; zero when the wheel would pass). For Fomalhaute/Fornax: on the LAU; for
## Tethys/qZů: in total (wallet + LAU + YUE), and a round qZů total gets ROUND_NEED.
static func shortfall(key: String, ps: PlayerState) -> PackedInt64Array:
	var milli := BigInt.from_decimal(MILLI)
	if ReactorMoves.ON_LAU.has(key):
		var on_lau := ps.balance(key, "lau")
		return BigInt.sub(milli, on_lau) if BigInt.cmp(on_lau, milli) < 0 else BigInt.zero()
	var total := ps.total(key)
	if BigInt.cmp(total, milli) < 0:
		return BigInt.sub(milli, total)
	if key == "qzu" and Readiness.is_round(ps.yuan(key)):
		return BigInt.from_decimal(ROUND_NEED)
	return BigInt.zero()


## Pure: the steps for the wheels that are off or cracked: [{key, kind: "buy" | "place", wei}], in wheel order, a
## wheel's buy before its place. A wallet that already holds some of an on-LAU token buys only what it lacks.
static func steps(wheels: Array, ps: PlayerState) -> Array:
	var out: Array = []
	if ps == null or not ps.ok:
		return out
	for wh in wheels:
		var st := String(wh.get("state", ""))
		if st != "off" and st != "cracked":
			continue
		var key := String(wh["key"])
		var need := shortfall(key, ps)
		if BigInt.is_zero(need):
			continue
		if ReactorMoves.ON_LAU.has(key):
			if not ps.has_lau():
				continue
			var in_wallet := ps.balance(key, "wallet")
			if BigInt.cmp(in_wallet, need) < 0:
				out.append({"key": key, "kind": "buy", "wei": BigInt.sub(need, in_wallet)})
			out.append({"key": key, "kind": "place", "wei": need})
		else:
			out.append({"key": key, "kind": "buy", "wei": need})
	return out


## Pure: the PLS (wei) that buys exactly `out` from a pool holding `rin` WPLS and `rout` of the token (PulseX's
## getAmountIn: ⌊rin·out·10000 / ((rout − out)·9971)⌋ + 1). Empty when the pool cannot give that much.
static func amount_in_for(out: PackedInt64Array, rin: PackedInt64Array, rout: PackedInt64Array) -> PackedInt64Array:
	if BigInt.is_zero(out) or BigInt.is_zero(rin) or BigInt.cmp(out, rout) >= 0:
		return PackedInt64Array()
	var num := BigInt.mul_small(BigInt.mul(rin, out), PulseX.FEE_DEN)
	var den := BigInt.mul_small(BigInt.sub(rout, out), PulseX.FEE_NUM)
	return BigInt.add(BigInt.div(num, den), BigInt.from_int(1))


## Pure: `wei` plus `bps` (rounded up).
static func with_headroom(wei: PackedInt64Array, bps: int = HEADROOM_BPS) -> PackedInt64Array:
	return BigInt.add(BigInt.div(BigInt.mul_small(wei, 10000 + bps), BigInt.from_int(10000)), BigInt.from_int(1))


## Pure: a buy step priced from a board token ({pools, best}): {ok, pls, router_version, rin, rout} or {ok: false, why}.
static func price(step: Dictionary, token: Dictionary) -> Dictionary:
	var v := String(token.get("best", ""))
	if v == "":
		return {"ok": false, "why": "no pool on PulseX for %s: nothing to buy it from" % ReactorMoves.NAMES.get(step["key"], step["key"])}
	var p: Dictionary = token["pools"][v]
	if p.get("wpls") == null or p.get("token") == null:
		return {"ok": false, "why": "the pool's reserves did not read (—)"}
	var exact := amount_in_for(step["wei"], p["wpls"], p["token"])
	if exact.is_empty():
		return {"ok": false, "why": "the pool holds less than that"}
	return {"ok": true, "pls": with_headroom(exact), "exact": exact, "v": v}


## Pure: the step in words ("Buy at least 0.000412 Fomalhaute for 0.0193 PLS", "Put 0.001 Fornax on your LAU").
static func step_text(step: Dictionary, pls: PackedInt64Array = PackedInt64Array()) -> String:
	var name := String(ReactorMoves.NAMES.get(step["key"], step["key"]))
	var amt := PulseX.fmt(step["wei"], 18, 18)  # exact: every digit of the wei
	if String(step["kind"]) == "place":
		return "Put %s %s on your LAU (from your wallet)" % [amt, name]
	return "Buy at least %s %s for %s PLS (it reverts rather than give you less)" % [amt, name, PulseX.fmt(pls, 18, 6) if not pls.is_empty() else "—"]
