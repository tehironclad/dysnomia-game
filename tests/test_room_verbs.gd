extends TestCase
## The rooms' verbs and the turn strip (WP 13.5): one table per place, never more than six verbs, the same words typed
## ("/go void") and on the HUD; every write is one turn in seven parts, done only when part 7 is lit.


func test_every_room_has_at_most_six_verbs() -> void:
	for place in RoomVerbs.TABLES:
		var t: Array = RoomVerbs.table(place)
		check(t.size() >= 1 and t.size() <= RoomVerbs.MAX, "%s: %d verbs" % [place, t.size()])
		var ids := {}
		for v in t:
			check(not ids.has(v["id"]), "%s: %s twice" % [place, v["id"]])
			ids[v["id"]] = true
			var k := String(v["key"])
			check(k == "" or InputMap.has_action(k), "%s: %s's key %s is bound" % [place, v["id"], k])


func test_typed_verbs_parse() -> void:
	eq(RoomVerbs.parse("territory", "hello"), {}, "a line without a slash is a line")
	eq(RoomVerbs.parse("territory", "/su"), {"verb": "su", "noun": "", "why": ""})
	eq(RoomVerbs.parse("territory", " /GO Void ")["noun"], "void")
	eq(RoomVerbs.parse("territory", "/walk arcade")["verb"], "go", "an alias")
	eq(RoomVerbs.parse("territory", "/go nowhere")["verb"], "", "go where?")
	eq(RoomVerbs.parse("territory", "/go")["verb"], "", "the Core's go needs a room")
	eq(RoomVerbs.parse("hall", "/leave"), {"verb": "go", "noun": "out", "why": ""}, "leave is go out")
	eq(RoomVerbs.parse("hall", "/go")["noun"], "out", "one door: go means out")
	eq(RoomVerbs.parse("hall", "/su")["verb"], "", "no pylon in the hall")
	check(String(RoomVerbs.parse("hall", "/su")["why"]).contains("/join"), "says what is here")
	eq(RoomVerbs.parse("territory", "/report")["verb"], "card")
	eq(RoomVerbs.parse("nowhere", "/su")["verb"], "")


func test_hud_line_names_keys() -> void:
	var l := RoomVerbs.line("territory", func(a): return "<%s>" % a)
	check(l.begins_with("HERE · su  <interact>"), l)
	check(l.contains("journey  <journey>") and l.contains("go ·"), l)
	eq(RoomVerbs.line("nowhere", func(a): return a), "")


func test_turn_verbs_from_labels() -> void:
	eq(TurnStrip.verb_of("Su at MrStu QING"), {"verb": "Su", "pays": "+1 YUE; your bars at MrStu QING grow"})
	eq(TurnStrip.verb_of("3 room lines at Garden of Eedn (one transaction)")["verb"], "Chat")
	check(String(TurnStrip.verb_of("3 room lines at Garden of Eedn (one transaction)")["pays"]).contains("Garden of Eedn's board"))
	eq(TurnStrip.verb_of("Join (pay 1 Ⓐ, admitted for a day)")["verb"], "Join")
	eq(TurnStrip.verb_of("Strange new thing")["pays"], "—", "not ours: the first word and —")


func test_seven_parts_and_done() -> void:
	var rec := {"label": "Beat at MrStu QING", "block": 900}
	var p := TurnStrip.parts(rec, "maria", "MrStu QING", 0, "")
	eq(p.size(), 7)
	eq(p.map(func(x): return x["hers"]), ["axle", "body", "rim", "tire", "4-box engine", "2-stroke fire", "write-back"])
	eq([p[0]["text"], p[1]["text"], p[3]["text"]], ["maria", "MrStu QING", "Beat"])
	eq([p[4]["state"], p[6]["state"]], ["dim", "dim"])
	check(not TurnStrip.done(p))
	p = TurnStrip.parts(rec, "", "", 3, "")
	eq([p[0]["text"], p[6]["text"], p[6]["state"]], ["—", "mined in block 900", "dim"], "a receipt alone is not done")
	check(not TurnStrip.done(p))
	p = TurnStrip.parts(rec, "maria", "MrStu QING", 4, "")
	check(TurnStrip.done(p), "part 7 lit: done")
	eq(p[6]["text"], "block 900, re-read")
	p = TurnStrip.parts(rec, "maria", "MrStu QING", 1, "her threat")
	eq([p[4]["state"], p[5]["state"], p[6]["state"]], ["lit", "threat", "dim"], "the failure lights where it stopped")
	check(TurnStrip.line(p).contains("fire ✗"), TurnStrip.line(p))
