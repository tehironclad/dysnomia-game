extends TestCase
## The Seven Colours (WP 12.11; v2 WP 20.5): the port prints exactly what the site's lib/seven-colours.js prints, line for
## line, over the golden transcripts (tests/golden/seven_colours.json, `node tools/golden/seven_colours.js <entropy-ai-pulse>`):
## Alley's two states, the pitchfork over a deck, and SAVE/RESTORE, whose save texts (and SHA-256 seals) must match too.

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
			var r := SevenColours.step(st, String(stp["in"]), stp.get("saved"))
			st = r["state"]
			var want: Array = stp["out"]
			var got: Array = r["out"]
			if got != want:
				fail("%s, step %d (%s):\n  got  %s\n  want %s" % [run["name"], i, stp["in"], got, want])
				return
			eq(SevenColours.status_line(st), String(stp["status"]), "%s, step %d status" % [run["name"], i])
			eq(r.get("save"), stp.get("save"), "%s, step %d: the save, seal and all" % [run["name"], i])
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


func test_her_duty_and_the_seal() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	eq(SevenColours.DUTY, (g["duty"] as Array).map(func(x): return int(x)), "her seven duties")
	eq(SevenColours.PERIOD, int(g["period"]))
	var st := SevenColours.create({})
	check(absf(SevenColours.duty(st) - 1.0 / 7.0) < 1e-9, "RED: a seventh")
	eq(SevenColours.sha256(""), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
	eq(SevenColours.sha256("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
	var r := SevenColours.step(SevenColours.step(st, "pull conify")["state"], "save")
	var text: String = r["save"]
	var back := SevenColours.step(SevenColours.create({}), "restore", text)
	eq(back["state"]["levers"], ["conify"], "restored")
	var broken := SevenColours.step(st, "restore", text.replace("conify", "bond"))
	check(String(broken["out"][0]).contains("seal does not match"), "a broken seal restores nothing")
