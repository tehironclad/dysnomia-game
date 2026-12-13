extends TestCase
## WP 26.4: the MONIAC on the Void's deck: the machine draws a run (water in her chambers, the valve wheels), and the run
## for two (MoniacNetRun) in lockstep: one puzzle, two players' valves.


func _run(id: String, lag: int) -> Array:
	var runs := [MoniacNetRun.new(id, 0), MoniacNetRun.new(id, 1)]
	var wire: Array = []
	var last_at := [0, 0]
	var f := 0
	while f < 9000 and not (runs[0].finished and runs[1].finished):
		f += 1
		for i in 2:
			var r: MoniacNetRun = runs[i]
			var to := 1 - i
			r.tick(1.0 / 60.0, r.demo_code, func(body):
				var b: Dictionary = body.duplicate()
				b["match"] = id
				b["by"] = i
				last_at[to] = maxi(int(last_at[to]), f + lag)
				wire.append([last_at[to], to, b]))
		var keep: Array = []
		for w in wire:
			if int(w[0]) <= f:
				(runs[int(w[1])] as MoniacNetRun).receive(w[2])
			else:
				keep.append(w)
		wire = keep
	return [runs[0], runs[1], f]


func test_two_hands_one_economy() -> void:
	var out := _run("m1", 6)
	var a: MoniacNetRun = out[0]
	var b: MoniacNetRun = out[1]
	check(a.finished and b.finished, "both ended (%d frames)" % out[2])
	eq(a.final_args, b.final_args, "the same end on both machines")
	check(int(a.final_args[2]) >= 0, "no drift")
	eq(a.sim.t, MoniacPuzzle.TICKS, "the run's 120 seconds, at a step every %d" % MoniacNetRun.SUB)
	check(a.sim.held > 200, "two steady hands hold the balance: %d s" % (a.sim.held / 10))
	print("     MONIAC for two: %d frames, held %d s, final %s" % [out[2], a.sim.held / 10, str(a.final_args)])


func test_roles() -> void:
	check(MoniacNetRun.allowed(0, MoniacNetRun.code_of(0, 1)) and MoniacNetRun.allowed(0, MoniacNetRun.code_of(1, -1)), "player 0: savings and tax")
	check(not MoniacNetRun.allowed(0, MoniacNetRun.code_of(2, 1)), "not the interest throttle")
	check(MoniacNetRun.allowed(1, MoniacNetRun.code_of(3, -1)) and not MoniacNetRun.allowed(1, MoniacNetRun.code_of(0, 1)), "player 1: interest and spending")
	check(not MoniacNetRun.allowed(0, 0) and not MoniacNetRun.allowed(1, 9), "no turn, or a code out of range, turns nothing")
	for i in 4:
		for d in [1, -1]:
			var c := MoniacNetRun.code_of(i, d)
			check(c >= 1 and c <= 8 and c < SsangLockstep.DIGITS.length(), "a code is one lockstep digit")
			eq(MoniacNetRun.valve_of(c), i)
	eq(MoniacNetRun.stars_of(600), 3)
	eq(MoniacNetRun.stars_of(399), 1)


func test_quantised_is_repeatable() -> void:
	var p := MoniacPuzzle.new(42)
	var q := MoniacPuzzle.new(42)
	p.quantised = true
	q.quantised = true
	for i in 500:
		if i == 30:
			p.turn(0, -1)
			q.turn(0, -1)
		p.step()
		q.step()
	eq(p.state_hash(), q.state_hash(), "the same turns, the same water")
	q.turn(2, 1)
	check(p.state_hash() != q.state_hash(), "a valve changes the state number")
	var full := MoniacPuzzle.new(1)
	full.turn(1, 99)
	eq(full.valve[1], 5 + 1, "a turn is one notch")
	for i in 30:
		full.turn(1, 1)
	eq(full.valve[1], int(MoniacPuzzle.VALVES[1][1]), "never past the top")


func test_finals_shared() -> void:
	var rec := {"id": "m2", "game": "moniac2", "players": ["0x" + "1".repeat(40), "0x" + "2".repeat(40)], "names": ["a", "b"],
		"stake": "", "room": "0x" + "3".repeat(40), "door": "void", "created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	nm.apply({"seq": 1, "by": 0, "op": "final", "a": [6400, 7200, 777, 3], "t": 2000})
	check(not nm.over())
	nm.apply({"seq": 2, "by": 1, "op": "final", "a": [6400, 7200, 777, 3], "t": 2100})
	check(nm.over() and nm.m["push"], "together: no winner between them")
	eq(nm.m["moniac_score"], 6400)
	check(String(nm.m["events"][-1]).contains("64 s"), nm.m["events"][-1])
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "final", "a": [6400, 7200, 777, 3], "t": 2000})
	nm2.apply({"seq": 2, "by": 1, "op": "final", "a": [6300, 7200, 777, 3], "t": 2000})
	check(nm2.m.get("no_result", false), "the machines disagree: no result")
	var book := InviteBook.new()
	check(bool(book.create("i1", rec["players"][0], "a", rec["players"][1], "b", "moniac2", "", rec["room"], "void", 0)["ok"]), "played on the Void's deck")
	check("moniac2" in NetSsang.GAMES and "moniac2" in NetSsang.FEATURES, "its keys go through the relay")
	eq(NetEvents.format({"k": "result", "game": "moniac2", "w": rec["players"][0], "w2": rec["players"][1]}, {}).contains("MONIAC together"), true)


func test_the_deck_draws_a_run() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var m := AntikytheraMachine.new()
	root.add_child(m)
	m.build()
	eq(m.valve_nodes.size(), 4, "four valve wheels on the deck")
	var sim := MoniacPuzzle.new(3)
	sim.valve = MoniacPuzzle.SOLUTION.duplicate()
	for i in 300:
		sim.step()
	m.show_moniac(sim.lv, sim.valve, 2, [2, 3])
	m._process(10.0)
	var fy: MeshInstance3D = m.fills[AntikytheraMachine.CHAMBER_PART["Y"]]
	check(absf(fy.scale.y - clampf(float(sim.lv["Y"]) / 600.0 * 2.0, 0.001, float(m.heights[1]) * 0.99)) < 0.01, "Y's glass holds its water")
	check(String(m.valve_nodes[2]["label"].text).begins_with("INTEREST 3"), m.valve_nodes[2]["label"].text)
	check(String(m.valve_nodes[0]["label"].text).contains("theirs"), "the other player's wheel says so")
	m.clear_moniac()
	check(m.moniac.is_empty(), "the crank's readings again")
	var v := m.deck_view()
	check(v.origin.y < AntikytheraMachine.WHEEL_Y and v.origin.z > AntikytheraMachine.DECK_R * 0.6, "the camera at the deck's front, under the gear plates")
	root.free()
