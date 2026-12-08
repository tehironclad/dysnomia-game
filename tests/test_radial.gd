extends TestCase
## One-handed play (WP 15.10, RadialMenu): the ring's slots are existing actions or room verbs, a hidden key is no slot,
## and the pointer picks a slot by its direction.


func test_slots_are_existing_actions_or_verbs() -> void:
	var s := RadialMenu.slots_for("territory")
	eq(s.slice(0, 5).map(func(x): return x["action"]), ["interact", "open_field", "guide", "levels", "ui_cancel"], "the fixed five first")
	check(s.size() <= RadialMenu.MAX_SLOTS)
	var ids := {}
	for x in s:
		check(not ids.has(x["id"]), "no slot twice: " + String(x["id"]))
		ids[x["id"]] = true
		if String(x["action"]) != "":
			check(InputMap.has_action(String(x["action"])), "a bound action: " + String(x["action"]))
		else:
			check(RoomVerbs.parse("territory", "/" + String(x["verb"])).get("verb", "") == x["verb"], "a verb the chat bar takes")
	check(not ids.has("go"), "\"go <where>\" needs a word: not a slot")
	check(ids.has("journey") and ids.has("card"), "the place's own verbs")
	var listed := {}
	for a in ControlsHelp.ACTIONS:
		listed[a[0]] = true
	check(listed.has("radial") and InputMap.has_action("radial"), "the ring's own key is listed and bound")


func test_a_hidden_key_is_no_slot() -> void:
	var s := RadialMenu.slots_for("territory", func(a): return a != "report_card" and a != "open_field")
	var actions := s.map(func(x): return x["action"])
	check(not actions.has("report_card") and not actions.has("open_field"))


func test_pointing_picks_a_slot() -> void:
	eq(RadialMenu.pick(Vector2(0, -100), 8), 0, "up: the first")
	eq(RadialMenu.pick(Vector2(100, 0), 8), 2, "right: a quarter round")
	eq(RadialMenu.pick(Vector2(0, 100), 8), 4, "down")
	eq(RadialMenu.pick(Vector2(-100, -1), 8), 6, "left")
	eq(RadialMenu.pick(Vector2(-10, -90), 8), 0, "just left of up still the first")
	eq(RadialMenu.pick(Vector2(5, 5), 8), -1, "inside the dead zone: none")
	eq(RadialMenu.pick(Vector2(0, -100), 0), -1)
