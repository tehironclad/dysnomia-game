extends TestCase
## WP 26.5: the Court's dance floor: the floor draws a run, and the dance for two (DanceNetRun) in lockstep, every strike
## judged at the moment it was pressed.


func _run(id: String, lag: int) -> Array:
	var runs := [DanceNetRun.new(id, 0, 7), DanceNetRun.new(id, 1, 7)]
	var wire: Array = []
	var last_at := [0, 0]
	var f := 0
	while f < 9000 and not (runs[0].finished and runs[1].finished):
		f += 1
		for i in 2:
			var r: DanceNetRun = runs[i]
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
				(runs[int(w[1])] as DanceNetRun).receive(w[2])
			else:
				keep.append(w)
		wire = keep
	return [runs[0], runs[1], f]


func test_two_dancers_one_song() -> void:
	var out := _run("d1", 6)
	var a: DanceNetRun = out[0]
	var b: DanceNetRun = out[1]
	check(a.finished and b.finished, "both ended (%d frames)" % out[2])
	eq(a.final_args, b.final_args, "the same end on both machines")
	check(int(a.final_args[2]) >= 0, "no drift")
	var c: Dictionary = a.sim.counts
	check(int(c.perfect) > a.sim.notes.size() * 3 / 4, "struck on time despite the lockstep's delay: %s" % str(c))
	eq(int(c.good), 0, "the demo's feet are right on the line: no GOODs")
	check(int(c.miss) > 0, "the notes it lets by are missed")
	check(int(a.final_args[3]) >= 2, "stars from the notes struck")
	print("     dance for two: %d frames, %d points, %s, final %s" % [out[2], a.sim.score(), str(c), str(a.final_args)])


func test_judged_at_the_press() -> void:
	var r := DanceNetRun.new("d2", 0, 5)
	var n: Dictionary = {}
	for x in r.sim.notes:
		if int(x.lane) == 0:
			n = x
			break
	# A key read at step k plays at step k and is judged at t_at(k − DELAY): pressed when the note was on the line, it is
	# PERFECT, though the step it plays at is DELAY later.
	var k := int(round((float(n.t) + DanceNetRun.LEAD_S) / DanceNetRun.DT)) + SsangLockstep.DELAY
	check(absf(DanceNetRun.t_at(k - SsangLockstep.DELAY) - float(n.t)) <= DanceNetRun.DT * 0.5, "the press time is the note's")
	eq(r.sim.strike(0, DanceNetRun.t_at(k - SsangLockstep.DELAY)), "perfect")
	check(DanceNetRun.t_at(k) - float(n.t) > BearDance.PERFECT, "judged at the play step it would not have been")


func test_lanes_are_split() -> void:
	eq(DanceNetRun.mask_of(0), 0b0011, "player 0: Juror 1 and Witness A")
	eq(DanceNetRun.mask_of(1), 0b1100, "player 1: Witness B and Juror 2")
	eq(DanceNetRun.mask_of(-1), 0)
	check(DanceNetRun.mask_of(1) < SsangLockstep.DIGITS.length(), "four lane bits are one lockstep digit")
	eq(DanceNetRun.stars_of({"perfect": 9, "good": 0, "miss": 1}, 10), 3)
	eq(DanceNetRun.stars_of({"perfect": 4, "good": 0, "miss": 6}, 10), 0)
	eq(DanceNetRun.seed_of("x"), DanceNetRun.seed_of("x"), "one song a match")


func test_finals_shared() -> void:
	var rec := {"id": "d3", "game": "dance2", "players": ["0x" + "1".repeat(40), "0x" + "2".repeat(40)], "names": ["a", "b"],
		"stake": "", "room": "0x" + "3".repeat(40), "door": "void", "created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	nm.apply({"seq": 1, "by": 0, "op": "final", "a": [48600, 7300, 777, 3], "t": 2000})
	check(not nm.over())
	nm.apply({"seq": 2, "by": 1, "op": "final", "a": [48600, 7300, 777, 3], "t": 2100})
	check(nm.over() and nm.m["push"], "together: no winner between them")
	eq(nm.m["dance_points"], 48600)
	check(String(nm.m["events"][-1]).contains("48,600 points"), nm.m["events"][-1])
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "final", "a": [48600, 7300, 777, 3], "t": 2000})
	nm2.apply({"seq": 2, "by": 1, "op": "final", "a": [48500, 7300, 777, 3], "t": 2000})
	check(nm2.m.get("no_result", false), "the machines disagree: no result")
	var book := InviteBook.new()
	check(bool(book.create("i1", rec["players"][0], "a", rec["players"][1], "b", "dance2", "", rec["room"], "void", 0)["ok"]), "danced in the Void")
	check("dance2" in NetSsang.GAMES and "dance2" in NetSsang.FEATURES, "its keys go through the relay")
	check(NetEvents.format({"k": "result", "game": "dance2", "w": rec["players"][0], "w2": rec["players"][1]}, {}).contains("danced for the Court together"))


func test_the_floor_draws_a_run() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var court := AuncientCourt.new()
	court.position = Vector3(-7.6, 0.4, -8.4)
	court.scale = Vector3.ONE * 1.3
	root.add_child(court)
	court.build(true)
	var fl := CourtFloor.new()
	court.add_child(fl)
	fl.build(court)
	check(absf(fl.floor_y * 1.3 + 0.4) < 0.001, "the floor at the platform's level")
	check(absf(fl.stand(0, 1).y) < 0.01, "a dancer stands on the platform")
	check(Vector2(fl.stand(0, 1).x, fl.stand(0, 1).z).length() < 9.0, "inside the platform's rim")
	var sim := BearDance.new(5, 11)
	var now := float(sim.notes[3].t) - 0.5
	fl.show_run(sim, now, "PERFECT", [0, 1])
	var on := 0
	for x in sim.notes:
		if String(x.judged) == "" and float(x.t) - now <= CourtFloor.LOOK_S and float(x.t) - now >= -0.25:
			on += 1
	eq(fl.get("_notes").multimesh.visible_instance_count, mini(on, CourtFloor.MAX_NOTES), "every note on its way is drawn")
	check(CourtFloor.note_z(0.0) == CourtFloor.LINE_Z and CourtFloor.note_z(CourtFloor.LOOK_S) == CourtFloor.HEAD_Z, "notes run from the dais to the line")
	fl.strike(1, "perfect")
	check(float(court.get("_pulse")[BearDance.LANES[1]]) > 0.9, "a hit makes its bear bob")
	fl.strike(2, "")
	check(float(court.get("_pulse")[BearDance.LANES[2]]) == 0.0, "an empty strike does not")
	fl.clear()
	eq(fl.get("_notes").multimesh.visible_instance_count, 0)
	root.free()
