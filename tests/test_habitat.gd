extends TestCase
## Every QING its own place (Habitat, HabitatField): every organism has exactly one habitat; the climate follows the
## latitude (unread keeps the old sun); the forms are the same for everyone, keep off the Core plain, and ORIGO grows none.


func test_every_organism_has_one_habitat() -> void:
	var seen := {}
	for id in Habitat.HABITATS:
		for k in Habitat.HABITATS[id]["organisms"]:
			check(not seen.has(k), "organism %d in two habitats" % k)
			seen[k] = id
	for k in range(0, 19):
		check(seen.has(k), "organism %d has a habitat" % k)
		eq(Habitat.id_for(k), seen[k])
	eq(Habitat.id_for(1), "float_sea", "Velella: the ocean's surface")
	eq(Habitat.id_for(2), "glow_deep", "glass squid: the deep (her Vol 88)")
	eq(Habitat.id_for(16), "trench", "xenophyophore: the hadal floor (her Vol 84)")
	eq(Habitat.id_for(0), "bare_die", "ORIGO: the bare die")
	eq(Habitat.HABITATS["bare_die"]["flora"], [], "the bare die grows nothing")


func test_climate_from_latitude() -> void:
	var u := Habitat.climate(null)
	eq([u["name"], u["tilt"], u["ice"]], ["—", Habitat.DEFAULT_TILT, 0.0], "unread: the old sun, no ice")
	eq(Habitat.climate(10.0)["band"], "tropical")
	eq(Habitat.climate(-45.0)["band"], "temperate")
	var p := Habitat.climate(-80.0)
	eq(p["band"], "polar")
	check(float(p["ice"]) > 0.0, "the polar land keeps an ice sheet")
	eq(p["tilt"], -Habitat.MAX_TILT, "south of the equator the path tilts the other way, never past the cap")
	eq(Habitat.climate(46.9)["tilt"], 46.9)
	eq(Habitat.climate(0.0)["tilt"], 0.0)


func test_of_a_record() -> void:
	# Entropy 2·3 → Velella (the first of her primes dividing it is 2).
	var hb := Habitat.of({"entropy": "6", "lat": 70.0})
	eq([hb["id"], hb["k"], hb["climate"]["band"]], ["float_sea", 1, "polar"])
	check(float(hb["ice"]) > float(Habitat.HABITATS["float_sea"]["ice"]), "habitat ice plus the polar sheet")
	check(float(hb["ice"]) <= 0.85)
	eq(Habitat.of({"entropy": "7"})["id"], Habitat.id_for(4), "7: the fourth prime → her organism 4")
	eq(Habitat.of({})["id"], "", "no Entropy: no habitat, never a guess")
	check(Habitat.line(Habitat.of({})).contains("—"))
	check(Habitat.line(hb).begins_with("frozen float-sea · polar, 70.0°N"), Habitat.line(hb))
	check(Habitat.explain(hb).contains("by-the-wind sailor"), "the Inspector names her organism")


func test_field_plan_is_deterministic_and_clear_of_the_plain() -> void:
	var addr := "0xf2efa194b5571e407790998b14ed82bced2be3b1"
	var flora: Array = Habitat.HABITATS["rock_reef"]["flora"]
	var all_clear := func(_x, _z): return true
	var a := HabitatField.plan(addr, flora, all_clear, 0.5)
	var b := HabitatField.plan(addr, flora, all_clear, 0.5)
	eq(a.size(), b.size())
	eq(a.map(func(f): return f["at"]), b.map(func(f): return f["at"]), "the same address, the same field")
	check(a.size() > 100, "a field, not a sprinkle")
	var kinds := {}
	for f in a:
		kinds[f["kind"]] = true
		check(Vector2(f["at"].x, f["at"].z).length() >= HabitatField.PLAIN_KEEP, "off the Core plain")
		check(absf(f["at"].x) <= JuliaHeightfield.SIZE_M * 0.5 and absf(f["at"].z) <= JuliaHeightfield.SIZE_M * 0.5)
	eq(kinds.size(), 2, "both of the rocky reef's forms")
	var east_blocked := func(x, _z): return x < 0.0
	for f in HabitatField.plan(addr, flora, east_blocked, 0.2):
		check(f["at"].x < 0.0, "never where the ground is kept clear")
	var other := HabitatField.plan("0x1299bbac80f7038c19c20843f80608bd80c14a74", flora, all_clear, 0.5)
	check(other[0]["at"] != a[0]["at"], "another territory, another field")


func test_every_form_builds() -> void:
	for id in Habitat.HABITATS:
		for f in Habitat.HABITATS[id]["flora"]:
			var m := HabitatField.form_mesh(String(f["kind"]), f["a"], f["b"], float(f["glow"]))
			eq(m.get_surface_count(), 2, "%s: body and accent" % f["kind"])
			var bb := m.get_aabb()
			check(bb.size.y > 0.1 and bb.size.y < 1.6, "%s fits a unit (flat plates included) (%s)" % [f["kind"], str(bb.size)])
