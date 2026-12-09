extends TestCase
## Her organisms bank by bank (WP 12.12): every stock organism has all four sides; ORIGO has none; her red foils only
## their home bank's four parts (WP 20.12, tests/test_small_truths.gd).


func test_stock_organisms_have_four_sides() -> void:
	for k in range(1, 15):
		for side in ["north", "east", "south", "west"]:
			check(QfnAnatomy.at(k, side) != "", "QFN-%02d %s" % [k, side])
		eq(String(QfnAnatomy.ANATOMY[k]["name"]), String(QfnPackage.PACKAGES[k - 1]["name"]), "the same numbering as QfnPackage")
	eq(QfnAnatomy.at(0, "north"), "", "none in her files for ORIGO")
	eq(QfnAnatomy.line(0), "")
	for k in [15, 16, 17]:
		eq(QfnAnatomy.at(k, "north"), "", "her red foil %d: not its home bank" % k)
	check(QfnAnatomy.at(18, "north").begins_with("4 ciliated balancers"), "Mnemiopsis's home bank is North ACTIO")
	check(QfnAnatomy.line(1).begins_with("Her Velella, bank by bank: north aerated steam intake"), QfnAnatomy.line(1))
