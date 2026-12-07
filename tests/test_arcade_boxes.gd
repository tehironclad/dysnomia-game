extends TestCase
## Arcade boxes (2026-12-05): similar games share a cabinet and are picked in its menu. Every catalogue entry stands in
## exactly one cabinet of the hall; a box swaps its game (screen, bezel, entry) on select; today's game is found inside.

func test_every_game_in_one_cabinet() -> void:
	var want := {}
	for e in ArcadeCatalog.games() + ArcadeCatalog.basins() + ArcadeCatalog.site() + ArcadeCatalog.studio():
		want[e["id"]] = 0
	for cab in ArcadeCatalog.hall():
		for g in ArcadeCatalog.games_of(cab):
			check(want.has(g["id"]), "%s is a catalogue entry" % g["id"])
			want[g["id"]] = int(want.get(g["id"], 0)) + 1
	for id in want:
		eq(want[id], 1, "%s stands in exactly one cabinet" % id)
	check(ArcadeCatalog.hall().size() <= 10, "the hall is a handful of cabinets, not forty (%d)" % ArcadeCatalog.hall().size())


func test_boxes_hold_like_games() -> void:
	for b in ArcadeCatalog.game_boxes():
		eq(b["kind"], "box")
		check((b["games"] as Array).size() >= 2, "%s holds several games" % b["id"])
		for g in b["games"]:
			eq(g["kind"], "game", "%s: a game box holds games" % b["id"])
	var cards := ArcadeCatalog.game_boxes().filter(func(b): return b["id"] == "box_cards")
	eq((cards[0]["games"] as Array).map(func(g): return g["id"]), ["bars_duel", "folklore_duel", "atlas_duel"])
	for e in ArcadeCatalog.pub():
		for g in ArcadeCatalog.games_of(e):
			check(g["playable"] and g["kind"] == "game", "the pub stands paid games only: %s" % g["id"])


func test_a_box_cabinet_swaps_its_game() -> void:
	var box: Dictionary = ArcadeCatalog.game_boxes()[0]
	var c := ArcadeCabinet.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(c)
	c.setup(box, Color("#7fe9ff"))
	eq(c.marquee_title(), String(box["title"]), "the marquee says the box")
	eq(c.entry["id"], box["games"][0]["id"], "it opens on the first game")
	check(c.game != null and c.playable(), "the first game runs on the screen")
	var first: Node = c.game
	c.select(1)
	eq(c.pick, 1)
	eq(c.entry["id"], box["games"][1]["id"], "the pick is the entry now")
	check(c.game != null and c.game != first, "a new game on the screen")
	c.select(-1)
	eq(c.pick, (box["games"] as Array).size() - 1, "picks wrap round")
	check(c.near_text().contains("games"), c.near_text())
	var ti := c.today_index()
	check(ti == -1 or String(c.games()[ti]["id"]) == DailyChallenge.game_for(DailyChallenge.day_of(int(Time.get_unix_time_from_system()))), "today's game, if it is here")
	c.queue_free()


func test_a_site_box_shows_covers() -> void:
	var box: Dictionary = ArcadeCatalog.hall().filter(func(b): return b["id"] == "box_site")[0]
	var c := ArcadeCabinet.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(c)
	c.setup(box, Color("#ffd36b"))
	check(c.game == null and not c.playable(), "a site page takes no credits")
	eq(c.entry["kind"], "site")
	c.select(2)
	eq(c.entry["id"], box["games"][2]["id"])
	check(String(c.entry["url"]).begins_with(ArcadeCatalog.SITE_BASE + "/"), "a constant site URL")
	check(c.near_text().contains("on the site"), c.near_text())
	c.queue_free()
