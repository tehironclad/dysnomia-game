extends TestCase
## Phase 14.6 (LEARNINGS §81): the siege's turn order and its proofs, the turns over the game server, the board in the world.

const Q := "0x1299bbac80f7038c19c20843f80608bd80c14a74"
const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
const C := "0xcccccccccccccccccccccccccccccccccccccccc"
const WORLD := "0x1111111111111111111111111111111111111111"
const WAR := "0x2222222222222222222222222222222222222222"
const VITUS := "0x3333333333333333333333333333333333333333"
const T1 := "0x" + "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"


func _party() -> Dictionary:
	return {"id": "p1", "qing": Q, "members": [{"w": A, "n": "ann"}, {"w": B, "n": "bea"}], "mark": {"di": 1, "dj": -2, "by": A}}


func _p(w: String, kind: String, block: int, tx: String) -> Dictionary:
	return {"ok": true, "w": w, "kind": kind, "result": "taken", "block": block, "tx": tx}


func test_turn_order() -> void:
	var ts := Siege.turns(_party())
	eq(ts.map(func(t): return [t["w"], t["kind"]]), [[A, "take"], [B, "take"], [A, "raid"], [B, "raid"]], "takes, then raids, in arrival order")
	eq(Siege.turns({"members": [{"w": A, "n": ""}]}), [], "one is no siege")
	var st := Siege.state(_party(), [])
	eq(st["now"], 0)
	check(String(st["line"]).begins_with("turn 1 of 4: ann"), st["line"])
	# B played first: real, but out of turn until A has taken.
	st = Siege.state(_party(), [_p(B, "take", 10, "0x02")])
	eq(st["now"], 0, "still ann's turn")
	eq(st["out"].size(), 1, "bea's take is out of turn")
	st = Siege.state(_party(), [_p(B, "take", 10, "0x02"), _p(A, "take", 12, "0x01")])
	eq(st["now"], 1, "ann at 12; bea's take at 10 came before it, so bea's turn is still open")
	st = Siege.state(_party(), [_p(A, "take", 9, "0x01"), _p(B, "take", 10, "0x02"), _p(A, "raid", 11, "0x03"), _p(B, "raid", 11, "0x04")])
	eq(st["now"], -1, "over")
	check(String(st["line"]).contains("over"), st["line"])
	check(Siege.row_text(st["turns"][0], "(+1, −2)").contains("✓ taken"), "a done row")


func _word(v) -> String:
	return BigInt.signed_to_word(v).to_lower()


func _ctx() -> Dictionary:
	return {"qing": Q, "member": A, "world": WORLD, "war": WAR, "vitus": VITUS, "cell_args": ["0x5", "-0x3"]}


func test_judge_a_take() -> void:
	var input := Contracts.SELECTORS["Code(int256,int256,address)"] + _word("0x5") + _word("-0x3") + "000000000000000000000000" + Q.substr(2)
	var tx := {"from": A, "to": WORLD, "input": input, "hash": T1}
	var mint := {"address": VITUS, "topics": [Contracts.TOPIC_TRANSFER, WorldCells.ZERO_TOPIC, "0x000000000000000000000000" + "9".repeat(40)]}
	var rc := {"status": "0x1", "blockNumber": "0x10", "transactionHash": T1, "logs": [mint]}
	var r := Siege.judge(tx, rc, _ctx())
	check(r["ok"] and r["kind"] == "take" and r["result"] == "taken" and r["block"] == 16, str(r))
	rc["logs"] = []
	eq(Siege.judge(tx, rc, _ctx())["result"], "no take", "no VITUS mint")
	var other := _ctx()
	other["member"] = B
	check(not Siege.judge(tx, rc, other)["ok"], "sent by another wallet")
	var off := tx.duplicate()
	off["input"] = Contracts.SELECTORS["Code(int256,int256,address)"] + _word("0x6") + _word("-0x3") + "000000000000000000000000" + Q.substr(2)
	check(String(Siege.judge(off, rc, _ctx())["why"]).contains("another cell"), "not the mark")
	var failed := rc.duplicate()
	failed["status"] = "0x0"
	check(not Siege.judge(tx, failed, _ctx())["ok"], "a failed tx")
	check(not Siege.judge({}, {}, _ctx())["ok"], "not found")


func test_judge_a_raid() -> void:
	var input := Contracts.SELECTORS["Faa(address,uint256)"] + "000000000000000000000000" + Q.substr(2) + _word("0x0")
	var r := Siege.judge({"from": A, "to": WAR, "input": input}, {"status": "0x1", "blockNumber": "0x11", "transactionHash": T1}, _ctx())
	check(r["ok"] and r["kind"] == "raid", str(r))
	check(not Siege.judge({"from": A, "to": C, "input": input}, {"status": "0x1", "blockNumber": "0x11"}, _ctx())["ok"], "not WORLD or WAR")


func test_turns_over_the_server() -> void:
	var bk := NetParty.new()
	bk.join(A, "ann", Q, 0.0)
	bk.join(B, "bea", Q, 5.0)
	var pid: String = bk.of[A]
	eq(bk.turn(A, T1, 6.0), [], "no mark, no siege")
	bk.mark(A, {"di": 1, "dj": -2}, 7.0)
	eq(bk.turn(A, "0x1234", 8.0), [], "not a tx hash")
	eq(bk.turn(A, T1.to_upper().replace("0X", "0x"), 8.0), [pid], "kept (lower-cased)")
	eq(bk.turn(B, T1, 9.0), [], "the same tx once")
	eq(bk.turn(C, T1, 9.0), [], "a stranger")
	var pt := NetParty.clean(bk.notice(pid)[1])
	eq(pt["turns"], [{"w": A, "tx": T1}], "passed on as a hash")
	bk.mark(B, {"di": 0, "dj": 0}, 10.0)
	check(not NetParty.clean(bk.notice(pid)[1]).has("turns") or NetParty.clean(bk.notice(pid)[1])["turns"].is_empty(), "a new mark starts over")
	check(NetParty.size_ok(NetParty.turn_msg(T1)), "the turn message fits")


func test_the_board_in_the_world() -> void:
	eq(WorldLattice.cell_pos(1, -2), Vector3(3, 0, 6), "east +x, north −z")
	eq(WorldLattice.pillar_height(PackedInt64Array()), 0.0, "an empty cell stands nothing")
	check(WorldLattice.pillar_height(BigInt.from_int(66)) > 0.6, "a value stands a pillar")
	check(WorldLattice.pillar_height(BigInt.from_decimal("1" + "0".repeat(60))) <= WorldLattice.PILLAR_MAX, "capped")
	var cells := {WorldCells.key(0, 0): BigInt.from_int(66), WorldCells.key(1, 1): PackedInt64Array(), WorldCells.key(0, 4): BigInt.from_int(5)}
	var ps := WorldLattice.pillars(cells, {WorldCells.key(0, 0): {}})
	eq(ps.size(), 2, "zero and unread cells stand nothing")
	eq(ps.filter(func(p): return p["taken"]).size(), 1, "a confirmed take")
	eq(ps.filter(func(p): return p["di"] == 0 and p["dj"] == 4)[0]["base"], WorldLattice.PLINTH_H, "the plinth's cell stands on the plinth")
	var recs := [{"address": "0xk1", "name": "ann's MrStu GWAT", "symbol": "骨MRS", "gwat": true},
		{"address": "0xk2", "name": "bea's MrStu GWAT", "symbol": "骨MRS", "gwat": false},
		{"address": "0xk3", "name": "cy's Other GWAT", "symbol": "骨OTH", "gwat": true}]
	eq(WorldLattice.keeps(recs, "MrStu", "MRS").map(func(k): return k["address"]), ["0xk1"], "only a GWAT QING with this QING's keep name")
	eq(WorldLattice.keeps(recs, "", ""), [], "unread asset: no keeps")
