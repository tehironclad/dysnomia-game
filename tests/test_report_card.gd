extends TestCase
## Her Iris, Thistle and Report Card (WP 13.4): pass or not yet, unknown never a fail; room lines counted from verified
## receipts only; every report row says where it was read, unread is "—".

const W := "0xabcdabcdabcdabcdabcdabcdabcdabcdabcdabcd"


func _ladder(states: Array) -> Array:
	var out: Array = []
	for i in states.size():
		out.append({"n": i + 1, "id": "l%d" % i, "state": states[i]})
	return out


func test_iris_levels_pass_or_not_yet() -> void:
	var it := ReportCard.iris(_ladder(["done", "done", "optional"]), {}, {})
	eq(it[0]["passed"], true, "all required done")
	eq(ReportCard.iris(_ladder(["done", "current", "todo"]), {}, {})[0]["passed"], false)
	eq(ReportCard.iris(_ladder(["done", "unknown"]), {}, {})[0]["passed"], null, "unknown is —, never a fail")
	eq(ReportCard.iris([], {}, {})[0]["passed"], null)
	eq(it.size(), 1 + 8 + 1, "levels, her eight basins, the Seven Colours")


func test_iris_basins_and_colours() -> void:
	var it := ReportCard.iris(_ladder(["done"]), {3: {"item": 228, "score": 9, "tx": "0x1", "block": 77}}, {"moves": 120})
	eq(it[4]["passed"], true)
	check(String(it[4]["how"]).contains("#228") and String(it[4]["how"]).contains("77"), it[4]["how"])
	eq(it[1]["passed"], false)
	eq(it[-1]["passed"], true)
	eq(ReportCard.iris_count(it), [3, 10])


func test_colours_kept_once() -> void:
	ReportCard.colours_path = "user://test_iris.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ReportCard.colours_path))
	eq(ReportCard.colours_kept(W), {})
	check(ReportCard.keep_colours(W, 140))
	check(not ReportCard.keep_colours(W, 90), "kept once")
	eq(ReportCard.colours_kept(W.to_upper().replace("0X", "0x"))["moves"], 140)
	check(not ReportCard.keep_colours("", 1), "no wallet, nothing kept")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ReportCard.colours_path))
	ReportCard.colours_path = ReportCard.COLOURS_FILE


func test_thistle_counts_verified_lines() -> void:
	var recs := [
		{"label": "Room line at MrStu QING", "ok": true, "block": 10, "hash": "0xa"},
		{"label": "3 room lines at Garden of Eedn (one transaction)", "ok": true, "block": 12, "hash": "0xb"},
		{"label": "Room line at MrStu QING", "ok": false, "block": 13, "hash": "0xc"},
		{"label": "Su at MrStu QING", "ok": true, "block": 14, "hash": "0xd"},
	]
	var t := ReportCard.thistle(recs)
	eq(t["lines"], 4)
	eq(t["rooms"], {"MrStu QING": 1, "Garden of Eedn": 3})
	eq([t["last_block"], t["last_tx"]], [12, "0xb"])
	eq(ReportCard.thistle([])["last_block"], -1)


func test_report_rows_say_where() -> void:
	var rows := ReportCard.report({}, null, -1, [], [])
	eq(rows.map(func(r): return r["what"]), ["Su", "Streak", "Bars · deck", "Beats", "Journeys"])
	eq([rows[0]["value"], rows[1]["value"], rows[2]["value"]], ["—", "—", "—"], "unread is —")
	var rec := {"ok": true, "reactions": 41, "complete": false, "current": 3, "best": 9, "block": 555}
	var deck := [{"floors": [4, 2]}, {"floors": [1, 6]}]
	var ledger := [{"label": "Beat at MrStu QING", "ok": true, "block": 900}, {"label": "Beat at MrStu QING", "ok": false, "block": 901}]
	var j := Journey.plan(W, ["0x1111111111111111111111111111111111111111", "0x2222222222222222222222222222222222222222",
		"0x3333333333333333333333333333333333333333"], 1)
	for i in 3:
		j = Journey.stamp(j, j["stops"][i]["qing"], "0x%064x" % (i + 1), 10 + i, "0x%064x" % (i + 9))["journey"]
	rows = ReportCard.report(rec, deck, 700, ledger, [j, Journey.plan(W, ["0x1111111111111111111111111111111111111111",
		"0x2222222222222222222222222222222222222222", "0x3333333333333333333333333333333333333333"], 1)])
	eq(rows[0]["value"], "at least 41", "a stopped scan is a floor")
	check(String(rows[0]["source"]).contains("555"))
	eq(rows[1]["value"], "3 days · best 9")
	eq(rows[2]["value"], "2 cards · RAVEN 5 · EAGLE 8 floors")
	check(String(rows[2]["source"]).contains("700"))
	eq(rows[3]["value"], "1 · last block 900", "only verified Beats")
	eq(rows[4]["value"], "1 finished · last block 12", "an unstamped journey is not finished")
