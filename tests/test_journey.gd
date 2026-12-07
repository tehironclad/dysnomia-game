extends TestCase
## The journey (WP 13.3): stops stamped by Su receipts in order, trail events decided by the stamps' block hashes, faced
## with your own cards once each, the trail log as a room line anyone can replay, routes along her trigrams.

const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const C := "0x3333333333333333333333333333333333333333"
const D := "0x4444444444444444444444444444444444444444"
const W := "0xabcdabcdabcdabcdabcdabcdabcdabcdabcdabcd"


static func _h(i: int) -> String:
	var s := "%064x" % i
	return "0x" + s


static func _card(q: String, raven: int, eagle: int) -> Dictionary:
	return {"qing": q, "name": q.substr(0, 6), "floors": [raven, eagle], "owner": BarDeck.YOU}


func _j() -> Dictionary:
	return Journey.plan(W, [{"qing": A, "name": "A"}, {"qing": B, "name": "B"}, {"qing": C, "name": "C"}], 100)


func test_plan_needs_three_to_six_distinct_qings() -> void:
	check(not _j().is_empty())
	check(Journey.plan(W, [A, B], 1).is_empty(), "two stops are not a journey")
	check(Journey.plan(W, [A, B, A], 1).is_empty(), "a stop twice")
	check(Journey.plan(W, [A, B, C, D, "0x5555555555555555555555555555555555555555", "0x6666666666666666666666666666666666666666",
		"0x7777777777777777777777777777777777777777"], 1).is_empty(), "seven stops")
	check(Journey.plan(W, [A, B, "nope"], 1).is_empty(), "not an address")


func test_stamps_go_in_order_after_the_plan() -> void:
	var j := _j()
	eq(Journey.stamp(j, B, _h(1), 101, _h(2))["ok"], false, "not the next stop")
	eq(Journey.stamp(j, A, _h(1), 100, _h(2))["ok"], false, "a Su before the plan")
	eq(Journey.stamp(j, A, "0x12", 101, _h(2))["ok"], false, "no tx: —")
	var r := Journey.stamp(j, A.to_upper().replace("0X", "0x"), _h(1), 101, _h(2))
	check(r["ok"], r["why"])
	j = r["journey"]
	eq(Journey.next_index(j), 1)
	eq(Journey.stamp(j, B, _h(1), 102, _h(3))["ok"], false, "a tx once")
	eq(Journey.stamp(j, B, _h(5), 101, _h(3))["ok"], false, "not after the last stamp")
	j = Journey.stamp(j, B, _h(5), 105, _h(3))["journey"]
	j = Journey.stamp(j, C, _h(6), 109, _h(4))["journey"]
	check(Journey.done(j))
	eq(Journey.stamp(j, C, _h(7), 120, _h(4))["ok"], false, "finished")
	eq(Journey.beat(j, B, 130), {}, "a Beat elsewhere does not end it")
	eq(Journey.beat(j, C, 109), {}, "nor one before the last stamp")
	eq(Journey.beat(j, C, 130)["beat"], {"block": 130})


func test_events_come_from_the_block_hash() -> void:
	var seen := {}
	for i in 400:
		var e := Journey.event_for(_h(i * 7919 + 3), 0, 10)
		seen[e["kind"]] = true
		if e["kind"] == "clear":
			eq(e["target"], 0)
		else:
			check(e["target"] >= Journey.MARK_MIN and e["target"] < Journey.MARK_MIN + Journey.MARK_SPAN, str(e))
	eq(seen.size(), Journey.EVENTS.size(), "every kind turns up")
	eq(Journey.event_for(_h(42), 1, 5), Journey.event_for(_h(42), 1, 5), "the same hash, the same event")
	var j := _j()
	eq(Journey.event(j, 0), {}, "no stamp, no road")
	j = Journey.stamp(j, A, _h(1), 101, _h(2))["journey"]
	eq(Journey.event(j, 0)["block"], 101, "labelled with its block")
	eq(Journey.leg_state(j, 2), "none", "the last stop has no road")


## A hash whose leg-0 event is not clear (found by search, so the test does not depend on one value).
func _hard_hash(stat: int) -> String:
	for i in 2000:
		var e := Journey.event_for(_h(i), 0, 101)
		if int(e["stat"]) == stat:
			return _h(i)
	return ""


func test_facing_with_cards_once_each() -> void:
	var hh := _hard_hash(0)
	check(hh != "", "a RAVEN event exists")
	var j: Dictionary = Journey.stamp(_j(), A, _h(1), 101, hh)["journey"]
	var e := Journey.event(j, 0)
	eq(Journey.leg_state(j, 0), "open")
	var weak := _card(D, 1, 16)
	var strong := _card(B, 16, 1)
	eq(Journey.best_card(j, 0, [weak, strong])["qing"], B, "the best RAVEN card")
	eq(Journey.face(j, 0, {"qing": A, "floors": [16, 16], "owner": BarDeck.HOUSE})["ok"], false, "not the house's cards")
	var r := Journey.face(j, 0, weak)
	check(r["ok"])
	eq(r["pass"], 1 >= int(e["target"]))
	eq(Journey.leg_state(r["journey"], 0), "failed")
	eq(Journey.face(r["journey"], 0, strong)["ok"], false, "faced once")
	r = Journey.face(j, 0, strong)
	eq(r["pass"], true, "16 floors reach any mark")
	j = r["journey"]
	j = Journey.stamp(j, B, _h(9), 102, hh.replace("0x0", "0x1"))["journey"]
	var e1 := Journey.event(j, 1)
	if e1["kind"] != "clear":
		eq(Journey.face(j, 1, strong)["why"], "that card is already played on this journey")
	j = Journey.stamp(j, C, _h(10), 103, _h(11))["journey"]
	if e1["kind"] != "clear":
		eq(Journey.leg_state(j, 1), "missed", "stamped past it")
	var t := Journey.tally(j)
	eq([t["stamped"], t["passed"]], [3, 1])


func test_stranger_takes_the_better_bar() -> void:
	eq(Journey.card_floor(_card(A, 3, 9), 2), 9)
	eq(Journey.card_floor(_card(A, 3, 9), 0), 3)
	eq(Journey.card_floor(_card(A, 3, 9), 1), 9)


func test_room_line_round_trips_and_replays() -> void:
	var hh := _hard_hash(1)
	var j: Dictionary = Journey.stamp(_j(), A, _h(1), 1234567, hh)["journey"]
	j = Journey.face(j, 0, _card(D, 1, 16))["journey"]
	j = Journey.stamp(j, B, _h(2), 1234570, _h(77))["journey"]
	j = Journey.stamp(j, C, _h(3), 1234590, _h(78))["journey"]
	j = Journey.beat(j, C, 1234600)
	var ln := Journey.line(j)
	check(ln.length() <= ChatDraft.MAX_LEN, "fits a room line: %d" % ln.length())
	check(ln.begins_with("🛞 trail 3/3 " + _h(3)), ln)
	var p := Journey.parse(ln)
	eq(p["stamped"], 3)
	eq(p["ticket"], _h(3))
	eq(p["beat"], 1234600)
	eq(p["legs"][0]["block"], 1234567)
	eq(p["legs"][0]["card8"], D.substr(2, 8))
	eq(p["legs"][0]["pass"], true)
	var rp := Journey.replay(p, {1234567: hh, 1234570: _h(77), 1234590: _h(78)})
	eq(rp[0]["event"]["kind"], Journey.event(j, 0)["kind"], "the event replays from the hash")
	check(rp.all(func(x): return x["ok"]), str(rp))
	eq(Journey.replay(p, {})[0]["ok"], false, "an unread hash is —")
	eq(Journey.parse(ln.replace("v1:", "v1:zz")), {}, "a broken stop")
	eq(Journey.parse("🛞 trail 2/3 %s v1:11111111.1" % _h(1)), {}, "two stamps claimed, one stop listed")
	# The longest line: six stops, every road faced.
	var six := Journey.plan(W, [A, B, C, D, "0x5555555555555555555555555555555555555555",
		"0x6666666666666666666666666666666666666666"], 1)
	for i in 6:
		six = Journey.stamp(six, six["stops"][i]["qing"], _h(100 + i), 99999990 + i, _hard_hash(0) if i < 5 else _h(1))["journey"]
		six["faced"][str(i)] = {"card": "0x%040x" % (i + 1), "pass": true}
	six["beat"] = {"block": 99999999}
	check(Journey.line(six).length() <= ChatDraft.MAX_LEN, "six stops fit: %d" % Journey.line(six).length())


func test_yi_matches_her_package() -> void:
	var n := 0
	for q in Registry.all() if Engine.get_main_loop().root.has_node("Registry") else []:
		var yi = QfnPackage.of(q).get("hexagram")
		eq(Journey.yi_of(q), int(yi) if yi != null else -1, String(q.get("name", "")))
		n += 1
		if n > 200:
			break
	eq(Journey.yi_of({"entropy": "393752164582214"}), 393752164582214 % 64)
	eq(Journey.yi_of({}), -1, "unread")


func test_routes_follow_her_trigrams() -> void:
	var rows: Array = []
	for i in 64:
		rows.append({"address": "0x%040x" % (i + 1), "name": "Q%d" % i, "yi": i, "tier": i % 3})
	var here := {"address": "0x%040x" % 99, "name": "here", "yi": 13}
	var rs := Journey.suggest(here, rows, 4, 3)
	eq(rs.size(), 3)
	for r in rs:
		var stops: Array = r["stops"]
		eq(stops.size(), 4)
		eq(stops[0]["qing"], here["address"])
		var yi := 13
		for s in stops.slice(1):
			var row: Dictionary = rows.filter(func(x): return x["address"] == s["qing"])[0]
			eq(int(row["yi"]) & 7, yi >> 3, "the next lower trigram is the last upper")
			yi = int(row["yi"])
	eq(Journey.suggest({"address": A, "yi": -1}, rows), [], "unread hexagram: no route")


func test_book_stamps_from_a_receipt() -> void:
	JourneyBook.path = "user://test_journeys.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneyBook.path))
	JourneyBook.save_current(W, _j())
	var r := JourneyBook.on_su(W, B, {"hash": _h(1), "block": 200, "receipt": {"blockHash": _h(2)}})
	eq(r["stamped"], false, "not the next stop")
	r = JourneyBook.on_su(W, A, {"hash": _h(1), "block": 200, "receipt": {"blockHash": _h(2)}})
	eq(r["stamped"], true)
	eq(JourneyBook.current(W)["stamps"].size(), 1, "kept")
	eq(JourneyBook.on_su(W.to_upper().replace("0X", "0x"), B, {"hash": _h(3), "block": 201, "receipt": {}})["stamped"], false,
		"no block hash: —")
	JourneyBook.finish(W)
	eq(JourneyBook.current(W), {})
	eq(JourneyBook.past(W).size(), 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneyBook.path))
	JourneyBook.path = JourneyBook.FILE


# --- Practice (WP 13.11) ---------------------------------------------------------------------------------------------------

func _p() -> Dictionary:
	return Journey.plan("", [{"qing": A, "name": "A"}, {"qing": B, "name": "B"}, {"qing": C, "name": "C"}], 100, true)


static func _house(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append({"qing": "0x%040x" % (i + 1), "name": "h%d" % i, "floors": [i % 9 + 1, (i * 5) % 9 + 1], "owner": BarDeck.HOUSE})
	return out


func test_practice_is_stamped_by_arriving() -> void:
	var j := _p()
	check(Journey.is_practice(j) and not Journey.is_practice(_j()))
	eq(Journey.stamp(j, A, _h(1), 101, _h(2))["why"], "a practice journey is stamped by arriving, not by a Su")
	eq(Journey.arrive(_j(), A, 101, _h(2))["ok"], false, "a real journey is not stamped by arriving")
	var r := Journey.arrive(j, A, 100, _h(2))
	check(r["ok"], "the first stop in the planning block: you stand there")
	j = r["journey"]
	eq(j["stamps"][0]["tx"], "", "no tx: nothing was signed")
	eq(Journey.arrive(j, B, 100, _h(3))["why"], "wait for a new block")
	eq(Journey.arrive(j, C, 101, _h(3))["ok"], false, "in order")
	eq(Journey.arrive(j, B, 101, "0x12")["ok"], false, "no hash: —")
	j = Journey.arrive(j, B, 101, _h(3))["journey"]
	j = Journey.arrive(j, C, 102, _h(4))["journey"]
	check(Journey.done(j), "every stop reached")
	eq(Journey.beat(j, C, 103), {}, "no Beat on a practice road")
	eq(Journey.line(j), "", "never a room line")
	check(Journey.summary(j).begins_with("practice · 3 of 3 stops reached"), Journey.summary(j))
	eq(Journey.event(j, 0), Journey.event_for(_h(2), 0, 100), "the events come from the hashes the same way")


func test_practice_hand_is_the_houses() -> void:
	var j := _p()
	eq(Journey.practice_hand(j, _house(20)), [], "no hand before the first stop")
	j = Journey.arrive(j, A, 101, _hard_hash(0))["journey"]
	var hand := Journey.practice_hand(j, _house(20))
	eq(hand.size(), Journey.PRACTICE_HAND)
	eq(hand, Journey.practice_hand(j, _house(20)), "the same hash deals the same hand")
	eq(Journey.practice_hand(j, _house(3)).size(), 3, "a small house deals what it has")
	check(not Journey.face(j, 0, _card(D, 9, 9))["ok"], "your own cards stay home on a practice road")
	var f := Journey.face(j, 0, hand[0])
	check(f["ok"], f["why"])
	eq(Journey.face(_j(), 0, hand[0])["ok"], false, "and the house's never play on a real one")


func test_practice_never_reaches_the_report_card() -> void:
	var j := _p()
	for x in [[A, 101, 2], [B, 102, 3], [C, 103, 4]]:
		j = Journey.arrive(j, x[0], x[1], _h(x[2]))["journey"]
	var rows := ReportCard.report({}, null, -1, [], [j])
	var jr: Array = rows.filter(func(r): return r["what"] == "Journeys")
	check(not jr.is_empty() and String(jr[0]["value"]).begins_with("0 finished"), str(jr))


func test_book_stamps_practice_on_arrival() -> void:
	JourneyBook.path = "user://test_journeys.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneyBook.path))
	JourneyBook.save_current("", _p())
	eq(JourneyBook.on_su("", A, {"hash": _h(1), "block": 200, "receipt": {"blockHash": _h(2)}})["stamped"], false, "a Su stamps nothing")
	var r := JourneyBook.on_arrive("", A, 200, _h(2))
	check(r["stamped"] and int(r["index"]) == 0, str(r))
	eq(JourneyBook.on_arrive("", A, 201, _h(3))["stamped"], false, "the next stop is B")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneyBook.path))
	JourneyBook.path = JourneyBook.FILE
