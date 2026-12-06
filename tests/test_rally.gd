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
