extends TestCase
## Fix your wagon (WP 16.1, WagonShop): each off wheel becomes exact steps (buy the shortfall, put Fomalhaute/Fornax on
## the LAU), nothing for sound or unread wheels, and the PLS for a buy is PulseX's own getAmountIn maths.

const W := "0xabcdabcdabcdabcdabcdabcdabcdabcdabcdabcd"
const MILLI := "1000000000000000"


func _ps(bal: Dictionary, read_ok := true) -> PlayerState:
	var ps := PlayerState.new()
	ps.wallet = W
	ps.ok = true
	ps.block = 28250000
	ps.lau = "0x1000000000000000000000000000000000000001"
	ps.yue = "0x2000000000000000000000000000000000000002"
	for tk in Wagon.KEYS:
		ps.holdings[tk] = {}
		ps.holdings_read[tk] = {}
		for h in ["wallet", "lau", "yue"]:
			ps.holdings[tk][h] = BigInt.from_decimal(String(bal.get(tk, {}).get(h, "0")))
			ps.holdings_read[tk][h] = read_ok
	return ps


func _wheels(ps: PlayerState) -> Array:
	var rd := Readiness.new()
	rd.block = ps.block
	rd.state = "not-ready"
	rd.holdings = Readiness.verdicts(ps)
	return Wagon.wheels(rd, ps)


func _plain(steps: Array) -> Array:
	return steps.map(func(s): return [s["key"], s["kind"], BigInt.to_decimal(s["wei"])])


func test_each_off_wheel_gets_exact_steps() -> void:
	var ps := _ps({"fomalhaute": {"lau": "400000000000000"}, "fornax": {}, "tethys": {"wallet": "250000000000000"},
		"qzu": {"wallet": "1000000000000000001"}})
	eq(_plain(WagonShop.steps(_wheels(ps), ps)), [
		["fomalhaute", "buy", "600000000000000"], ["fomalhaute", "place", "600000000000000"],
		["fornax", "buy", MILLI], ["fornax", "place", MILLI],
		["tethys", "buy", "750000000000000"]], "the shortfall to 0.001 each; Tethys stays in the wallet")


func test_the_wallet_pays_first() -> void:
	var ps := _ps({"fomalhaute": {"wallet": "300000000000000"}, "fornax": {"wallet": "5000000000000000"},
		"tethys": {"wallet": MILLI}, "qzu": {"wallet": "1000000000000000001"}})
	eq(_plain(WagonShop.steps(_wheels(ps), ps)), [
		["fomalhaute", "buy", "700000000000000"], ["fomalhaute", "place", MILLI],
		["fornax", "place", MILLI]], "what the wallet holds is moved, only the rest bought; never more than the need moved")


func test_a_round_qzu_buys_a_little() -> void:
	var ps := _ps({"fomalhaute": {"lau": MILLI}, "fornax": {"lau": MILLI}, "tethys": {"wallet": MILLI},
		"qzu": {"wallet": "1000000000000000000"}})
	eq(_plain(WagonShop.steps(_wheels(ps), ps)), [["qzu", "buy", WagonShop.ROUND_NEED]], "the bought amount breaks the round total")


func test_sound_and_unread_wheels_get_nothing() -> void:
	var ps := _ps({"fomalhaute": {"lau": MILLI}, "fornax": {"lau": MILLI}, "tethys": {"wallet": MILLI},
		"qzu": {"wallet": "1000000000000000001"}})
	eq(WagonShop.steps(_wheels(ps), ps), [], "all four on: nothing to do")
	var unread := _ps({}, false)
	eq(WagonShop.steps(_wheels(unread), unread), [], "unread wheels are grey: no buy on a guess")
	var failed := PlayerState.new()
	eq(WagonShop.steps([], failed), [])


func test_the_pls_is_pulsex_maths() -> void:
	var rin := BigInt.from_decimal("1000000000000000000000000")  # 1M WPLS
	var rout := BigInt.from_decimal("50000000000000000000")      # 50 tokens
	var want := BigInt.from_decimal(MILLI)
	var pin := WagonShop.amount_in_for(want, rin, rout)
	check(BigInt.cmp(PulseX.amount_out(pin, rin, rout), want) >= 0, "that PLS buys at least the shortfall")
	var less := BigInt.sub(pin, BigInt.from_int(2))
	check(BigInt.cmp(PulseX.amount_out(less, rin, rout), want) < 0, "and is the least that does (getAmountIn)")
	check(BigInt.cmp(WagonShop.with_headroom(pin), pin) > 0, "headroom on top")
	eq(WagonShop.amount_in_for(rout, rin, rout), PackedInt64Array(), "a pool can't give all it holds")
	var pr := WagonShop.price({"key": "fornax", "kind": "buy", "wei": want}, {"best": "V2", "pools": {"V2": {"wpls": rin, "token": rout}}})
	check(pr["ok"] and pr["v"] == "V2")
	check(not WagonShop.price({"key": "fornax", "kind": "buy", "wei": want}, {"best": ""})["ok"], "no pool: no price, said so")


func test_the_words() -> void:
	eq(WagonShop.step_text({"key": "fornax", "kind": "place", "wei": BigInt.from_decimal("600000000000000")}), "Put 0.0006 Fornax on your LAU (from your wallet)")
	check(WagonShop.step_text({"key": "tethys", "kind": "buy", "wei": BigInt.from_decimal("750000000000000")}, BigInt.from_decimal("19300000000000000")).begins_with("Buy at least 0.00075 Tethys for 0.0193 PLS"))
