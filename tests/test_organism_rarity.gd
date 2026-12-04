extends TestCase
## OrganismRarity: a territory's rarity is how many territories share its organism (her primes), not the size of
## its Entropy (the site's lib/rarity.js, the same rule).


func test_the_organism_is_the_packages() -> void:
	var n := 0
	for q in Registry.all():
		var k := OrganismRarity.k_of(q.get("entropy"))
		eq(k, int(QfnPackage.of(q).pkg.k), String(q.get("address", "")))
		n += 1
		if n >= 200:
			break
	eq(OrganismRarity.k_of(""), -1, "no Entropy read: unknown, never ORIGO")
	eq(OrganismRarity.k_of("not a number"), -1)
	eq(OrganismRarity.k_of("61"), 18, "61 is her last prime: Mnemiopsis")
	eq(OrganismRarity.k_of("67"), 0, "no prime of 18 divides: ORIGO")
	eq(OrganismRarity.label(-1), "—")


func test_counted_over_the_registry() -> void:
	var c := OrganismRarity.counts(Registry.all())
	var total := 0
	for k in c:
		total += int(c[k])
	eq(total, Registry.all().size(), "every territory with an Entropy is counted once")
	check(int(c[1]) > int(c[2]) and int(c[2]) > int(c[3]), "Velella, then Cranchiid, then Peridinium")
	eq(OrganismRarity.label(1, c), "Velella · 1 of %s" % OrganismRarity._thousands(int(c[1])))
	eq(OrganismRarity.label(0, {0: 1234}), "ORIGO · 1 of 1,234")
	eq(OrganismRarity.label(2), "Cranchiid", "no counts: the name alone")


func test_colours_are_her_pairs_kingdoms() -> void:
	for k in range(1, 19):
		var pr: Dictionary = Qingdom.pair(k)
		var base: Color = Qingdom.KINGDOMS[String(pr.kingdom)].night
		eq(OrganismRarity.color(k), base.lightened(0.35) if k >= 15 else base, "k %d" % k)
	eq(OrganismRarity.color(0), Color("#6b5a8e"), "ORIGO violet")
	check(OrganismRarity.is_foil(15) and OrganismRarity.is_foil(18) and not OrganismRarity.is_foil(14), "her four foils")
	eq(load("res://scripts/field/field.gd").organism_color(7), OrganismRarity.color(7), "the Field's Organism colours are these")
