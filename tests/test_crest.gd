extends TestCase
## WP 34.2 (LEARNINGS §188): a house's coat of arms. Goldens shared with the site (api/tests/crest.test.js).

const GOLD := {
	"Night Owls": {"division": "chevron", "metal": "sable", "charge": "sun", "count": 1, "hue": 0.2900},
	"Moth Choir": {"division": "quarterly", "metal": "sable", "charge": "sun", "count": 1, "hue": 0.4497},
	"Iron Tide": {"division": "per pale", "metal": "or", "charge": "annulet", "count": 3, "hue": 0.2997},
	"Seventh Gate": {"division": "fess", "metal": "sable", "charge": "lozenge", "count": 1, "hue": 0.8069},
}


func test_the_same_arms_as_the_site() -> void:
	for n in GOLD:
		var k := Houses.key_of(n)
		var ch := Crest.choices(k)
		for f in ["division", "metal", "charge", "count"]:
			eq(ch[f], GOLD[n][f], "%s: %s" % [n, f])
		near(Houses.hue_of_key(k), float(GOLD[n]["hue"]), 0.0001, n + ": hue")


func test_hues_keep_off_the_reserved_colours() -> void:
	for i in 400:
		var h := Houses.hue_of_key("house %d" % i)
		for a in Houses.AVOID:
			var d := absf(h - float(a))
			check(minf(d, 1.0 - d) >= Houses.KEEP_OFF - 0.00001, "house %d's hue %.4f is clear of %.2f" % [i, h, float(a)])


func test_the_display_list() -> void:
	var a := Crest.of(Houses.key_of("Iron Tide"), Color.RED)
	eq((a["charges"] as Array).size(), 3 * 24, "three annulets of 24 quads")
	eq((a["parts"] as Array).size(), 1)
	var sh: PackedVector2Array = a["shield"]
	check(sh.size() > 20)
	eq(sh[0], Vector2(0, 0))
	near(sh[14].y, 1.2, 0.0001, "the point")
	var r := Crest.of_side("raven")
	eq(String(r["choices"]["charge"]), "square")
	check((r["field"] as Color).is_equal_approx(LandTiles.SIDE["raven"]))
	eq(Crest.of_side(""), {})
	check(not Crest.of_side(Houses.PREFIX + Houses.key_of("Night Owls")).is_empty())
	var star: Array = Crest.charge_polys("star", Vector2(0.5, 0.5), 0.2)
	eq((star[0] as PackedVector2Array).size(), 10)
