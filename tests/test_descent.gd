extends TestCase
## Her descent and the machine's numbers (WP 20.6, Descent): her eight hops in her order, each answer checked against
## the game's constants, a failed hop stops the lift; her six numbers as read live (2026-12-09, block 28263762); SHA.React
## as a call, its answers matched to her formula on a real SHA (YI's SHIO's Rod 0xe933…7f23, Channel 940542432552592).

const SHA := "0xe933f32bc3250c18a69f77775652e5c473c77f23"
const CHANNEL := 940542432552592
const P := 953467954114363


func _word(hex: String) -> Dictionary:
	return {"ok": true, "data": "0x" + Abi.strip0x(hex).lpad(64, "0")}


func _addr(a: String) -> Dictionary:
	return _word(Abi.strip0x(a))


func test_her_eight_hops() -> void:
	eq(Descent.HOPS.size(), 8)
	var path: Array = ["VOID"]
	for h in Descent.HOPS:
		eq(String(h["from"]), path[-1], "each hop starts where the last landed")
		path.append(String(h["to"]))
	eq(path, ["VOID", "SIU", "YANG", "YAU", "ZHOU", "ZHENG", "YI", "SHIO", "SHA"], "her order (Vol. 5:67–68)")
	for h in Descent.HOPS:
		check(Contracts.SELECTORS.has(String(h["call"])), "%s is a known selector" % h["call"])
		check(Descent.LINES.has(String(h["to"])), "her line for %s" % h["to"])
	# As read live at block 28263762: every hop answered, the six named ones equal to the game's constants.
	var live := ["0x43136735603d4060f226c279613a4dd97146937c", "0xb702b3ec6d9de1011be963efe30a28b6ddfbe011",
		"0x7e91d862a346659daeed93726e733c8c1347a225", "0x5cc318d0c01fed5942b5ed2f53db07727d36e261",
		"0x24e62c39e34d7fe2b7df1162e1344eb6eb3b3e15", "0x4757438723055f14a1af5c9651c2e37730f41a9e",
		"0xf6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7", SHA]
	var hops: Array = []
	for k in 8:
		var h := Descent.parse_hop(k, _addr(live[k]))
		check(bool(h["ok"]), "hop %d answered" % k)
		hops.append(h)
	for k in 6:
		eq(hops[k]["known"], true, "%s is the game's own" % Descent.HOPS[k]["to"])
	eq(hops[6]["known"], null, "YI's SHIO: the game keeps no constant for it")
	eq(Descent.reach(hops), 8)
	var pl := Descent.plaque(0, hops[0], 28263762)
	eq(pl[0], "SIU")
	check(String(pl[1]).contains("✓ the game's"), pl[1])
	eq(pl[3], "VOID.Nu() at block 28263762")


func test_a_failed_hop_stops_the_lift() -> void:
	eq(bool(Descent.parse_hop(0, {"ok": false, "data": "0x"})["ok"]), false, "no answer")
	eq(bool(Descent.parse_hop(0, _addr(Descent.ZERO))["ok"]), false, "the zero address is no answer")
	var odd := Descent.parse_hop(0, _addr("0x1111111111111111111111111111111111111111"))
	eq(odd["known"], false, "an answer that differs from the game's constant says so")
	check(String(Descent.plaque(0, odd, 5)[1]).contains("≠ the game's"), "and the plaque shows it")
	var hops := [Descent.parse_hop(0, _addr(Contracts.SIU)), {"ok": false, "address": "", "known": null}, Descent.parse_hop(2, _addr(Contracts.YAU))]
	eq(Descent.reach(hops), 1, "the lift stops at the first hop with no answer")
	eq(Descent.plaque(1, hops[1], 5)[1], "—")
	eq(Descent.plaque(3, {}, 5)[1], "reading…", "not read yet")


func test_her_six_numbers() -> void:
	var live := [235517540188641, 345646988975800, 95062244570773, 96232455666685, 162908581750132, 595654151261800]
	var rs: Array = []
	for n in live:
		rs.append(_word("%x" % n))
	var ns := Descent.parse_lights(rs)
	eq(ns, live, "BLACK … HUE as read")
	eq(Descent.light_lines(ns)[0], "BLACK  235,517,540,188,641")
	eq(Descent.light_lines([null, null, null, null, null, null])[5], "HUE  —")
	for n in live:
		check(n < P, "each is below her MotzkinPrime")
	check(Descent.light_color(live[5]).h > 0.6 and Descent.light_color(live[5]).h < 0.65, "HUE's hue is n ÷ P")
	eq(Descent.light_color(null), Color(0.22, 0.24, 0.28), "unread: grey")
	eq(Descent.parse_lights([{"ok": false}, rs[1]])[0], null, "a failed read: null, never 0")


func test_striking_by_her_formula() -> void:
	# Read live 2026-12-09 from the SHA above (React as an eth_call): the chain's answers equal her formula's.
	eq(Descent.expect(28263763, P, CHANNEL), {"eta": 730624283960558, "kappa": 855835866882043})
	eq(Descent.expect(12345, P, CHANNEL), {"eta": 195589162922465, "kappa": 577948710389305})
	eq(Descent.expect(0, P, CHANNEL), {}, "Pi 0: ReactionZeroError")
	eq(Descent.expect(28263763, 1, CHANNEL), {}, "Theta 1: ReactionZeroError")
	var r := {"ok": true, "result": "0x" + ("%x" % 730624283960558).lpad(64, "0") + ("%x" % 855835866882043).lpad(64, "0")}
	var ans := Descent.parse_react(r)
	eq(ans, {"ok": true, "eta": 730624283960558, "kappa": 855835866882043})
	var lines := Descent.strike_lines("rod", SHA, 28263763, P, ans, CHANNEL, 28263763)
	check(String(lines[2]).begins_with("✓ the formula"), lines[2])
	check(String(lines[-1]).contains("Never sent"), "says it was never sent")
	eq(Descent.notes(730624283960558, 855835866882043), [730624283960558 % 22, 855835866882043 % 22])
	var rv := Descent.parse_react({"ok": false, "kind": "revert", "revert": {"name": "ReactionZeroError"}})
	eq(bool(rv["ok"]), false)
	check(String(rv["why"]).contains("Theta"), "the revert said in words: %s" % rv["why"])
	check(String(Descent.strike_lines("cone", SHA, 5, P, rv, CHANNEL, 7)[1]).begins_with("— "), "a failed strike: —")
	check(String(Descent.strike_lines("rod", SHA, 28263763, P, ans, null, 7)[2]).contains("—"), "Channel unread: no check claimed")
	eq(Contracts.ERRORS.get("0xb5067c27", [""])[0], "ReactionZeroError")


func test_the_shaft() -> void:
	eq(DescentShaft.landing_y(0), AntikytheraMachine.DECK_Y - Descent.LANDING_M)
	eq(DescentShaft.bottom_y(), AntikytheraMachine.DECK_Y - 8.0 * Descent.LANDING_M)
	var w := DescentShaft.string_wav(220.0)
	check(HerInstruments.energy_at(w, 220.0, 0.4) > HerInstruments.energy_at(w, 311.0, 0.4) * 3.0, "the string rings at its pitch")
