extends TestCase
## WP 31.1–31.2 (LEARNINGS §184–185): the land as tiles, painted with your feet. Addresses made up.

const A := "0xaaaa00000000000000000000000000000000000a"
const B := "0xbbbb00000000000000000000000000000000000b"


func _cells(half: int, held: Dictionary = {}) -> Dictionary:
	var out := {}
	for di in range(-half, half + 1):
		for dj in range(-half, half + 1):
			var k := WorldCells.key(di, dj)
			out[k] = BigInt.from_int(int(held.get(k, 0)))
	return out


func test_painting_follows_the_claim_rules() -> void:
	var cells := _cells(2, {"0,0": 66})
	var ready := {"ok": true, "reach": 1}
	var p: Array = []
	p = LandPaint.add(p, Vector2i(1, 0), cells, ready)
	p = LandPaint.add(p, Vector2i(1, 0), cells, ready)
	eq(p, [Vector2i(1, 0)], "a cell is painted once")
	eq(LandPaint.why_not(Vector2i(0, 0), cells, p, ready), "held", "held cells are contested one Code at a time")
	check(LandPaint.why_not(Vector2i(2, 0), cells, p, ready).begins_with("outside your reach"))
	eq(LandPaint.why_not(Vector2i(5, 5), cells, p, ready), "this cell is not read yet (—)", "unread is never empty")
	eq(LandPaint.why_not(Vector2i(1, 1), cells, p, {"ok": false, "why": "your Beat fails here: fix your wagon first"}), "your Beat fails here: fix your wagon first")
	var big := _cells(4)
	var many: Array = []
	for di in range(-4, 5):
		many = LandPaint.add(many, Vector2i(di, 0), big, {"ok": true, "reach": 8})
		many = LandPaint.add(many, Vector2i(di, 1), big, {"ok": true, "reach": 8})
	eq(many.size(), ClaimBatch.MAX, "one claim's most")
	var taken := cells.duplicate()
	taken["1,0"] = BigInt.from_int(9)
	eq(LandPaint.prune([Vector2i(1, 0), Vector2i(0, 1)], taken, ready), [Vector2i(0, 1)], "a cell taken while you walked drops out")


func test_the_prompt() -> void:
	eq(LandPaint.prompt([], "", "E", "Esc"), "E  paint this cell · walk to add more · E again claims them")
	eq(LandPaint.prompt([Vector2i(1, 0), Vector2i(2, 0)], null, "E", "Esc"), "E  claim 2 cells, one signature · walk to add more · Esc clear")
	eq(LandPaint.prompt([], "held", "E", "Esc"), "", "nothing to say off a paintable tile")


func test_the_tiles() -> void:
	var cells := _cells(1, {"1,0": 5, "0,1": 7})
	cells.erase("-1,-1")
	var caps := {"1,0": {"wallet": A}}
	var t := LandTiles.tiles(cells, caps, [Vector2i(0, -1)], Vector2i(-1, 0))
	eq(t.size(), 8, "an unread cell draws nothing")
	var by := {}
	for r in t:
		by[WorldCells.key(int(r["di"]), int(r["dj"]))] = r
	eq([by["1,0"]["state"], by["1,0"]["holder"]], [LandTiles.State.HELD, A], "a proven take in its holder's colour")
	eq(by["1,0"]["color"], LandTiles.hue_of(A))
	eq(by["0,1"]["state"], LandTiles.State.HELD, "a value banked whose take is not read: held, a neutral colour")
	eq(by["0,-1"]["state"], LandTiles.State.PAINTED)
	eq(by["-1,0"]["state"], LandTiles.State.HOVER)
	eq(LandTiles.hue_of(A), LandTiles.hue_of(A.to_upper().replace("0X", "0x")), "a wallet's colour is its own, the same for every viewer")
	eq(WorldLattice.cell_at(WorldLattice.cell_pos(3, -2) + Vector3(1.2, 0, 0.9)), Vector2i(3, -2))
	eq(WorldLattice.cell_at(WorldLattice.cell_pos(WorldRules.BOARD_HALF + 1, 0)), null, "off the board")
