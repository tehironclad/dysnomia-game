extends TestCase
## A tower's floors (WP 19.2, LEARNINGS §117): setbacks fall on floor lines, every storey clears a lift landing, a tower
## too narrow for a lift and a floor is a stair tower, the lift's hole clears its car, the stair's sweep reaches the
## roof, and what a floor holds is the same for everyone.


func test_setbacks_fall_on_floor_lines_and_sum_to_the_height() -> void:
	for f in range(1, 17):
		for w in [2.6, 3.4, 4.5, 5.6, 7.0]:
			for stepped in [true, false]:
				var secs := FloorPlan.sections(f, w, stepped)
				var y := 0.0
				for s in secs:
					near(float(s[0]), y, 1e-6, "section starts where the last ended (%d, %.1f)" % [f, w])
					var n := float(s[1]) / FloorPlan.FLOOR_M
					near(n, roundf(n), 1e-6, "a whole number of storeys (%d, %.1f)" % [f, w])
					check(float(s[2]) <= w + 1e-6, "never wider than the tower")
					check(float(s[2]) >= minf(w, FloorPlan.LIFT_MIN + 2.0 * FloorPlan.SHELL) - 1e-6, "a plate a person can stand in")
					y += float(s[1])
				near(y, f * FloorPlan.FLOOR_M, 1e-6, "sections fill the tower (%d)" % f)
				check(secs.size() == (3 if stepped and f > FloorPlan.WALKUP else 1), "%d storeys %s: %d sections" % [f, stepped, secs.size()])
	# The skin's own sections are these when the height is whole storeys
	eq(TowerMesh.sections(12.0, 5.6, true), FloorPlan.sections(4, 5.6, true))


func test_levels_clear_a_lift_landing_and_ride_over_the_floor_lines() -> void:
	var p := FloorPlan.plan(16, 7.0, 8.6, true, 0.07)
	var levels: Array = p["levels"]
	eq(levels.size(), 16)
	near(float(levels[0]["y"]), FloorPlan.GROUND_Y, 1e-6)
	for i in range(1, levels.size()):
		var gap := float(levels[i]["y"]) - float(levels[i - 1]["y"])
		check(gap - FloorPlan.SLAB_T >= LiftCar.CAR_H + 0.2 - 1e-6, "storey %d clears the car and its header (%.2f)" % [i, gap])
		near(fmod(float(levels[i]["y"]) - FloorPlan.GROUND_Y, FloorPlan.FLOOR_M), 0.0, 1e-6)
	# the podium holds the lobby and the first slab
	near(float(p["podium_h"]), float(levels[1]["y"]), 1e-6)
	near(FloorPlan.podium_h(1), FloorPlan.FLOOR_M, 1e-6)
	eq(FloorPlan.level_at(p, 0.5), 0)
	eq(FloorPlan.level_at(p, 33.6), 11)


func test_a_lift_where_it_fits_else_a_stair_tower() -> void:
	eq(String(FloorPlan.plan(1, 5.6, 7.2)["core"]), "none")
	eq(String(FloorPlan.plan(8, 5.6, 7.2)["core"]), "lift")
	eq(String(FloorPlan.plan(12, 2.6, 3.4)["core"]), "stair")
	check(not bool(FloorPlan.plan(12, 2.6, 3.4)["stair"]["storeys"]), "a 2.6 m stair tower is a tube: no storeys round its well")
	# A low tower is a walk-up: its spiral through real storeys, each with a floor round the well
	var wu := FloorPlan.plan(FloorPlan.WALKUP, 6.9, 8.5)
	eq(String(wu["core"]), "stair")
	check(bool(wu["stair"]["storeys"]), "a 6.9 m walk-up has rooms round its well")
	for l in (wu["levels"] as Array).slice(1):
		check(float(l["inner"]) * 0.5 - float(wu["stair"]["hole_r"]) >= FloorPlan.STAIR_RING, "%s keeps a ring of floor" % l["name"])
		# a turn a storey: every storey's way off is at a0, where the stair's tread meets its floor
		var turns: float = (float(l["y"]) - FloorPlan.GROUND_Y) / FloorPlan.FLOOR_M
		near(turns, roundf(turns), 1e-6)
	eq(String(FloorPlan.plan(FloorPlan.WALKUP + 1, 6.9, 8.5)["core"]), "lift")
	check(FloorPlan.plan(0, 5.6, 7.2).is_empty(), "no floors, no inside")
	var p := FloorPlan.plan(16, 5.6, 7.2, true)
	var L: Dictionary = p["lift"]
	var hole: Rect2 = L["hole"]
	var c: Vector2 = L["centre"]
	# the car (and its floor slab, 8 cm over its inside) passes the hole with room to spare
	var car := Rect2(c - Vector2.ONE * (FloorPlan.CAR * 0.5 + 0.08), Vector2.ONE * (FloorPlan.CAR + 0.16))
	check(hole.encloses(car), "the hole %s clears the car %s" % [hole, car])
	# the shaft stands inside the narrowest storey and the landing in front of it too
	var top := FloorPlan.outline(float(p["top_inner"]), 0.07)
	for corner in [Vector2(-FloorPlan.SHAFT_HALF, c.y + FloorPlan.SHAFT_HALF), Vector2(FloorPlan.SHAFT_HALF, c.y + FloorPlan.SHAFT_HALF),
			(L["landing"] as Rect2).position]:
		check(Geometry2D.is_point_in_polygon(corner * 0.999, top), "%s inside the top plate" % corner)
	eq((L["stops"] as PackedFloat32Array).size(), 16)


func test_the_stair_reaches_the_roof_and_starts_at_the_door() -> void:
	var p := FloorPlan.plan(12, 2.6, 3.4, true)
	var S: Dictionary = p["stair"]
	near(float(S["rise"]), float(p["roof_y"]) - FloorPlan.GROUND_Y, 1e-6)
	near(float(S["sweep"]), TAU * float(S["rise"]) / FloorPlan.FLOOR_M, 1e-6, "a turn a storey")
	near(float(S["a0"]), PI * 0.5, 1e-6, "the first tread points to the door (−Z)")
	check(float(S["r_out"]) <= float(p["top_inner"]) * 0.5 - 0.09, "the stair fits the tube")
	# its treads keep the rules at the walking line
	var walk := float(S["r_in"]) + (float(S["r_out"]) - float(S["r_in"])) * 0.66
	var pl := StairKit.plan(float(S["rise"]), float(S["sweep"]) * walk)
	check(float(pl["riser"]) <= StairKit.RISER_MAX + 1e-6 and float(pl["slope_deg"]) < 35.0, "riser %.3f slope %.1f°" % [pl["riser"], pl["slope_deg"]])


func test_fits_and_outline() -> void:
	var sq := FloorPlan.outline(4.0, 0.0)
	eq(sq.size(), 4)
	var oct := FloorPlan.outline(4.0, 0.2929)
	eq(oct.size(), 8)
	near(SlabCut.area(oct), 16.0 - 2.0 * (4.0 * 0.2929) * (4.0 * 0.2929), 1e-3)
	check(FloorPlan.fits(oct, Vector2.ZERO, 1.0, []), "a disc in the middle fits")
	check(not FloorPlan.fits(oct, Vector2(1.7, 1.7), 0.3, []), "not in the chamfered corner")
	check(not FloorPlan.fits(oct, Vector2.ZERO, 0.5, [Rect2(0.2, -0.2, 0.4, 0.4)]), "not over a keep-out")


func test_a_floor_is_the_same_for_everyone() -> void:
	var w := "0x1111111111111111111111111111111111111111"
	eq(TowerInterior.kind_of(w, 0), "lobby")
	for k in range(1, 16):
		eq(TowerInterior.kind_of(w, k), TowerInterior.kind_of(w.to_upper().replace("0X", "0x"), k))
		check(TowerInterior.KINDS.has(TowerInterior.kind_of(w, k)), "a kind we build")


func test_a_roof_hatch_leaves_simple_pieces() -> void:
	var outline := FloorPlan.outline(3.0, 0.07)
	var half := PackedVector2Array([Vector2.ZERO])
	for i in 11:
		var a := PI * 0.5 - PI + PI * float(i) / 10.0
		half.append(Vector2(cos(a), -sin(a)) * 1.1)
	var pieces := SlabCut.poly_minus_poly(outline, half)
	var total := 0.0
	for pc in pieces:
		total += SlabCut.area(pc)
	near(total, SlabCut.area(outline) - SlabCut.area(half), 1e-3, "the hole's area is gone, nothing else")
