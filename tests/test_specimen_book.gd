extends TestCase
## Her Specimen Book (SpecimenBook, LEARNINGS §60): what each territory holds is pure and the same for everyone; your
## record is yours, kept on this machine.

const ILLINOIS := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func test_catalogue() -> void:
	var cat := SpecimenBook.catalogue()
	eq(cat.size(), 19 + 18 + 3 + 6 + 8, "her 19 organisms, 18 segments + 3 machines, the 6 Srung-ma that can be awake, her 8 trigrams' summits")
	var ids := {}
	for e in cat:
		check(not ids.has(e.id), "unique: " + String(e.id))
		ids[e.id] = true
		check(SpecimenBook.PAGES.has(e.page), "on a page: " + String(e.id))
	check(SpecimenBook.entry("org:15").rare, "her red foils are rare")
	check(not SpecimenBook.entry("org:3").rare, "a stock package is not")
	eq(SpecimenBook.entry("meteorite:0xab:4:2").page, "meteorites")


func test_what_a_territory_holds() -> void:
	var q: Dictionary = Registry.get_territory(ILLINOIS)
	var f := SpecimenBook.finds_of(q)
	eq(f.org, "org:%d" % OrganismClass.k_of(q.get("entropy")), "its organism")
	eq((f.quarters as Dictionary).size(), 4, "four quarters")
	var pkg := QfnPackage.of(q)
	for g in RimGuardians.GUARDIANS.size():
		eq((f.awake as Array).has(g), String(RimGuardians.wake(pkg, g).state) == "awake", "Srung-ma %d awake as the rim says" % g)
	eq(SpecimenBook.finds_of(q), SpecimenBook.finds_of(q), "pure")
	eq(SpecimenBook.finds_of({}).org, "", "nothing read, nothing held")


func test_quarters() -> void:
	eq(SpecimenBook.quarter_at(Vector2(0, -200)), "north", "north is −z")
	eq(SpecimenBook.quarter_at(Vector2(200, 30)), "east")
	eq(SpecimenBook.quarter_at(Vector2(-10, 250)), "south")
	eq(SpecimenBook.quarter_at(Vector2(-300, 100)), "west")
	eq(SpecimenBook.quarter_at(Vector2(40, 40)), "", "the Core plain is no quarter's land")


func test_your_record() -> void:
	var was := SpecimenBook.path
	SpecimenBook.path = "user://test_specimen_book.cfg"
	if FileAccess.file_exists(SpecimenBook.path):
		DirAccess.remove_absolute(SpecimenBook.path)
	eq(SpecimenBook.found("0xAbC").size(), 0, "an empty book")
	check(SpecimenBook.record("0xAbC", "org:7", ILLINOIS, "Illinois Coin QING", 123), "a first find is new")
	check(not SpecimenBook.record("0xabc", "org:7", ILLINOIS, "Illinois Coin QING", 124), "the same find again is not (wallets ignore case)")
	check(SpecimenBook.record("0xabc", SpecimenBook.meteorite_id(ILLINOIS, 9, 2), ILLINOIS, "Illinois Coin QING", 125), "a meteorite")
	eq(SpecimenBook.found("").size(), 0, "a guest's book is apart")
	var f := SpecimenBook.found("0xabc")
	eq(int(f["org:7"].block), 123, "found at its block")
	eq(SpecimenBook.progress(f), [1, SpecimenBook.catalogue().size(), 1], "one of the catalogue, one meteorite")
	eq(SpecimenBook.page_progress(f, "organisms"), [1, 19])
	DirAccess.remove_absolute(SpecimenBook.path)
	SpecimenBook.path = was


func test_hunt_index() -> void:
	var recs: Array = (Registry.all() as Array).slice(0, 60)
	var idx := SpecimenBook.index_of(recs)
	for q in recs:
		var f := SpecimenBook.finds_of(q)
		if f.org != "":
			check((idx[f.org] as Array).has(String(q.address).to_lower()), "the index lists where each organism lives")
	var any_form := false
	for id in idx:
		if String(id).begins_with("form:"):
			any_form = true
	check(any_form, "and the quarters' forms")
