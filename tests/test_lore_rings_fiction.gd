extends TestCase
## Phase 9 lore: Rings I–V (WP 9.9), the seven scenes (WP 9.8), and the four roles' framing (WP 9.7).


func test_rings_follow_the_authors_table() -> void:
	var r: Array = DysnomiaRings.RINGS
	eq(r.size(), 5)
	eq(r[0]["names"][0], "VOID", "Ring I holds the Kronecker point")
	check(r[2]["names"].has("QI") and r[2]["names"].has("PANG") and r[2]["names"].has("GWAT"), "Ring III is the soeng chain to GWAT")
	eq(r[4]["names"], ["WORLD", "WAR", "VITUS", "H2O"], "Ring V is the outer canopy")


func test_latent_until_verified() -> void:
	check(DysnomiaRings.ring_latent(DysnomiaRings.RINGS[4]), "Ring V is dark while WORLD is not deployed")
	eq(DysnomiaRings.state("GWAT"), "latent", "GWAT, though on Ring III, is dark")
	eq(DysnomiaRings.state("META"), "live")
	check(not DysnomiaRings.ring_latent(DysnomiaRings.RINGS[2]), "Ring III has live contracts")
	# Once an address is verified (the deployer nonce moved and the code checked), it lights.
	var w := {"WORLD": "0x" + "1".repeat(40), "WAR": "", "GWAT": "", "VITUS": "", "H2O": ""}
	eq(DysnomiaRings.state("WORLD", w), "live")
	check(not DysnomiaRings.ring_latent(DysnomiaRings.RINGS[4], w), "Ring V lights with WORLD")
	eq(DysnomiaRings.state("WAR", w), "latent")


func test_field_has_the_rings_key() -> void:
	check(InputMap.has_action("field_rings"), "an action for the overlay")
	var listed := false
	for row in ControlsHelp.rows():
		if String(row[1]).contains("Rings I–V"):
			listed = true
	check(listed, "listed in the controls help")


func test_seven_scenes_one_per_layer() -> void:
	var layers: Array = []
	for s in VoidFiction.SCENES:
		layers.append(s["layer"])
		check(String(s["contracts"]) != "" and String(s["text"]) != "" and String(s["look"]) != "", s["layer"] + " cites its contracts and has a closer look")
	eq(layers, ["map", "dan", "sky", "tang", "soeng", "world", "void"])
	var colors := {}
	for s in VoidFiction.SCENES:
		colors[s["color"]] = true
	eq(colors.size(), 7, "seven colours")


func test_scenes_pass_the_do_not_repeat_list() -> void:
	for s in VoidFiction.SCENES:
		var all := (String(s["text"]) + " " + String(s["look"])).to_lower()
		check(not all.contains("more fornax means more range") and not all.contains("more fornax = more range"), "§13.4")
		check(not all.contains("terraform"), "§13.1")
		if s["layer"] == "world":
			check(all.contains("not deployed"), "WORLD and WAR are said to be not deployed")
		if s["layer"] == "soeng":
			check(all.contains("gwat is not deployed"), "GWAT is said to be not deployed")
		if s["layer"] == "tang":
			check(all.contains("waat, not an address"), "§13.8")


func test_navigation_and_panel() -> void:
	eq(VoidFiction.next(0, 2), 1)
	eq(VoidFiction.next(6, 2), 0, "outward from the Void wraps to the map")
	eq(VoidFiction.next(0, 3), 6)
	eq(VoidFiction.next(3, 1), 3, "looking closer stays")
	var p := FictionPanel.new()
	p.open_at(0)
	check(p.text().contains("THE MAP"), "opens on the map")
	p.choose(1)
	check(p.text().contains("keeps growing"), "a closer look")
	p.choose(2)
	check(p.text().contains("THE DOOR") and not p.text().contains("keeps growing"), "outward, to the door")
	p.free()


func test_four_roles_framing() -> void:
	var roles: Array = []
	for r in SkillCodex.ROLES:
		roles.append("%s/%s" % [r["title"], r["contract"]])
	eq(roles, ["Guardians/LAU", "Skills/QING", "Motivations/YUE", "Regimes/GWAT"], "the author's four standards")
	check(String(SkillCodex.ROLES[3]["element"]).contains("not deployed"), "GWAT-side copy stays latent")
