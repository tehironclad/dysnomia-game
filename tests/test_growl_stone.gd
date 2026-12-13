extends TestCase
## WP 26.7: the growl stone: growls aloud over the game server (NetGrowl) and the duet rule; the stone's lesson of the hour.


func test_the_message_is_checked() -> void:
	var t := GrowlLessons.target(GrowlLessons.index_of("snarl"))
	var msg := NetGrowl.growl_msg("snarl", t)
	check(NetProto.size_ok(msg), "a growl fits its size")
	var d := NetGrowl.parse(msg)
	eq(d["lesson"], "snarl")
	eq(GrowlLessons.accuracy(d["p"], int(d["i"])), 100, "the target's own sliders: a full match")
	var wild := t.duplicate()
	wild["pitch"] = 99999.0
	wild["shape"] = 7
	var w2 := NetGrowl.parse(NetGrowl.growl_msg("snarl", wild))
	eq(float(w2["p"]["pitch"]), float(GrowlLessons.SLIDERS["pitch"][1]), "a slider past its range is kept at its end")
	eq(int(w2["p"]["shape"]), 2, "a shape is one of three")
	eq(NetGrowl.parse(NetProto.json_msg(NetGrowl.C_GROWL, {"lesson": "nope", "p": t})), {}, "an unknown lesson")
	eq(NetGrowl.parse(NetProto.json_msg(NetGrowl.C_GROWL, {"lesson": "purr", "p": {"pitch": "x"}})), {}, "junk numbers")
	check("growl" in NetGrowl.FEATURES)


func test_a_relayed_growl_is_rescored_here() -> void:
	var t := GrowlLessons.target(0)
	var c := NetGrowl.clean({"id": 7, "w": "0x" + "a".repeat(40), "lesson": "purr", "p": t, "acc": 3, "duet": {"w": "0x" + "b".repeat(40), "acc": 95}})
	eq(c["acc"], 100, "the match is recomputed from the numbers, never the server's word")
	eq(c["duet"]["w"], "0x" + "b".repeat(40))
	eq(NetGrowl.clean({"id": 7, "w": "bob", "lesson": "purr", "p": t}), {}, "a real wallet only")
	eq(NetGrowl.clean({"id": 7, "w": "0x" + "a".repeat(40), "lesson": "purr", "p": t, "duet": {"w": "0x" + "a".repeat(40)}})["duet"], {},
		"a duet with yourself is none")


func test_the_duet_rule() -> void:
	var a := {"w": "0xa", "lesson": "snarl", "acc": 96, "t": 10.0, "pos": Vector2(0, 0)}
	var b := {"w": "0xb", "lesson": "snarl", "acc": 94, "t": 13.0, "pos": Vector2(3, 0)}
	check(NetGrowl.duet(a, b), "two players, one lesson, 3 s and 3 m apart, both passing")
	var same := b.duplicate()
	same["w"] = "0xa"
	check(not NetGrowl.duet(a, same), "one player twice is no duet")
	var other := b.duplicate()
	other["lesson"] = "purr"
	check(not NetGrowl.duet(a, other), "two lessons: no duet")
	var late := b.duplicate()
	late["t"] = 10.0 + NetGrowl.DUET_S + 0.1
	check(not NetGrowl.duet(a, late), "too late")
	var far := b.duplicate()
	far["pos"] = Vector2(NetGrowl.DUET_M + 1.0, 0)
	check(not NetGrowl.duet(a, far), "too far apart")
	var weak := b.duplicate()
	weak["acc"] = GrowlLessons.PASS - 1
	check(not NetGrowl.duet(a, weak), "both must pass")
	check(not NetGrowl.duet({}, b), "nothing before it")


func test_the_feed_says_it() -> void:
	var line := NetEvents.format({"k": "duet", "w": "0x" + "1".repeat(40), "w2": "0x" + "2".repeat(40), "game": "snarl", "score": 94}, {})
	check(line.contains("in duet") and line.contains("Interceptor Snarl") and line.contains("94 %"), line)
	check(not NetEvents.clean_event({"k": "duet", "w": "0x" + "1".repeat(40), "w2": "0x" + "2".repeat(40), "game": "snarl", "t": 1}).is_empty(),
		"a duet is an event the client takes")


func test_the_stone() -> void:
	eq(GrowlStone.lesson_at(-1), -1, "the head unread: no lesson of the hour")
	eq(GrowlStone.lesson_at(0), 0)
	eq(GrowlStone.lesson_at(GrowlStone.HOUR_BLOCKS), 1, "the next hour, the next lesson")
	eq(GrowlStone.lesson_at(GrowlStone.HOUR_BLOCKS * GrowlLessons.LESSONS.size()), 0, "round again")
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var s := GrowlStone.new()
	root.add_child(s)
	s.build()
	check(String(s.get("_face").text).contains("—"), "unread: —")
	s.hear("A", "snarl", 96)
	s.hear("B", "snarl", 94, {"n": "A", "acc": 96})
	check(s.duet_line.contains("A & B") and s.duet_line.contains("94"), s.duet_line)
	check(float(s.get("_flash")) > 0.0, "the ring lights on a duet")
	for i in 6:
		s.hear("C", "purr", 80)
	eq(s.heard.size(), GrowlStone.KEEP, "the board keeps the last few")
	check(s.plinth(0).distance_to(s.plinth(1)) > 3.0, "two plinths for the pair")
	root.free()
