extends TestCase
## Her organisms bank by bank (WP 12.12): every stock organism has all four sides; foils and ORIGO have none.


func test_stock_organisms_have_four_sides() -> void:
	for k in range(1, 15):
		for side in ["north", "east", "south", "west"]:
			check(QfnAnatomy.at(k, side) != "", "QFN-%02d %s" % [k, side])
		eq(String(QfnAnatomy.ANATOMY[k]["name"]), String(QfnPackage.PACKAGES[k - 1]["name"]), "the same numbering as QfnPackage")
	for k in [0, 15, 16, 17, 18]:
		eq(QfnAnatomy.at(k, "north"), "", "none in her files for %d" % k)
		eq(QfnAnatomy.line(k), "")
	check(QfnAnatomy.line(1).begins_with("Her Velella, bank by bank: north aerated steam intake"), QfnAnatomy.line(1))
