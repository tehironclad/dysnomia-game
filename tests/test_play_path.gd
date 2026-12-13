extends TestCase
## WP 22.4: the twenty-four levels as six chapters, each step done exactly when its level is.


func _all(v) -> Array:
	var f := {}
	var m := {}
	for L in Levels.LEVELS:
		f[L["id"]] = v
	for M in Levels.MOVES:
		m[M["id"]] = v
	return [f, m]


func test_every_level_in_exactly_one_chapter() -> void:
	var seen := {}
	for C in PlayPath.CHAPTERS:
		for id in C["steps"]:
			check(not seen.has(id), "%s once" % id)
			seen[id] = true
	eq(seen.size(), Levels.LEVELS.size() + Levels.MOVES.size(), "all twenty-four")
	eq(PlayPath.CHAPTERS.size(), 6, "six chapters")


func test_a_new_wallet_begins_at_chapter_one() -> void:
	var fm := _all(false)
	var p := PlayPath.of(fm[0], fm[1])
	eq(int(p["current"]), 0, "chapter 1")
	eq(String(p["next"]["id"]), "connect", "connect first")
	eq(String(p["chapters"][1]["state"]), "later", "the rest later")
	eq(PlayPath.line(p), "Chapter 1 of 6 · Become someone · next: Connect your wallet", "one line")


func test_the_optional_step_never_holds_a_chapter() -> void:
	var fm := _all(true)
	fm[0]["affection"] = false
	for M in Levels.MOVES:
		fm[1][M["id"]] = false
	var p := PlayPath.of(fm[0], fm[1])
	eq(String(p["chapters"][1]["state"]), "done", "first Su done without Ⓐ")
	eq(int(p["chapters"][1]["total"]), 3, "three required")
	eq(String(p["chapters"][1]["steps"][2]["state"]), "optional", "Ⓐ optional")
	eq(int(p["current"]), 2, "on to A regular")
	eq(String(p["next"]["id"]), "room", "its first step")


func test_unread_is_checking_never_a_guess() -> void:
	var fm := _all(true)
	fm[0]["bind"] = null
	var p := PlayPath.of(fm[0], fm[1])
	eq(int(p["current"]), 0, "held at chapter 1")
	eq(String(p["chapters"][0]["state"]), "checking", "checking, not current")
	eq(p["next"], {}, "no next step claimed")
	eq(String(p["chapters"][0]["steps"][4]["state"]), "unknown", "the step shows —")
	check(PlayPath.line(p).ends_with("checking…"), "the line says so")


func test_out_of_order_counts_in_its_own_chapter() -> void:
	var fm := _all(true)
	for id in ["room", "fuel"]:
		fm[1][id] = false
	var p := PlayPath.of(fm[0], fm[1])
	eq(int(p["current"]), 2, "A regular until its line is said")
	eq(String(p["next"]["id"]), "room", "the room line")
	eq(int(p["chapters"][4]["done"]), 4, "a crown held already counts")
	eq(PlayPath.count(p), [21, 23], "23 required, 21 done")


func test_all_done() -> void:
	var fm := _all(true)
	var p := PlayPath.of(fm[0], fm[1])
	eq(int(p["current"]), -1, "no chapter left")
	eq(PlayPath.line(p), "Every chapter done: first on Dysnomia", "said plainly")
	eq(PlayPath.line({}), "—", "nothing read: a dash")
