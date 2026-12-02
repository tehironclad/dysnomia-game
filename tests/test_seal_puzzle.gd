extends TestCase
## The seal, pick 3 of 9 (Phase 9 WP 9.4): seeded per place, solvable from its inscription, the wrong
## three jam it, and nothing about it claims to be chain data.


func test_seeded_per_place() -> void:
	var a := SealPuzzle.for_place("void")
	eq(a, SealPuzzle.for_place("void"), "the same place, the same seal")
	var counts: Array = a["counts"].duplicate()
	counts.sort()
	eq(counts, [1, 2, 3, 4, 5, 6, 7, 8, 9], "nine symbols, one of each count")
	var differs := false
	for id in ["arcade", "pub", "qing:0xabc", "plaza"]:
		if SealPuzzle.for_place(id)["counts"] != a["counts"]:
			differs = true
	check(differs, "other places lay their seals out differently")


func test_every_riddle_has_one_answer() -> void:
	for r in SealPuzzle.RIDDLES:
		eq(r["counts"].size(), 3, r["text"])
		for k in r["counts"]:
			check(k >= 1 and k <= 9, "%s: counts 1..9" % r["text"])
	var seen := {}
	for r in SealPuzzle.RIDDLES:
		var key := str(r["counts"])
		check(not seen.has(key), "riddles name different sets")
		seen[key] = true


func test_solution_reads_from_the_inscription() -> void:
	for id in ["void", "arcade", "pub", "x", "y", "z"]:
		var s := SealPuzzle.for_place(id)
		var got: Array = []
		for i in s["solution"]:
			got.append(int(s["counts"][i]))
		got.sort()
		var want: Array = s["riddle"]["counts"].duplicate()
		want.sort()
		eq(got, want, id + ": the solution's symbols are the riddle's counts")


func test_judge_and_panel() -> void:
	var s := SealPuzzle.for_place("void")
	eq(SealPuzzle.judge(s, [0]), "wait")
	var sol: Array = s["solution"]
	var rev := sol.duplicate()
	rev.reverse()
	eq(SealPuzzle.judge(s, rev), "open", "order doesn't matter")
	var wrong: Array = []
	for i in 9:
		if not sol.has(i) and wrong.size() < 3:
			wrong.append(i)
	eq(SealPuzzle.judge(s, wrong), "jam")
	var p := SealPanel.new()
	p.open_seal(s, "behind it")
	for i in wrong:
		p.press(i)
	eq(p.state, "jam", "the wrong three jam it")
	p.press(sol[0])
	eq(p.picks.size(), 3, "nothing goes in while jammed")
	p._process(SealPanel.JAM_TIME + 0.1)
	eq(p.state, "wait")
	eq(p.picks, [], "it resets")
	p.press(sol[0])
	p.press(sol[0])
	eq(p.picks, [], "a second press takes a symbol back out")
	var opened := [false]
	p.opened_seal.connect(func(): opened[0] = true)
	for i in sol:
		p.press(i)
	check(p.state == "open" and opened[0], "the right three open it")
	p.free()
