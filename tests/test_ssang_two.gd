extends TestCase
## WP 23.3: Ssang for two. Her two keys, two players, two legs over the same throats with the roles swapped.

const TWO := "res://scripts/arcade/ssang_two.gd"


func test_roles_swap() -> void:
	eq([SsangMatch.pilot_of(0), SsangMatch.keeper_of(0)], [0, 1], "leg 1: player 1 pilots")
	eq([SsangMatch.pilot_of(1), SsangMatch.keeper_of(1)], [1, 0], "leg 2: swapped")


func test_points() -> void:
	eq(SsangMatch.pilot_points(350000), 350, "the water kept, as one player")
	eq(SsangMatch.pilot_points(-5), 0, "never negative")
	eq(SsangMatch.keeper_points(0), SsangMatch.KEEP_MAX, "opened at the last step")
	eq(SsangMatch.keeper_points(60), SsangMatch.KEEP_MAX - SsangMatch.KEEP_PER_S, "a second open")
	eq(SsangMatch.keeper_points(6000), SsangMatch.KEEP_MIN, "a catch is never worth nothing")
	check(SsangMatch.keeper_points(30) > SsangMatch.keeper_points(90), "later is better")


func test_a_match() -> void:
	var m := SsangMatch.new()
	eq(m.leg_line(), "LEG 1 · PLAYER 1 pilots (D) · PLAYER 2 keeps the trap (A)")
	var e := m.catch(1, 350000, 60)
	eq([e["pilot"], e["keeper"], e["pilot_pts"], e["keeper_pts"]], [0, 1, 350, 150], "both score a catch")
	m.shut()
	eq(m.pts, [350, 100], "a shut trap is the keeper's")
	eq(m.faults, [0, 1])
	m.catch(2, 300000, 30)
	m.catch(3, 250000, 30)
	check(m.leg_done(), "three catches end a leg")
	check(m.next_leg() and m.pilot() == 1, "leg 2: player 2 pilots")
	eq(m.catches, 0, "a fresh leg")
	m.catch(1, 340000, 120)
	check(not m.next_leg() and m.over(), "two legs")
	eq(m.pts, [900 + 50, 100 + 400 + 340], "every point where it belongs")
	eq(m.as_pilot, [900, 340])
	eq(m.as_keeper, [50, 500])
	eq(m.winner(), 0)
	eq(m.verdict(), "PLAYER 1 WINS · 950 TO 840")
	eq(m.total(), 1790, "the board keeps the pair's points")
	var d := SsangMatch.new()
	eq(d.winner(), -1, "level: a draw")
	eq(d.verdict(), "A DRAW · 0 EACH")


func _run(g, steps: int, demo: bool) -> int:
	var n := 0
	while n < steps and g.playing:
		g.scripted_input = g._demo_input() if demo else 0
		g.step(ArcadeGame.DT)
		n += 1
	return n


func test_the_demo_plays_a_match() -> void:
	var g = load(TWO).new()
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	var over := []
	g.game_over.connect(func(s): over.append(s))
	g.start(77)
	eq(g.title(), "Ssang for two")
	_run(g, 60 * 60 * 6, true)
	print("     demo: %d catches, legs %d, pts %s" % [g.match_.log.size(), g.match_.leg, str(g.match_.pts)])
	check(not g.match_.log.is_empty(), "the demo pilot and keeper catch the Turtle (%d catches)" % g.match_.log.size())
	if g.match_.log.size() > 0:
		var e: Dictionary = g.match_.log[0]
		eq([e["leg"], e["level"], e["pilot"]], [0, 1, 0], "the first catch: leg 1, level 1, player 1 piloting")
		check(int(e["keeper_pts"]) >= SsangMatch.KEEP_MIN, "the keeper scored")
	check(g.score == maxi(0, g.match_.total()), "the score is the pair's")
	if g.match_.over():
		eq(over.size(), 1, "one game over, at the verdict")
		check(String(g.msg).contains("WINS") or String(g.msg).contains("DRAW"), g.msg)
	g.queue_free()


func test_spent_water_ends_a_leg_not_the_match() -> void:
	var g = load(TWO).new()
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	var over := []
	g.game_over.connect(func(s): over.append(s))
	g.start(5)
	var n := _run(g, 60 * 60 * 10, false)  # nobody touches the keys: steam carries the Turtle into the shut trap, shock after shock
	check(g.match_.over(), "both legs ended on spent water (%d steps)" % n)
	eq(g.match_.log.size(), 0, "nothing caught")
	eq(over.size(), 1, "the match ended once")
	check(g.match_.faults[0] > 0 and g.match_.faults[0] == g.match_.faults[1], "steam carried it into a shut trap, the same in each leg: %s" % str(g.match_.faults))
	eq(g.match_.pts[0], g.match_.pts[1], "the same course, the same faults")
	check(String(g.msg).begins_with("A DRAW"), g.msg)
	eq(g.score, 0, "the board never goes under 0")
	g.queue_free()
