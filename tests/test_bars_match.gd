extends TestCase
## Cards across the table (WP 17.4): BarsMatch (the Bars Duel between two players), its replay over the game server
## (NetMatch kind "bars"), and DeckLine (a deck as one room line, checked against the chain's bars at its block). No network.

const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const ROOM := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const H1 := "0xabababababababababababababababababababababababababababababababab"


static func _q(i: int) -> String:
	return "0x%08x" % (0xa0000000 + i) + "00".repeat(16)


static func _card(i: int, hypo: String, epi: String, owner := A) -> Dictionary:
	return BarDeck.card(_q(i), "Q%d" % i, BigInt.from_decimal(hypo), BigInt.from_decimal(epi), 900, owner)


## A strong deck (a whale's bars) and a weak one (a newcomer's).
static func _decks() -> Array:
	var big: Array = []
	for i in 5:
		big.append(_card(i, "1" + "0".repeat(9 + i), "1" + "0".repeat(4 + i)))
	var small := [_card(20, "40", "3", B), _card(21, "900", "11", B)]
	return [big, small]


static func _block(unix_s: int) -> Dictionary:
	return {"hash": "0x" + str(unix_s).sha256_text(), "number": unix_s - 1_700_000_000 + 900}


func _rec(log: Array, stake := "") -> Dictionary:
	return {"id": "b1a2b3c4", "game": "bars", "players": [A, B], "names": ["Ann", "Bo"], "stake": stake, "room": ROOM,
		"door": "arcade", "created": 1_700_000_000_000, "log": log}


func _e(seq: int, by: int, op: String, a: Array = []) -> Dictionary:
	return {"seq": seq, "by": by, "op": op, "a": a, "t": 1_700_000_000_000 + seq * 5000}


func test_draws_are_the_hash() -> void:
	eq(BarsMatch.draw_index(H1, "1:p", 7), BarsMatch.draw_index(H1, "1:p", 7), "the same block, the same card")
	eq(BarsMatch.draw_index(H1.to_upper().replace("0X", "0x"), "1:p", 7), BarsMatch.draw_index(H1, "1:p", 7), "case does not matter")
	eq(BarsMatch.draw_index(H1, "x", 0), -1)
	var seen := {}
	for i in 60:
		var j := BarsMatch.draw_index(H1, "%d:o" % i, 5)
		check(j >= 0 and j < 5)
		seen[j] = true
	eq(seen.size(), 5, "every card can come up")


func test_a_round_by_the_rules() -> void:
	var d := _decks()
	var g := BarsMatch.new()
	check(g.deal(H1, 900, d[0], d[1])["ok"])
	check(g.dealt and not g.over())
	eq(g.turn, 0, "the challenger picks first")
	check(not g.card_of(0).is_empty(), "the picker's card is drawn by the deal")
	check(g.card_of(1).is_empty(), "the other card waits for the block after the pick")
	check(not g.pick(1, 0, H1)["ok"], "not your pick")
	check(not g.pick(0, 2, H1)["ok"], "no such stat")
	check(not g.pick(0, 0, "0x12")["ok"], "no card block")
	var r := g.pick(0, 0, "0x" + "cd".repeat(32), 905)
	check(r["ok"])
	eq(g.round_n, 1)
	var h: Dictionary = g.history[0]
	eq(int(h["picker"]), 0)
	eq(int(h["block"]), 905)
	eq(int(h["result"]), 0, "the whale's RAVEN beats the newcomer's")
	eq(int(h["wound"]), 1, "by four floors or more: a wound")
	eq(g.wounds, [0, 1])
	eq(g.won, [1, 0])
	eq(g.turn, 1, "the pick passes")
	check(not g.card_of(1).is_empty() and g.card_of(0).is_empty(), "the next picker's card, from the same block")
	var txt := BarsMatch.round_text(h, ["Ann", "Bo"])
	check(txt.begins_with("Ann picks RAVEN: Q") and txt.contains(" fl vs Q2") and txt.ends_with("Ann takes it · a wound"), txt)


func test_three_wounds_end_it() -> void:
	var d := _decks()
	var g := BarsMatch.new()
	g.deal(H1, 900, d[0], d[1])
	var n := 0
	while not g.over() and n < 40:
		n += 1
		check(g.pick(g.turn, 0, "0x" + ("%064x" % n))["ok"])
	check(g.over())
	eq(g.winner, 0, "the stronger deck wins")
	check(int(g.wounds[1]) == BarsMatch.LIVES or g.round_n == BarsMatch.ROUNDS, "three wounds, or the rounds ran out")
	check(not g.pick(g.turn, 0, H1)["ok"], "nothing after the end")


func test_equal_decks_count_rounds() -> void:
	var same := [_card(1, "5000", "70")]
	var g := BarsMatch.new()
	g.deal(H1, 900, same, same.duplicate(true))
	for i in BarsMatch.ROUNDS:
		var r := g.pick(g.turn, i % 2, "0x" + ("%064x" % (i + 1)))
		eq(int(r["result"]), -1, "bars exactly equal take nothing")
	check(g.over())
	eq(g.winner, 2, "a push")
	check(g.why.contains("0 rounds each"), g.why)


func test_no_bars_no_contest() -> void:
	var g := BarsMatch.new()
	var r := g.deal(H1, 900, _decks()[0], [])
	check(r["ok"])
	eq(g.winner, 2)
	check(g.why.begins_with("no contest"), g.why)


func test_net_match_replays_identically() -> void:
	var d := _decks()
	var decks := func(_b): return [d[0].duplicate(true), d[1].duplicate(true)]
	var log := [_e(1, 0, "sit"), _e(2, 1, "sit"), _e(3, 0, "pick", [0]), _e(4, 0, "pick", [1]), _e(5, 1, "pick", [1]),
		_e(6, 0, "pick", [5]), _e(7, 0, "pick", [1])]
	var a := NetMatch.replay(_rec(log), _block, decks)
	var b := NetMatch.replay(_rec(log), _block, decks)
	eq(a.digest(), b.digest(), "two machines, one outcome")
	var g: BarsMatch = a.m["game"]
	eq(g.deck_block, int(a.m["deal_block"]), "the decks are read at the deal block")
	eq(g.round_n, 3, "Ann's second pick in a row and the stat 5 were refused")
	eq(int(g.history[1]["picker"]), 1)
	# A different deck on one machine: the digests differ, so the server calls it disputed.
	var other := func(_b): return [d[0].slice(0, 3), d[1].duplicate(true)]
	check(NetMatch.replay(_rec(log), _block, other).digest() != a.digest(), "a deck read differently is caught")


func test_net_match_waits_for_the_decks() -> void:
	var nm := NetMatch.new(_rec([]))
	check(nm.needs_block() > 0, "the deal block first")
	check(nm.deal(_block(nm.needs_block())))
	eq(nm.needs_block(), -1)
	check(nm.needs_decks() > 0, "then both decks at that block")
	var r := nm.apply(_e(1, 0, "pick", [0]), _block(1_700_000_010))
	check(not r["ok"] and String(r["why"]).contains("decks"), "no move before the decks")
	check(nm.give_decks(_decks()[0], []))
	check(nm.over(), "a player with no bars: no contest")
	check(nm.m["push"])
	eq(nm.winner_index(), 2)


func test_no_contest_drops_the_stake() -> void:
	var nm := NetMatch.replay(_rec([_e(1, 0, "stake_ok"), _e(2, 1, "stake_ok")], "5"), _block, func(_b): return [_decks()[0], []])
	check(nm.over())
	check(BigInt.is_zero(nm.m["stake"]), "nobody owes a stake on a game that could not be played")
	check(Wager.debt(nm.m).is_empty())


func test_a_won_game_carries_its_stake() -> void:
	var d := _decks()
	var log := [_e(1, 0, "stake_ok"), _e(2, 1, "stake_ok")]
	var seq := 3
	var who := 0
	for i in 30:
		log.append(_e(seq, who, "pick", [0]))
		seq += 1
		who = 1 - who
	var nm := NetMatch.replay(_rec(log, "2"), _block, func(_b): return [d[0], d[1]])
	check(nm.over())
	eq(nm.m["winner"], A)
	check(not Wager.debt(nm.m).is_empty(), "the loser owes the agreed stake, honour-bound")


func test_invites_know_the_game() -> void:
	check(InviteBook.game_ok("bars"))
	eq(InviteBook.title_of("bars"), "Bars Duel")
	check(InviteBook.ops_for("bars").has("pick") and InviteBook.ops_for("bars").has("concede"))
	eq(RoomVerbs.parse("arcade", "/deck")["verb"], "deck")
	eq(RoomVerbs.parse("arcade", "/bars")["verb"], "deck")
	check(RoomVerbs.table("arcade").size() <= RoomVerbs.MAX)


# --- the deck as a room line -----------------------------------------------------------------------------------------

func test_deck_line_round_trip() -> void:
	var d: Array = _decks()[0]
	var s := DeckLine.line(d, 28_258_795)
	check(s.begins_with("🃏 deck {\"b\":28258795,\"n\":5,\"c\":{"), s)
	check(s.length() <= DeckLine.MAX_LEN)
	var p := DeckLine.parse(s)
	eq(int(p["block"]), 28_258_795)
	eq(int(p["n"]), 5)
	eq((p["cards"] as Array).size(), 5)
	eq(p["cards"][0], [DeckLine.code_of(String(d[0]["qing"])), int(d[0]["floors"][0]), int(d[0]["floors"][1])], "in the line's order")
	eq(DeckLine.line([], 5), "", "an empty deck posts nothing")
	eq(DeckLine.line(d, -1), "", "an unread block posts nothing")


func test_a_big_deck_fits_one_line() -> void:
	var d: Array = []
	for i in 40:
		d.append(_card(i, "1" + "0".repeat(5 + i % 9), "1" + "0".repeat(2 + i % 5)))
	var s := DeckLine.line(d, 28_000_000)
	check(s.length() <= DeckLine.MAX_LEN, "%d chars" % s.length())
	var p := DeckLine.parse(s)
	eq(int(p["n"]), 40, "the count is the whole deck")
	check((p["cards"] as Array).size() <= DeckLine.MAX)


func test_deck_line_checks() -> void:
	var d: Array = _decks()[0]
	var p := DeckLine.parse(DeckLine.line(d, 1000))
	var ok := DeckLine.check(p, d, 1001)
	check(ok["ok"], str(ok))
	for row in ok["rows"]:
		eq(row["mark"], "✓")
	# The chain says otherwise: a floor that changed, a card that isn't there, a count that differs.
	var other := d.duplicate(true)
	other[0] = _card(0, "7", "7")
	other.remove_at(4)
	var bad := DeckLine.check(p, other, 1001)
	check(not bad["ok"])
	eq(bad["rows"][0]["mark"], "✗")
	check(String(bad["rows"][0]["why"]).begins_with("the chain says"))
	eq(bad["rows"][4]["mark"], "✗")
	check(not bad["n_ok"])
	var future := DeckLine.check(p, d, 999)
	check(not future["ok"] and String(future["why"]).contains("after the line's own block"), "a deck from the line's future")


func test_deck_line_parse_refuses() -> void:
	for bad in ["🃏 deck {}", "🃏 deck not json", "deck {\"b\":1,\"n\":1,\"c\":{\"aaaaaaaa\":[1,1]}}",
			"🃏 deck {\"b\":1,\"n\":1,\"c\":{\"AAAAAAAA\":[1,1]}}", "🃏 deck {\"b\":1,\"n\":1,\"c\":{\"aaaaaaaa\":[17,1]}}",
			"🃏 deck {\"b\":0,\"n\":1,\"c\":{\"aaaaaaaa\":[1,1]}}", "🃏 deck {\"b\":1,\"n\":1,\"c\":{\"aaaaaaaa\":[1,1],\"bbbbbbbb\":[1,1]}}",
			"🃏 deck {\"b\":1.5,\"n\":1,\"c\":{\"aaaaaaaa\":[1,1]}}"]:
		eq(DeckLine.parse(bad), {}, bad)


func test_table_texts() -> void:
	eq(BarsTable.deck_text({}).contains("Reading your bars"), true)
	check(BarsTable.deck_text({"ok": true, "deck": [], "no_yue": true, "block": 5}).contains("first Su"))
	var s := BarsTable.deck_text({"ok": true, "deck": _decks()[0], "block": 28_258_795})
	check(s.contains("5 cards at block 28,258,795"), s)
	check(s.contains("ROOM LINE[/color]  🃏 deck {"), s)
	check(BarsTable.checks_text([]).contains("None"))
	var line := {"text": DeckLine.line(_decks()[0], 1000), "block": 1001, "name": "Ann"}
	var res := DeckLine.check(DeckLine.parse(line["text"]), _decks()[0], 1001)
	var t := BarsTable.checks_text([{"line": line, "state": "ok", "res": res}])
	check(t.contains("✓") and t.contains("Ann · line block 1,001 · deck block 1,000 · 5 of 5 cards"), t)
	check(BarsTable.checks_text([{"line": line, "state": "failed", "res": {"why": "CHAN.Yan: —"}}]).contains("— Ann"))
