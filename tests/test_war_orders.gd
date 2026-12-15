extends TestCase
## WP 38.1–38.2 (LEARNINGS §192): calls to arms and bounties. Addresses, blocks and cells made up.

const A := "0xaaaa00000000000000000000000000000000000a"  # Raven
const B := "0xbbbb00000000000000000000000000000000000b"  # Raven
const E := "0xeeee00000000000000000000000000000000000e"  # Eagle
const Q := "0x1111000000000000000000000000000000000001"
const Q2 := "0x2222000000000000000000000000000000000002"


func _cell_of(q: String, di: int, dj: int) -> String:
	return WorldClaims.cell_key("0x%x" % (100 + di), "0x%x" % (200 + dj)) if q == Q or q == Q2 else ""


func _ln(w: String, b: int, t: String, q := Q) -> Dictionary:
	return {"wallet": w, "block": b, "log_index": 0, "text": t, "qing": q, "tx": "0x%d" % b}


func _take(w: String, b: int, di: int, dj: int, q := Q) -> Dictionary:
	return {"wallet": w, "block": b, "index": 0, "qing": q, "lat": "0x%x" % (100 + di), "lon": "0x%x" % (200 + dj), "tx": "0xt%d" % b}


func _sides() -> Dictionary:
	return {A: {"side": "raven"}, B: {"side": "raven"}, E: {"side": "eagle"}}


func test_call_lines() -> void:
	eq(WarCalls.parse("⚔ call 2,-1 hold the river"), {"op": "call", "di": 2, "dj": -1, "words": "hold the river"})
	eq(WarCalls.parse("⚔ call off"), {"op": "off"})
	eq(WarCalls.parse("⚔ call 9,0"), {}, "off the board")
	eq(WarCalls.parse("⚔ call x,1"), {})
	eq(WarCalls.parse("call 1,1"), {})
	eq(WarCalls.line_for(2, -1, " hold  the river "), "⚔ call 2,-1 hold the river")
	eq(WarCalls.parse(WarCalls.line_for(0, 3))["dj"], 3, "round trip")


func test_a_call_is_answered_by_its_side() -> void:
	var cb := Callable(self, "_cell_of")
	var lines := [_ln(A, 100, "⚔ call 2,-1 hold the river")]
	var none := WarCalls.replay(lines, [], _sides(), cb, 200)
	eq(none[0]["status"], "open")
	eq(none[0]["side"], "raven")
	var by_eagle := WarCalls.replay(lines, [_take(E, 150, 2, -1)], _sides(), cb, 200)
	eq(by_eagle[0]["status"], "open", "the other side's take answers nothing")
	var by_b := WarCalls.replay(lines, [_take(B, 150, 2, -1), _take(B, 151, 1, 1)], _sides(), cb, 200)
	eq(by_b[0]["status"], "answered")
	eq(by_b[0]["answers"], [{"wallet": B, "block": 150}], "only the called cell")
	eq(WarCalls.replay(lines, [_take(B, 100, 2, -1)], _sides(), cb, 200)[0]["status"], "open", "a take in the call's own block came first")
	eq(WarCalls.replay(lines, [_take(B, 100 + WarCalls.WINDOW + 1, 2, -1)], _sides(), cb, 100 + WarCalls.WINDOW + 5)[0]["status"], "lapsed")
	eq(WarCalls.replay(lines, [_take(B, 150, 2, -1, Q2)], _sides(), cb, 200)[0]["status"], "open", "another town's cell")


func test_one_call_a_caller() -> void:
	var cb := Callable(self, "_cell_of")
	var cs := WarCalls.replay([_ln(A, 100, "⚔ call 2,-1"), _ln(A, 120, "⚔ call 0,0"), _ln(B, 130, "⚔ call 1,1")], [_take(B, 125, 2, -1)], _sides(), cb, 200)
	eq(cs.map(func(c): return [c["caller"], c["status"]]), [[B, "open"], [A, "open"], [A, "off"]], "newest first; a new call ends the old")
	eq(WarCalls.open(cs, "raven").size(), 2)
	eq(WarCalls.open(cs, "eagle").size(), 0)
	var off := WarCalls.replay([_ln(A, 100, "⚔ call 2,-1"), _ln(A, 110, "⚔ call off")], [_take(B, 150, 2, -1)], _sides(), cb, 200)
	eq(off[0]["status"], "off", "called off before the take")
	check(WarCalls.line(cs[0], "Zürich QING", 200).begins_with("⚔ ■ Raven: take 1,1 at Zürich QING · ≈ 5 h"), WarCalls.line(cs[0], "Zürich QING", 200))


func test_bounty_lines() -> void:
	var p := Bounties.parse("💰 bounty 2,-1 0.5 h2o")
	eq([p["op"], p["di"], p["dj"], p["token"], BigInt.to_decimal(p["wei"])], ["bounty", 2, -1, "h2o", "500000000000000000"])
	eq(Bounties.parse("💰 bounty off 2,-1"), {"op": "off", "di": 2, "dj": -1})
	eq(Bounties.parse("💰 bounty 2,-1 0.5 affection"), {}, "VITUS or H2O only")
	eq(Bounties.parse("💰 bounty 2,-1 -1 h2o"), {})
	eq(Bounties.parse("💰 bounty 2,-1 0 h2o"), {})
	eq(Bounties.line_for(2, -1, BigInt.from_decimal("500000000000000000"), "h2o"), "💰 bounty 2,-1 0.5 h2o")
	eq(Bounties.line_for(0, 0, BigInt.from_int(14), "vitus"), "💰 bounty 0,0 0.000000000000000014 vitus")
	eq(Bounties.worth(BigInt.from_int(2511190), "vitus"), "2,511,190 wei of VITUS")
	eq(Bounties.worth(BigInt.from_decimal("6699055305188156300"), "h2o"), "6.699055 H2O")


func test_a_bounty_is_claimed_by_the_next_take_and_paid_by_a_transfer() -> void:
	var cb := Callable(self, "_cell_of")
	var lines := [_ln(E, 100, "💰 bounty 2,-1 0.5 h2o")]
	var bs := Bounties.replay(lines, [_take(E, 110, 2, -1), _take(A, 120, 2, -1), _take(B, 130, 2, -1)], cb, 200)
	eq(bs[0]["status"], "claimed")
	eq([bs[0]["claimer"], bs[0]["claim_block"]], [A, 120], "the first take by anyone but the poster")
	var half := BigInt.from_decimal("500000000000000000")
	check(not Bounties.is_paid(bs[0], [{"from": E, "to": A, "wei": BigInt.from_int(1), "block": 130}]), "too little")
	check(not Bounties.is_paid(bs[0], [{"from": E, "to": B, "wei": half, "block": 130}]), "to someone else")
	check(not Bounties.is_paid(bs[0], [{"from": E, "to": A, "wei": half, "block": 119}]), "before the take")
	check(Bounties.is_paid(bs[0], [{"from": E, "to": A, "wei": half, "block": 121}]))
	var plan := Bounties.pay_plan(bs[0], E, "0x243b6f61d319c715f82f39e27ea7aff5a7a2b13d")
	eq([plan["ok"], plan["sig"], plan["args"]], [true, "transfer(address,uint256)", [A, "500000000000000000"]], "the claimer from the index, the exact amount")
	eq(Bounties.pay_plan(bs[0], A, "0x243b")["ok"], false, "only the poster pays")
	var open := Bounties.replay(lines, [], cb, 200)
	eq(open[0]["status"], "open")
	eq(Bounties.pay_plan(open[0], E, "0x243b")["ok"], false, "nothing to pay before a claim")
	eq(Bounties.replay(lines, [], cb, 100 + Bounties.WINDOW + 1)[0]["status"], "lapsed")
	var off := Bounties.replay([lines[0], _ln(E, 105, "💰 bounty off 2,-1")], [_take(A, 120, 2, -1)], cb, 200)
	eq(off[0]["status"], "off", "withdrawn before the take")
	var again := Bounties.replay([lines[0], _ln(E, 105, "💰 bounty 2,-1 1 h2o")], [_take(A, 120, 2, -1)], cb, 200)
	eq(again.map(func(o): return o["status"]), ["claimed", "off"], "a new line on the same cell replaces the old")


func test_your_sides_call_is_the_goal_here() -> void:
	var cs := WarCalls.replay([_ln(A, 100, "⚔ call 2,-1 hold the river")], [], _sides(), Callable(self, "_cell_of"), 200)
	var g := WarCalls.goal_for(cs, "raven", Q, 200)
	check(String(g["text"]).begins_with("⚔ ■ Raven calls you: take cell 2,-1 here · ≈ 5 h"), String(g["text"]))
	check(String(g["sub"]).begins_with("\"hold the river\""))
	eq(WarCalls.goal_for(cs, "eagle", Q, 200), {}, "not the other side's")
	eq(WarCalls.goal_for(cs, "raven", Q2, 200), {}, "not another town's")
	eq(WarCalls.goal_for(cs, "", Q, 200), {}, "no side, no call")


func test_the_orders_in_one_line() -> void:
	var cb := Callable(self, "_cell_of")
	var lines := [_ln(A, 100, "⚔ call 2,-1"), _ln(E, 101, "💰 bounty 1,1 0.5 h2o"), _ln(B, 102, "💰 bounty 0,0 0.25 h2o"), _ln(B, 103, "💰 bounty 0,1 0.000000000000000014 vitus")]
	var r := {"ok": true, "calls": WarCalls.replay(lines, [], _sides(), cb, 200), "bounties": Bounties.replay(lines, [], cb, 200),
		"co2": BigInt.from_int(12), "block": 200}
	eq(WarOrdersRead.summary(r), "ORDERS · 1 call to arms open · 3 bounties open (14 wei of VITUS, 0.75 H2O) · CO2 12 · block 200")
	eq(WarOrdersRead.summary({"ok": false, "error": "WORLD is not read as live"}), "ORDERS · — (WORLD is not read as live)")
