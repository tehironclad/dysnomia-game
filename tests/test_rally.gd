extends TestCase
## Regolith Rally (RallyPlan, LEARNINGS §61): the course is the territory's own, clockwise from the arch; times are yours.


func test_course() -> void:
	var start := Vector2(0, 75)  # south of the Core, past the pad
	var places := [{"name": "Affection Fair", "at": Vector2(-180, 120)}, {"name": "Swap Hall", "at": Vector2(150, -60)},
		{"name": "skyline landmark", "at": Vector2(30, -260)}, {"name": "the Core's own", "at": Vector2(10, 10)}]
	var c := RallyPlan.course(start, places)
	eq(String(c[c.size() - 1]["name"]), "FINISH", "home through the arch")
	eq(c[c.size() - 1]["at"], start)
	var names: Array = c.map(func(p): return String(p["name"]))
	for q in ["NORTH LAND", "EAST LAND", "SOUTH LAND", "WEST LAND", "AFFECTION FAIR", "SWAP HALL", "SKYLINE LANDMARK"]:
		check(names.has(q), "through " + q)
	check(not names.has("THE CORE'S OWN"), "the Core's own places are not on it")
	# Clockwise from the arch: bearings never step back.
	var a0 := RallyPlan._bearing(start)
	var last := -1.0
	for p in c.slice(0, c.size() - 1):
		var b := fposmod(RallyPlan._bearing(p["at"]) - a0, 360.0)
		check(b >= last, "clockwise: %s" % p["name"])
		last = b
	var lim := 362.0 - RallyPlan.BORDER_KEEP
	for p in c:
		check(absf((p["at"] as Vector2).x) <= lim and absf((p["at"] as Vector2).y) <= lim, "inside the border")
	check(RallyPlan.length_m(start, c) > 1000.0, "a real drive (%.0f m)" % RallyPlan.length_m(start, c))
	eq(RallyPlan.course(start, places), c, "the same course for everyone")


func test_times() -> void:
	eq(RallyPlan.time_text(83456), "1:23.45")
	eq(RallyPlan.time_text(-1), "—")
	var was := RallyPlan.path
	RallyPlan.path = "user://test_rally.cfg"
	if FileAccess.file_exists(RallyPlan.path):
		DirAccess.remove_absolute(RallyPlan.path)
	eq(RallyPlan.best("0xAB", "rover"), -1, "none yet")
	check(RallyPlan.record("0xab", "rover", 90000), "a first time is a best")
	check(not RallyPlan.record("0xAB", "rover", 95000), "slower is not")
	check(RallyPlan.record("0xab", "rover", 80000), "faster is")
	eq(RallyPlan.best("0xab", "rover"), 80000)
	eq(RallyPlan.best("0xab", "hopper"), -1, "each vehicle its own")
	DirAccess.remove_absolute(RallyPlan.path)
	RallyPlan.path = was


func test_place_checkpoints_stand_outside() -> void:
	# A big place near the Core (the fair): its checkpoint stands outside its footprint, on the far side.
	var c := RallyPlan.course(Vector2(0, 76), [{"name": "Affection Fair", "at": Vector2(-32, 112), "r": 85.0}])
	var fair: Array = c.filter(func(p): return String(p["name"]) == "AFFECTION FAIR")
	eq(fair.size(), 1, "the fair is on the course")
	check((fair[0]["at"] as Vector2).distance_to(Vector2(-32, 112)) >= 85.0, "outside its footprint")


func test_ghost_samples() -> void:
	var s := PackedFloat32Array()
	check(RallyGhost.push(s, 0.0, Vector3(0, 1, 0), 0.0, 0.0, 0.0), "the first sample always")
	check(not RallyGhost.push(s, 50.0, Vector3(5, 1, 0), 0.0, 0.0, 0.0), "not within a tenth of a second")
	check(RallyGhost.push(s, 100.0, Vector3(10, 1, 0), PI * 0.5, 0.1, 0.0), "a tenth later")
	check(RallyGhost.push(s, 300.0, Vector3(10, 1, 20), PI * 0.5, 0.0, 0.0), "")
	eq(s.size(), RallyGhost.STRIDE * 3)
	var a := RallyGhost.sample(s, 50.0)
	check((a.at as Vector3).is_equal_approx(Vector3(5, 1, 0)), "halfway between its samples: %s" % str(a.at))
	check(absf(float(a.yaw) - PI * 0.25) < 0.001, "its heading too")
	check(not bool(a.done), "still driving")
	var b := RallyGhost.sample(s, 200.0)
	check((b.at as Vector3).is_equal_approx(Vector3(10, 1, 10)), "%s" % str(b.at))
	check((RallyGhost.sample(s, -10.0).at as Vector3).is_equal_approx(Vector3(0, 1, 0)), "waits at the start before the clock")
	var end := RallyGhost.sample(s, 999.0)
	check(bool(end.done) and (end.at as Vector3).is_equal_approx(Vector3(10, 1, 20)), "home: done at the finish")
	eq(RallyGhost.sample(PackedFloat32Array(), 10.0), {}, "no ghost, nothing")


func test_ghost_splits_and_course() -> void:
	eq(RallyGhost.split_text(61230, [60000, 120000], 0), "+1.23", "behind")
	eq(RallyGhost.split_text(118770, [60000, 120000], 1), "−1.23", "ahead")
	eq(RallyGhost.split_text(60000, [60000], 0), "±0.00")
	eq(RallyGhost.split_text(60000, [], 0), "", "no ghost, no split")
	var c1 := [{"name": "A", "at": Vector2(0, -200)}, {"name": "FINISH", "at": Vector2(0, 76)}]
	var c2 := [{"name": "A", "at": Vector2(0, -210)}, {"name": "FINISH", "at": Vector2(0, 76)}]
	eq(RallyGhost.course_key(c1), RallyGhost.course_key(c1.duplicate(true)), "the same course, the same key")
	check(RallyGhost.course_key(c1) != RallyGhost.course_key(c2), "another course, another key")
	check(RallyGhost.keeps(false, {}, 90000), "the first run on a course is kept")
	check(not RallyGhost.keeps(false, {"ms": 80000}, 90000), "a slower run is not")
	check(RallyGhost.keeps(true, {"ms": 80000}, 70000), "a new best is")


func test_ghost_kept() -> void:
	var was := RallyGhost.dir
	RallyGhost.dir = "user://test_rally_ghost"
	var s := PackedFloat32Array()
	for i in 20:
		RallyGhost.push(s, i * 100.0, Vector3(i, 0, 0), 0.0, 0.0, 0.0)
	check(RallyGhost.save_ghost("0xAB", "rover", "k1", 1900, [900, 1900], s), "kept")
	var g := RallyGhost.load_ghost("0xab", "rover", "k1")
	eq(int(g.get("ms", -1)), 1900)
	eq(g.get("splits"), [900, 1900])
	eq((g.samples as PackedFloat32Array).size(), s.size())
	eq(RallyGhost.load_ghost("0xab", "rover", "k2"), {}, "not on another course")
	eq(RallyGhost.load_ghost("0xab", "hopper", "k1"), {}, "each vehicle its own")
	DirAccess.remove_absolute(RallyGhost._file("0xab", "rover"))
	DirAccess.remove_absolute(RallyGhost.dir)
	RallyGhost.dir = was
