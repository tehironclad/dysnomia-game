extends TestCase
## WP 23.1: a town's motto, replaced only on two measures at once (backers and their Hypobar here).

const B := Motto.FROM_BLOCK


func _tx(n: int) -> String:
	return "0x" + ("%064x" % n)


func _l(n: int, block: int, soul: String, text: String, name := "") -> Dictionary:
	return {"tx": _tx(n), "block": block, "log_index": 0, "soul": soul, "name": name if name != "" else "p" + soul, "text": text}


func _w(lines: Array, by_soul: Dictionary) -> Dictionary:
	var w := {}
	for l in lines:
		if by_soul.has(l["soul"]):
			w[Motto.key_of(l)] = BigInt.from_int(int(by_soul[l["soul"]]))
	return w


func test_parse() -> void:
	eq(Motto.parse("📜 motto   we keep   the lamps "), {"kind": "motto", "words": "we keep the lamps"}, "words cleaned")
	eq(Motto.parse("📜 motto "), {}, "no words: no motto")
	eq(Motto.parse("📜 aye " + _tx(7).to_upper().replace("0X", "0x")), {"kind": "aye", "tx": _tx(7)}, "an aye names a tx")
	eq(Motto.parse("📜 aye 0x12"), {}, "a short tx is no aye")
	eq(Motto.parse("hello"), {}, "a line is a line")
	eq(Motto.parse(Motto.line_for("a\nb")), {"kind": "motto", "words": "a b"}, "round trip")
	eq(Motto.clean("x".repeat(90)).length(), Motto.WORDS_MAX, "kept short")


func test_first_motto_stands() -> void:
	var lines := [_l(1, B + 5, "1", "📜 motto first words")]
	var r := Motto.replay(lines, _w(lines, {"1": 10}))
	eq(String(r["state"]), "read", "read")
	eq(String(r["standing"]["words"]), "first words", "the first stands")
	eq(int(r["standing"]["since"]), B + 5, "since its block")
	eq(Motto.replay([], {})["state"], "none", "no motto yet")
	eq(Motto.replay([_l(1, B - 1, "1", "📜 motto old")], {})["state"], "none", "before FROM_BLOCK: just a line")


func test_replaced_only_on_both_measures() -> void:
	var lines := [
		_l(1, B + 1, "1", "📜 motto old"),       # 1 backer, 100
		_l(2, B + 2, "2", "📜 motto new"),       # 1 backer, 5
		_l(3, B + 3, "3", "📜 aye " + _tx(2)),   # new: 2 backers, 5 + 1 = 6 < 100: stays
	]
	var r := Motto.replay(lines, _w(lines, {"1": 100, "2": 5, "3": 1}))
	eq(String(r["standing"]["words"]), "old", "more backers alone is not enough")
	var n := Motto.needs(r, _tx(2))
	eq(int(n["backers"]), 0, "it has the backers")
	eq(BigInt.to_decimal(n["hypobar"]), "95", "it needs 95 more Hypobar (100 − 6 + 1)")
	var more := lines + [_l(4, B + 9, "4", "📜 aye " + _tx(2))]
	r = Motto.replay(more, _w(more, {"1": 100, "2": 5, "3": 1, "4": 200}))
	eq(String(r["standing"]["words"]), "new", "both measures beaten: replaced")
	eq(int(r["standing"]["since"]), B + 9, "at the deciding line's block")
	eq(r["fallen"].size(), 1, "the old one kept")
	eq(String(r["fallen"][0]["words"]), "old", "its words")
	eq([int(r["fallen"][0]["from"]), int(r["fallen"][0]["to"])], [B + 1, B + 9], "the blocks it stood between")


func test_a_tie_keeps_the_old_one() -> void:
	var lines := [_l(1, B + 1, "1", "📜 motto a"), _l(2, B + 2, "2", "📜 motto b"), _l(3, B + 3, "3", "📜 aye " + _tx(1)),
		_l(4, B + 4, "4", "📜 aye " + _tx(2)), _l(5, B + 5, "5", "📜 aye " + _tx(2))]
	# a: 2 backers (10 + 10); b: 3 backers (10 + 5 + 5) = 20: equal Hypobar
	var r := Motto.replay(lines, _w(lines, {"1": 10, "3": 10, "2": 10, "4": 5, "5": 5}))
	eq(String(r["standing"]["words"]), "a", "equal Hypobar: the old one stands")


func test_backing_moves_with_the_latest_line() -> void:
	var lines := [_l(1, B + 1, "1", "📜 motto a"), _l(2, B + 2, "2", "📜 aye " + _tx(1)), _l(3, B + 3, "3", "📜 motto b"),
		_l(4, B + 4, "2", "📜 aye " + _tx(3))]
	var r := Motto.replay(lines, _w(lines, {"1": 1, "2": 50, "3": 1}))
	eq(String(r["standing"]["words"]), "b", "2's backing moved: b has 2 backers and 51 > 1")
	eq(int(r["mottos"][0]["backers"]), 1, "a kept its poster")


func test_unread_is_undecided_never_a_guess() -> void:
	var lines := [_l(1, B + 1, "1", "📜 motto a"), _l(2, B + 2, "2", "📜 motto b"), _l(3, B + 3, "3", "📜 aye " + _tx(2))]
	var r := Motto.replay(lines, _w(lines, {"1": 1, "2": 5}))  # 3's measure unread
	eq(String(r["state"]), "partial", "undecided")
	eq(int(r["stopped"]), B + 3, "from that line on")
	eq(String(r["standing"]["words"]), "a", "the last decided motto")
	eq(Motto.needs(r, _tx(2)), {}, "no claim on what b needs")
	eq(Motto.line_text(r["mottos"][1]), "2 backers · — Hypobar", "the measure says —")


func test_aye_for_an_unknown_motto_is_nothing() -> void:
	var lines := [_l(1, B + 1, "1", "📜 aye " + _tx(9)), _l(2, B + 2, "2", "📜 motto a")]
	var r := Motto.replay(lines, _w(lines, {"1": 1, "2": 1}))
	eq(int(r["standing"]["backers"]), 1, "the early aye backed nothing")
	eq(Motto.to_measure(lines).size(), 2, "both 📜 lines are measured")


func test_the_sign_says_what_stands() -> void:
	eq(Motto.sign_text({}, false), ["—", "the town's motto: not read"], "a failed read")
	eq(String(Motto.sign_text(Motto.replay([], {}), true)[0]), "no motto yet", "the invitation")
	var lines := [_l(1, B + 1, "1", "📜 motto hold fast", "Sunny"), _l(2, B + 2, "2", "📜 aye " + _tx(1))]
	var t := Motto.sign_text(Motto.replay(lines, _w(lines, {"1": 3, "2": 4})), true)
	eq(String(t[0]), "“hold fast”", "the words in quotes")
	check(String(t[1]).begins_with("Sunny and 1 backer · since block "), String(t[1]))
	eq(Motto.needs_text({}), "—", "unread")
	eq(Motto.needs_text({"backers": 2, "hypobar": BigInt.from_int(1203)}), "2 more backers and 1,203 more Hypobar behind it", "plain words")


func test_your_motto_on_the_now_line() -> void:
	var lines := [_l(1, B + 1, "1", "📜 motto old"), _l(2, B + 2, "2", "📜 motto mine")]
	var r := Motto.replay(lines, _w(lines, {"1": 10, "2": 4}))
	eq(Motto.goal_for(r, "2"), "📜 your motto “mine” needs 1 more backer and 7 more Hypobar behind it", "what yours needs")
	eq(Motto.goal_for(r, "1"), "", "yours stands: nothing to do")
	eq(Motto.goal_for(r, ""), "", "no Soul read: no claim")
	eq(String(NowLine.pick({"motto": "📜 x", "acts": [{"kind": "su", "doable": true, "title": "Su"}]})["kind"]), "motto", "before the acts")
	eq(String(NowLine.pick({"motto": "📜 x", "rise": {"state": "ok", "text": "t"}})["kind"]), "rise", "after a rising a Su makes")

