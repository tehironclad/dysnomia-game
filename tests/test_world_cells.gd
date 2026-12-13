extends TestCase
## Phase 14.3 (LEARNINGS §81): the cell reader's pure parts. Addresses made up.

const WORLD := "0xabababababababababababababababababababab"
const VITUS := "0xcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"
const Q := "0x1111111111111111111111111111111111111111"
const YUE := "0x3333333333333333333333333333333333333333"


func test_signed_add() -> void:
	eq(WorldCells.signed_add("0x10", 3), "0x13", "up")
	eq(WorldCells.signed_add("0x10", -3), "0xd", "down")
	eq(WorldCells.signed_add("0x2", -3), "-0x1", "across zero")
	eq(WorldCells.signed_add("-0x2", 3), "0x1", "back across zero")
	eq(WorldCells.signed_add("-0x2", -3), "-0x5", "further negative")
	eq(WorldCells.signed_add("-0x3", 3), "0x0", "to zero")
	var big := "-0x" + "f".repeat(60)
	check(LaunchSmoke.same_signed(WorldCells.signed_add(WorldCells.signed_add(big, 4), -4), big), "240-bit round trip")


func test_offsets() -> void:
	var c := ["-0x10", "0x20"]
	eq(WorldCells.cell_args(c, 2, -1), ["-0xe", "0x1f"], "a cell's arguments")
	eq(WorldCells.offset_of(c, "-14", "31"), {"di": 2, "dj": -1}, "decimal strings from the site's index")
	eq(WorldCells.offset_of(c, "-16", "%d" % (32 + WorldRules.BOARD_HALF + 1)), {}, "off the board")


func test_capture_in() -> void:
	var mint := {"address": VITUS, "topics": [Contracts.TOPIC_TRANSFER, WorldCells.ZERO_TOPIC, MoveLog.pad(YUE)], "data": "0xe"}
	var r := {"status": "0x1", "blockNumber": "0x64", "transactionHash": "0xabc", "logs": [mint]}
	eq(WorldCells.capture_in(r, VITUS), {"yue": YUE, "block": 100, "tx": "0xabc"}, "VITUS minted to a YUE")
	r["status"] = "0x0"
	eq(WorldCells.capture_in(r, VITUS), {}, "reverted")
	r["status"] = "0x1"
	r["logs"] = [{"address": "0x9999999999999999999999999999999999999999", "topics": mint["topics"], "data": "0xe"}]
	eq(WorldCells.capture_in(r, VITUS), {}, "a mint from another token")
	r["logs"] = []
	eq(WorldCells.capture_in(r, VITUS), {}, "a Code that took nothing (roll below the cell, or roll 0)")


func _word(n: int) -> Dictionary:
	return {"ok": true, "data": "0x" + BigInt.to_word(BigInt.from_int(n))}


func test_calls_and_take() -> void:
	var c := ["0x10", "0x20"]
	var calls := WorldCells.calls_for(WORLD, Q, c, YUE)
	var side := 2 * WorldRules.BOARD_HALF + 1
	eq(calls.size(), side * side + side + WorldCells.LADDER_MAX, "Bun ×289, Buzz ×17, Tail ×32")
	var h := WorldRules.BOARD_HALF
	var cells_n := side * side
	var res: Array = []
	for i in cells_n:
		res.append(_word(i))
	for i in side:
		res.append(_word(100 + i))
	for i in WorldCells.LADDER_MAX:
		res.append(_word(7 if i < 3 else 0) if i != 1 else _word(0))
	res[cells_n / 2] = {"ok": false, "data": ""}  # the centre's read failed
	var w := WorldCells.new()
	w.take(res, true)
	eq(BigInt.to_int(w.cells[WorldCells.key(-h, -h)]), 0, "the first cell")
	eq(w.cells.has(WorldCells.key(0, 0)), false, "a failed read stays unread")
	eq(BigInt.to_int(w.cells[WorldCells.key(h, h)]), cells_n - 1, "the last cell")
	eq(BigInt.to_int(w.credit[0]), 100 + h, "your credit at the centre's latitude")
	eq(w.ladder.size(), WorldCells.LADDER_MAX, "the ladder")
	eq(w.creators(), 2, "places 0 and 2 hold creators; 1 is another QING's coder")
	var g := WorldCells.new()
	g.take(res, false)
	eq(g.credit.is_empty(), true, "a guest has no credit")
