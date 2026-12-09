extends TestCase
## Her FET ATLAS (FetAtlas, read from The QFNs Book by tools/fet_atlas.py) and the ATLAS Duel that plays it: every card
## present, her counts, her figures on known cards, her organism rule, and the duel's rounds on her figures.

const AD := "res://scripts/arcade/atlas_duel.gd"


func test_her_atlas_is_whole() -> void:
	eq(FetAtlas.count(), 5790, "5,790 cards")
	var kinds := {}
	var seen := {}
	for n in range(1, FetAtlas.count() + 1):
		var c := FetAtlas.card(n)
		eq(int(c["n"]), n)
		seen[n] = true
		kinds[c["kingdom"]] = int(kinds.get(c["kingdom"], 0)) + 1
		check(int(c["edo"]) >= 0 and int(c["edo"]) <= 21 and int(c["yi"]) >= 0 and int(c["yi"]) <= 63, "FET-%d: EDO and YI in range" % n)
		eq(int(c["work"]), 6500000 + 137 * (n - 1), "her Work sequence")
	eq(kinds, {"machine": 1091, "plant": 837, "animal": 2911, "fungal": 951}, "her kingdom badges (as /kingdoms counts them)")
	eq(seen.size(), 5790)
	eq(FetAtlas.card(0), {})
	eq(FetAtlas.card(5791), {})


func test_known_cards_as_printed() -> void:
	var q := FetAtlas.card(7)  # vol I p. 61
	eq(q["title"], "Quartz Meniscus Optical Refractometry &")
	eq([q["kingdom"], q["role"], q["layer"], q["pkg"], q["uc"]], ["machine", "MONIAC Hydraulic / Dynamo", "L8", "PLL22", 0])
	eq([q["yi"], q["yi_name"], q["upper"], q["lower"], q["edo"]], [4, "Chien(Modesty)", "Qian:Heaven", "Xun:Wind", 6])
	eq([q["work"], q["rec"], q["tube"]], [6500822, [3, 5, 1], "DUG 12AX7"])
	var p := FetAtlas.card(3000)  # vol II
	eq([p["title"], p["kingdom"], p["pkg"], p["yi"], p["edo"], p["rec"]], ["Pterotrachea Flume Synthesizer", "plant", "TSSOP56", 62, 7, [6, 3, 1]])
	eq(FetAtlas.yi_parts("Chien(Modesty)"), ["Chien", "Modesty"])


func test_her_organism_rule() -> void:
	eq(FetAtlas.organism(1), 1)
	eq(FetAtlas.organism(18), 18)
	eq(FetAtlas.organism(19), 1)
	var per := {}
	for n in range(1, 5791):
		var k := FetAtlas.organism(n)
		per[k] = int(per.get(k, 0)) + 1
	for k in range(1, 19):
		eq(per[k], 322 if k <= 12 else 321, "organism %d's share" % k)
	eq(FetAtlas.organism_name(7), "Chironex")


func test_rec_compares_figure_by_figure() -> void:
	check(FetAtlas.rec_key([3, 5, 1]) > FetAtlas.rec_key([2, 7, 3]), "the first figure decides")
	check(FetAtlas.rec_key([3, 5, 1]) < FetAtlas.rec_key([3, 6, 1]), "then the second")
	eq(FetAtlas.rec_text([3, 5, 1]), "3·5·1")


func test_atlas_duel() -> void:
	var g = load(AD).new()
	eq(g.title(), "ATLAS Duel")
	eq(g.deck_size(), 5790)
	eq(g.stats_at(6), [6, 4, 351], "FET-0007: EDO 6, YI #04, REC 3·5·1")
	eq([g.stat_text(6, 0), g.stat_text(6, 1), g.stat_text(6, 2)], ["6/22", "#04", "3·5·1"])
	check(g.card_title(6).ends_with("FET-0007"), g.card_title(6))
	eq(g.card_foot(6), "D1 Perkins · LAMBDA", "her suit and verb on the card")
	g.start(5790)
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
	elif b[0] - a[0] >= 6:
		check(g.lives == (3 if g.verb_of(g.mine) == "QUOTE" else 2), "a heavy loss is a wound (QUOTE freezes it)")
	elif a[0] < b[0]:
		check(g.lives == 3, "a near thing costs no life")
	check(g.verdict.begins_with("EDO "), g.verdict)
	g.free()


## Local cards (WP 13.9): every hexagram deals its own cards; a territory's hand is its hexagram's (Entropy mod 64).
func test_local_cards() -> void:
	var total := 0
	for yi in 64:
		var cs := FetAtlas.of_yi(yi)
		check(cs.size() >= 9 and cs.size() <= 174, "hexagram %d: %d cards" % [yi, cs.size()])
		for n in cs.slice(0, 3):
			eq(int(FetAtlas.card(n)["yi"]), yi)
		total += cs.size()
	eq(total, 5790, "every card in exactly one hexagram")
	eq(FetAtlas.of_yi(64), [])
	eq(FetAtlas.local({}), {}, "unread: no hand, never a guessed hexagram")
	var l := FetAtlas.local({"entropy": "68"})  # 68 mod 64 = 4
	eq(l["yi"], 4)
	eq(l["cards"], FetAtlas.of_yi(4))
	check(String(l["name"]) != "" and not String(l["name"]).contains("("), l["name"])


func test_atlas_duel_deals_the_local_hand() -> void:
	var g = load(AD).new()
	g.use_local({"entropy": "68"})
	g.start(7)
	var mine := {}
	for r in 30:
		eq(int(g.stats_at(g.mine)[1]), 4, "your card is this land's hexagram")
		mine[g.mine] = true
		g._draw_pair()
	check(mine.size() > 5, "dealt across the hand, not one card")
	check(g.dealer_line().contains("#04"), g.dealer_line())
	var w = load(AD).new()
	w.use_local({})
	w.start(7)
	check(w.dealer_line().contains("5,790 cards"), "unread: the whole ATLAS")
	g.free()
	w.free()



## Her identifier grammar (WP 20.9): every card's duality (her engine), verb, half and guardian, as printed.
func test_her_suits_verbs_and_halves() -> void:
	var c1 := FetAtlas.card(1)
	eq([c1["duality"], c1["stem"], c1["verb"], c1["half"], c1["guardian"]], [2, "Gurney", "CONS", "a", "水位律動器"],
		"FET-0001: ATLAS_P00_L0_YI08_D2_Gurney_Vol1_CONS_S0001, WMQ(30 'a'), her water-level pulser")
	eq([FetAtlas.card(2)["duality"], FetAtlas.card(2)["verb"], FetAtlas.card(2)["half"]], [3, "CDR", "d"], "FET-0002: D3 CDR, WMQ(32 'd')")
	var a := FetAtlas.of_half("a")
	var d := FetAtlas.of_half("d")
	eq([a.size(), d.size()], [2895, 2895], "her two halves")
	eq(a.size() + d.size(), FetAtlas.count())
	var counts := {}
	var verbs := {}
	for n in FetAtlas.count():
		var c := FetAtlas.card(n + 1)
		counts[int(c["duality"])] = int(counts.get(int(c["duality"]), 0)) + 1
		verbs[String(c["verb"])] = int(verbs.get(String(c["verb"]), 0)) + 1
		if n % 97 == 0:
			eq(String(c["stem"]), FetAtlas.STEMS[int(c["duality"])], "one stem per duality")
	for k in range(1, 8):
		check(int(counts[k]) >= 826 and int(counts[k]) <= 828, "D%d: %d" % [k, int(counts[k])])
	eq(verbs, {"CAR": 917, "CDR": 518, "CONS": 528, "EVAL": 940, "APPLY": 512, "QUOTE": 902, "LAMBDA": 530, "DEFUN": 943})
	# Her seven engines: each duality's stem names exactly one of EngineSim's.
	var seen := {}
	for k in range(1, 8):
		var e := FetAtlas.engine_of(k)
		check(e >= 0 and not seen.has(e), "D%d → engine %d" % [k, e])
		seen[e] = true
		eq(FetAtlas.duality_of_engine(e), k)
	eq(FetAtlas.engine_of(0), -1)
	check(String(EngineSim.ENGINES[FetAtlas.engine_of(2)]["name"]).contains("Gurney"))
	eq(FetAtlas.home_suit(null), 0, "unread: no home suit")
	eq(FetAtlas.home_suit(4), FetAtlas.duality_of_engine(EngineSim.engine_for(4)))


func test_her_verbs_act() -> void:
	eq(load(AD).rec_for([3, 5, 1], "CAR"), 3, "CAR: the stator")
	eq(load(AD).rec_for([3, 5, 1], "CDR"), 51, "CDR: the rotor")
	eq(load(AD).rec_for([3, 5, 1], "EVAL"), 351)
	eq(load(AD).home_break(2, 5, 2), 1)
	eq(load(AD).home_break(2, 5, 5), -1)
	eq(load(AD).home_break(2, 2, 2), 0)
	eq(load(AD).home_break(2, 5, 0), 0)
	var quote := -1
	var cons := -1
	var car := -1
	for n in FetAtlas.of_half("a"):
		var c := FetAtlas.card(int(n))
		if quote < 0 and String(c["verb"]) == "QUOTE" and int(c["edo"]) <= 4:
			quote = int(n) - 1
		if cons < 0 and String(c["verb"]) == "CONS" and int(c["edo"]) >= 20:
			cons = int(n) - 1
		if car < 0 and String(c["verb"]) == "CAR":
			car = int(n) - 1
	var high := -1
	var low := -1
	for n in FetAtlas.of_half("d"):
		var c := FetAtlas.card(int(n))
		if high < 0 and int(c["edo"]) >= 18:
			high = int(n) - 1
		if low < 0 and int(c["edo"]) <= 2:
			low = int(n) - 1
	var g = load(AD).new()
	g.start(11)
	# QUOTE: a heavy loss is frozen, no wound.
	g.mine = quote
	g.theirs = high
	g.pick = 0
	g._play()
	eq(g.lives, 3, "QUOTE freezes it")
	check(g.verdict.ends_with("QUOTE: FROZEN"), g.verdict)
	# CONS: a win takes two more cards.
	g._deal()
	g.mine = cons
	g.theirs = low
	g.pick = 0
	var w0: int = g.wins
	g._play()
	eq(g.wins - w0, 4, "CONS pairs")
	check(g.verdict.ends_with("CONS: A PAIR"), g.verdict)
	# CAR: both cards' Rec read by their first figure.
	g._deal()
	g.mine = car
	eq(g.my_stats()[2], int(FetAtlas.card(car + 1)["rec"][0]))
	eq(g.their_stats()[2], int(FetAtlas.card(g.theirs + 1)["rec"][0]))
	check(g.stat_text(car, 2).ends_with("·–·–"), g.stat_text(car, 2))
	# The halves: yours Zorse, the ATLAS's Turtle; in a territory the home suit is its engine's.
	for r in 20:
		g._draw_pair()
		eq([String(FetAtlas.card(g.mine + 1)["half"]), String(FetAtlas.card(g.theirs + 1)["half"])], ["a", "d"])
	var t = load(AD).new()
	t.use_local({"entropy": "68"})
	eq(t.home, FetAtlas.home_suit(4))
	check(t.dealer_line().contains("home suit D%d" % t.home), t.dealer_line())
	g.free()
	t.free()
