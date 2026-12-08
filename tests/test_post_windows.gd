extends TestCase
## The Post Office's windows (WP 17.10): her M/G/1 → M/G/3. PostWindows decides the open windows from the chain's lines
## (a tx carrying several lines), each of your letters' wait (signing: this computer's clock → its block's time: the
## chain's), and the means. The Ledger keeps the two moments and ChatFeed's tag. No network.

const ROOM := "0x1111111111111111111111111111111111111111"
const OTHER := "0x3333333333333333333333333333333333333333"


static func _tx(n: int) -> String:
	return "0x" + ("%064x" % n)


static func _line(tx: int, block: int) -> Dictionary:
	return {"tx": _tx(tx), "block": block, "text": "hi", "wallet": ""}


static func _rec(tx: int, block: int, lines: int, signed_ms: int, block_time: int, room := ROOM) -> Dictionary:
	return {"ok": true, "hash": _tx(tx), "block": block, "room": room, "lines": lines, "signed_ms": signed_ms, "block_time": block_time}


func test_her_figures() -> void:
	eq(PostWindows.HER_MG1_S, 3.4)
	eq(PostWindows.HER_MG3_S, 0.095)
	eq(PostWindows.HER_MG1_TEXT, "~3.4 s")
	eq(PostWindows.HER_MG3_TEXT, "0.095 s")
	eq(PostWindows.THREE, 3, "her M/G/3: three servers")
	eq(_nnq(), 7, "her spool: NNQ = 7")


static func _nnq() -> int:
	return int(load("res://scripts/places/ledger_place.gd").get_script_constant_map()["NNQ"])


func test_windows_open_for_a_batch() -> void:
	eq(PostWindows.windows_for(0), 1)
	eq(PostWindows.windows_for(1), 1, "one line, one tx: JOE alone")
	eq(PostWindows.windows_for(2), 3, "several lines in one tx: two more windows")
	eq(PostWindows.windows_for(5), 3)
	var o := PostWindows.open_now([])
	eq(int(o["windows"]), 1)
	eq(String(o["tx"]), "")
	# the newest line's tx decides; earlier batches don't keep the windows open
	o = PostWindows.open_now([_line(1, 10), _line(1, 10), _line(2, 11)])
	eq(int(o["windows"]), 1, "the newest tx carries one line")
	o = PostWindows.open_now([_line(1, 10), _line(2, 11), _line(2, 11), _line(2, 11)])
	eq(int(o["windows"]), 3)
	eq(int(o["lines"]), 3)
	eq(int(o["block"]), 11)
	eq(String(o["tx"]), _tx(2))
	# lines not yet on the chain (the site's copy, no tx) never open a window
	o = PostWindows.open_now([_line(2, 11), {"tx": "", "block": -1, "text": "x"}, {"tx": "", "block": -1, "text": "y"}])
	eq(int(o["lines"]), 1)
	eq(int(o["windows"]), 1)


func test_served_letters_share_the_windows() -> void:
	eq(PostWindows.assign(0, 3), [])
	eq(PostWindows.assign(3, 1), [0, 0, 0], "one window: all at JOE's")
	eq(PostWindows.assign(3, 3), [0, 1, 2])
	eq(PostWindows.assign(4, 3), [0, 1, 2, 0])
	var lp: GDScript = load("res://scripts/places/ledger_place.gd")
	var w0: Vector3 = lp.window_at(0)
	var w1: Vector3 = lp.window_at(1)
	var w2: Vector3 = lp.window_at(2)
	check(w1.x < w0.x and w0.x < w2.x, "window 2 left of JOE's, window 3 right")
	eq(w1.z, w0.z)


func test_a_letters_wait() -> void:
	var w := PostWindows.wait_of({})
	check(not w["ok"])
	eq(String(w["text"]), "—")
	w = PostWindows.wait_of({"signed_ms": 1_000_000_000_000, "block_time": -1})
	check(not w["ok"], "its block's time unread: —")
	check(String(w["why"]).contains("block"))
	w = PostWindows.wait_of({"signed_ms": 1_000_000_000_000, "block_time": 1_000_000_009})
	check(w["ok"])
	eq(int(w["ms"]), 9000)
	eq(String(w["text"]), "9 s")
	# signed 0.4 s after its block's whole-second time: under a second, not a negative wait
	w = PostWindows.wait_of({"signed_ms": 1_000_000_000_400, "block_time": 1_000_000_000})
	check(w["ok"])
	eq(int(w["ms"]), 0)
	eq(String(w["text"]), "under 1 s")
	# this computer's clock far ahead of the chain's: not a wait
	w = PostWindows.wait_of({"signed_ms": 1_000_000_030_000, "block_time": 1_000_000_000})
	check(not w["ok"])
	check(String(w["why"]).contains("ahead"))
	eq(PostWindows.seconds(64_400), "1 min 04 s")
	eq(PostWindows.seconds(9_600), "10 s")


func test_your_letters_and_the_means() -> void:
	var t0 := 1_800_000_000_000
	var recs := [
		_rec(1, 100, 1, t0, 1_800_000_008),            # JOE: 8 s
		_rec(2, 110, 3, t0 + 100_000, 1_800_000_112),  # three windows: 12 s × 3 letters
		_rec(3, 120, 1, t0 + 200_000, 1_800_000_210),  # JOE: 10 s
		_rec(4, 130, 1, t0 + 300_000, -1),             # JOE: unread
		_rec(5, 140, 2, t0, 1_800_000_005, OTHER),     # another room
		{"ok": false, "hash": _tx(6), "room": ROOM, "lines": 2, "signed_ms": t0, "block_time": 1_800_000_001},  # failed
		{"ok": true, "hash": _tx(7), "label": "Arcade play"},  # not a room line
	]
	var ls := PostWindows.letters(recs, ROOM)
	eq(ls.size(), 4)
	eq(String(ls[0]["tx"]), _tx(4), "newest first")
	eq(int(ls[2]["windows"]), 3)
	var m := PostWindows.means(recs, ROOM)
	eq(int(m["one"]["letters"]), 3)
	eq(int(m["one"]["txs"]), 3)
	eq(int(m["one"]["measured"]), 2)
	eq(int(m["one"]["mean_ms"]), 9000, "(8 + 10) / 2")
	eq(int(m["three"]["letters"]), 3, "a batch's letters count one by one")
	eq(int(m["three"]["txs"]), 1, "one approval")
	eq(int(m["three"]["mean_ms"]), 12000)
	var empty := PostWindows.means([], ROOM)
	eq(int(empty["one"]["mean_ms"]), -1)
	eq(int(empty["three"]["letters"]), 0)
	eq(PostWindows.means(recs, "")["one"]["letters"], 0, "no room: nothing")


func test_the_board_never_claims_what_was_not_measured() -> void:
	var t := PostWindows.board_text({}, "")
	check(t.contains("~3.4 s") and t.contains("0.095 s"), "hers always")
	check(t.contains("No wallet"))
	var t0 := 1_800_000_000_000
	var slow := [_rec(1, 100, 1, t0, 1_800_000_008), _rec(2, 110, 3, t0 + 100_000, 1_800_000_112)]
	t = PostWindows.board_text(PostWindows.means(slow, ROOM), "0xabc")
	check(t.contains("did not serve sooner"), "measured here: the batch waited longer, and the board says so")
	check(t.contains("this computer's clock") and t.contains("the chain's"), "both clocks named")
	var fast := [_rec(1, 100, 1, t0, 1_800_000_012), _rec(2, 110, 3, t0 + 100_000, 1_800_000_108)]
	t = PostWindows.board_text(PostWindows.means(fast, ROOM), "0xabc")
	check(t.contains("4 s sooner"))
	var unread := [_rec(1, 100, 1, t0, 1_800_000_012), _rec(2, 110, 3, t0 + 100_000, -1)]
	t = PostWindows.board_text(PostWindows.means(unread, ROOM), "0xabc")
	check(t.contains("mean wait —"))
	check(not t.contains("sooner"), "no comparison with a side unmeasured")
	t = PostWindows.board_text(PostWindows.means([], ROOM), "0xabc")
	check(t.contains("No letters of yours here yet"))


func test_letter_tags() -> void:
	var t0 := 1_800_000_000_000
	var bt := PostWindows.by_tx(PostWindows.letters([_rec(1, 100, 1, t0, 1_800_000_008), _rec(2, 110, 1, t0, -1)], ROOM))
	eq(PostWindows.tag_of(_line(1, 100), bt, true), "waited 8 s")
	eq(PostWindows.tag_of(_line(2, 110), bt, true), "wait —")
	eq(PostWindows.tag_of(_line(9, 120), bt, true), "wait —")
	check(PostWindows.tag_of(_line(1, 100), bt, false).contains("this computer's clock"))
	eq(PostWindows.tag_of(_line(9, 120), bt, false), "wait —: signed on another computer", "anyone else's: never a guess")


func test_the_ledger_keeps_both_moments_and_the_tag() -> void:
	var book: Node = load("res://scripts/ledger/ledger.gd").new()
	book.on_stage("Room line at X", "simulate", {})
	book.on_stage("Room line at X", "sign", {"simulated": "0x"})
	var r: Dictionary = book.on_stage("Room line at X", "pending", {"hash": _tx(1), "at_ms": 1_800_000_000_000})
	eq(int(r["signed_ms"]), 1_800_000_000_000, "the moment the wallet handed back the hash (this computer)")
	r = book.on_stage("Room line at X", "confirmed", {"ok": true, "hash": _tx(1), "block": 100, "at_ms": 1_800_000_011_000})
	eq(int(r["seen_ms"]), 1_800_000_011_000)
	check(not r.has("block_time"), "the block's time is read from the chain, never set here")
	check(book.tag(_tx(1).to_upper().replace("0X", "0x"), {"room": ROOM, "lines": 2}), "found by hash, any case")
	eq(String(r["room"]), ROOM)
	eq(int(r["lines"]), 2)
	check(not book.tag(_tx(9), {"room": ROOM}), "no such write")
	r["block_time"] = 1_800_000_010
	var ls := PostWindows.letters(book.records, ROOM)
	eq(ls.size(), 1)
	eq(int(ls[0]["windows"]), 3)
	eq(int(ls[0]["wait"]["ms"]), 10_000)
	book.free()
