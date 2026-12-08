extends TestCase
## The week's weather, so far (WP 16.3, WeatherWeek), with no network: the mixed decision equals the per-QING one, a
## window's summary (only QINGs founded by its first block, counts, the strongest and its ties), the record rule
## (stronger, then longer, then the LATER window, then the lower address), which windows a week wants (complete
## ones only), a week with unread windows (counted as missing, never as clear), the wire body and its check, the
## stored file, and the plain-words lines.

const H1 := "0x9c1d4b1f0e6a2b7c3d8e5f4a1b2c3d4e5f60718293a4b5c6d7e8f90123456789"
const H2 := "0x2b7c3d8e5f4a1b2c3d4e5f60718293a4b5c6d7e8f901234567899c1d4b1f0e6a"
const Q1 := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"
const Q2 := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const Q3 := "0x1299bbac80f7038c19c20843f80608bd80c14a74"
const WB := 180


func _addr(i: int) -> String:
	return "0x%040x" % (0x1000 + i * 7919)


func _hash(i: int) -> String:
	return "0x" + ("%064x" % (i * 2654435761 + 12345)).right(64)


func _rows(n: int, block: int = 0) -> Array:
	var out: Array = []
	for i in n:
		out.append({"address": _addr(i), "block": block})
	return out


func test_mixed_decision_is_the_per_qing_draw() -> void:
	for i in 40:
		var h := _hash(i + 1)
		var a := _addr(i)
		var hm := WeatherForecast.hash_mix(h)
		var am := WeatherForecast.address_mix(a)
		for salt in range(1, 7):
			eq((hm[salt - 1] ^ am[salt - 1]) & 0xFFFFFFFF, WeatherForecast.draw(h, a, salt), "salt %d" % salt)
		eq(WeatherForecast.decide_mixed(hm, am, h, 18000), WeatherForecast.decide(h, a, 18000))


func test_summary_counts_every_qing_and_keeps_the_strongest() -> void:
	var rows := _rows(300)
	var sm := WeatherWeek.summarize(H1, 100 * WB, rows)
	eq(sm["w"], 100)
	eq(sm["start"], 100 * WB)
	eq(sm["qings"], 300)
	var by_kind := {}
	var strongest := {}
	for r in rows:
		var f := WeatherForecast.decide(H1, r["address"], 100 * WB)
		if f["kind"] == "clear":
			continue
		by_kind[f["kind"]] = int(by_kind.get(f["kind"], 0)) + 1
		var rec := WeatherWeek._rec(f, r["address"])
		if WeatherWeek.stronger(rec, 100, strongest.get(f["kind"], {}), 100):
			strongest[f["kind"]] = rec
	eq(sm["counts"], by_kind)
	check(not by_kind.is_empty(), "300 QINGs see some weather")
	for k in by_kind:
		eq(sm["best"][k]["q"], strongest[k]["q"], k)
		eq(sm["best"][k]["st"], strongest[k]["st"], k)
		check(int(sm["best"][k]["n"]) >= 1 and int(sm["best"][k]["n"]) <= int(by_kind[k]), "ties within the count")


func test_summary_skips_qings_founded_after_the_window() -> void:
	var rows := _rows(50, 0) + _rows(50, 100 * WB + 1).map(func(r): return {"address": "0x%040x" % (0x9000 + int(r["address"].hex_to_int())), "block": r["block"]})
	eq(WeatherWeek.summarize(H1, 100 * WB, rows)["qings"], 50)
	eq(WeatherWeek.summarize(H1, 101 * WB, rows)["qings"], 100)


func test_summary_refuses_non_hashes_and_mid_window_blocks() -> void:
	eq(WeatherWeek.summarize("0x1234", 100 * WB, _rows(5)), {})
	eq(WeatherWeek.summarize(H1, 100 * WB + 1, _rows(5)), {})
	eq(WeatherWeek.summarize(H1, -WB, _rows(5)), {})


func test_record_rule() -> void:
	var a := {"q": Q1, "st": 900, "len": 40}
	var b := {"q": Q2, "st": 1000, "len": 10}
	check(WeatherWeek.stronger(b, 1, a, 2), "stronger wins whatever the window")
	check(not WeatherWeek.stronger(a, 9, b, 1))
	var c := {"q": Q2, "st": 900, "len": 41}
	check(WeatherWeek.stronger(c, 1, a, 2), "as strong and longer wins")
	var d := {"q": Q3, "st": 900, "len": 40}
	check(WeatherWeek.stronger(d, 3, a, 2), "equal: the later window")
	check(not WeatherWeek.stronger(a, 2, d, 3))
	check(WeatherWeek.stronger(d, 2, a, 2) == (Q3 < Q1), "same window: the lower address")
	check(WeatherWeek.stronger(a, 0, {}, 0), "anything beats nothing")


func test_wanted_windows_are_complete_ones_newest_first() -> void:
	eq(WeatherWeek.last_complete(0), -1)
	eq(WeatherWeek.last_complete(178), -1)
	eq(WeatherWeek.last_complete(179), 0, "block 179 ends window 0")
	eq(WeatherWeek.last_complete(180), 0, "window 1 has only begun")
	eq(WeatherWeek.last_complete(359), 1)
	var head := 1000 * WB + 50
	var want := WeatherWeek.wanted(head)
	eq(want.size(), WeatherWeek.WEEK_WINDOWS)
	eq(want[0], 999 * WB, "the window under way is not in it")
	eq(want[want.size() - 1], (999 - WeatherWeek.WEEK_WINDOWS + 1) * WB)
	eq(WeatherWeek.wanted(5 * WB - 1).size(), 5, "a young chain: as many as exist")
	eq(WeatherWeek.wanted(10), [])


func test_missing_and_trimmed() -> void:
	var head := 1000 * WB + 50
	var sums := {999: {"w": 999}, 990: {"w": 990}, 600: {"w": 600}, 1000: {"w": 1000}}
	var miss := WeatherWeek.missing(sums, head)
	eq(miss.size(), WeatherWeek.WEEK_WINDOWS - 2)
	check(not miss.has(999 * WB) and not miss.has(990 * WB) and miss.has(998 * WB))
	var t := WeatherWeek.trimmed(sums, head)
	eq(t.keys().size(), 2, "too old and not yet complete both go")
	check(t.has(999) and t.has(990))


func test_week_combines_windows_and_counts_unread_ones() -> void:
	var rows := _rows(120)
	var head := 500 * WB + 10
	var sums := {}
	for w in range(499, 489, -1):
		sums[w] = WeatherWeek.summarize(_hash(w), w * WB, rows)
	var wk := WeatherWeek.week(sums, head)
	eq(wk["windows"], 10)
	eq(wk["expected"], WeatherWeek.WEEK_WINDOWS)
	eq(wk["to"], 500 * WB - 1)
	eq(wk["from"], (499 - WeatherWeek.WEEK_WINDOWS + 1) * WB)
	eq(wk["qings"], 120)
	var total := {}
	for w in sums:
		for k in sums[w]["counts"]:
			total[k] = int(total.get(k, 0)) + int(sums[w]["counts"][k])
	eq(wk["counts"], total)
	for k in wk["best"]:
		var b: Dictionary = wk["best"][k]
		var sm: Dictionary = sums[int(b["w"])]
		eq(b["deciding"], int(b["w"]) * WB)
		eq(b["hash"], sm["hash"])
		check(b["at"] >= b["deciding"] and b["at"] < b["deciding"] + WB, "the event lies in its window")
		for w in sums:
			var o: Dictionary = sums[w]["best"].get(k, {})
			check(o.is_empty() or WeatherWeek.compare(o, b) <= 0, "%s: no window beats the record" % k)
		check(int(b["n"]) >= 1 and int(b["n"]) <= int(total[k]))
	eq(WeatherWeek.week({}, head)["windows"], 0, "nothing read: nothing claimed")
	eq(WeatherWeek.week({}, head)["best"], {})


func test_equal_records_go_to_the_latest_and_add_up_ties() -> void:
	var rec := {"q": Q1, "st": 1000, "len": 60, "at": 0, "az": 90, "n": 2}
	var sums := {}
	for w in [10, 11, 12]:
		var r := rec.duplicate()
		r["at"] = w * WB + 20
		r["q"] = [Q1, Q2, Q3][w - 10]
		sums[w] = {"w": w, "start": w * WB, "hash": _hash(w), "qings": 3, "counts": {"storm": 2}, "best": {"storm": r}}
	var wk := WeatherWeek.week(sums, 13 * WB - 1)
	eq(wk["best"]["storm"]["w"], 12, "the latest of the equals")
	eq(wk["best"]["storm"]["q"], Q3)
	eq(wk["best"]["storm"]["n"], 6, "two in each of three windows")
	var weaker := rec.duplicate()
	weaker["st"] = 995
	weaker["at"] = 13 * WB + 5
	sums[13] = {"w": 13, "start": 13 * WB, "hash": _hash(13), "qings": 3, "counts": {"storm": 1}, "best": {"storm": weaker}}
	wk = WeatherWeek.week(sums, 14 * WB - 1)
	eq(wk["best"]["storm"]["w"], 12, "a weaker later one takes nothing")
	eq(wk["best"]["storm"]["n"], 6)


func _sample_week() -> Dictionary:
	var rows := _rows(80)
	var sums := {}
	for w in range(299, 279, -1):
		sums[w] = WeatherWeek.summarize(_hash(w * 3), w * WB, rows)
	return WeatherWeek.week(sums, 300 * WB)


func test_wire_round_trip() -> void:
	var wk := _sample_week()
	var names := func(a: String) -> String: return "QING of %s" % a.right(4)
	var wire := WeatherWeek.to_wire(wk, 300 * WB, names)
	var back := WeatherWeek.from_wire(JSON.parse_string(JSON.stringify(wire)))
	check(not back.is_empty(), "a good body passes")
	eq(back["windows"], 20)
	eq(back["head"], 300 * WB)
	for k in WeatherWeek.KINDS:
		eq(back["counts"][k], int(wk["counts"].get(k, 0)))
	eq(back["best"].keys().size(), wk["best"].keys().size())
	for k in back["best"]:
		var b: Dictionary = back["best"][k]
		eq(b["qing"], wk["best"][k]["q"])
		eq(b["name"], "QING of %s" % String(b["qing"]).right(4))
		eq(b["strength"], wk["best"][k]["st"])
		eq(b["deciding"], wk["best"][k]["deciding"])
		eq(b["ties"], wk["best"][k]["n"])


func test_wire_check_drops_what_does_not_add_up() -> void:
	var good := WeatherWeek.to_wire(_sample_week(), 300 * WB)
	check(not WeatherWeek.from_wire(good).is_empty())
	for bad in [null, "x", {}, {"v": 2}]:
		eq(WeatherWeek.from_wire(bad), {})
	var d: Dictionary = good.duplicate(true)
	d["windows"] = d["expected"] + 1
	eq(WeatherWeek.from_wire(d), {}, "more read than wanted")
	d = good.duplicate(true)
	d["expected"] = WeatherWeek.WEEK_WINDOWS + 1
	eq(WeatherWeek.from_wire(d), {}, "longer than a week")
	var k: String = good["best"].keys()[0]
	var cases := {"strength": 1001, "blocks": 0, "qing": "0x123", "hash": "0xzz", "deciding": int(good["best"][k]["deciding"]) + 1}
	for f in cases:
		d = good.duplicate(true)
		d["best"][k][f] = cases[f]
		check(not WeatherWeek.from_wire(d)["best"].has(k), "bad %s: the record goes, the rest stays" % f)
	d = good.duplicate(true)
	d["best"][k]["at"] = int(d["best"][k]["deciding"]) + WB
	check(not WeatherWeek.from_wire(d)["best"].has(k), "an event outside its window")
	d = good.duplicate(true)
	d["best"][k]["ties"] = 10 ** 9
	eq(WeatherWeek.from_wire(d)["best"][k]["ties"], maxi(1, int(good["counts"][k])), "ties never above the count")
	d = good.duplicate(true)
	d["best"][k]["name"] = "\u202eevil\nname " + "x".repeat(200)
	var nm: String = WeatherWeek.from_wire(d)["best"][k]["name"]
	check(nm.length() <= WeatherWeek.NAME_MAX and nm.find("\n") < 0 and nm.find("\u202e") < 0, "names cleaned and cut: %s" % nm)


func test_long_names_end_in_an_ellipsis() -> void:
	var long_name := "The Very Long Name Of A QING That Goes On And On Past The Edge"
	var wire := WeatherWeek.to_wire(_sample_week(), 300 * WB, func(_a): return long_name)
	for k in wire["best"]:
		var nm: String = wire["best"][k]["name"]
		check(nm.length() <= WeatherWeek.NAME_MAX and nm.ends_with("…"), nm)


func test_file_round_trip_and_damaged_windows() -> void:
	var rows := _rows(60)
	var sums := {}
	for w in [40, 41, 42]:
		sums[w] = WeatherWeek.summarize(_hash(w), w * WB, rows)
	var back := WeatherWeek.from_file(JSON.parse_string(JSON.stringify(WeatherWeek.to_file(sums))))
	eq(back.keys().size(), 3)
	for w in sums:
		eq(back[w]["hash"], sums[w]["hash"])
		eq(back[w]["counts"], sums[w]["counts"])
		var wb: Dictionary = WeatherWeek.week(back, 43 * WB - 1)["best"]
		var ws: Dictionary = WeatherWeek.week(sums, 43 * WB - 1)["best"]
		eq(wb.size(), ws.size())
		for k in ws:
			eq([wb[k]["q"], wb[k]["st"], wb[k]["len"], wb[k]["w"], wb[k]["n"]], [ws[k]["q"], ws[k]["st"], ws[k]["len"], ws[k]["w"], ws[k]["n"]], k)
		for k in sums[w]["best"]:
			eq(back[w]["best"][k]["n"], sums[w]["best"][k]["n"])
	var file := WeatherWeek.to_file(sums)
	file["windows"][1]["start"] = 41 * WB + 3
	file["windows"][2]["hash"] = "nope"
	eq(WeatherWeek.from_file(file).keys(), [40], "damaged windows are read again from the chain")
	eq(WeatherWeek.from_file({"v": 99, "windows": []}), {})
	eq(WeatherWeek.from_file(null), {})


func test_plain_words() -> void:
	var b := {"qing": Q1, "name": "RatKing QING", "strength": 1000, "blocks": 26, "at": 28250052, "azimuth": 225, "ties": 43}
	var s := WeatherWeek.line("storm", b)
	check(s.begins_with("RatKing QING · 100% for ~"), s)
	check(s.find("from the SW") > 0 and s.find("block 28,250,052") > 0 and s.find("the latest of 43 this strong") > 0, s)
	b["ties"] = 1
	b["name"] = ""
	s = WeatherWeek.line("meteors", b)
	check(s.find("from the") < 0 and s.find("latest of") < 0, "a shower has no quarter; one record has no ties: %s" % s)
	check(s.begins_with(NetProto.short_wallet(Q1)), "no name: the short address")
	eq(WeatherWeek.header({"windows": 336, "expected": 336, "to": 1234567}), "336 of 336 windows · to block 1,234,567")
	check(WeatherWeek.header({"windows": 290, "expected": 336, "to": 5}).find("46 unread: —") > 0)
