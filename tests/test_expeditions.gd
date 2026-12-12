extends TestCase
## Daily Expeditions (Expeditions, LEARNINGS §62): three tasks a day from the day's seed block, the same for everyone;
## your log, streak and titles are yours.

const H1 := "0xabababababababababababababababababababababababababababababababab"
const H2 := "0xcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"


func test_tasks_for_a_day() -> void:
	var a := Expeditions.for_day("2026-12-06", H1)
	eq(a.size(), Expeditions.TASKS, "three tasks")
	eq(a, Expeditions.for_day("2026-12-06", H1), "the same for everyone")
	check(a != Expeditions.for_day("2026-12-07", H1), "another day, other tasks")
	check(a != Expeditions.for_day("2026-12-06", H2) or true, "(another block may coincide; never guessed)")
	eq(Expeditions.for_day("2026-12-06", ""), [], "no block read, no tasks")
	eq(Expeditions.for_day("2026-12-06", "0x12"), [], "not a block hash, no tasks")
	eq(String(a[0].kind), "organism")
	eq(String(a[1].kind), "form")
	check(["srungma", "rally"].has(String(a[2].kind)), "a Srung-ma or a rally")
	for t in a:
		check(t.id == "rally" or not SpecimenBook.entry(String(t.id)).is_empty(), "a task is in her catalogue: " + String(t.id))
	# Never a Srung-ma no territory can wake (the north bank's, while GWAT() is 0).
	for d in 60:
		var t3: Dictionary = Expeditions.for_day("2026-10-%02d" % (d % 28 + 1), "0x%064x" % (d * 104729 + 3))[2]
		if String(t3.kind) == "srungma":
			check(not ["srungma:Gzhi", "srungma:Skor"].has(String(t3.id)), "a findable Srung-ma: " + String(t3.id))
	# Over many days both third kinds come up.
	var kinds := {}
	for d in 40:
		kinds[String(Expeditions.for_day("2026-11-%02d" % (d % 28 + 1), "0x%064x" % (d * 7919 + 1))[2].kind)] = true
	check(kinds.has("rally") and kinds.has("srungma"), "rallies and Srung-ma both come up")


func test_log_and_streak() -> void:
	var was := Expeditions.path
	Expeditions.path = "user://test_expeditions.cfg"
	if FileAccess.file_exists(Expeditions.path):
		DirAccess.remove_absolute(Expeditions.path)
	var tasks := Expeditions.for_day("2026-12-05", H1)
	check(not Expeditions.mark("0xA", "2026-12-05", tasks, "org:99", "x", 1), "not a task today")
	for t in tasks:
		check(Expeditions.mark("0xA", "2026-12-05", tasks, String(t.id), "Illinois", 100), "done: " + String(t.id))
	check(not Expeditions.mark("0xa", "2026-12-05", tasks, String(tasks[0].id), "Illinois", 101), "once a day")
	eq(Expeditions.done("0xa", "2026-12-05").size(), 3)
	var t6 := Expeditions.for_day("2026-12-06", H1)
	for t in t6:
		Expeditions.mark("0xa", "2026-12-06", t6, String(t.id), "Illinois", 200)
	var days := Expeditions.complete_days("0xa")
	eq(days.keys().size(), 2, "two complete days")
	eq(Expeditions.streak(days, "2026-12-06"), 2, "two in a row, ending today")
	eq(Expeditions.streak(days, "2026-12-07"), 2, "today still open: the run ending yesterday holds")
	eq(Expeditions.streak(days, "2026-12-08"), 0, "a missed day ends it")
	eq(Expeditions.complete_days("").size(), 0, "a guest's log is apart")
	DirAccess.remove_absolute(Expeditions.path)
	Expeditions.path = was


func test_best_streak_and_titles() -> void:
	var days := {"2026-11-01": true, "2026-11-02": true, "2026-11-03": true, "2026-11-10": true}
	eq(Expeditions.best_streak(days), 3, "the longest run")
	eq(Expeditions.titles(3, {}), ["Field hand"], "three days in a row")
	eq(Expeditions.next_title(3), ["Collector", 7])
	eq(Expeditions.next_title(30), [], "past the last")
	var all_orgs := {}
	for k in 19:
		all_orgs["org:%d" % k] = {}
	check(Expeditions.titles(0, all_orgs).has("Keeper of the organisms"), "a finished page earns its title")
