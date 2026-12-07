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
	check(g.card_title(6).ends_with("FET-0007") and g.card_foot(6).contains("L8:PLL22"), g.card_foot(6))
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
		check(g.lives == 2, "a heavy loss is a wound")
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
