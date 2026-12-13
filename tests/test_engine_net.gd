extends TestCase
## WP 26.3b: the engine house for two: one EngineSim, the driver's and the stoker's controls in lockstep.


func _run(id: String, lag: int) -> Array:
	var runs := [EngineNetRun.new(id, 0, 3), EngineNetRun.new(id, 1, 3)]
	var wire: Array = []
	var last_at := [0, 0]
	var f := 0
	while f < 8000 and not (runs[0].finished and runs[1].finished):
		f += 1
		for i in 2:
			var r: EngineNetRun = runs[i]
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
				(runs[int(w[1])] as EngineNetRun).receive(w[2])
			else:
				keep.append(w)
		wire = keep
	return [runs[0], runs[1], f]


func test_two_hands_one_run() -> void:
	var out := _run("e1", 6)
	var a: EngineNetRun = out[0]
	var b: EngineNetRun = out[1]
	check(a.finished and b.finished, "both ended (%d frames)" % out[2])
	eq(a.final_args, b.final_args, "the same end on both machines")
	check(int(a.final_args[2]) >= 0, "no drift")
	eq(a.sim.t, EngineSim.TICKS, "the run's 60 seconds, at a step every %d" % EngineNetRun.SUB)
	check(a.sim.score() > EngineSim.WORK_GOAL / 4, "two steady hands make work: %d μJ" % a.sim.score())
	print("     engine for two: %d frames, %s mJ, %d stars, final %s" % [out[2], TokenFormat.group(str(a.sim.score_mj())), a.sim.stars(), str(a.final_args)])


func test_roles() -> void:
	check(EngineNetRun.allowed(0, "T") and not EngineNetRun.allowed(0, "I"), "the driver works the throttle only")
	check(EngineNetRun.allowed(1, "B") and not EngineNetRun.allowed(1, "t"), "the stoker the inflow and the bypass")
	var e := EngineSim.new(0, 1)
	e.free_ledger = true
	for i in 120:
		e.apply("T" if i % 2 else "t")
	eq(e.ledger.size(), 120, "a run for two has no ledger limit")


func test_finals_shared() -> void:
	var rec := {"id": "e2", "game": "engine2", "players": ["0x" + "1".repeat(40), "0x" + "2".repeat(40)], "names": ["a", "b"],
		"stake": "", "room": "0x" + "3".repeat(40), "door": "", "created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	nm.apply({"seq": 1, "by": 0, "op": "final", "a": [5200, 3600, 777, 2], "t": 2000})
	check(not nm.over())
	nm.apply({"seq": 2, "by": 1, "op": "final", "a": [5200, 3600, 777, 2], "t": 2100})
	check(nm.over() and nm.m["push"], "together: no winner between them")
	eq(nm.m["engine_mj"], 5200)
	check(String(nm.m["events"][-1]).contains("5,200 mJ"), nm.m["events"][-1])
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "final", "a": [5200, 3600, 777, 2], "t": 2000})
	nm2.apply({"seq": 2, "by": 1, "op": "final", "a": [5100, 3600, 777, 2], "t": 2000})
	check(nm2.m.get("no_result", false), "the machines disagree: no result")
	var book := InviteBook.new()
	check(bool(book.create("i1", rec["players"][0], "a", rec["players"][1], "b", "engine2", "", rec["room"], "", 0)["ok"]), "played in the territory itself")
