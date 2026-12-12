extends TestCase
## WP 20.12, small truths: her red foils' morphology lines and home banks, her Velella's pads, her count on the chip
## creatures, her 64 under the Heart, a Capital's planetary ring and her 22 shrutis.


func test_her_red_foils_have_a_home_bank() -> void:
	for k in [15, 16, 17, 18]:
		var f: Dictionary = QfnAnatomy.FOILS[k]
		var row: Dictionary = QfnPackage.PACKAGES.filter(func(p): return int(p["k"]) == k)[0]
		eq(String(f["name"]), String(row["name"]), "her atlas's foil %d is the package table's" % k)
		eq(String(f["home"]), String(row["side"]), "%s's home bank is the side the package table gives it" % f["name"])
		var bank: Dictionary = QfnPackage.BANKS.filter(func(b): return String(b["side"]) == String(f["home"]))[0]
		eq(String(bank["props"]).split(" ·")[0].to_upper(), String(f["latin"]), "her Latin word is the home bank's")
		check(String(f["parts"]).begins_with("4 "), "four like parts: %s" % f["parts"])
		var on := 0
		for side in ["north", "east", "south", "west"]:
			if QfnAnatomy.at(k, side) != "":
				on += 1
				eq(side, String(f["home"]))
		eq(on, 1, "%s's parts stand on its home gate only" % f["name"])
		check(QfnAnatomy.line(k).contains(String(f["parts"])), QfnAnatomy.line(k))
	eq(QfnAnatomy.line(0), "", "ORIGO, the bare die, has none")
	eq(QfnAnatomy.at(0, "north"), "")
	eq(QfnAnatomy.at(7, "north"), "upper lens", "a stock organism keeps its bank-by-bank anatomy")


func test_her_velella_pads_by_layer() -> void:
	eq(QfnAnatomy.pad(1, "LAU"), "Umbo Hinge")
	eq(QfnAnatomy.pad(1, "QING"), "Pallial Meniscus")
	eq(QfnAnatomy.pad(1, "YUE"), "Adductor Myostracum")
	eq(QfnAnatomy.pad(1, "GWAT"), "Ventral Commissure")
	eq(QfnAnatomy.pad(7, "LAU"), "", "her pads are her Velella's")
	var fams := {}
	for b in QfnPackage.BANKS:
		check(QfnAnatomy.pad(1, String(b["family"])) != "", "every bank's layer has her pad: %s" % b["family"])
		fams[QfnAnatomy.pad(1, String(b["family"]))] = true
	eq(fams.size(), 4, "four pads, one a bank")
	check(QfnAnatomy.line(1).contains("Umbo Hinge"), QfnAnatomy.line(1))


func test_her_counts_on_the_chip_creatures() -> void:
	check(String(OrganismSignature.TRAIT[15]).contains("four polar capsules"), "her four, as her atlas, plate and land")
	check(String(OrganismSignature.TRAIT[18]).contains("four balancers"))
	check(String(Qingdom.ORGANISMS[15][1]).contains("four polar capsules"), "the same count as her organisms' page")


func test_her_64_under_the_heart() -> void:
	eq(HexagramInlay.cell_of(0), Vector2i(0, 0), "#0 Qian over Qian: the north-west ball")
	eq(HexagramInlay.cell_of(63), Vector2i(7, 7), "#63 Kun over Kun: the south-east ball")
	eq(HexagramInlay.cell_of(37), Vector2i(5, 4), "#37: upper trigram 4 (its row), lower 5 (its column)")
	eq(HexagramInlay.cell_of(null), Vector2i(-1, -1), "unread: none lit")
	eq(HexagramInlay.cell_of(64), Vector2i(-1, -1))
	var seen := {}
	for yi in 64:
		var c := HexagramInlay.cell_of(yi)
		seen[c] = true
		var tg := QingdomLand.trigrams(yi)
		eq(QingdomLand.TRIGRAMS[c.y], tg["upper"])
		eq(QingdomLand.TRIGRAMS[c.x], tg["lower"])
	eq(seen.size(), 64, "1-to-1: each of the 64 balls one hexagram")
	var a := HexagramInlay.at(Vector2i(0, 0))
	var b := HexagramInlay.at(Vector2i(7, 7))
	check(a.x < 0.0 and a.y < 0.0 and is_equal_approx(a.x, -b.x) and is_equal_approx(a.y, -b.y), "centred on the Room, north-west first")
	check(absf(a.x) + HexagramInlay.BALL_R < TerritoryCore.ROOM_RADIUS - 1.0, "inside the Room, clear of its wall")
	check(HexagramInlay.words(null).contains("—"))
	check(HexagramInlay.words(0).contains("#0"))


func test_a_capitals_planetary_ring() -> void:
	var sixth := HeartOrrery.RING_R0 + HeartOrrery.RING_STEP * (HeartOrrery.MAX_RINGS - 1)
	check(float(HeartOrrery.PLANET_R[0]) > sixth + 0.5, "out past the sixth ring (%.2f m)" % sixth)
	eq(HeartOrrery.PLANET_TIER, 5, "Capital, her Stage VI")
	eq(HexagramLines.STAGES[HeartOrrery.PLANET_TIER], "Planetary ring and Rule 12 cycle")


func test_her_22_shrutis() -> void:
	eq(Edo22.SHRUTI.size(), Edo22.STEPS)
	eq(Edo22.NOTCH.size(), Edo22.STEPS)
	eq(Edo22.shruti(0), "Tivra · Ogham Beith")
	eq(Edo22.shruti(2), "Manda · Ogham Fearn")
	eq(Edo22.shruti(21), "Kshobhini · Ogham Ór")
	eq(Edo22.shruti(null), "—")
	eq(Edo22.shruti(22), "—")
	var u := {}
	for n in Edo22.SHRUTI:
		u[n] = true
	eq(u.size(), 22, "22 names, none twice")
