extends TestCase
## Phase 22 (2026-12-10, the owner: "to many menus makes it hard to see where a clear goal or instruction is"):
## one NOW line, a card of three rows, four keys on the HUD.


func test_now_line_order() -> void:
	var rise_ok := {"key": "tier", "state": "ok", "text": "HoneyPot rises to a Town in 9 Su"}
	var rise_fuel := {"key": "tier", "state": "no_fuel", "text": "HoneyPot needs fuel"}
	var su := {"kind": "su", "doable": true, "title": "Su here", "detail": "+25 Hypobar"}
	var off := {"kind": "beat", "doable": false, "title": "Beat", "detail": ""}
	eq(NowLine.pick({}), {}, "nothing read: nothing claimed")
	eq(String(NowLine.pick({"meeting": "📅 tea", "errand": "◇ ERRAND", "rise": rise_ok})["kind"]), "meeting", "a meeting first")
	eq(String(NowLine.pick({"errand": "◇ ERRAND", "rise": rise_ok})["kind"]), "errand", "then the party's errand")
	var r := NowLine.pick({"rise": rise_ok, "acts": [su], "daily": "★ TODAY"})
	eq(String(r["kind"]), "rise", "then a rising a Su makes")
	check(String(r["text"]).begins_with("▲ HoneyPot"), "in the town's words")
	eq(String(NowLine.pick({"rise": rise_fuel, "acts": [off, su]})["kind"]), "act", "a doable act before a town that needs fuel")
	eq(String(NowLine.pick({"rise": rise_fuel, "acts": [off]})["kind"]), "fuel", "fuel when nothing here is doable")
	eq(String(NowLine.pick({"acts": [off], "daily": "★ TODAY"})["kind"]), "daily", "today's challenge last")
	eq(String(NowLine.pick({"rise": {"state": "unread"}})["kind"] if not NowLine.pick({"rise": {"state": "unread"}}).is_empty() else ""), "", "an unread rising is no goal")
	# WP 28.5: land WORLD lets you take, after the errand, before the town's rising (a Code runs a Su too)
	var land := {"text": "◆ Claim land: 81 cells in reach still empty here", "sub": "click: the war table"}
	eq(String(NowLine.pick({"rise": rise_ok, "land": land, "acts": [su]})["kind"]), "land", "land before the rising: a Code runs a Su too")
	eq(String(NowLine.pick({"errand": "◇ ERRAND", "land": land})["kind"]), "errand", "the party's errand before land")
	var l := NowLine.pick({"land": land, "acts": [su], "daily": "★ TODAY"})
	eq([String(l["kind"]), String(l["text"])], ["land", "◆ Claim land: 81 cells in reach still empty here"], "land before the next act")
	eq(String(NowLine.pick({"land": {}, "acts": [su]})["kind"]), "act", "no land goal: the act")


func test_card_shows_three_rows() -> void:
	eq(HudV2.card_rows(false, false), ["dev", "season", "you"], "the tier, the season, you here")
	var all := HudV2.card_rows(true, false)
	check(all.has("omega") and all.has("hypo") and all.has("sides"), "open: the other numbers")
	check(not all.has("epi") and not all.has("door"), "the Inspector's numbers stay there")
	eq(HudV2.card_rows(true, true), ["dev"], "compact: the tier alone")


func test_four_keys_on_the_hud() -> void:
	var k := HudV2.key_hints()
	eq(k.size(), 4, "use, talk, map, menu")
	eq(k.map(func(x): return String(x[1])), ["use", "talk", "map", "menu"], "in that order")
	for x in k:
		check(String(x[0]) != "", "%s is bound" % x[1])


func test_menu_hub_is_short() -> void:
	var territory := ["resume", "games", "you", "pack", "levels", "journey", "report", "book", "opps", "notes", "controls", "guide",
		"tour", "inspect", "photo", "photos", "settings", "field", "front_door", "quit"]
	var hub := PauseMenu.hub_rows(territory)
	eq(hub, ["resume", "games", "@you", "field", "@help", "settings", "@exit"], "seven rows, three pages")
	eq(PauseMenu.page_rows("exit", territory), ["front_door", "quit"])
	var place := ["resume", "games", "leave", "controls", "settings", "front_door", "quit"]
	eq(PauseMenu.hub_rows(place), ["resume", "games", "controls", "settings", "@exit"], "a page of one is its row")
	eq(PauseMenu.page_rows("exit", place), ["leave", "front_door", "quit"])
	var paged := {}
	for g in PauseMenu.GROUPS:
		for r in PauseMenu.GROUPS[g][1]:
			check(PauseMenu.ROWS.has(r), "%s is a row" % r)
			check(not paged.has(r), "%s on one page only" % r)
			paged[r] = true
	for r in PauseMenu.KEYED:
		check(InputMap.has_action(String(PauseMenu.KEYED[r])), "%s opens by a real action" % r)


func test_menu_sub_line_leads_with_now() -> void:
	var s := PauseMenu.sub_line("▲ HoneyPot rises to a Town in 9 Su\nclick: stoke it", "HERE · su E")
	check(s.begins_with("NOW: ▲ HoneyPot rises to a Town in 9 Su · click: stoke it"), s)
	check(s.contains("HERE · su E") and s.ends_with("Esc resumes."), s)
	eq(PauseMenu.sub_line("", ""), "Esc resumes.", "nothing read: no goal claimed")
	var w := PauseMenu.sub_line("▲ HoneyPot rises", "", "Chapter 3 of 6 · A regular · next: Say something in a room")
	eq(w, "NOW: ▲ HoneyPot rises\nPATH: Chapter 3 of 6 · A regular · next: Say something in a room\nEsc resumes.", "the near goal, then the long one")
	eq(PauseMenu.sub_line("", "", "—"), "Esc resumes.", "an unread path claims nothing")


func test_controls_open_on_the_basics() -> void:
	var seen := {}
	for g in ControlsHelp.GROUPS:
		for id in g[1]:
			check(not seen.has(id), "%s in one group only" % id)
			seen[id] = true
	for a in ControlsHelp.ACTIONS:
		check(seen.has(a[0]), "%s has a group (none hidden by grouping)" % a[0])
	var basics := ControlsHelp.grouped(false)
	eq(basics.size(), 1, "F1 opens on one group")
	eq(String(basics[0][0]), "THE BASICS")
	check((basics[0][1] as Array).size() <= 12, "a dozen rows at most: %d" % (basics[0][1] as Array).size())
	var all := ControlsHelp.grouped(true)
	var n := 0
	for g in all:
		n += (g[1] as Array).size()
	eq(n, ControlsHelp.rows().size() - 1, "every key: all of them (the Click row folded into Mouse)")


func test_one_ticker_line_at_a_time() -> void:
	eq(HudV2.tick_hold(60.0, 0), 60.0, "alone: its whole time")
	eq(HudV2.tick_hold(60.0, 2), HudV2.TICK_SHARE, "another waiting: its share")
	eq(HudV2.tick_hold(3.0, 2), 3.0, "a short line keeps its own time")
	check(HudLayout.TICKER_ROWS <= 2, "one line, two rows when it wraps")


func test_front_door_small_row_is_three_buttons() -> void:
	var fd: Script = load("res://scripts/ui/front_door.gd")
	var more: Array = fd.get_script_constant_map()["MORE"]
	eq(more.size(), 5, "five reading panels under More")
	for m in more:
		check(String(m[1]) in ["void", "opps", "guide", "money", "look"], "%s opens a panel" % m[1])
