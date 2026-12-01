extends TestCase
## Pact Forge (Phase 9 WP 9.5): the modular arithmetic against known vectors (computed independently
## with Python's pow(b, e, P)), the forge rules, and the Wheatstone bridge. The shared arcade checks
## (deterministic, one game_over, attract never ends, the 3D world follows) run in test_arcade*.gd.

const PF := "res://scripts/arcade/pact_forge.gd"
const P := 953467954114363


func test_modexp_vectors() -> void:
	var s = load(PF)
	eq(s.P, P, "the Motzkin prime")
	eq(s.powmod(2, 10), 1024)
	eq(s.powmod(3, 100), 874894692074835)
	eq(s.powmod(7, P - 1), 1, "Fermat: a^(P-1) = 1")
	eq(s.powmod(123456789, 987654321), 942429393345483)
	eq(s.powmod(5, 4095), 285467811806498)
	eq(s.powmod(65537, 0), 1)
	eq(s.inverse(2), 476733977057182)
	eq(s.mulmod(2, s.inverse(2)), 1)
	eq(s.inverse(0), 0, "no inverse of 0")
	# Products of two values near P need more than 64 bits; mulmod must still be exact.
	eq(s.mulmod(P - 1, P - 1), 1, "(-1)^2")
	eq(s.mulmod(P - 2, P - 3), 6, "(-2)(-3)")


func test_left_to_right_forge_matches_powmod() -> void:
	var s = load(PF)
	var rng := RandomNumberGenerator.new()
	rng.seed = 905
	for k in 40:
		var b := rng.randi_range(2, 65537)
		var e := rng.randi_range(1, (1 << 22) - 1)
		var acc := 1
		for bit in s.bits_of(e):
			acc = s.forge(acc, b, int(bit))
		eq(acc, s.powmod(b, e), "forge %d^%d" % [b, e])
	eq(Array(s.bits_of(23)), [1, 0, 1, 1, 1])
	eq(Array(s.bits_of(1)), [1])


func test_wheatstone_bridge() -> void:
	var s = load(PF)
	var lau := 123456
	var qing := 987654
	var yue: int = s.powmod(65537, 23)
	var gwat: int = s.balancing_gwat(lau, yue, qing)
	check(s.balances(lau, gwat, yue, qing), "LAU·GWAT ≡ YUE·QING (mod P)")
	check(not s.balances(lau, gwat + 1, yue, qing), "and only that GWAT")


func test_forge_play() -> void:
	var g: ArcadeGame = load(PF).new()
	g.start(77)
	g.scripted_input = 0
	g.step(ArcadeGame.DT)
	var pact: int = g.pact_n
	var want: int = g.target
	# Press the right op for every bit (one press, one release).
	for i in g.bits.size():
		g.scripted_input = ArcadeGame.IN_FIRE if g.bits[i] == 1 else ArcadeGame.IN_UP
		g.step(ArcadeGame.DT)
		g.scripted_input = 0
		g.step(ArcadeGame.DT)
	eq(g.acc, want, "the forge reached the seal")
	check(g.sealed > 0.0 and g.score > 0, "sealed and scored")
	for i in 120:
		g.step(ArcadeGame.DT)
	eq(g.pact_n, pact + 1, "the next pact")
	eq(g.lives, 3)
	# A wrong press jams the forge back to 1 and costs no life.
	var wrong := ArcadeGame.IN_UP if g.bits[0] == 1 else ArcadeGame.IN_FIRE
	g.scripted_input = wrong
	g.step(ArcadeGame.DT)
	g.scripted_input = 0
	eq(g.acc, 1)
	eq(g.idx, 0)
	check(g.jam > 0.0, "jammed")
	eq(g.lives, 3, "a jam is not a life")
	g.free()


func test_timeout_breaks_the_pact() -> void:
	var g: ArcadeGame = load(PF).new()
	g.start(5)
	g.scripted_input = 0
	var n := 0
	while g.lives == 3 and n < 60 * 60:
		g.step(ArcadeGame.DT)
		n += 1
	eq(g.lives, 2, "the clock ran out: one life")
	eq(g.pact_n, 2, "and a new pact")
	g.free()


func test_every_fourth_pact_is_a_bridge() -> void:
	var g: ArcadeGame = load(PF).new()
	g.start(9)
	g.scripted_input = 0
	while g.pact_n < 4:
		g.call("_new_pact")
	check(not g.bridge.is_empty(), "pact 4 is a Wheatstone bridge")
	for i in g.bits.size():
		g.scripted_input = ArcadeGame.IN_FIRE if g.bits[i] == 1 else ArcadeGame.IN_UP
		g.step(ArcadeGame.DT)
		g.scripted_input = 0
		g.step(ArcadeGame.DT)
	check(g.balanced, "forging the YUE arm balances the bridge")
	g.call("_new_pact")
	check(g.bridge.is_empty(), "pact 5 is not")
	g.free()
