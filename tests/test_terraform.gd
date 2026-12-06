extends TestCase
## Terraforming together (TerraformBook, LEARNINGS §63): her roadmap's terra → firma → life as room lines, the same
## sites for every reader, each step after the last by STAGE_BLOCKS, anyone may do the next step.

const A := "0xaaaa000000000000000000000000000000000001"
const B := "0xbbbb000000000000000000000000000000000002"
const T0 := TerraformBook.FROM_BLOCK + 100


func _l(text: String, from: String, block: int, tx: String, li: int = 0) -> Dictionary:
	return {"text": text, "from": from, "block": block, "tx": tx, "log_index": li}


func _tx(n: int) -> String:
	return "0x%08x%056x" % [n, n]


func test_parse() -> void:
	eq(TerraformBook.parse("🌱 terra 140 -210"), {"op": "terra", "x": 140, "z": -210})
	eq(TerraformBook.parse("🌱 firma 0x1234abcd"), {"op": "firma", "id": "0x1234abcd"})
	eq(TerraformBook.parse("🌱 life 0x1234abcd"), {"op": "life", "id": "0x1234abcd"})
	eq(TerraformBook.parse("🌱 terra 1400 0"), {}, "four digits: no")
	eq(TerraformBook.parse("🌱 terra 1.5 2"), {}, "whole metres")
	eq(TerraformBook.parse("hello 🌱 terra 140 0"), {}, "the line is only the move")
	eq(TerraformBook.parse("🌱 firma 0x1234ABCD"), {}, "ids are lower-case")
	eq(TerraformBook.line_terra(140, -210), "🌱 terra 140 -210")
	eq(TerraformBook.line_step("life", "0xdeadbeef"), "🌱 life 0xdeadbeef")


func test_the_three_steps() -> void:
	var t1 := _tx(1)
	var id := TerraformBook.id_of(t1)
	var lines := [
		_l("🌱 terra 0 -200", A, T0, t1),
		_l("🌱 firma " + id, B, T0 + 10, _tx(2)),                                   # too soon
		_l("🌱 firma " + id, B, T0 + TerraformBook.STAGE_BLOCKS, _tx(3)),          # someone else firms it: shared work
		_l("🌱 life " + id, A, T0 + TerraformBook.STAGE_BLOCKS * 2 - 1, _tx(4)),    # too soon
		_l("🌱 life " + id, A, T0 + TerraformBook.STAGE_BLOCKS * 2, _tx(5)),
		_l("🌱 life " + id, B, T0 + TerraformBook.STAGE_BLOCKS * 3, _tx(6)),        # already alive
	]
	var c := TerraformBook.compile(lines)
	eq(c.sites.size(), 1)
	var s: Dictionary = c.sites[0]
	eq(s.stage, "life")
	eq(s.quarter, "north")
	eq(TerraformBook.kingdom_of(s), "plant", "north grows her Plant kingdom")
	eq(s.by, {"terra": A, "firma": B, "life": A}, "who did each step")
	eq(int(s.at.firma), T0 + TerraformBook.STAGE_BLOCKS)
	eq(c.dropped.size(), 3, "the early and the extra lines are not counted: %s" % str(c.dropped))
	eq(TerraformBook.next_step(s), {}, "nothing after life")
	check(TerraformBook.growth(s, int(s.at.life)) > 0.1 and TerraformBook.growth(s, int(s.at.life)) < 0.2, "a sprout at first")
	check(TerraformBook.growth(s, int(s.at.life) + 8640) > 0.5, "a day later: well grown")
	near(TerraformBook.growth(s, int(s.at.life) + 4 * 8640), 1.0, 0.001, "four days: full")
	# Chain order decides, not the order handed in.
	var shuffled := lines.duplicate()
	shuffled.reverse()
	eq(TerraformBook.compile(shuffled), c, "the same sites whatever order the lines arrive in")


func test_where_and_how_many() -> void:
	var lines: Array = []
	lines.append(_l("🌱 terra 0 -50", A, T0, _tx(10)))         # on the Core plain: no
	lines.append(_l("🌱 terra 0 -340", A, T0 + 1, _tx(11)))    # past the land: no
	lines.append(_l("🌱 terra 200 0", A, T0 + 2, _tx(12)))
	lines.append(_l("🌱 terra 210 10", B, T0 + 3, _tx(13)))    # too near A's
	lines.append(_l("🌱 terra -200 0", A, T0 + 4, _tx(14)))
	lines.append(_l("🌱 terra 0 200", A, T0 + 5, _tx(15)))
	lines.append(_l("🌱 terra 0 -200", A, T0 + 6, _tx(16)))    # A's fourth: no
	lines.append(_l("🌱 terra 0 -200", B, T0 + 7, _tx(17)))
	lines.append(_l("🌱 terra 0 -260", "", T0 + 8, _tx(18)))   # signer unread
	lines.append(_l("🌱 terra 0 -290", B, TerraformBook.FROM_BLOCK - 1, _tx(19)))  # before the format
	var c := TerraformBook.compile(lines)
	eq(c.sites.map(func(s): return [s.x, s.z]), [[200, 0], [-200, 0], [0, 200], [0, -200]])
	eq(TerraformBook.count_of(c.sites, A), 3)
	eq(c.sites.map(func(s): return TerraformBook.kingdom_of(s)), ["machine", "fungal", "animal", "plant"], "each quarter its kingdom")
	eq(TerraformBook.stake_check(c.sites, A, 0, 260), "you have 3 sites here already")
	eq(TerraformBook.stake_check(c.sites, B, 0, -210), "too near site %s (24 m apart at least)" % TerraformBook.id_of(_tx(17)))
	eq(TerraformBook.stake_check(c.sites, B, 0, 60), "out on the land only (130 m or more from the Core)")
	eq(TerraformBook.stake_check(c.sites, B, 0, 260), "", "B may stake one more")


func test_power_lines_follow_the_roads() -> void:
	# UtilityLines (LEARNINGS §63 note): poles beside a road, broken where a place stands, never on the Core's plain.
	var road := PackedVector2Array([Vector2(0, 0), Vector2(0, 340)])
	var ch := UtilityLines.chains([road], [{"at": Vector2(0, 200), "r": 20.0}], 362.0)
	eq(ch.size(), 2, "the place at 200 m splits the line in two")
	for c in ch:
		for p in c:
			var at: Vector2 = p.at
			check(at.length() > UtilityLines.CORE_KEEP_M, "off the Core's plain")
			check(at.distance_to(Vector2(0, 200)) >= 30.0, "clear of the place")
			near(absf(at.x), UtilityLines.OFFSET_M, 0.001, "beside the road")
	var wires: Array = []
	UtilityLines._span(wires, Vector3(0, 10, 0), Vector3(44, 10, 0))
	eq(wires.size(), UtilityLines.SEGS)
	var mid: Transform3D = wires[UtilityLines.SEGS / 2]
	check(mid.origin.y < 10.0 - UtilityLines.SAG_M * 0.6, "it sags in the middle: %s" % str(mid.origin))
