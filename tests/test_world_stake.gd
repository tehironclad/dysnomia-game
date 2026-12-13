extends TestCase
## WP 28.2 (LEARNINGS §169): what a roll can take on the board, and why. Values made up.


func _n(i: int) -> PackedInt64Array:
	return BigInt.from_int(i)


## A board with radius `half`: every cell `fill` except the overrides ("di,dj" → value or null).
func _board(half: int, fill: int, over: Dictionary = {}) -> Dictionary:
	var out := {}
	for di in range(-half, half + 1):
		for dj in range(-half, half + 1):
			var k := WorldCells.key(di, dj)
			out[k] = over[k] if over.has(k) else _n(fill)
	return out


func test_a_roll_of_one_takes_only_empty_cells() -> void:
	var cells := _board(4, 0, {"0,0": _n(500), "1,0": _n(1)})
	var s := WorldStake.summary(cells, _n(1), _n(1), _n(10 ** 15), true)
	eq(s["kind"], "one")
	eq([s["reach"], s["in_reach"], s["empty"]], [1, 9, 7], "reach 1: the 3×3 cells, 7 of them empty")
	eq([s["now"], s["ever"]], [8, 8], "a roll of 1 also takes a cell of value 1, never 500")
	check(String(s["lines"][1]).contains("only empty cells: 7 cells"), "says so")
	check(String(s["fixes"][0]).contains("this QING's token on your LAU"), "and how to roll for real")


func test_a_real_roll() -> void:
	var cells := _board(4, 0, {"0,0": _n(900), "0,1": _n(300), "1,1": _n(2000)})
	var s := WorldStake.summary(cells, _n(1), _n(400), _n(1000), true)
	eq(s["kind"], "roll")
	eq(s["now"], 7, "this block's 400 takes the 6 empty cells and the 300")
	eq(s["ever"], 8, "below the ceiling 1,000: the 900 too, never the 2,000")
	eq(BigInt.to_int(s["easiest"]), 300, "the easiest held cell")
	check(absf(float(s["easiest_share"]) - 0.7) < 0.01, "a roll ≥ 300 in [0, 1000): about 70 % of blocks (our assumption)")
	check(String(s["lines"][-1]).contains("6 cells in reach still empty"), "the first take is open")


func test_no_roll_no_reach_and_unread() -> void:
	var cells := _board(4, 0)
	var z := WorldStake.summary(cells, _n(2), _n(0), _n(0), true)
	eq([z["kind"], z["now"], z["ever"]], ["none", 0, 0], "a roll of 0 takes nothing")
	check(String(z["fixes"][0]).contains("Fomalhaute on your LAU"))
	var c := WorldStake.summary(cells, _n(0), _n(5), _n(10), true)
	eq([c["reach"], c["in_reach"]], [0, 1], "reach 0: the centre cell only")
	var h := WorldRules.BOARD_HALF
	var big := WorldStake.summary(_board(h, 0), _n(h + 5), _n(5), _n(10), true)
	eq([big["reach"], big["beyond"], big["in_reach"]], [h, true, (2 * h + 1) * (2 * h + 1)], "a reach past the board counts the board")
	var gap := _board(1, 0, {"0,0": null})
	gap.erase("1,1")
	var u := WorldStake.summary(gap, _n(1), _n(1), _n(10), true)
	eq(u["unread"], 2, "a null value and a missing cell are both unread, never empty")
	eq(u["empty"], 7)
	var bad := WorldStake.summary(cells, _n(1), _n(1), _n(10), false)
	eq([bad["in_reach"], bad["now"]], [0, 0], "Beat fails: nothing can be taken")
	check(String(bad["fixes"][0]).contains("wagon"))
	eq(WorldStake.summary(cells, null, _n(1), _n(10), true)["lines"], ["Your reach is unread (—)."])


func test_the_now_line_goal() -> void:
	var one := WorldStake.summary(_board(4, 0, {"0,0": _n(500)}), _n(1), _n(1), _n(10 ** 15), true)
	eq(WorldStake.goal_for(one)["text"], "◆ Paint the land: 8 cells in reach still empty here", "a roll of 1: the empty cells")
	var roll := WorldStake.summary(_board(4, 0, {"0,0": _n(900), "0,1": _n(300)}), _n(1), _n(400), _n(1000), true)
	eq(WorldStake.goal_for(roll)["text"], "◆ Claim land: this block's roll takes 8 cells here", "a real roll: what it takes now")
	var full := WorldStake.summary(_board(1, 50), _n(1), _n(1), _n(10), true)
	eq(WorldStake.goal_for(full), {}, "a roll of 1 and no empty cell: no goal")
	eq(WorldStake.goal_for(WorldStake.summary(_board(1, 0), _n(1), _n(0), _n(0), true)), {}, "a roll of 0: no goal")
	eq(WorldStake.goal_for(WorldStake.summary(_board(1, 0), _n(1), _n(1), _n(10), false)), {}, "Beat fails: no goal")
	eq(WorldStake.goal_for(WorldStake.summary(_board(1, 0), _n(1), null, _n(10), true)), {}, "an unread roll: no goal")

