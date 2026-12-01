extends TestCase
## Folklore Duel (Phase 9 WP 9.10): the deck is real NoNukes partners, the stats are labelled game
## stats, ㊵ is never a card, no buy/price copy, and the round rules.

const FD := "res://scripts/arcade/folklore_duel.gd"
const PKI_TESTER := "0x3827e9035d94ad636d006288683ade2294f210a5"


func test_deck_is_real_and_clean() -> void:
	var s = load(FD)
	var cards: Array = s.cards()
	check(cards.size() >= 200, "a deck of NoNukes partners (%d)" % cards.size())
	for c in cards:
		check(String(c["pool"]).length() == 42 and String(c["token"]).length() == 42, "%s: pool and token are addresses" % c["symbol"])
		check(String(c["token"]) != PKI_TESTER, "㊵ is never a game piece (WP 9.13)")
		check(String(c["symbol"]) != "", "a symbol")


func test_stats_are_deterministic_game_stats() -> void:
	var s = load(FD)
	var c: Dictionary = s.cards()[0]
	eq(s.stats_of(c["token"]), s.stats_of(c["token"]), "the same card, the same stats")
	for card in s.cards():
		for v in s.stats_of(card["token"]):
			check(v >= 1 and v <= 9, "stats 1..9")
	var g: ArcadeGame = load(FD).new()
	check(g.blurb().contains("not chain data"), "the label is on the cabinet")
	g.free()


func test_no_buy_or_price_copy() -> void:
	for path in [FD, "res://scripts/arcade/dive/folklore_duel_world.gd"]:
		var src := FileAccess.get_file_as_string(path).to_lower()
		for bad in ["buy", "swap", "price", "pump", "moon"]:
			# The header comment says these are absent; the code mustn't contain them otherwise.
			var n := src.count(bad)
			var allowed := 1 if bad in ["buy", "swap", "price"] else 0
			check(n <= allowed, "%s: '%s' appears %d times" % [path.get_file(), bad, n])


func test_round_rules() -> void:
	var s = load(FD)
	eq(s.judge(7, 3, 0, 0), 1)
	eq(s.judge(2, 5, 0, 0), -1)
	eq(s.judge(4, 4, 6, 2), 1, "a tie goes to the dice")
	eq(s.judge(4, 4, 3, 3), -1, "a dice tie: the Folklore keeps its card")
	var g = load(FD).new()
	g.start(21)
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	var a: Array = g.my_stats()
	var b: Array = g.their_stats()
	g.scripted_input = ArcadeGame.IN_FIRE
	g.step(ArcadeGame.DT)
	g.scripted_input = 0
	eq(g.phase, "show")
	if a[0] > b[0]:
		check(g.score > 0 and g.lives == 3, "a win scores")
	elif b[0] - a[0] >= 3:
		check(g.lives == 2, "a heavy loss is a wound")
	elif a[0] < b[0]:
		check(g.lives == 3, "a near thing costs no life")
	g.free()
