extends TestCase
## WP 25.2: her DNA breeder (dna_breeder.html). The expected values are her own functions run in Node on the same texts
## (her toUtf8Bytes, triggerCrossoverLocal, breedNarrative, HUD, bear, emblem and Life tick, copied verbatim).

const A := "gm ☀️ the Heart is warm tonight, who is stoking HoneyPot?"
const B := "Fuel the Void  and the bears will dance 🐻 at block twenty"
const SEED := 28278363


func test_her_dna() -> void:
	eq(DnaBreeder.dna_of(A).hex_encode(), "676d20e29880efb88f20746865204865617274206973207761726d20746f6e69", "her 32 bytes of A")
	eq(DnaBreeder.dna_of(B).hex_encode(), "4675656c2074686520566f69642020616e64207468652062656172732077696c", "of B")
	eq(DnaBreeder.dna_of("gg").hex_encode(), "6767" + "00".repeat(30), "padded with NULs")
	eq(DnaBreeder.dna_of("").size(), 32)


func test_her_crossover_and_story() -> void:
	var a := DnaBreeder.dna_of(A)
	var b := DnaBreeder.dna_of(B)
	eq(DnaBreeder.crossover(a, b, SEED, 0.5).hex_encode(), "677520e22080ef658f567469652048616e6420746973207765616d7320776e69", "her Breed")
	eq(DnaBreeder.story(A, B, SEED, 0.5), "gm the the Heart and warm tonight, will is 🐻 HoneyPot? block ☀️", "her story at 0.5")
	var ca := DnaBreeder.child(A, B, SEED, "A")
	eq(ca["dna"].hex_encode(), "466d65e2987468b88f20746965204865617274746973207761726d20746f6e6c", "A won: seed 999, 85 %")
	eq(ca["text"], "gm the the Heart is warm tonight, will is 🐻 HoneyPot? block ☀️")
	var cb := DnaBreeder.child(A, B, SEED, "B")
	eq(cb["dna"].hex_encode(), "4675656c207468658f566f69642020656e6474746865206261617273746f696c", "B won: 15 %")
	eq(cb["text"], "Fuel the Void and warm tonight, will is 🐻 at block ☀️")
	var words: Array = []
	for i in 120:
		words.append("word%d" % i)
	var l := " ".join(words)
	eq(DnaBreeder.story(l, l.to_upper(), 7, 0.5), "WORD0 WORD1 WORD2 WORD3 word4 WORD5 word6 WORD7 WORD8 word9 WORD10 WORD11 word12 WORD13 word14 word15 word16 word17 word18 WORD19 WORD20 WORD21 WORD22 WORD23 word24 WORD25 word26 word27 WORD28 word29 word30 WORD31 word32 WORD33 WORD34 WORD35 WORD36 W", "cut at 250")
	eq(DnaBreeder.cut16("ab🐻c", 3), "ab", "a surrogate pair is never cut in half")
	eq(DnaBreeder.utf16_len("ab🐻"), 4)


func test_her_traits_bear_sigil() -> void:
	var d := DnaBreeder.crossover(DnaBreeder.dna_of(A), DnaBreeder.dna_of(B), SEED, 0.5)
	var t := DnaBreeder.traits(d)
	eq([t["hue"], t["grid"], "%.1f" % t["speed"], t["osc"]], [145, 14, "1.9", 41])
	var s := DnaBreeder.sigil(d)
	eq([s["axes"], s["rings"], s["inner"], s["outer"], s["core"], s["dash"]], [8, 3, 17, 40, 1, [8, 6, 2]])
	var br := DnaBreeder.bear(d)
	near(br["ear_scale"], 1.1, 1e-9)
	near(br["nose_scale"], 0.9, 1e-9)
	eq(br["head"], 47)
	near(br["mouth"], -3.264705882352941, 1e-9)
	eq(br["mech"], true)
	eq(br["eye"], DnaBreeder.MAGENTA, "byte 12 not over 128: magenta")


func test_her_life() -> void:
	var g := DnaBreeder.life_grid()
	for rc in [[1, 2], [2, 3], [3, 1], [3, 2], [3, 3]]:
		g[rc[0]][rc[1]] = 1
	var r := {}
	for i in 4:
		r = DnaBreeder.life_step(g)
		g = r["grid"]
	eq(r["live"], 5, "her glider lives")
	eq(DnaBreeder.life_dna(g, r["live"]).hex_encode(), "050a0f14191e23282d32373c41464b58555a5f64696e73797d82878c919687a0", "her Life DNA")
	var still := DnaBreeder.life_step(DnaBreeder.life_grid())
	check(still["stasis"], "an empty grid is her stasis (her glider never lands)")
	eq(still["live"], 0)
	var p := DnaBreeder.life_grid()
	DnaBreeder.life_paint(p, 0.0, 0.0)
	eq([p[0][0], p[1][0], p[0][1]], [1, 1, 1], "her brush: the cell, below, right")


func test_her_arena() -> void:
	var a := DnaBreeder.dna_of(A)
	var b := DnaBreeder.dna_of(B)
	var ar := DnaArena.new(a, b, SEED)
	eq(ar.dust.size(), 47 + 60, "40 + byte 16 mod 30 each")
	eq(ar.count_a, 47)
	var ar2 := DnaArena.new(a, b, SEED)
	var ended := false
	for i in 20000:
		ended = ar.step()
		ar2.step()
		if ended:
			break
	check(ended and ar.over, "the dust meets at the attractor and one team is left")
	check(ar.winner in ["A", "B"])
	eq(ar.winner, ar2.winner, "the same seed and the same hands: the same battle")
	eq(ar.steps, ar2.steps)
	var ar3 := DnaArena.new(a, b, SEED)
	var ar4 := DnaArena.new(a, b, SEED + 1)
	ar3.step()
	ar4.step()
	check(ar3.dust[0]["x"] != ar4.dust[0]["x"], "another seed, other starting places")


func test_litter_and_seed() -> void:
	var la := DnaBreeder.parent_of({"text": A, "block": 10, "tx": "0xaa", "log_index": 2})
	var lb := DnaBreeder.parent_of({"text": B, "block": 12, "tx": "0xbb", "log_index": 0})
	eq(DnaBreeder.seed_of(la, lb), 12, "the later line's block")
	var e := LitterBook.entry(la, lb, 12, "A", "x")
	eq(LitterBook.id_of(e), "0xaa:2|0xbb:0|12|A")
	check(not LitterBook.keep("0xabc", e), "tool runs keep nothing")
	eq(DnaBreeder.say_line("hi"), "🧬 hi")


func test_steered_attractors() -> void:
	var a := DnaBreeder.dna_of(A)
	var b := DnaBreeder.dna_of(B)
	var ar := DnaArena.new(a, b, SEED)
	ar.drive(0, DnaArena.AX_PLUS | DnaArena.AY_PLUS | DnaArena.HOLD)
	eq([ar.mx, ar.my, ar.held], [303.0, 163.0, true], "one step of D + W, held")
	for i in 200:
		ar.drive(0, DnaArena.AX_MINUS)
	eq(ar.mx, 0.0, "kept on the floor")
	# Two players, quantised: the same bytes give the same battle on two machines.
	var runs: Array = []
	for k in 2:
		var q := DnaArena.new(a, b, SEED)
		q.split = true
		q.quantised = true
		q.mx = 150.0
		q.mx2 = 450.0
		q.limit = 900
		var n := 0
		while n < 20000 and not q.step():
			q.drive(0, DnaArena.AX_PLUS if n % 3 else 0)
			q.drive(1, DnaArena.AX_MINUS | (DnaArena.HOLD if n % 7 == 0 else 0))
			n += 1
		runs.append([q.winner, q.steps, q.state_hash()])
	eq(runs[0], runs[1], "replayable")
	check(runs[0][0] in ["A", "B", "draw"] and int(runs[0][1]) <= 900, "it ends, by the bell at the latest")
	var qs := DnaArena.new(a, b, SEED)
	qs.quantised = true
	var worst := 0.0
	for i in 2000:
		var x := i * 0.01 - 3.0
		worst = maxf(worst, absf(qs._sin(x) - sin(x)))
	check(worst < 0.0025, "Bhaskara's sine within 0.0025 (%f)" % worst)
