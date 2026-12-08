extends TestCase
## Phase 14.5 (LEARNINGS §81): Ready for WORLD, the launch alert's words and the war table's muster line.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"


func _w(n: int) -> String:
	return BigInt.to_word(BigInt.from_int(n))


func _beat(yeo: int) -> Dictionary:
	return {"ok": true, "data": "0x" + _w(66) + _w(1) + _w(0) + _w(yeo)}


func _su(charge: int) -> Dictionary:
	return {"ok": true, "data": "0x" + _w(charge) + _w(100) + _w(5)}


const PANIC := {"ok": false, "data": "0x4e487b710000000000000000000000000000000000000000000000000000000000000012"}


func test_pick_most_hypobar_first() -> void:
	var bars := {Q: [BigInt.from_int(5), BigInt.from_int(0)], Q2: [BigInt.from_decimal("3888664"), BigInt.from_int(0)]}
	eq(WarReady.pick(bars), [Q2, Q], "the biggest stake first")
	eq(WarReady.pick(bars, 1), [Q2])


func test_rows_and_verdict() -> void:
	var ok := WarReady.row(Q, "MrStu", _beat(0), _su(1))
	check(ok["read"] and ok["beat_ok"] and ok["su_ok"], "read")
	eq(ok["kind"], "one", "roll 1: none of the token on the LAU")
	check(WarReady.row_ready(ok), "roll 1 takes an empty cell at the centre")
	var panic := WarReady.row(Q2, "Zürich", PANIC, _su(9))
	check(not WarReady.row_ready(panic), "Beat panics: Code reverts")
	check(panic["why"].contains("Beat panics"), panic["why"])
	var zero := WarReady.row(Q2, "Zürich", _beat(2), _su(0))
	check(not WarReady.row_ready(zero), "roll 0 returns")
	var unread := WarReady.row(Q2, "Zürich", {"chunk_error": "rpc"}, {"chunk_error": "rpc"})
	check(not unread["read"], "a chunk error is unread, not no")
	var v := WarReady.verdict([panic, ok], 123)
	eq(v["ready"], true, "one ready QING is enough")
	check(String(v["note"]).begins_with("ready at MrStu · reach ±0"), v["note"])
	var n := WarReady.verdict([panic, zero], 123)
	eq(n["ready"], false)
	check(String(n["note"]).contains("Beat panics"), "the first reason")
	eq(WarReady.verdict([unread], 123)["ready"], null, "nothing read: unknown, never no")
	eq(WarReady.verdict([], 123)["ready"], null)


func test_level() -> void:
	var f := Levels.moves_facts(2, 1, true, 0, -1, true, {"beat": true, "war": null})
	eq(f["war"], null, "unread")
	f = Levels.moves_facts(2, 1, true, 0, -1, true, {"war": true})
	eq(f["war"], true)
	check(Levels.MOVES.any(func(L): return L["id"] == "war"), "a level")


func test_launch_alert_once() -> void:
	var a := WarReady.launch_alert("0xABCDEF0000000000000000000000000000000001", 26000000, "")
	check(String(a["text"]).begins_with("WORLD is deployed at "), a["text"])
	check(String(a["text"]).contains("26,000,000"), "with its block")
	eq(a["ref"], "0xabcdef0000000000000000000000000000000001")
	eq(WarReady.launch_alert("0xABCDEF0000000000000000000000000000000001", 26000001, a["ref"]), {}, "once per address")
	eq(WarReady.launch_alert("", 1, ""), {}, "no address, no alert")
	check(AlertGate.KINDS.has("world") and AlertPrefs.LABELS.has("world"), "a kind the player can switch off")


func test_muster_line() -> void:
	var none := WarReady.muster_state({}, Q, A, true, Vector2i.ZERO)
	check(not none["in_party"] and String(none["line"]).begins_with("MUSTER · no party"), none["line"])
	var pt := {"id": "p1", "qing": Q, "members": [{"w": A, "n": "you"}, {"w": B, "n": "maria"}]}
	var away := WarReady.muster_state(pt, Q2, A, true, Vector2i.ZERO)
	check(not away["in_party"], "the party is elsewhere")
	var s := WarReady.muster_state(pt, Q, A, true, Vector2i(1, 1))
	check(s["in_party"] and s["can_mark"] and s["mark"] == null, "no mark yet")
	pt["mark"] = {"di": 1, "dj": 1, "by": B}
	s = WarReady.muster_state(pt, Q, A, true, Vector2i(1, 1))
	eq(s["mark"], Vector2i(1, 1))
	check(not s["can_mark"], "already the mark")
	check(String(s["line"]).contains("maria marked (+1, +1)") and String(s["line"]).contains("not a claim"), s["line"])
	var off := WarReady.muster_state(pt, Q, A, false, Vector2i(0, 0))
	check(not off["can_mark"] and not off["can_send"], "a server without muster: nothing to send")
