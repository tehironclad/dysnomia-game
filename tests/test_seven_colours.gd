extends TestCase
## The Seven Colours (WP 12.11): the port prints exactly what the site's lib/seven-colours.js prints, line for line, over
## the golden transcripts (tests/golden/seven_colours.json, `node tools/golden/seven_colours.js <entropy-ai-pulse>`).

const GOLDEN := "res://tests/golden/seven_colours.json"


func test_transcripts_match_the_site() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	for run in g["runs"]:
		var facts := {}
		for k in (run["facts"] as Dictionary):
			facts[k] = run["facts"][k]
		var st := SevenColours.create(facts)
		eq(SevenColours.intro(st), run["intro"], String(run["name"]) + ": the opening")
		var i := 0
		for stp in run["steps"]:
			var r := SevenColours.step(st, String(stp["in"]))
			st = r["state"]
			var want: Array = stp["out"]
			var got: Array = r["out"]
			if got != want:
				fail("%s, step %d (%s):\n  got  %s\n  want %s" % [run["name"], i, stp["in"], got, want])
				return
			eq(SevenColours.status_line(st), String(stp["status"]), "%s, step %d status" % [run["name"], i])
			i += 1


func test_the_end_and_the_windows() -> void:
	var st := SevenColours.create({"nonce": "712 at block 1"})
	for c in ["pull conify", "pull saturate", "pull bond", "u", "put rod on left", "put cone on right", "u", "sign book", "u",
			"show soul to clerk", "u", "blow", "u", "open vault", "touch heart", "u"]:
		st = SevenColours.step(st, c)["state"]
	eq(int(st["room"]), 6)
	check(String(SevenColours.step(st, "x window")["out"][0]).ends_with("712 at block 1."), "the window shows what it was given")
	var end: Dictionary = SevenColours.step(st, "knock")
	eq(int(end["state"]["score"]), 7)
	check(bool(end["state"]["over"]))
	var none := SevenColours.create({})
	check(String(SevenColours.step(none, "x window")["out"][0]).ends_with("— (not read)."), "an unread fact is a dash")
