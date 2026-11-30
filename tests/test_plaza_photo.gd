extends TestCase
## Plaza visitors' weighing and picking (pure), photo mode's names and controls.


func test_weights_follow_activity() -> void:
	var keys := ["hall", "arcade", "fair", "pad"]
	var quiet := PlazaLife.weigh(keys, [], 0, {})
	for k in keys:
		near(float(quiet[k]), PlazaLife.BASE_W, 1e-9, "an even wander with no activity")
	var busy := PlazaLife.weigh(keys, [{"place": "arcade", "room": "0xabc"}, {"place": "arcade", "room": "0xabc"}, {"place": "nowhere"}], 5, {"fair": 2})
	near(float(busy["arcade"]), PlazaLife.BASE_W + 2.0 * PlazaLife.EVENT_W, 1e-9, "two walked into the arcade")
	near(float(busy["hall"]), PlazaLife.BASE_W + PlazaLife.LINES_W * 3.0, 1e-9, "lines in the room, capped")
	near(float(busy["fair"]), PlazaLife.BASE_W + 2.0 * PlazaLife.PLAYER_W, 1e-9, "two players at the fair")
	near(float(busy["pad"]), PlazaLife.BASE_W, 1e-9, "nothing at the pad")


func test_pick_is_weighted_and_moves_on() -> void:
	var w := {"hall": 1.0, "arcade": 9.0}
	eq(PlazaLife.pick(w, "hall", 0.0), "arcade", "from the hall the only other place")
	eq(PlazaLife.pick(w, "arcade", 0.99), "hall", "from the arcade the only other place")
	var w3 := {"a": 1.0, "b": 1.0, "c": 8.0}
	var counts := {"a": 0, "b": 0, "c": 0}
	for i in 100:
		counts[PlazaLife.pick(w3, "a", float(i) / 100.0)] += 1
	eq(counts["a"], 0, "never the place you stand at")
	check(counts["c"] > counts["b"] * 3, "the heavy place wins: %s" % str(counts))
	eq(PlazaLife.pick({"only": 1.0}, "only", 0.5), "only", "nowhere else to go")


func test_photo_names_and_controls() -> void:
	eq(PhotoMode.slug("Illinois Coin QING"), "illinois-coin-qing")
	eq(PhotoMode.slug("  ✨ Éclair  "), "clair")
	eq(PhotoMode.slug(""), "dysnomia")
	check(InputMap.has_action("photo_mode"), "F10 is bound")
	var c := PhotoMode.controls()
	check(c.size() >= 8, "every control named")
	check(PauseMenu.ROWS.has("photo") and PauseMenu.ROWS.has("you") and PauseMenu.ROWS.has("photos"), "the menu offers them")
