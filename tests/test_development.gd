extends TestCase
## Development tiers from a territory's Hypobar total; energy from its Epibar total.


func _w(s: String) -> PackedInt64Array:
	return BigInt.from_decimal(s)


func test_tiers() -> void:
	eq(Development.tier_of(PackedInt64Array()), 0, "no bars: wild")
	eq(Development.tier_of(_w("26")), 1, "any bars: outpost")
	eq(Development.tier_of(_w("2704")), 1, "Illinois (2,704 Hypobar): outpost")
	eq(Development.tier_of(_w("10000")), 2)
	eq(Development.tier_of(_w("2000000")), 3, "enter teh QING (10^6.3): town")
	eq(Development.tier_of(_w("316000000")), 4, "Zürich (10^8.5): city")
	eq(Development.tier_of(_w("1260000000")), 5, "RatKing (10^9.1): capital")
	eq(Development.tier_name(5), "Capital")


func test_thresholds_and_energy() -> void:
	eq(Development.next_threshold(0), "1")
	eq(Development.next_threshold(1), "10000")
	eq(Development.next_threshold(5), "", "nothing above Capital")
	near(Development.energy_of(PackedInt64Array()), 0.0, 1e-9)
	near(Development.energy_of(_w("100")), 0.0, 1e-6)
	near(Development.energy_of(_w("10000000000")), 1.0, 1e-6)
	check(Development.energy_of(_w("1000000")) > Development.energy_of(_w("1000")))


func test_tower_floors() -> void:
	eq(BarColumns.floors_for(PackedInt64Array()), 0)
	eq(BarColumns.floors_for(_w("1")), 1, "at least one floor once there are bars")
	check(BarColumns.floors_for(_w("1260000000")) >= 12, "RatKing-scale bars make a tall tower")


func test_tower_widths_fit_the_arc() -> void:
	# Towers are as wide as the arc leaves room for: wide when few, never touching on a full board. Each podium is a square
	# facing the Core at its slot; every pair keeps a walk between them (BarColumns.WALK, less the turn between slots).
	for n in [1, 2, 3, 4, 5, 8, 12, 13, 24]:
		var sq: Array = []
		for i in n:
			var sl := BarColumns.slot_of(i, n)
			var a: float = sl["a"]
			var c := Vector2(cos(a), sin(a)) * float(sl["r"])
			var hw := BarColumns.podium_for(BarColumns.width_for(i, n)) * 0.5
			var u := Vector2(cos(a), sin(a))
			var v := Vector2(-u.y, u.x)
			sq.append(PackedVector2Array([c + (u + v) * hw, c + (u - v) * hw, c - (u + v) * hw, c - (u - v) * hw]))
		for i in n:
			for k in range(i + 1, n):
				var d := _poly_gap(sq[i], sq[k])
				check(d >= 1.5, "n=%d: podiums #%d and #%d are %.2f m apart" % [n, i + 1, k + 1, d])
	check(BarColumns.width_for(0, 12) >= 6.0, "a dozen towers still have storeys you walk into")
	check(BarColumns.width_for(0, 24) >= 3.5, "a full board's towers are towers, not posts")
	check(BarColumns.width_for(0, 5) > BarColumns.width_for(1, 5), "the leader stands widest")
	check(BarColumns.width_for(2, 5) >= 5.0, "a few towers are real towers, not posts")


## The least distance between two convex polygons that do not overlap (0 when they do).
func _poly_gap(p: PackedVector2Array, q: PackedVector2Array) -> float:
	if not Geometry2D.intersect_polygons(p, q).is_empty():
		return 0.0
	var best := INF
	for pair in [[p, q], [q, p]]:
		var a: PackedVector2Array = pair[0]
		var b: PackedVector2Array = pair[1]
		for pt in a:
			for e in b.size():
				best = minf(best, pt.distance_to(Geometry2D.get_closest_point_to_segment(pt, b[e], b[(e + 1) % b.size()])))
	return best
