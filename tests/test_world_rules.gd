extends TestCase
## Phase 14.1 (LEARNINGS §81): WORLD.Code, Tail, WAR.Faa and GWAT.Gwat as her listing reads them. Addresses made up.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const A := "0xaaaa000000000000000000000000000000000001"
const B := "0xbbbb000000000000000000000000000000000002"


func _n(i: int) -> PackedInt64Array:
	return BigInt.from_int(i)


func _inp(charge: int, hyp: int, yeo: int, di := 0, dj := 0) -> Dictionary:
	return {"charge": _n(charge), "hypobar": _n(hyp), "yeo": _n(yeo), "dione": _n(14), "deimos": _n(3), "di": di, "dj": dj}


func test_charge_kinds() -> void:
	eq([WorldRules.charge_kind(_n(0)), WorldRules.charge_kind(_n(1)), WorldRules.charge_kind(_n(987654))],
		["none", "one", "roll"], "0 does nothing, 1 = none of the token on the LAU, else a roll")


func test_code_order() -> void:
	var i := _inp(500, 200, 2)
	i["qing_ok"] = false
	eq(WorldRules.code(i)["result"], "revert", "not a QING")
	i = _inp(500, 200, 2)
	i["beat_ok"] = false
	eq(WorldRules.code(i)["result"], "revert", "Beat panics before the range check")
	eq(WorldRules.code(_inp(500, 200, 2, 3, 0))["result"], "revert", "out of reach on word0")
	eq(WorldRules.code(_inp(500, 200, 2, 0, -3))["result"], "revert", "out of reach on word1")
	eq(WorldRules.code(_inp(500, 200, 0, 1, 0))["result"], "revert", "Yeo 0 = the centre cell only")
	eq(WorldRules.code(_inp(0, 200, 0))["result"], "no-op", "roll 0 returns after the range check")
	var o := WorldRules.code(_inp(0, 200, 0, 5, 5))
	eq(o["result"], "revert", "out of range reverts even with a 0 roll (range is checked first)")


func test_code_king_of_the_hill() -> void:
	var o := WorldRules.code(_inp(1, 200, 2, -2, 2))
	eq(o["result"], "taken", "an empty cell falls to a roll of 1")
	eq(BigInt.to_int(o["cell_after"]), 200, "the cell banks your Hypobar")
	eq([BigInt.to_int(o["vitus"]), BigInt.to_int(o["credit"])], [14, 3], "Dione VITUS and Deimos credit")
	check(String(o["steps"][-1]).contains("VITUS to your YUE"), "as published, VITUS goes to the YUE")
	var w := _inp(1, 200, 2, -2, 2)
	w["mint_to"] = "your wallet"
	check(String(WorldRules.code(w)["steps"][-1]).contains("VITUS to your wallet"), "Entropy World: to the wallet")
	var i := _inp(199, 50, 2)
	i["cell"] = _n(200)
	eq(WorldRules.code(i)["result"], "held", "a roll below the cell does nothing")
	i["charge"] = _n(200)
	var t := WorldRules.code(i)
	eq([t["result"], BigInt.to_int(t["cell_after"])], ["taken", 250], "a roll equal to the cell takes it; it only grows")


func test_roll_share() -> void:
	eq(WorldRules.roll_share(_n(0), _n(5)), -1.0, "no ceiling = unknown")
	eq(WorldRules.roll_share(_n(1000), _n(0)), 1.0, "an empty cell: every roll")
	eq(WorldRules.roll_share(_n(1000), _n(1000)), 0.0, "rolls stay below the ceiling")
	check(absf(WorldRules.roll_share(_n(1000), _n(250)) - 0.75) < 1e-6, "three quarters of an even roll")
	var big := BigInt.from_decimal("1000000000000000000")
	check(WorldRules.roll_share(big, _n(4000)) > 0.999999, "a bar-sized cell against an 18-digit ceiling")


func test_range_on_full_coordinates() -> void:
	var qlat := "-0x" + "f".repeat(60)
	check(WorldRules.in_range(qlat, "0x10", qlat, "0x12", _n(2)), "same latitude, 2 apart")
	check(not WorldRules.in_range(qlat, "0x10", qlat, "0x13", _n(2)), "3 apart")
	eq(BigInt.to_int(WorldRules.signed_gap("-3", "4")), 7, "across zero")
	eq(BigInt.to_int(WorldRules.signed_gap("-3", "-10")), 7, "both negative")
	eq(WorldRules.reach_on_board(_n(2)), {"cells": 2, "beyond": false}, "on the board")
	eq(WorldRules.reach_on_board(BigInt.from_decimal("123456789012345678901")), {"cells": WorldRules.BOARD_HALF, "beyond": true}, "past it")


func test_ledger_and_tail() -> void:
	var L := WorldRules.ledger()
	WorldRules.apply(L, A, 5, 7, Q, _inp(10, 100, 3))
	WorldRules.apply(L, B, 5, 8, Q, _inp(10, 40, 3))
	WorldRules.apply(L, B, 6, 7, Q2, _inp(10, 40, 3))
	var held := WorldRules.apply(L, B, 5, 7, Q, _inp(99, 40, 3))
	eq(held["result"], "held", "99 < 100")
	eq(BigInt.to_int(WorldRules.cell(L, 5, 7, Q)), 100, "a held cell keeps its value")
	var took := WorldRules.apply(L, B, 5, 7, Q, _inp(100, 40, 3))
	eq(BigInt.to_int(took["cell_after"]), 140, "retaken: + B's Hypobar")
	eq(WorldRules.ladder(L, Q).size(), 2, "latitude 5: A then B")
	eq([BigInt.to_int(WorldRules.tail(L, Q, 1)), BigInt.to_int(WorldRules.tail(L, Q, 2))], [3, 6], "A once, B twice at latitude 5 (positions from 1)")
	eq(BigInt.is_zero(WorldRules.tail(L, Q, 3)), true, "past the end")
	eq(BigInt.is_zero(WorldRules.tail(L, Q, 0)), true, "position 0 holds nothing (Maria's Tail underflows there; the kit returns 0)")
	eq(BigInt.to_int(L["vitus"][B.to_lower()]), 42, "VITUS for each take")
	eq(WorldRules.ladder(L, Q2).size(), 1, "the other QING's ladder")


func test_faa() -> void:
	eq(WarRules.faa(_n(0), _n(9), _n(0))["result"], "no-creator", "no creator: Faa returns 0")
	eq(WarRules.faa(_n(3), _n(5), _n(5))["result"], "dry", "not above the mark")
	var s := WarRules.faa(_n(3), _n(6), _n(5), _n(7), _n(11))
	eq([s["result"], BigInt.to_int(s["h2o"]), BigInt.to_int(s["co2"])], ["struck", 7, 11], "Iota H2O, Chao CO2")


func test_gwat() -> void:
	eq(WarRules.gwat_name("bunbun", "Zürich"), "bunbun's Zürich GWAT", "her rename, as written")
	eq(WarRules.gwat_symbol("qZů"), "骨qZů", "the bone")
	eq(WarRules.gwat({"exists": true, "luo": _n(7), "offset": _n(5)})["result"], "revert", "one per QING per YUE")
	eq(WarRules.gwat({"forbidden": true, "luo": _n(7), "offset": _n(5)})["result"], "revert", "forbidden asset")
	eq(WarRules.gwat({"luo": _n(0), "offset": _n(5)})["result"], "revert", "no creator → Luo 0 → SpawningFailure")
	eq(WarRules.gwat({"luo": _n(10), "offset": _n(5)})["result"], "revert", "a multiple of Offset")
	eq(WarRules.gwat({"luo": _n(7), "offset": _n(5), "taken": true})["result"], "revert", "taken")
	eq(WarRules.gwat({"luo": _n(7), "offset": _n(5)})["result"], "spawned", "a keep")
