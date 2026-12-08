extends TestCase
## Her combined case at the Bog (WP 17.9): BogCase runs her Cedar Bog Lake on the real Gasp4 with a time event (STOCK,
## your DT) and a state event (SPRAY, your threshold, KROSS bisection), reads her COLCT/TIMST measures and GPLOT.


func test_her_case_is_her_proofs() -> void:
	eq(float(BogCase.HERS["period"]), 0.10)
	eq(float(BogCase.HERS["threshold"]), 0.60)
	eq(BogCase.STOCK_ADD, 0.30)
	eq(BogCase.SPRAY_PLANTS, 0.90)
	eq(BogCase.SPRAY_HERBS, 0.85)
	eq(BogCase.KROSS_TOL, 0.01)
	eq(BogCase.HORIZON, 1.0, "one year, her GPLOT's TNOW axis")
	check(BogCase.is_hers({"period": 0.1, "threshold": 0.6}))
	check(not BogCase.is_hers({"period": 0.1, "threshold": 0.7}))
	check(BogCase.PERIODS.has(0.10) and BogCase.THRESHOLDS.has(0.60), "her values are on the knobs")
	# the same run as Gasp4's own her_events over the year
	var ev := Gasp4.her_events()
	var g := Gasp4.run({"t1": 1.0, "every": ev["every"], "when": ev["when"]})
	var r := BogCase.run(BogCase.HERS)
	eq(r["events"].size(), g["events"].size())
	for j in 5:
		check(absf(float(r["measures"]["end"][j]) - float(g["y"][j])) < 1e-12, "level %d ends as Gasp4's" % j)


func test_her_case_counts() -> void:
	var m: Dictionary = BogCase.run(BogCase.HERS)["measures"]
	eq(int(m["STOCK"]), 10, "STOCK every 0.10 yr: ten in the year, as her panel 9 shows")
	check(int(m["SPRAY"]) > 0)
	eq(int(m["KROSS"]), int(m["SPRAY"]), "each located crossing fired")
	check(int(m["BISECT"]) > int(m["SPRAY"]), "KROSS bisects to find each")
	check(int(m["RKF45_STEPS"]) > 10)
	eq(int(m["GPLOT_PTS"]), 25)


func test_spray_fires_at_the_threshold() -> void:
	for th in [0.6, 0.7]:
		var r := BogCase.run({"period": 0.0, "threshold": th})
		for e in r["events"]:
			eq(String(e["name"]), "SPRAY")
			var before := float(e["y"][1]) / BogCase.SPRAY_HERBS
			check(absf(before - th) < BogCase.KROSS_TOL, "crossed at %.4f for %.2f" % [before, th])


func test_no_events_is_the_bare_model() -> void:
	var r := BogCase.run({"period": 0.0, "threshold": 0.0})
	var g := Gasp4.run({"t1": 1.0})
	eq(r["events"].size(), 0)
	eq(int(r["measures"]["STOCK"]) + int(r["measures"]["SPRAY"]), 0)
	for j in 5:
		check(absf(float(r["measures"]["end"][j]) - float(g["y"][j])) < 1e-12)
	eq(BogCase.label({"period": 0.0, "threshold": 0.0}), "no STOCK · no SPRAY")
	eq(BogCase.label(BogCase.HERS), "STOCK every 0.10 yr · SPRAY at herbivores ↑ 0.60")


func test_measures_are_consistent() -> void:
	var r := BogCase.run({"period": 0.2, "threshold": 0.7})
	var m: Dictionary = r["measures"]
	for j in 3:
		check(float(m["min"][j]) <= float(m["mean"][j]) and float(m["mean"][j]) <= float(m["max"][j]), "mean inside [min, max] (%d)" % j)
	check(float(m["in_band"]) >= 0.0 and float(m["in_band"]) <= 1.0)
	eq(int(r["score"]), maxi(0, int(round(1000.0 * float(m["in_band"]))) - BogCase.SPRAY_COST * int(m["SPRAY"])))
	# the trace: 25 points, DTPLT apart, from TNOW 0 to the horizon
	var gp: Array = r["gplot"]
	eq(gp.size(), 25)
	for i in gp.size():
		check(absf(float(gp[i]["t"]) - i / 24.0) < 1e-12)
	eq((gp[0]["y"] as Array).slice(0, 3), [15.0, 0.8, 0.4], "her start")


func test_time_in_band() -> void:
	check(absf(BogCase._time_in(0.6, 0.6, 0.1) - 0.1) < 1e-12, "inside the whole step")
	eq(BogCase._time_in(0.9, 0.9, 0.1), 0.0)
	check(absf(BogCase._time_in(0.44, 0.64, 1.0) - 0.5) < 1e-9, "half of a rise from 0.44 to 0.64")
	check(absf(BogCase._time_in(0.84, 0.44, 1.0) - 0.5) < 1e-9, "a fall right through the band")


func test_revising_can_beat_her_case_and_runs_repeat() -> void:
	var hers := int(BogCase.run(BogCase.HERS)["score"])
	var better := int(BogCase.run({"period": 0.10, "threshold": 0.70})["score"])
	check(better > hers, "a higher threshold holds her balance longer (%d > %d)" % [better, hers])
	eq(BogCase.run({"period": 0.15, "threshold": 0.65})["score"], BogCase.run({"period": 0.15, "threshold": 0.65})["score"], "deterministic")


func test_knob_steps() -> void:
	eq(BogCase.step(BogCase.PERIODS, 0.10, 1), 0.15)
	eq(BogCase.step(BogCase.PERIODS, 0.10, -1), 0.05)
	eq(BogCase.step(BogCase.PERIODS, 0.0, -1), 0.0, "clamped at off")
	eq(BogCase.step(BogCase.THRESHOLDS, 1.0, 1), 1.0, "clamped at the top")


func test_console_screen_draws_her_trace() -> void:
	var img := BogConsole.trace_image(BogCase.run(BogCase.HERS))
	eq(img.get_size(), BogConsole.SCREEN_PX)
	var lit := 0
	for x in range(0, img.get_width(), 4):
		for y in range(0, img.get_height(), 2):
			if img.get_pixel(x, y).g > 0.4 or img.get_pixel(x, y).r > 0.4:
				lit += 1
	check(lit > 50, "the trace is drawn (%d lit)" % lit)
