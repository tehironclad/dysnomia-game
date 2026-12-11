extends TestCase
## Her acronym game (WP 20.16): libStrings' RandomAcronym read at a round's block and CheckAcronym as the referee, as the
## node answered them (tests/golden/nym.json), the room line and the round's board.

var fx := {}


func _init() -> void:
	var f := FileAccess.open("res://tests/golden/nym.json", FileAccess.READ)
	fx = JSON.parse_string(f.get_as_text())


func _r(body: String) -> Dictionary:
	return Rpc.classify(HTTPRequest.RESULT_SUCCESS, 200, body.to_utf8_buffer())


func test_her_letters_at_a_block() -> void:
	for l in fx["letters"]:
		var got := Nym.letters_of(_r(String(l["body"])))
		eq(got, {"state": "read", "letters": String(l["letters"])}, "block %d" % int(l["block"]))
		eq((l["from"] as Array).size(), 3, "the same letters for three callers (recorded when the fixture was made)")
		eq(Nym.round_of(int(l["block"])), int(l["block"]), "a round's block is a multiple of %d" % Nym.ROUND_BLOCKS)
		eq(int(l["max"]), Nym.MAX_LENGTH, "recorded with the MaxLength the game asks for")
		var n := String(l["letters"]).length()
		check(n >= 2 and n <= Nym.LETTERS_MAX, "%s: 2…%d letters" % [l["letters"], Nym.LETTERS_MAX])
	for mx in fx["lengths"]["by_max"]:  # she deals 2…MaxLength − 1: never MaxLength itself
		for k in fx["lengths"]["by_max"][mx]:
			check(int(k) >= 2 and int(k) <= int(mx) - 1, "MaxLength %s dealt %s letters" % [mx, k])
	eq(fx["lengths"]["by_max"][str(Nym.MAX_LENGTH)].keys().size(), 5, "MaxLength %d deals all of 2–6 (her Nym's)" % Nym.MAX_LENGTH)
	eq(Nym.letters_of(_r(String(fx["max3"]["body"])))["letters"], "WO", "MaxLength 3 gives two letters (2…MaxLength − 1)")
	var m := Nym.letters_of(_r(String(fx["min3"]["body"])))
	eq(m["state"], "reverts")
	eq(m["why"], "MinimumLength3")
	eq(Nym.letters_of({})["state"], "unread")
	eq(Nym.letters_of(Rpc.classify(HTTPRequest.RESULT_SUCCESS, 503, PackedByteArray()))["state"], "unread", "no answer is never a revert")


func test_her_referee_and_our_mirror_agree() -> void:
	var n := 0
	for c in fx["check"]:
		var v = Nym.verdict_of(_r(String(c["body"])))
		eq(v, bool(c["want"]), "%s / %s" % [c["acronym"], c["phrase"]])
		eq(Nym.fits(String(c["acronym"]), String(c["phrase"])), bool(c["want"]), "the mirror on %s / %s" % [c["acronym"], c["phrase"]])
		n += 1
	eq(n, 21)
	eq(Nym.verdict_of({}), null, "unread is never false")
	eq(Nym.hint("QLA", "quiet little apples"), "")
	eq(Nym.hint("QLA", "quiet  little apples"), "single spaces only, none at the ends (the rule)")
	eq(Nym.hint("QLA", "quiet little"), "2 words for 3 letters")
	eq(Nym.hint("QLA", "quiet big apples"), "the first letters don't spell QLA")
	eq(Nym.hint("QLA", ""), "one word for each of Q · L · A")
	eq(Nym.hint("", "x"), "the letters aren't read yet")


func test_rounds_lines_and_the_board() -> void:
	eq(Nym.round_of(28264448), 28264440)
	eq(Nym.round_of(28264440), 28264440)
	eq(Nym.round_of(0), -1)
	eq(Nym.blocks_left(28264440, 28264448), 52)
	eq(Nym.blocks_left(28264440, 28264600), 0)
	check(not Nym.in_round(28264440, 28264440), "written before the letters could be read")
	check(Nym.in_round(28264440, 28264441) and Nym.in_round(28264440, 28264500))
	check(not Nym.in_round(28264440, 28264501))
	var line := Nym.line_of(28264440, " we often use very good ")
	eq(line, "🔤 nym 28264440 we often use very good")
	eq(Nym.parse(line), {"round": 28264440, "phrase": "we often use very good"})
	eq(Nym.parse("🔤 nym 28264441 we often"), {}, "not a round's block")
	eq(Nym.parse("🔤 nym 28264440"), {})
	eq(Nym.parse("nym 28264440 we"), {})
	eq(Nym.parse("🔤 nym 28264440  we often use very good")["phrase"], " we often use very good", "kept as written: her referee decides")
	var lines := [
		{"text": "🔤 nym 28264440 we often use very good", "block": 28264452, "tx": "0x01", "soul": "11", "name": "maria"},
		{"text": "🔤 nym 28264440 wild orange umbrellas very green", "block": 28264445, "tx": "0x02", "soul": "22", "name": "bea"},
		{"text": "🔤 nym 28264440 we often use very good", "block": 28264460, "tx": "0x03", "soul": "11", "name": "maria"},
		{"text": "🔤 nym 28264440 way out", "block": 28264470, "tx": "0x04", "soul": "33", "name": "cy"},
		{"text": "🔤 nym 28264440 too late now really", "block": 28264501, "tx": "0x05", "soul": "33", "name": "cy"},
		{"text": "🔤 nym 28264380 quiet little apples", "block": 28264390, "tx": "0x06", "soul": "33", "name": "cy"},
		{"text": "🔤 nym 28264440 said over the server", "block": -1, "tx": "", "soul": "", "name": "dee", "source": "say"},
		{"text": "gm", "block": 28264450, "tx": "0x07", "soul": "11", "name": "maria"},
	]
	var ans := Nym.answers(lines, 28264440)
	eq(ans.map(func(a): return String(a["who"])), ["bea", "maria", "cy"], "oldest first, once per speaker and phrase, in the round only")
	var b := Nym.board(ans, {"wild orange umbrellas very green": true, "we often use very good": true, "way out": false})
	eq(b.map(func(r): return String(r["mark"])), ["✓", "✓", "✗"])
	eq(b.map(func(r): return bool(r["first"])), [true, false, false], "the first to fit (ours)")
	var u := Nym.board(ans, {})
	eq(u.map(func(r): return String(r["mark"])), ["—", "—", "—"], "unread: no verdict, no first")
	eq(Nym.spaced("WOUVG"), "W · O · U · V · G")
	check(Contracts.STRINGS == "0x4ab87f1dbdf6f741ed8bf481c7346103a86f1068")
	eq(Abi.encode_call("RandomAcronym(uint8)", [6]).left(10), "0x7dbbd60f")


func test_the_board_waits_for_the_rooms_lines() -> void:
	var rnd := 28264680
	check(not Nym.covered(false, 100, false, -1, rnd), "nothing read yet: —")
	check(Nym.covered(true, 28000000, false, 28100000, rnd), "read back past the round's start")
	check(Nym.covered(true, rnd + 1, false, -1, rnd), "read from the round's first block")
	check(not Nym.covered(true, rnd + 30, false, -1, rnd), "the scan stopped inside the round: —, never none yet")
	check(Nym.covered(true, rnd + 30, true, rnd - 5, rnd), "capped, but its oldest line is older than the round")
	check(not Nym.covered(true, rnd + 30, true, rnd + 2, rnd), "capped inside the round: —")
	check(not Nym.covered(true, 0, false, -1, -1), "no round")
