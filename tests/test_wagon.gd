extends TestCase
## Your wagon (Wagon): the four Beat holdings as four wheels. A pass is sound, thin/round cracked, missing/dust/wrong
## place off; unread is grey and never off; the wagon rolls only on the probe's word; each fix is the right panel.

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


func _rd(ps: PlayerState, state: String) -> Readiness:
	var rd := Readiness.new()
	rd.block = ps.block
	rd.state = state
	rd.reason = "test"
	rd.holdings = Readiness.verdicts(ps)
	return rd


func _states(w: Dictionary) -> Array:
	return w["wheels"].map(func(x): return x["state"])


func test_all_four_on_rolls() -> void:
	var ps := _ps({"fomalhaute": {"lau": MILLI}, "fornax": {"lau": MILLI}, "tethys": {"wallet": "1000000000000000001"},
		"qzu": {"wallet": "1000000000000000001"}})
	var w := Wagon.of(_rd(ps, "ready"), ps, W)
	eq(_states(w), ["sound", "sound", "sound", "sound"])
	eq([w["state"], w["rolls"], w["block"]], ["ready", true, 28250000])
	check(String(w["headline"]).contains("block 28250000"), "the headline carries the probe's block")
	eq(w["wheels"].map(func(x): return x["fix"]), ["", "", "", ""], "nothing to fix")


func test_missing_and_wrong_place_are_off() -> void:
	# Fomalhaute only in the wallet (wrong place), Fornax none, Tethys fine, qZů a round total.
	var ps := _ps({"fomalhaute": {"wallet": MILLI}, "tethys": {"yue": MILLI}, "qzu": {"wallet": "2000000000000000000"}})
	var w := Wagon.of(_rd(ps, "not-ready"), ps, W)
	eq(_states(w), ["off", "off", "sound", "cracked"])
	eq(w["state"], "stuck")
	eq(w["rolls"], false)
	eq(w["wheels"].map(func(x): return x["fix"]), ["place", "buy", "", "buy"],
		"in the wallet: put it on the LAU; none: buy it; a round total: buy a little more")
	eq(Wagon.short(w), "wheels 1/4 · off: Fomalhaute, Fornax · cracked: qZů")
	check(String(w["headline"]).begins_with("The wagon is stuck: 1 of 4 wheels on"))


func test_unread_is_grey_never_off() -> void:
	var ps := _ps({}, false)
	var w := Wagon.of(_rd(ps, "not-ready"), ps, W)
	eq(_states(w), ["grey", "grey", "grey", "grey"], "a failed balance read is not a missing holding")
	eq(w["wheels"].map(func(x): return x["detail"]), ["—", "—", "—", "—"])
	eq(w["wheels"].map(func(x): return x["fix"]), ["", "", "", ""], "nothing offered on an unread wheel")
	check(Wagon.short(w).contains("4 unread"))
	# A pass from what was read stands even if another holder failed.
	eq(Wagon.wheel_state("tethys", "ok", {"wallet": true, "lau": false}), "sound")
	eq(Wagon.wheel_state("tethys", "missing", {"wallet": true, "lau": false}), "grey")
	eq(Wagon.wheel_state("fornax", "missing", {"lau": true}), "off")
	eq(Wagon.wheel_state("fornax", "missing", {"lau": true, "wallet": false}), "off", "Fornax counts on the LAU only")
	eq(Wagon.wheel_state("qzu", "missing", {"wallet": true}), "off", "no LAU/YUE yet: their absence is a true zero")


func test_states_before_the_wheels() -> void:
	eq(Wagon.of(null, null, "")["state"], "no-wallet")
	eq(_states(Wagon.of(null, null, "")), ["grey", "grey", "grey", "grey"])
	eq(Wagon.of(null, null, W)["state"], "reading")
	var ps := _ps({})
	eq(Wagon.of(_rd(ps, "no-account"), ps, W)["state"], "no-lau")
	eq(Wagon.of(_rd(ps, "not-started"), ps, W)["state"], "no-yue")
	eq(Wagon.of(_rd(ps, "blocked"), ps, W)["state"], "blocked")
	var f := Wagon.of(_rd(ps, "fragile"), ps, W)
	eq([f["state"], f["rolls"]], ["fragile", true], "fragile still rolls (the probe passes)")
	var u := _rd(ps, "unknown")
	eq(_states(Wagon.of(u, ps, W)), ["grey", "grey", "grey", "grey"], "an unread probe greys every wheel")


func test_lines_and_place_from_yue_is_buy() -> void:
	# Fornax only on the YUE: wrong place, but a YUE gives nothing back, so the fix is to buy.
	var ps := _ps({"fornax": {"yue": MILLI}})
	var w := Wagon.of(_rd(ps, "not-ready"), ps, W)
	eq(w["wheels"][1]["state"], "off")
	eq(w["wheels"][1]["fix"], "buy")
	var ls := Wagon.lines(w)
	eq(ls.size(), 5)
	check(ls[2].begins_with("✗ Fornax · on your LAU, more than dust"), ls[2])
	check(ls[2].ends_with("then put it on your LAU"), ls[2])
