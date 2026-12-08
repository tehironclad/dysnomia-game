extends TestCase
## Levels (WP 12.1): the beginning ladder reads only chain facts; unknown is never "locked"; the territories open
## with a LAU, a YUE and a QING of your own; locked players keep one demo territory.


class FakePS:
	extends RefCounted
	var ok := true
	var lau := ""
	var yue := ""
	var username := ""
	var pls := PackedInt64Array([1])  # some PLS (BigInt limbs)
	var pls_ok := true
	var holdings := {}
	var holdings_read := {}
	func has_lau() -> bool:
		return lau != ""
	func has_yue() -> bool:
		return yue != ""


func _ps(lau: String, yue: String, name: String = "") -> FakePS:
	var p := FakePS.new()
	p.lau = lau
	p.yue = yue
	p.username = name
	return p


func test_no_wallet() -> void:
	var f := Levels.facts_from("", null, "", "", {}, -1)
	eq(f["connect"], false)
	eq(Levels.unlocked(f), false)
	var lad := Levels.ladder(f)
	eq(lad[0]["state"], "current", "level 1 is Connect")
	eq(Levels.progress(f), [0, 8], "eight required levels (AFFECTION is optional; naming is required: bind needs it)")


func test_new_wallet_walks_the_ladder() -> void:
	var broke := _ps("", "")
	broke.pls = PackedInt64Array()  # read, and zero
	var f := Levels.facts_from("0xabc", broke, "", "", {}, 100)
	eq(f["gas"], false, "no PLS: nothing can be signed")
	eq(Levels.ladder(f)[1]["state"], "current", "level 2: get PLS for gas")
	f = Levels.facts_from("0xabc", _ps("", ""), "", "", {}, 100)
	eq(Levels.ladder(f)[2]["state"], "current", "level 3: create your person")
	eq(Levels.unlocked(f), false)
	f = Levels.facts_from("0xabc", _ps("", ""), "0xlau", "", {}, 100, false)
	eq(f["forge"], true, "forged but not bound yet")
	eq(f["name"], false, "its LAU has no username yet")
	eq(Levels.ladder(f)[3]["state"], "current", "level 4: name it (CHO.Enter reads the username, so naming comes first)")
	f = Levels.facts_from("0xabc", _ps("", ""), "0xlau", "", {}, 100, null)
	eq(f["name"], null, "the forged LAU's username not read: —, never no")
	f = Levels.facts_from("0xabc", _ps("", ""), "0xlau", "", {}, 100, true)
	eq(Levels.ladder(f)[4]["state"], "current", "level 5: make it yours, once named")
	f = Levels.facts_from("0xabc", _ps("0xlau", ""), "", "", {}, 100)
	eq(f["name"], true, "bound: Enter only takes a named LAU")
	eq(Levels.ladder(f)[5]["state"], "current", "level 6: wake your YUE")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {}, 100)
	eq(f["play"], true)
	eq(f["affection"], null, "AFFECTION not read: —")
	eq(Levels.ladder(f)[8]["state"], "current", "level 9: join a QING")
	eq(Levels.unlocked(f), false, "no bar anywhere yet")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue", "alek"), "", "ready", {"0xq": [PackedInt64Array([1]), PackedInt64Array()]}, 100)
	eq(Levels.unlocked(f), true, "LAU + YUE + a QING of your own")
	eq(Levels.progress(f), [8, 8])


func test_gas_and_affection() -> void:
	eq(Levels.gas_fact(PackedInt64Array(), false, false), null, "PLS not read")
	eq(Levels.gas_fact(PackedInt64Array(), false, true), true, "a LAU was made: there was gas")
	eq(Levels.gas_fact(BigInt.from_int(0), true, false), false, "read, and zero")
	eq(Levels.gas_fact(BigInt.from_int(5), true, false), true)
	var rd := {"affection": {"wallet": true}}
	eq(Levels.affection_fact({}, {}), null, "not read")
	eq(Levels.affection_fact({"affection": {"wallet": PackedInt64Array()}}, rd), false, "read, and none")
	eq(Levels.affection_fact({"affection": {"wallet": BigInt.from_decimal("999999999999999999")}}, rd), false, "under one play")
	eq(Levels.affection_fact({"affection": {"wallet": BigInt.from_decimal(Prices.wei(Prices.PLAY))}}, rd), true, "one play's worth")
	var ids: Array = Levels.LEVELS.map(func(L): return L["id"])
	eq(ids, ["connect", "gas", "forge", "name", "bind", "wake", "play", "affection", "join"])
	check(Levels.LEVELS[7].get("optional", false), "AFFECTION never blocks")


func test_unknown_is_never_locked() -> void:
	var notread := _ps("", "")
	notread.ok = false
	var f := Levels.facts_from("0xabc", notread, "", "", {}, -1)
	eq(f["bind"], null)
	eq(Levels.unlocked(f), null)
	eq(Levels.may_go(f, "0xq2", "0xq1")["ok"], true, "the chain has not answered: not held back")
	f = Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {}, -1)
	eq(f["join"], null, "bars not read yet")
	eq(Levels.ladder(f)[8]["state"], "unknown")


func test_demo_territory() -> void:
	var f := Levels.facts_from("", null, "", "", {}, -1)
	var r := Levels.may_go(f, "0xAAA", "")
	check(r["ok"] and r["demo"] == "0xaaa", "the first trip is the look-only tour")
	eq(Levels.may_go(f, "0xaaa", "0xaaa")["ok"], true, "back to the same one")
	eq(Levels.may_go(f, "0xbbb", "0xaaa")["ok"], false, "anywhere else waits for the levels")
	var done := Levels.facts_from("0xabc", _ps("0xlau", "0xyue"), "", "ready", {"0xq": []}, 100)
	eq(Levels.may_go(done, "0xbbb", "0xaaa")["ok"], true, "unlocked: everywhere")


## Past the beginning (WP 12.6): counts of real moves; unread is "—", never "no"; a streak floor never says "no".
func test_moves_facts() -> void:
	var f := Levels.moves_facts(-1, -1, false, -1, -1, false)
	for L in Levels.MOVES:
		eq(f[L["id"]], null, L["id"] + ": nothing read")
	f = Levels.moves_facts(3, 4, true, 1, 42, true)
	eq([f["second"], f["three"], f["ten"]], [true, true, false], "bars: 3 QINGs")
	eq([f["streak3"], f["week"]], [true, false], "best streak 4 (complete scan)")
	eq(f["lead"], true)
	eq(f["first"], false, "#42 on the ladder")
	f = Levels.moves_facts(1, 2, false, 0, -1, true)
	eq(f["streak3"], null, "a scan that stopped early is a floor: not a no")
	eq(f["first"], false, "the ladder answered without you")
	eq(Levels.moves_facts(1, 2, false, 0, -1, false)["first"], null, "the ladder did not answer")


func test_moves_ladder_and_level() -> void:
	var beginning := {"connect": true, "gas": true, "forge": true, "bind": true, "name": true, "wake": true, "play": true, "affection": false, "join": true}
	var mv := Levels.moves_facts(2, 1, true, 0, -1, true)
	var lad := Levels.moves_ladder(mv, Levels.moves_have(2, 1, 0, -1))
	var by := {}
	for L in lad:
		by[L["id"]] = L
	eq(lad[0]["state"], "done")
	eq(lad[0]["n"], 10, "numbered on from the beginning's nine")
	eq(by["room"]["state"], "unknown", "a room line not read yet: —, never no")
	eq(by["streak3"]["state"], "current", "three days running is the first that is read and not done")
	eq(by["three"]["have"], "2 of 3")
	eq(Levels.level_of(beginning, mv), 9, "eight required + one move")
	eq(Levels.level_of({"connect": true, "forge": false}, mv), 1, "moves only count once the beginning is done")


## WP 13.13: the five later moves come in through MoveLog.facts(); read and none is "no" only where a log could show it.
func test_later_moves() -> void:
	eq(Levels.MOVES.size(), 15, "seven counts + five moves + ready for WORLD + Basilica + DO")
	var ids: Array = Levels.MOVES.map(func(L): return L["id"])
	for id in ["room", "fair", "fuel", "journey", "beat"]:
		check(ids.has(id), id + " is a level")
	eq(ids[-1], "first", "the crown stays last")
	var f := Levels.moves_facts(2, 1, true, 0, -1, true, {"room": true, "fair": false, "fuel": null, "beat": null, "journey": true})
	eq([f["room"], f["fair"], f["fuel"], f["beat"], f["journey"]], [true, false, null, null, true])
	var lad := Levels.moves_ladder(f)
	var by := {}
	for L in lad:
		by[L["id"]] = L["state"]
	eq([by["room"], by["fair"], by["fuel"], by["beat"]], ["done", "current", "unknown", "unknown"])
	var beginning := {"connect": true, "gas": true, "forge": true, "bind": true, "name": true, "wake": true, "play": true, "join": true}
	eq(Levels.level_of(beginning, f), 10, "second + room, then the fair is not done")
	var f2 := Levels.moves_facts(2, 1, true, 0, -1, true, {"room": true, "basilica": true, "fair": true, "fuel": true})
	eq(Levels.level_of(beginning, f2), 12, "second, room, Basilica, fair: three days running is next")


## Basilica and DO (LEARNINGS §103): two later moves; Minters decides Basilica, the log only adds where.
func test_basilica_and_do_levels() -> void:
	var ids: Array = Levels.MOVES.map(func(L): return L["id"])
	check(ids.find("basilica") == ids.find("room") + 1, "Basilica follows the room line (it needs only a LAU)")
	check(ids.find("do") > ids.find("beat") and ids.find("do") < ids.find("war"), "DO after the Beat (it needs a QING of yours)")
	eq(Levels.basilica_fact(1, null), true)
	eq(Levels.basilica_fact(0, null), false)
	eq(Levels.basilica_fact(-1, null), null, "unread: —, never no")
	eq(Levels.basilica_fact(-1, true), true, "a mint seen in the log")
	eq(Levels.basilica_fact(0, false), false)
	var f := Levels.moves_facts(1, 1, true, 0, -1, true, {"basilica": false, "do": null})
	eq([f["basilica"], f["do"]], [false, null])
	var h := Levels.moves_have(2, 1, 0, -1, {"room": "Sunny · block 9"})
	eq(h["room"], "Sunny · block 9")
