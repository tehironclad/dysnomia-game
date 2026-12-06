extends TestCase
## QfnQuarters (WP 10.4): which bank's quarter each place stands in, against docs/QFN_ROOT_DESIGN.md §6.
## Reports the mismatches at the places' preferred spots; moves nothing (LEARNINGS §37).


func test_north_is_the_n_border() -> void:
	for side in Neighbours.SIDES:
		var o: Vector2 = Neighbours.outward(side)
		eq(QfnQuarters.quarter_of(o * 100.0), Neighbours.NAMES[side], "outward(%s) is the %s quarter" % [side, Neighbours.NAMES[side]])
		eq(QfnBody.outward(Neighbours.NAMES[side]), o, "the body's %s bank faces the %s border" % [Neighbours.NAMES[side], side])
	eq(QfnQuarters.quarter_of(Vector2(10, -10)), "north", "a diagonal goes to north/south (|z| ≥ |x|), as the borders")
	eq(QfnQuarters.quarter_of(Vector2(-10, 10)), "south")
	eq(QfnQuarters.quarter_of(Vector2.ZERO), "", "the die itself has no quarter")


## The preferred spots, from the code's own constants (the searched spots stay near them).
static func preferred() -> Dictionary:
	var tv2 = load("res://scripts/world/territory_v2.gd")
	return {
		"room_door": Vector2(0.0, TerritoryCore.ROOM_RADIUS),
		"void_monolith": tv2.MONOLITH_AT,
		"swap_hall": SwapHall.PREFER_FRAC * JuliaHeightfield.SIZE_M,
		"tower": LandmarkPlan.PREFER,
		"fair": FairSite.AT,
		"arcade_door": ArcadeFront.AT,
		"garage": GarageSite.AT,
		"post_office": LedgerFront.AT,
	}


func test_quarters_of_the_places() -> void:
	var rows := QfnQuarters.audit(preferred())
	eq(rows.size(), QfnQuarters.ORDER.size(), "every place is recorded")
	print("  QFN quarters at the preferred spots (design: W Enter · E Start · S Play · N Join):\n" + QfnQuarters.describe(rows))
	var miss := QfnQuarters.mismatches(rows)
	# A change here means a place moved (or the design did): update KNOWN_MISMATCH and LEARNINGS §37 together.
	eq(miss, QfnQuarters.KNOWN_MISMATCH, "the recorded mismatches")
	for r in rows:
		if r.id in ["void_monolith", "swap_hall", "fair"]:
			check(r.ok, "%s is in its design quarter (%s)" % [r.id, r.bank])


func test_gates_and_pads_sit_on_their_banks() -> void:
	for b in QfnPackage.BANKS:
		var side: String = b.side
		eq(QfnQuarters.quarter_of(QfnBody.gate_at(side)), side, "the %s gate stands in its quarter" % side)
		for c in QfnBody.pad_centres(side):
			eq(QfnQuarters.quarter_of(c), side, "a %s pad sits on its side" % side)
	var n: Array = QfnBody.pad_centres("north")
	check(n[0].x < n[3].x, "north pins 1–4 run west → east (pin 1 at the north-west)")
	var w: Array = QfnBody.pad_centres("west")
	check(w[0].y > w[3].y, "west pins 13–16 run south → north")
	check(QfnBody.HALF - (QfnBody.PS - QfnBody.OUT) > GarageSite.AT.y + GarageSite.RADIUS,
		"the pads stand clear of the vehicle pad's preferred terrace")
	check(QfnBody.gate_at("north").length() > TerritoryRoads.RING_R, "gates stand outside the ring road")
