extends TestCase
## Your deck is your bars (BarDeck) and the Bars Duel that plays it: a card per QING with bars, its floors from the real
## numbers, equal floors settled by the exact bars, every empty state named, Dysnomia's deck from the shipped snapshot.

const BD := "res://scripts/arcade/bars_duel.gd"
const Q1 := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const Q3 := "0x3333333333333333333333333333333333333333"


func _b(dec: String) -> PackedInt64Array:
	return BigInt.from_decimal(dec)


func test_one_card_per_qing_with_bars() -> void:
	var bars := {Q1: [_b("1028939769"), _b("4000")], Q2: [_b("26"), _b("0")], Q3: [_b("0"), _b("0")]}
	var deck := BarDeck.of_bars(bars, 28243323, {Q1: "RatKing QING"})
	eq(deck.size(), 2, "a QING with no bars deals no card")
	eq(deck[0]["qing"], Q1, "strongest first")
	eq(deck[0]["name"], "RatKing QING")
	eq(deck[1]["name"], "0x2222…2222", "no name known: the short address")
	eq(deck[0]["floors"], [BarColumns.floors_for(_b("1028939769")), BarColumns.floors_for(_b("4000"))], "floors as the towers build them")
	eq(deck[0]["floors"], [13, 6])
	eq(deck[1]["floors"], [2, 0], "a zero Epibar plays as 0 floors")
	eq([deck[0]["owner"], deck[0]["block"]], [BarDeck.YOU, 28243323])
	eq(BarDeck.exact_text(deck[0], 0), "1,028,939,769")
	eq(BarDeck.of_bars(bars, 1).map(func(c): return c["qing"]), BarDeck.of_bars(bars, 1).map(func(c): return c["qing"]), "the same bars, the same deck")


func test_floors_then_exact_bars() -> void:
	var a := BarDeck.card(Q1, "a", _b("5000"), _b("10"), 1, BarDeck.YOU)
	var b := BarDeck.card(Q2, "b", _b("6000"), _b("10"), 1, BarDeck.HOUSE)
	eq([a["floors"][0], b["floors"][0]], [6, 6], "the same floors")
	eq(BarDeck.compare(a, b, 0), -1, "same floors: the bigger exact Hypobar wins")
	eq(BarDeck.compare(b, a, 0), 1)
	eq(BarDeck.compare(a, b, 1), 0, "exactly equal: nobody (the dice decide)")
	var c := BarDeck.card(Q3, "c", _b("900000"), _b("1"), 1, BarDeck.YOU)
	eq(BarDeck.compare(c, a, 0), 1, "more floors wins")


func test_every_empty_state_is_named() -> void:
	var no_wallet := BarDeck.blocker("", -1, 0)
	var unread := BarDeck.blocker("0xabc", -1, 0)
	var empty := BarDeck.blocker("0xabc", 100, 0)
	check(no_wallet.contains("Connect a wallet"), no_wallet)
	check(unread.contains("Reading"), unread)
	check(empty.contains("one Su"), empty)
	check(no_wallet != unread and unread != empty, "three different states, never a zero")
	eq(BarDeck.blocker("0xabc", 100, 3), "")


func test_dysnomias_deck_is_the_snapshot() -> void:
	var recs := {}
	for a in DevelopmentSnapshot.addresses():
		recs[a] = DevelopmentSnapshot.lookup(a)
	var house := BarDeck.of_snapshot(recs)
	check(house.size() >= 20, "a card per measured territory (%d)" % house.size())
	for c in house:
		eq(c["owner"], BarDeck.HOUSE)
		check(int(c["block"]) > 0, "every card has its block")
		check(int(c["floors"][0]) >= 0 and int(c["floors"][0]) <= 16, "floors 0..16")


func _duel(mine: Array, house: Array):
	var g = load(BD).new()
	g.use_decks(mine, house)
	return g


func test_bars_duel_round() -> void:
	var mine := [BarDeck.card(Q1, "Mine QING", _b("6000"), _b("10"), 7, BarDeck.YOU)]
	var house := [BarDeck.card(Q2, "Theirs QING", _b("5000"), _b("900000"), 9, BarDeck.HOUSE, 3)]
	var g = _duel(mine, house)
	eq(g.start_blocker(), "")
	eq(g.stat_count(), 2)
	eq(g.stat_names(), ["RAVEN", "EAGLE"])
	g.start(7)
	eq([g.mine, g.theirs], [0, 1], "your card from your pile, Dysnomia's from its own")
	eq(g.card_title(0), "Mine", "the title drops ' QING'")
	eq(g.card_sub(1), "3 players' bars")
	eq(g.card_foot(0), "block 7")
	eq(g.stat_text(0, 0), "6 fl")
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	g.scripted_input = ArcadeGame.IN_FIRE  # RAVEN: 6 fl vs 6 fl, 6,000 beats 5,000
	g.step(ArcadeGame.DT)
	eq(g.phase, "show")
	check(g.verdict.contains("EXACT BARS") and g.verdict.contains("BEATS"), g.verdict)
	eq(g.lives, 3)
	check(g.score > 0, "a win scores")
	g.free()


func test_bars_duel_eagle_wound() -> void:
	var mine := [BarDeck.card(Q1, "m", _b("6000"), _b("10"), 7, BarDeck.YOU)]
	var house := [BarDeck.card(Q2, "h", _b("5000"), _b("900000"), 9, BarDeck.HOUSE, 1)]
	var g = _duel(mine, house)
	g.start(3)
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	g.scripted_input = ArcadeGame.IN_RIGHT  # EAGLE: 2 fl vs 9 fl
	g.step(ArcadeGame.DT)
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	eq(g.pick, 1)
	g.scripted_input = ArcadeGame.IN_FIRE
	g.step(ArcadeGame.DT)
	check(g.verdict.begins_with("EAGLE 2 fl LOSES TO 9 fl") and g.verdict.contains("A WOUND"), g.verdict)
	eq(g.lives, 2, "lose by 4 floors or more: a wound")
	g.free()


func test_no_deck_no_run() -> void:
	var house := [BarDeck.card(Q2, "h", _b("5000"), _b("10"), 9, BarDeck.HOUSE)]
	var g = _duel([], house)
	check(g.start_blocker() != "", "an empty deck can't spend a credit")
	check(not g.can_deal())
	g.attract()
	g.scripted_input = ArcadeGame.IN_FIRE
	for i in 10:
		g.step(ArcadeGame.DT)
	eq([g.mine, g.round_n], [-1, 0], "nothing is dealt, nothing invented")
	eq(g.empty_lines()[0], "YOUR DECK IS YOUR BARS")
	g.free()


func test_bars_duel_copy() -> void:
	var src := FileAccess.get_file_as_string(BD).to_lower()
	for bad in ["pump", "moon", "price"]:
		eq(src.count(bad), 0, "no '%s' in the Bars Duel" % bad)
	check(ArcadeCatalog.GAMES.any(func(e): return e["id"] == "bars_duel"), "on the arcade's list")
