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
	# Towers are as wide as the arc leaves room for: wide when few, never touching their neighbours on a full board.
	for n in [1, 2, 3, 5, 8, 13, 24]:
		var per_side := ceilf(maxf(1.0, n - 1) / 2.0)
		var step := deg_to_rad((BarColumns.ARC_TO - BarColumns.ARC_FROM) * 0.5 / per_side)
		for i in n:
			var r: float = BarColumns.RINGS[0] if i % 2 == 0 or n <= 3 else BarColumns.RINGS[1]
			var chord := 2.0 * r * sin(step * 0.5)
			var w := BarColumns.width_for(i, n)
			check(BarColumns.podium_for(w) < chord, "n=%d #%d: podium %.1f m inside the %.1f m gap" % [n, i + 1, BarColumns.podium_for(w), chord])
	check(BarColumns.width_for(0, 5) > BarColumns.width_for(1, 5), "the leader stands widest")
	check(BarColumns.width_for(2, 5) >= 5.0, "a few towers are real towers, not posts")
