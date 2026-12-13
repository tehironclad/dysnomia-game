extends TestCase
## Seek (WP 20.7): her three gates over a room's history (Seek, pure) and the word book (WordBook), on seven real room
## lines of QING 0x0a2f…2634 (tests/golden/seek_room.json, parsed by ChatLog as the game reads them).

var lines: Array = []
var qing := ""


func _init() -> void:
	var f := FileAccess.open("res://tests/golden/seek_room.json", FileAccess.READ)
	var fx: Dictionary = JSON.parse_string(f.get_as_text())
	qing = String(fx["qing"])
	lines = ChatLog.parse_logs(fx["logs"], qing, true)


func test_her_numbers() -> void:
	eq(Seek.PULSE_NS, 37 + 29 + 41, "her pulse: Praxis + Poiesis + Odoiporikon")
	var sum := 0
	for g in Seek.GATES:
		sum += int(g["ns"])
	eq(sum, Seek.PULSE_NS)
	eq(Seek.STATIONS, Seek.TAXONS * Seek.CLASSES, "40 = 8 × 5")
	eq(Seek.PETALS, 64)
	eq(Seek.gate_at(0.0), "praxis")
	eq(Seek.gate_at(36.0 / 107.0), "praxis")
	eq(Seek.gate_at(40.0 / 107.0), "poiesis")
	eq(Seek.gate_at(70.0 / 107.0), "odoiporikon")
	eq(Seek.carry_at(0.0), {"station": 0, "taxon": 1, "class": 1, "f": 0.0}, "found at the bottom")
	var top := Seek.carry_at(Seek.CARRY_S)
	eq([top["station"], top["taxon"], top["class"]], [39, 8, 5], "the leaf of the book at the top")
	eq(int(Seek.carry_at(Seek.CARRY_S * 0.5)["station"]), 20)


func test_the_word() -> void:
	eq(Seek.word_of("/seek dynamo"), "dynamo")
	eq(Seek.word_of("> seek  The   Dynamo "), "the dynamo", "case folded, single spaces")
	eq(Seek.word_of("/seek \"anyone home\""), "anyone home")
	eq(Seek.word_of("/seek “gm”"), "gm")
	eq(Seek.word_of("/seek x"), "", "too short")
	eq(Seek.word_of("/seek " + "a".repeat(33)), "", "too long")
	eq(Seek.word_of("/seek"), "")
	eq(Seek.word_of("/journal"), "")


func test_real_lines_through_the_gates() -> void:
	eq(lines.size(), 7, "the fixture's seven lines")
	eq(Seek.windows(100, 1_000_000, 500_000), [[500_001, 1_000_000], [100, 500_000]])
	var ws := Seek.windows(24_000_000, 28_264_000, 500_000)
	eq(ws[0], [27_764_001, 28_264_000], "newest first")
	eq(ws[ws.size() - 1][0], 24_000_000)
	eq(Seek.windows(10, 5, 100), [])
	# The whole history in two windows: the newer first, then the older.
	var s := Seek.start("dynamo", 24_000_000, 28_264_000)
	eq(Seek.result_line(s), "seeking 'dynamo'…")
	var newer: Array = lines.filter(func(l): return int(l["block"]) >= 26_200_000)
	var older: Array = lines.filter(func(l): return int(l["block"]) < 26_200_000)
	s = Seek.take(s, 26_200_000, newer, true)
	eq((s["found"] as Array).size(), 0)
	eq(s["done"], false)
	check(Seek.result_line(s).begins_with("seeking… blocks 26,200,000–28,264,000 read: no line says 'dynamo'"), Seek.result_line(s))
	check(is_equal_approx(Seek.progress(s), float(28_264_000 + 1 - 26_200_000) / float(28_264_000 - 24_000_000 + 1)))
	s = Seek.take(s, 24_000_000, older, true)
	eq(s["done"], true)
	eq((s["found"] as Array).size(), 1)
	eq(int(s["found"][0]["block"]), 26117110)
	eq(String(s["found"][0]["name"]), "Noumenon")
	eq(Seek.result_line(s), "1 line says 'dynamo' in blocks 24,000,000–28,264,000")
	# A failed window: partial, never "no line".
	var p := Seek.take(Seek.take(Seek.start("hi", 24_000_000, 28_264_000), 26_200_000, newer, true), 24_000_000, [], false)
	eq(p["failed"], true)
	eq(Seek.result_line(p), "searched blocks 26,200,000–28,264,000: no line says 'hi'; the rest —")
	# Newest first across windows; a word in several lines.
	var e := Seek.take(Seek.take(Seek.start("e", 24_000_000, 28_264_000), 26_200_000, newer, true), 24_000_000, older, true)
	var blocks: Array = (e["found"] as Array).map(func(l): return int(l["block"]))
	var sorted := blocks.duplicate()
	sorted.sort()
	sorted.reverse()
	eq(blocks, sorted, "newest first")
	# Her 64 petals, then "more".
	var many: Array = []
	for i in 70:
		many.append({"text": "gm %d" % i, "block": 1000 + i, "name": "n"})
	var m := Seek.take(Seek.start("gm", 1, 2000), 1, many, true)
	eq((m["found"] as Array).size(), Seek.PETALS)
	eq(m["more"], 6)
	eq(int(m["found"][0]["block"]), 1069, "the newest on the first petal")
	check(Seek.result_line(m).contains("70 lines say 'gm'") and Seek.result_line(m).contains("the first 64"), Seek.result_line(m))
	eq(Seek.result_line(Seek.take(Seek.start("gm", -1, -1), 0, [], false)), "'gm': — (nothing could be read)")


func test_a_quote_fits() -> void:
	var l: Dictionary = lines.filter(func(x): return String(x["name"]) == "Noumenon")[0]
	var q := Seek.quote_of(l)
	check(q.begins_with("“Hey mariarahel"), q)
	check(q.ends_with("— Noumenon, block 26117110"), q)
	check(q.length() <= Seek.QUOTE_MAX, "%d" % q.length())
	check(q.length() <= ChatDraft.MAX_LEN, "a room line")
	check(Seek.row_of(l).begins_with("block 26,117,110 · Noumenon: "), Seek.row_of(l))


func test_the_word_book() -> void:
	var gm: Dictionary = lines.filter(func(x): return String(x["text"]) == "gm")[0]
	var b := WordBook.catch_word(WordBook.empty(), "gm", gm)
	eq(String(b["words"]["gm"]["caught"]["qing"]), qing)
	eq(int(b["words"]["gm"]["caught"]["block"]), 26551945)
	eq(WordBook.catch_word(b, "gm", {"qing": "0xd11f6892e2d7df8422fba01680ec8c7cd7d28457", "text": "gm gm", "block": 1, "tx": "0x1"}), b, "caught once")
	eq(WordBook.catch_word(WordBook.empty(), "dynamo", gm)["words"], {}, "only where a real line says it")
	# Your own line read back after its receipt: written here; then in another QING: carried.
	var here := {"qing": qing, "text": "gm all", "block": 28264300, "tx": "0xa1"}
	b = WordBook.on_posted(b, [here])
	eq((b["words"]["gm"]["written"] as Array).size(), 1)
	eq(b["words"]["gm"]["carried"], [], "written where it was caught: not carried")
	eq(WordBook.on_posted(b, [here]), b, "once a tx")
	var there := {"qing": "0xd11f6892e2d7df8422fba01680ec8c7cd7d28457", "text": "GM from afar", "block": 28264400, "tx": "0xa2"}
	b = WordBook.on_posted(b, [there, {"qing": "0xd11f6892e2d7df8422fba01680ec8c7cd7d28457", "text": "hello", "block": 28264401, "tx": "0xa3"}])
	eq((b["words"]["gm"]["written"] as Array).size(), 2)
	eq(b["words"]["gm"]["carried"], ["0xd11f6892e2d7df8422fba01680ec8c7cd7d28457"])
	var rows := WordBook.rows(b, {qing: "TEST QING"})
	eq(rows[0]["line"], "gm · caught in TEST QING (block 26,551,945) · written ×2 · carried to 1 QING")
	# Kept lines: once each, at most 40.
	var k := WordBook.keep(WordBook.empty(), gm, "gm")
	eq(WordBook.keep(k, gm, "gm"), k)
	for i in 45:
		k = WordBook.keep(k, {"qing": qing, "text": "line %d" % i, "block": i, "tx": "0x%x" % i, "log_index": 0}, "line")
	eq((k["kept"] as Array).size(), WordBook.KEPT_MAX)
	eq(String(k["kept"][0]["text"]), "line 5", "the oldest dropped")
	var pr := WordBook.pack_rows(k)
	eq(String(pr[0]["key"]), "kept_lines")
	eq(String(pr[0]["where"]), Pack.THIS_COMPUTER)
	eq(WordBook.pack_rows(WordBook.empty()), [])
	eq(WordBook.pack_rows(b)[0]["name"], "Word book · 1 word")
