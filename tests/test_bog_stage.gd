extends TestCase
## WP 26.6: the bog's Sun station staged: the combined case's run on a pond of the lake's chips, STOCK and SPRAY as levers.


func test_counts_and_levers() -> void:
	eq(BogStage.count_of(0, 0.0), 0)
	eq(BogStage.count_of(0, BogStage.SCALE[0]), BogStage.MAX[0], "a full level fills its ring")
	eq(BogStage.count_of(1, 99.0), BogStage.MAX[1], "never past the ring")
	check(BogStage.count_of(1, 0.64) > 0 and BogStage.count_of(1, 0.64) < BogStage.MAX[1], "the balance: some herbivores")
	eq(BogStage.lever_angle(BogCase.PERIODS, float(BogCase.PERIODS[0])), -BogStage.SWING * 0.5, "the list's first: one end")
	eq(BogStage.lever_angle(BogCase.PERIODS, float(BogCase.PERIODS[-1])), BogStage.SWING * 0.5, "its last: the other")
	check(BogStage.lever_angle(BogCase.THRESHOLDS, 0.6) > BogStage.lever_angle(BogCase.THRESHOLDS, 0.5), "a higher threshold, further over")


func test_levels_follow_the_run() -> void:
	var run := BogCase.run(BogCase.HERS)
	for g in run["gplot"]:
		var y := BogStage.level_at(run["samples"], float(g["t"]))
		for j in 3:
			check(absf(float(y[j]) - float(g["y"][j])) < 1e-9, "the stage's levels are the GPLOT's at %.2f" % float(g["t"]))
	eq(BogStage.level_at([], 0.5), [0.0, 0.0, 0.0], "no run, no chips")


func test_the_stage_plays_a_run() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var st := BogStage.new()
	root.add_child(st)
	var slope := func(x, _z): return 0.05 * float(x)
	st.build(Vector3(60, 3, 0), Vector3.ZERO, Vector3(60, 3, 3.4), slope, StandardMaterial3D.new())
	check(Vector2(st.pond_at.x, st.pond_at.z).length() < 60.0, "the pond stands before the Sun, toward the Core")
	check(st.pond_at.y >= 0.05 * (st.pond_at.x + BogStage.POND_R) - 1e-6, "the water at the highest ground under it")
	var run := BogCase.run(BogCase.HERS)
	st.show_run(run, 0.0)
	st.show_run(run, 1.0)
	eq(st.get("_seen_events"), (run["events"] as Array).size(), "every event of the year met on the water")
	check((st.get("_ripples") as Array).size() == int(run["measures"]["STOCK"]), "a ripple a STOCK")
	check(float(st.get("_mist_t")) > 0.0 or int(run["measures"]["SPRAY"]) == 0, "a SPRAY's mist")
	st.show_run(BogCase.run({"period": 0.0, "threshold": 0.0}), 0.2)
	eq(st.get("_seen_events"), 0, "a new run starts its events again")
	st.show_levers({"period": 0.5, "threshold": 0.0}, 1)
	var lv: Dictionary = st.get("_levers")[1]
	check(String((lv["label"] as Label3D).text).begins_with("▸ SPRAY") and String(lv["label"].text).contains("off"), lv["label"].text)
	root.free()


func test_console_draws_part_of_the_year() -> void:
	var run := BogCase.run(BogCase.HERS)
	var half := BogConsole.trace_image(run, 0.5)
	var full := BogConsole.trace_image(run, 1.0)
	check(half.get_data() != full.get_data(), "half a year draws less of the trace")
	eq(BogConsole.trace_image(run).get_data(), full.get_data(), "the whole year by default")
	var p := BogCasePanel.new()
	eq(p.run_ticks, BogCasePanel.RUN_TICKS, "the panel's own pace unless staged")
	p.free()
	check(BogStagePlay.RUN_TICKS_STAGED > BogCasePanel.RUN_TICKS, "the stage slows the year to watch it")
