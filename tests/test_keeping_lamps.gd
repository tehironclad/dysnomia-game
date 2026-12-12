extends TestCase
## WP 23.2: keeping lamps, each lit by the block of your last act and fading over days; nothing is lost.

const D := KeepingLamps.DAY
const H := 30000000


func test_states() -> void:
	eq(KeepingLamps.state_of(null, H), "unread", "null is unread")
	eq(KeepingLamps.state_of({"block": H - 10}, -1), "unread", "no head: unread")
	eq(KeepingLamps.state_of({"none_since": H - 5}, H), "cold", "read and none: cold")
	eq(KeepingLamps.state_of({"none_here": true}, H), "cold", "none on this computer: cold")
	eq(KeepingLamps.state_of({"block": H - 100}, H), "lit", "a few minutes ago: lit")
	eq(KeepingLamps.state_of({"block": H - D}, H), "lit", "a day: still lit")
	eq(KeepingLamps.state_of({"block": H - D - 1}, H), "warm", "past a day: warm")
	eq(KeepingLamps.state_of({"block": H - 3 * D - 1}, H), "fading", "past three days: fading")
	eq(KeepingLamps.state_of({"block": H - 7 * D - 1}, H), "embers", "past a week: embers")
	eq(KeepingLamps.state_of({"block": H + 50}, H), "lit", "a block past the head read (another node) is lit, not negative")


func test_glow() -> void:
	near(KeepingLamps.glow_of({"block": H}, H), 1.0, 1e-9, "fresh: full")
	near(KeepingLamps.glow_of({"block": H - 2 * D}, H), 0.8, 1e-6, "two days: between")
	near(KeepingLamps.glow_of({"block": H - 3 * D}, H), 0.6, 1e-6, "three days: warm's end")
	near(KeepingLamps.glow_of({"block": H - 7 * D}, H), 0.25, 1e-6, "seven days: fading's end")
	near(KeepingLamps.glow_of({"block": H - 30 * D}, H), 0.12, 1e-9, "embers stay")
	near(KeepingLamps.glow_of({"none_since": 1}, H), 0.0, 1e-9, "cold")
	near(KeepingLamps.glow_of(null, H), -1.0, 1e-9, "unread")
	check(KeepingLamps.glow_of({"block": H - 4 * D}, H) > KeepingLamps.glow_of({"block": H - 6 * D}, H), "older is dimmer")


func test_of_and_line() -> void:
	var lasts := {"su": {"block": H - 10, "tx": "0xa"}, "room": {"block": H - 2 * D}, "fuel": {"none_since": H - KeepingLamps.WINDOW},
		"beat": {"block": H - 5 * D}, "book": {"none_here": true}}
	var r := KeepingLamps.of(lasts, H)
	eq((r["lamps"] as Array).size(), 8, "eight lamps")
	eq(r["lamps"].map(func(l): return l["id"]), KeepingLamps.ids(), "in her order")
	eq(int(r["lit"]), 2, "lit + warm")
	eq(int(r["kept"]), 3, "lit, warm, fading")
	eq(int(r["read"]), 5, "three unread")
	eq(r["lamps"][0]["tx"], "0xa", "the tx carried")
	eq(r["lamps"][6]["text"], "—", "unread motto says —")
	check(String(r["lamps"][3]["text"]).begins_with("none since block "), "cold fuel says since when")
	eq(r["lamps"][7]["text"], "none on this computer", "the book is this computer's")
	eq(KeepingLamps.line(r), "Keeping lamps: 2 of 8 lit · 1 fading · 3 unread", "the card's line")
	eq(KeepingLamps.line({}), "Keeping lamps: —", "before a read")
	eq(KeepingLamps.line(KeepingLamps.of({}, H)), "Keeping lamps: —", "nothing read")


func test_goal() -> void:
	var r := KeepingLamps.of({"su": {"block": H - 4 * D}, "room": {"block": H - 6 * D}, "fuel": {"block": H - 10 * D},
		"fair": {"none_since": 1}}, H)
	var g := KeepingLamps.goal_for(r)
	check(g.begins_with("◇ Your room line lamp is fading"), "the fading one lit longest ago: " + g)
	check(g.ends_with("say a line in a town's room (T)"), "says what lights it")
	eq(KeepingLamps.goal_for(KeepingLamps.of({"su": {"block": H}}, H)), "", "none fading: nothing to say")
	eq(KeepingLamps.goal_for(KeepingLamps.of({"su": {"block": H - 20 * D}}, H)), "", "embers don't nag")
	eq(KeepingLamps.goal_for({}), "", "unread: nothing")


func test_newest() -> void:
	eq(KeepingLamps.newest([null, null]), null, "all unread")
	eq(KeepingLamps.newest([{"none_since": 5}, {"block": 3}]), {"block": 3}, "a find beats none")
	eq(KeepingLamps.newest([{"block": 3}, {"block": 9}, null]), {"block": 9}, "the newest find")
	eq(KeepingLamps.newest([{"none_since": 9}, {"none_since": 4}]), {"none_since": 4}, "read further back wins")
	eq(KeepingLamps.newest([{}, {"block": 2}]), {"block": 2}, "empty skipped")


func test_sources() -> void:
	var logs := [{"blockNumber": "0x10", "transactionHash": "0xAA"}, {"blockNumber": "0x20", "transactionHash": "0xBB"}]
	eq(KeepingLamps.newest_log(logs), {"tx": "0xbb", "block": 32}, "the newest log")
	eq(KeepingLamps.newest_log([]), {}, "none")
	var js := [{"stamps": [{"tx": "0x1", "block": 100}, {"tx": "0x2", "block": 140}]}, {"practice": true, "stamps": [{"tx": "", "block": 900}]}, {}]
	eq(KeepingLamps.journey_last(js), {"block": 140, "tx": "0x2"}, "practice never counts")
	eq(KeepingLamps.journey_last([]), {"none_here": true}, "no journey here")
	eq(KeepingLamps.book_last({"a": {"block": 50, "where": "X"}, "b": {"block": 70, "where": "Y"}, "c": {"block": -1}}),
		{"block": 70, "where": "Y", "id": "b"}, "the newest find")
	eq(KeepingLamps.book_last({"c": {"block": -1}}), {"none_here": true}, "a find with no block lights nothing")
	var lines := [{"block": 5, "tx": "0x5", "soul": "7", "text": Motto.line_for("we keep")},
		{"block": 9, "tx": "0x9", "soul": "8", "text": Motto.aye_for("0x" + "1".repeat(64))},
		{"block": 12, "tx": "0xc", "soul": "7", "text": "hello"}]
	eq(KeepingLamps.motto_in(lines, "7"), {"block": 5, "tx": "0x5"}, "your 📜 line only")
	eq(KeepingLamps.motto_in(lines), {"block": 9, "tx": "0x9"}, "anyone's newest (lines already yours)")
	eq(KeepingLamps.motto_in(lines, "9"), {}, "none of that Soul")


func test_now_line() -> void:
	var p := NowLine.pick({"lamp": "◇ lamp", "daily": "daily"})
	eq(p["kind"], "lamp", "a fading lamp before the daily")
	eq(NowLine.pick({"lamp": "◇ lamp", "acts": [{"doable": true, "kind": "su", "title": "Su"}]})["kind"], "act", "an act first")
	eq(NowLine.pick({"lamp": "", "daily": "d"})["kind"], "daily", "no lamp: the daily")
	check(NowLine.KINDS.has("lamp"), "a kind")
