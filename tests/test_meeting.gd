extends TestCase
## WP 15.2: a meeting is a room line naming a future block (Meeting).

const Q := "0x1299bbac80f7038c19c20843f80608bd80c14a74"


func _line(text: String, block: int) -> Dictionary:
	return {"text": text, "block": block, "name": "ann", "tx": "0xabc", "log_index": 0}


func test_parse_and_line() -> void:
	eq(Meeting.parse("📅 meet 25123456 tea at the Heart"), {"block": 25123456, "words": "tea at the Heart"})
	eq(Meeting.parse("📅 meet 25123456"), {"block": 25123456, "words": ""})
	eq(Meeting.parse("meet 25123456 tea"), {}, "the tag is the calendar mark")
	eq(Meeting.parse("📅 meet soon tea"), {}, "a block, nothing else")
	eq(Meeting.parse("📅 meet -5 tea"), {})
	eq(Meeting.parse("📅 meet 0"), {})
	eq(Meeting.line_for(25123456, "  tea  "), "📅 meet 25123456 tea")
	eq(Meeting.line_for(25123456, ""), "📅 meet 25123456")
	eq(Meeting.parse(Meeting.line_for(77, "x".repeat(200)))["words"].length(), Meeting.WORDS_MAX)


func test_a_meeting_names_a_later_block() -> void:
	var m := Meeting.from_line(_line("📅 meet 1000 tea", 900), Q.to_upper().replace("0X", "0x"))
	eq(m["key"], Q + "@1000")
	eq(m["qing"], Q, "lower case")
	eq(m["by"], "ann")
	eq(m["posted"], 900)
	eq(Meeting.from_line(_line("📅 meet 900 tea", 900), Q), {}, "named at its own block: just a line")
	eq(Meeting.from_line(_line("📅 meet 800 tea", 900), Q), {}, "named in the past")
	eq(Meeting.from_line(_line("📅 meet %d tea" % (900 + Meeting.AHEAD_MAX + 1), 900), Q), {}, "more than a week ahead")
	eq(Meeting.from_line(_line("📅 meet 1000 tea", -1), Q), {}, "not a chain line")


func test_states_and_words() -> void:
	var m := {"block": 1000, "words": "tea", "key": "k"}
	eq(Meeting.state(m, -1), "—")
	eq(Meeting.state(m, 800), "upcoming")
	eq(Meeting.state(m, 1000 - Meeting.SOON_BLOCKS), "soon")
	eq(Meeting.state(m, 1000 - Meeting.NOW_BLOCKS), "now")
	eq(Meeting.state(m, 1000 + Meeting.NOW_BLOCKS), "now")
	eq(Meeting.state(m, 1000 + Meeting.NOW_BLOCKS + 1), "past")
	eq(Meeting.when_text(m, 1000 - 150), "in ≈ 25 min", "150 blocks at 10 s")
	eq(Meeting.when_text(m, 1000 - 750), "in ≈ 2 h 05 min")
	eq(Meeting.when_text(m, 1000), "now")
	eq(Meeting.when_text(m, 2000), "ended")
	eq(Meeting.when_text(m, -1), "—")
	eq(Meeting.row_text(m, "Ganymede", 850), "📅 tea · Ganymede · block 1,000 · in ≈ 25 min")


func test_upcoming_soonest_first() -> void:
	var a := {"key": "a@2000", "qing": "0xa", "block": 2000, "words": ""}
	var b := {"key": "b@1500", "qing": "0xb", "block": 1500, "words": ""}
	var old := {"key": "c@100", "qing": "0xc", "block": 100, "words": ""}
	var ms: Array = Meeting.upcoming([a, old, b, a], 1000)
	eq(ms.map(func(m): return m["key"]), ["b@1500", "a@2000"], "past dropped, one per key, soonest first")
	eq(Meeting.upcoming([a, b], 1000, 1).size(), 1)
	eq(Meeting.upcoming([a], -1), [], "head unread: nothing promised")


func test_the_verb() -> void:
	eq(Meeting.from_verb("/meet in 30 tea at the Heart", 1000), {"block": 1180, "words": "tea at the Heart"})
	eq(Meeting.from_verb("/meet 30 tea", 1000)["block"], 1180, "bare minutes")
	eq(Meeting.from_verb("/meet 2h", 1000)["block"], 1720)
	eq(Meeting.from_verb("/meet 90m x", 1000)["block"], 1540)
	eq(Meeting.from_verb("/meet #25000000 launch", 24990000), {"block": 25000000, "words": "launch"})
	eq(Meeting.from_verb("/meet 25000000 launch", 24990000)["block"], 25000000, "a block number bare")
	check(Meeting.from_verb("/meet in 30 x", -1).has("why"), "head unread")
	check(Meeting.from_verb("/meet", 1000).has("why"), "no time")
	check(Meeting.from_verb("/meet tea", 1000).has("why"), "no time")
	check(Meeting.from_verb("/meet #900 x", 1000).has("why"), "passed")
	check(Meeting.from_verb("/meet 2000h x", 1000).has("why"), "over a week")
	var r := Meeting.from_verb("/meet in 30 tea", 1000)
	eq(Meeting.from_line(_line(Meeting.line_for(r["block"], r["words"]), 1002), Q)["block"], 1180, "the verb's line is a meeting")


func test_meetings_alert_and_act() -> void:
	check(AlertGate.KINDS.has("meeting") and AlertPrefs.LABELS.has("meeting"), "a kind the player can switch off")
	eq(AlertGate.title_of("meeting"), "MEETING")
	var n := {"kind": "meeting", "place": "Ganymede", "go": {"to": "qing", "qing": Q}}
	eq(NoteAction.of(n, {"here": ""})["label"], "Go to Ganymede")
	eq(NoteAction.of(n, {"here": Q}), {}, "already there: the beacon is the news")
