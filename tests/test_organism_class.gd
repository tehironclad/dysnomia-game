extends TestCase
## OrganismClass: a territory's organism and her class for it (14 stock, 4 red foil, ORIGO the bare die), the site's
## lib/organism-class.js. No rank and no count: territories are ranked by development.


func test_the_organism_is_the_packages() -> void:
	var n := 0
	for q in Registry.all():
		var k := OrganismClass.k_of(q.get("entropy"))
		eq(k, int(QfnPackage.of(q).pkg.k), String(q.get("address", "")))
		n += 1
		if n >= 200:
			break
	eq(OrganismClass.k_of(""), -1, "no Entropy read: unknown, never ORIGO")
	eq(OrganismClass.k_of("not a number"), -1)
	eq(OrganismClass.label(-1), "—")


func test_her_classes() -> void:
	var stock := 0
	var foil := 0
	for p in QfnPackage.PACKAGES:
		if OrganismClass.class_of(int(p.k)) == "foil":
			foil += 1
		elif OrganismClass.class_of(int(p.k)) == "stock":
			stock += 1
	eq(stock, 14, "her 14 stock packages")
	eq(foil, 4, "her 4 red foils")
	eq(OrganismClass.label(OrganismClass.k_of("2")), "Velella · stock")
	eq(OrganismClass.label(OrganismClass.k_of("61")), "Mnemiopsis · red foil")
	eq(OrganismClass.label(OrganismClass.k_of("67")), "ORIGO · bare die", "no prime of 18 divides")


func test_colours_are_her_pairs_kingdoms() -> void:
	for k in range(1, 19):
		var pr: Dictionary = Qingdom.pair(k)
		var base: Color = Qingdom.KINGDOMS[String(pr.kingdom)].night
		eq(OrganismClass.color(k), base.lightened(0.35) if k >= 15 else base, "k %d" % k)
	eq(OrganismClass.color(0), Color("#6b5a8e"), "ORIGO violet")
	eq(load("res://scripts/field/field.gd").organism_color(7), OrganismClass.color(7), "the Field's Organism colours are these")
