extends TestCase
## Her eight TAXON basins (WP 12.8): the three built so far pass every cabinet's checks, and each game's own rules hold.

const W := "0x00000000000000000000000000000000000ba51e"


func _new(path: String) -> ArcadeGame:
	var g: ArcadeGame = load(path).new()
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	return g


static func _pattern(i: int) -> int:
	var bits := 0
	match (i / 29) % 5:
		0: bits = ArcadeGame.IN_RIGHT
		1: bits = ArcadeGame.IN_UP
		2: bits = ArcadeGame.IN_LEFT
		3: bits = ArcadeGame.IN_DOWN
		_: bits = 0
	if i % 17 < 4:
		bits |= ArcadeGame.IN_FIRE
	return bits


func _run(path: String, seed_value: int, n: int) -> Array:
	var g := _new(path)
	g.start(seed_value)
	for i in n:
		g.scripted_input = _pattern(i)
		g.step(ArcadeGame.DT)
	var out := [g.score, g.lives, g.playing]
	g.queue_free()
	return out


func test_every_basin_is_a_cabinet() -> void:
	var bs := ArcadeCatalog.basins()
	eq(bs.size(), 8, "her eight")
	for i in bs.size():
		eq(int(bs[i]["basin"]), i, "in her order")
	for e in bs:
		eq(e["kind"], "basin")
		check(not ArcadeCatalog.find(String(e["id"])).is_empty(), e["id"] + " is found by id (screenshots, dives)")
		var a := _run(String(e["script"]), 1234, 2400)
		eq(a, _run(String(e["script"]), 1234, 2400), e["id"] + ": same seed + inputs, same run")
		var g := _new(String(e["script"]))
		check(g is BasinGame and (g as BasinGame).basin == int(e["basin"]), e["id"] + " knows its basin")
		check(not (g as BasinGame).controls().is_empty(), e["id"] + " names its keys")
		var ends := [0]
		g.game_over.connect(func(_s): ends[0] += 1)
		g.start(7)
		g.scripted_input = 0
		var n := 0
		while g.playing and n < 60 * 600:
			g.step(ArcadeGame.DT)
			n += 1
		check(not g.playing and g.over, e["id"] + ": an idle run ends (after %d steps)" % n)
		eq(ends[0], 1, e["id"] + ": game over once")
		g.start(8)
		check(g.playing and g.lives == 3 and g.score == 0, e["id"] + " restarts clean")
		check((g as BasinGame).mark() > 0, e["id"] + " has a mark to clear")
		g.attract()
		var before: int = ends[0]
		for i in 60 * 90:
			g.step(ArcadeGame.DT)
		eq(ends[0], before, e["id"] + ": the demo never ends a run")
		g.queue_free()


func test_hanoi() -> void:
	var H = load("res://scripts/arcade/basins/basin_hanoi.gd")
	eq(H.optimal(3), 7)
	eq(H.solve(3, 0, 2, 1).size(), 7, "the optimal solution's length")
	check(H.may_drop([], 2) and H.may_drop([3], 2) and not H.may_drop([1], 2), "never a bigger disc on a smaller")
	eq(H.level_score(3, 7, 0.0), 450, "100 a disc + the full slack bonus")
	# The demo solves level 1 and moves on.
	var g := _new("res://scripts/arcade/basins/basin_hanoi.gd")
	g.attract()
	for i in 60 * 40:
		g.step(ArcadeGame.DT)
	check(g.level >= 2, "the demo balances level 1 (level %d)" % g.level)
	g.queue_free()


func test_stroop() -> void:
	var g := _new("res://scripts/arcade/basins/basin_stroop.gd")
	g.start(42)
	var incongruent := 0
	for i in 40:
		g._next()
		if g.ink != g.word:
			incongruent += 1
	check(incongruent >= 22, "most words name another colour than their ink (%d of 40)" % incongruent)
	g.start(43)
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	var right: int = [ArcadeGame.IN_UP, ArcadeGame.IN_RIGHT, ArcadeGame.IN_DOWN, ArcadeGame.IN_LEFT][g.ink]
	g.scripted_input = right
	g.step(ArcadeGame.DT)
	check(g.score > 0 and g.lives == 3, "the ink's direction scores")
	g.scripted_input = 0
	for i in 30:
		g.step(ArcadeGame.DT)
	var wrong: int = [ArcadeGame.IN_UP, ArcadeGame.IN_RIGHT, ArcadeGame.IN_DOWN, ArcadeGame.IN_LEFT][(g.ink + 1) % 4]
	g.scripted_input = wrong
	g.step(ArcadeGame.DT)
	eq(g.lives, 2, "another bank's direction costs a life")
	g.queue_free()


func test_pact() -> void:
	var P = load("res://scripts/arcade/basins/basin_pact.gd")
	eq(P.choose("mirror", [], [], 0.0), true, "the mirror opens in")
	eq(P.choose("mirror", [true, false], [true, true], 0.0), false, "and copies your last")
	eq(P.choose("seal", [true, true, false, true], [true, true, true, false], 0.0), false, "the seal never forgives")
	eq(P.choose("void", [true], [false], 0.0), false)
	eq(P.choose("dove", [false], [true], 0.0), true)
	eq(P.choose("patient", [false], [true], 0.0), true, "patient: one opt-out is forgiven")
	eq(P.choose("patient", [false, false], [true, true], 0.0), false, "two are not")
	eq(P.choose("pavlov", [true], [true], 0.0), true, "pavlov: 3 points, it stays in")
	eq(P.choose("pavlov", [false], [true], 0.0), false, "0 points, it switches out")
	eq(P.PAYOFF["dc"], [5, 0], "you out, they in: 5 to you")
	# An idle run opts in every round: its score is what six automata pay a constant cooperator.
	var g := _new("res://scripts/arcade/basins/basin_pact.gd")
	g.start(5)
	g.scripted_input = 0
	var n := 0
	while g.playing and n < 60 * 900:
		g.step(ArcadeGame.DT)
		n += 1
	check(not g.playing and g.score > 0, "six matches, then the end (score %d)" % g.score)
	g.queue_free()


func test_record() -> void:
	var c := ConfigFile.new()
	c.load(BasinRecord.PATH)
	if c.has_section(W):
		c.erase_section(W)
		c.save(BasinRecord.PATH)
	check(not BasinRecord.keep(W, 6, 900, 1200, "0xabc", 10), "under the mark keeps nothing")
	check(not BasinRecord.keep(W, 6, 1500, 1200, "", 10), "a run without a ticket keeps nothing")
	check(BasinRecord.keep(W, 6, 1500, 1200, "0xabc", 10), "a paid run over the mark keeps her item")
	eq(int(BasinRecord.kept(W)[6]["item"]), 231, "#225 + 6")
	check(not BasinRecord.keep(W, 6, 1300, 1200, "0xdef", 11), "a lower score keeps the better one")
	c.load(BasinRecord.PATH)
	c.erase_section(W)
	c.save(BasinRecord.PATH)


func test_the_other_five() -> void:
	var Wa = load("res://scripts/arcade/basins/basin_wason.gd")
	check(Wa.is_right(["nq", "p"]), "Wason: the P card and the not-Q card")
	check(not Wa.is_right(["p", "q"]) and not Wa.is_right(["p"]) and not Wa.is_right(["p", "nq", "q"]), "nothing else")
	var Li = load("res://scripts/arcade/basins/basin_linda.gd")
	eq(Li.claims("A", "B", "and"), ["A", "A and B"], "Linda: A beats A and B")
	eq(Li.claims("A", "B", "or"), ["A or B", "A"], "and A or B beats A")
	var Fr = load("res://scripts/arcade/basins/basin_frame.gd")
	eq(Fr.framed(200, 600, "SEATS", 0), "200 OF 600 SEATS KEPT")
	eq(Fr.framed(200, 600, "SEATS", 1), "400 OF 600 SEATS LOST", "the same fact, lost")
	eq(Fr.framed(300, 600, "SEATS", 2), "50% OF THE SEATS KEPT")
	var Io = load("res://scripts/arcade/basins/basin_iowa.gd")
	eq([Io.net_of(0), Io.net_of(1), Io.net_of(2), Io.net_of(3)], [-250, -250, 250, 250], "the classic decks: two lose, two gain")
	var Ro = load("res://scripts/arcade/basins/basin_rotate.gd")
	var l := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]  # an L
	eq(Ro.turn(l, 4), Ro.norm(l), "four quarter turns: home")
	check(Ro.chiral(l), "an L is not its own mirror")
	check(not Ro.chiral([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]), "a bar is")
	check(Ro.mirror(l) != Ro.turn(l, 1) and Ro.mirror(l) != Ro.turn(l, 2), "a mirror is no turn")



## Her basins' motions (Emotes.MOTIONS): one per basin, each a clip the rig has and the network can name.
func test_motions() -> void:
	eq(Emotes.MOTIONS.size(), 8)
	var lib := HumanAvatar.library()
	for i in 8:
		var m: Dictionary = Emotes.MOTIONS[i]
		eq(int(m["basin"]), i)
		eq(String(m["name"]), String(BasinGame.BASINS[i]["motion"]), "her motion's name")
		check(lib.has_animation(String(m["clip"])), "the rig plays %s" % m["clip"])
		check(NetProto.ANIMS.has(String(m["clip"])), "others online see %s" % m["clip"])
	eq(Emotes.motions_for({}).size(), 0, "nothing cleared: nothing learned")
	eq(Emotes.motions_for({6: {}, 0: {}}).map(func(m): return m["basin"]), [0, 6], "learned in her order")
