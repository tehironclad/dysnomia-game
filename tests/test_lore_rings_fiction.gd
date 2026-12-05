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


func test_seven_rooms_one_per_band() -> void:
	# The Void terminal's story (SevenColours; WP 12.11 replaced the seven pages of WP 9.8): one room a band of her Rings
	# I–V, inside out, one a colour, each with a ledger and a window.
	eq(SevenColours.ROOMS.size(), 7)
	eq(SevenColours.COLOURS, ["RED", "ORANGE", "YELLOW", "GREEN", "BLUE", "INDIGO", "VIOLET"])
	var bands: Array = []
	for r in SevenColours.ROOMS:
		bands.append(String(r["band"]).split(" · ")[0])
		var has_ledger := false
		for o in r["objects"]:
			has_ledger = has_ledger or (o["names"] as Array).has("ledger")
		check(has_ledger, String(r["name"]) + " has a ledger")
	eq(bands, ["below ZHOU", "the ±Y dyad", "Ring I", "Ring II", "Ring III", "Ring IV", "Ring V"])


func _all_text(r: Dictionary) -> String:
	var t := " ".join([r["desc"], r["window"], r["alley"], r["hint"]])
	for o in r["objects"]:
		t += " " + String(o["text"])
	return t.to_lower()


func test_rooms_pass_the_do_not_repeat_list() -> void:
	for r in SevenColours.ROOMS:
		var all := _all_text(r)
		check(not all.contains("more fornax means more range") and not all.contains("more fornax = more range"), "§13.4")
		check(not all.contains("terraform"), "§13.1")
	check(_all_text(SevenColours.ROOMS[6]).contains("neither is deployed"), "WORLD and WAR are said to be not deployed")
	check(_all_text(SevenColours.ROOMS[4]).contains("gwat is not deployed"), "GWAT is said to be not deployed")
	check(_all_text(SevenColours.ROOMS[5]).contains("waat, not an address"), "§13.8")


func test_terminal_panel() -> void:
	FictionPanel.reset_story()
	var p := FictionPanel.new()
	p.open({"block": "28,000,000"})
	check(p.text().contains("THE FOUNDRY UNDER ZHOU (RED)"), "opens in the foundry")
	p.submit("x window")
	check(p.text().contains("The newest block: 28,000,000."), "the window shows the fact it was given")
	p.submit("read ledger")
	check(p.text().contains("Motzkin prime"), "the ledger")
	p.preview_play(4)
	check(p.text().contains("THE DYAD (ORANGE)"), "up the stair once the press is solved")
	p.close()
	check(not ChatInputGuard.is_suspended(), "the keys come back when it closes")
	p.free()
	FictionPanel.reset_story()


func test_four_roles_framing() -> void:
	var roles: Array = []
	for r in SkillCodex.ROLES:
		roles.append("%s/%s" % [r["title"], r["contract"]])
	eq(roles, ["Guardians/LAU", "Skills/QING", "Motivations/YUE", "Regimes/GWAT"], "the author's four standards")
	check(String(SkillCodex.ROLES[3]["element"]).contains("not deployed"), "GWAT-side copy stays latent")
