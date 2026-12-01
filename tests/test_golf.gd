extends TestCase
## Galactic Golf (GolfSim): a pure deterministic sim; its log replays to the same score; the physics
## does what the rules say; its room line parses and verifies through FairBoard like a fair game's.

const SEED := 0x00c0ffee
const TICKET := "0x9f3c2b1a000000000000000000000000000000000000000000000000c0ffee42"
const QING := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"
const PLAYER := "0x1111111111111111111111111111111111111111"

## A recorded round: if a rule changes this fails: bump GolfSim.VERSION.
const RECORDED := ["golf", SEED, "", 0]


## Putts now (the press takes effect on the next tick) and rolls to rest.
func _putt(s: GolfSim, ax: int) -> void:
	check(s.press(ax, 0), "the putt is taken")
	s.step()
	while s.phase == "roll":
		s.step()


func _play(seed_v: int, policy: Callable) -> GolfSim:
	var s := GolfSim.new(seed_v)
	while not s.done and s.tick < GolfSim.MAX_TICKS:
		if s.accepts():
			var a = policy.call(s)
			if a is Array:
				s.press(int(a[0]), 0)
		s.step()
	return s


func test_layout_is_from_the_seed_and_inside_the_lane() -> void:
	var a := GolfSim.new(SEED)
	var b := GolfSim.new(SEED)
	eq(a.layout, b.layout, "the same seed: the same hole")
	check(GolfSim.new(SEED + 1).layout != a.layout, "another seed: another hole")
	for h in GolfSim.HOLES:
		var s := GolfSim.new(SEED + h * 31)
		var lay: Dictionary = s.layout
		var cup: Vector2i = lay["cup"]
		check(absi(cup.x) <= 9000 and cup.y <= -7000 and cup.y >= -21000, "the cup is down the lane")
		eq(lay["planets"].size(), 1, "hole 1 has one planet")
		eq(lay["worm"].size(), 0, "no wormhole on hole 1")
		for p in lay["planets"]:
			check(GolfSim.dist(Vector2i(p[0], p[1]), cup) >= int(p[2]) + GolfSim.CUP_R + 2500, "a planet never sits on the cup")
			check(GolfSim.dist(Vector2i(p[0], p[1]), Vector2i(0, GolfSim.TEE_Z)) >= int(p[2]) + 3000, "nor on the tee")


func test_a_straight_putt_with_nothing_in_the_way_holes() -> void:
	var s := GolfSim.new(SEED)
	# An empty hole, the cup straight ahead: the preview path and the putt agree, and it drops
	s.layout = {"cup": Vector2i(0, -10000), "cup_amp": 0, "cup_ph": 0, "planets": [], "rocks": [], "worm": []}
	var path := s.trace(0, 600, 400, 6)
	check(not path.is_empty() and String(path[-1][2]) == "holed", "the dots end in the hole: %s" % str(path[-1]))
	while s.accepts() and s.meter < 560:
		s.step()
	_putt(s, 0)
	check(s.holed, "holed")
	eq(s.strokes, 1)
	check(s.last_text.begins_with("ACE!"), s.last_text)
	eq(s.last_points, int(GolfSim.PTS["ace"]))
	eq(s.score, int(GolfSim.PTS["ace"]))


func test_the_void_gives_the_ball_back_and_counts_the_putt() -> void:
	var s := GolfSim.new(SEED)
	s.layout = {"cup": Vector2i(12000, -8000), "cup_amp": 0, "cup_ph": 0, "planets": [], "rocks": [], "worm": []}
	while s.accepts() and s.meter < 990:
		s.step()
	_putt(s, 0)  # full power, straight: off the roof
	eq(s.phase, "ready", "the hole goes on")
	eq(s.ball, Vector2i(0, GolfSim.TEE_Z), "back on the tee")
	eq(s.strokes, 1)
	check(s.note.begins_with("OFF THE ROOF"), s.note)
	# Three lost balls: the hole is lost
	for i in 2:
		while s.accepts() and s.meter < 990:
			s.step()
		_putt(s, 0)
	eq(s.phase, "show")
	eq(s.last_text, "LOST IN SPACE")
	eq(s.score, 0)


func test_gravity_bends_rails_bounce_and_the_wormhole_moves_the_ball() -> void:
	var lay := {"cup": Vector2i(12000, -20000), "cup_amp": 0, "cup_ph": 0, "planets": [[-5000, 0, 2000, 3]], "rocks": [], "worm": []}
	var st := {"x": 0, "z": GolfSim.TEE_Z, "vx": 0, "vz": -400, "cool": 0, "assist": false}
	var bent := false
	for i in 200:
		var ev := GolfSim.step_ball(st, lay, i)
		if int(st["x"]) < -300:
			bent = true
		if ev in ["holed", "void", "stop"]:
			break
	check(bent, "a planet to the left pulls the ball left (x %d)" % int(st["x"]))
	# A rail: full speed into the right wall comes back
	var st2 := {"x": 14000, "z": 0, "vx": 900, "vz": 0, "cool": 0, "assist": false}
	var ev2 := GolfSim.step_ball(st2, {"cup": Vector2i(0, -20000), "cup_amp": 0, "cup_ph": 0, "planets": [], "rocks": [], "worm": []}, 0)
	eq(ev2, "rail")
	check(int(st2["vx"]) < 0 and int(st2["x"]) <= GolfSim.HALF_W - GolfSim.BALL_R, "bounced off the rail")
	# A wormhole: in at A, out at B with the speed kept, then a cooldown
	var lay3 := {"cup": Vector2i(0, -22000), "cup_amp": 0, "cup_ph": 0, "planets": [], "rocks": [], "worm": [Vector2i(0, 5000), Vector2i(8000, -15000)]}
	var st3 := {"x": 0, "z": 5000 + GolfSim.WORM_R + 100, "vx": 0, "vz": -300, "cool": 0, "assist": false}
	var warped := false
	for i in 10:
		if GolfSim.step_ball(st3, lay3, i) == "warp":
			warped = true
			break
	check(warped, "went through")
	check(absi(int(st3["x"]) - 8000) < 1000 and int(st3["z"]) < -14000, "came out at the far end: (%d, %d)" % [int(st3["x"]), int(st3["z"])])
	eq(int(st3["cool"]), GolfSim.WORM_COOL)
	# A solid planet: rolling straight into it bounces back and slows
	var lay4 := {"cup": Vector2i(12000, -22000), "cup_amp": 0, "cup_ph": 0, "planets": [[0, 0, 2000, 1]], "rocks": [], "worm": []}
	var st4 := {"x": 0, "z": 2300, "vx": 0, "vz": -500, "cool": 0, "assist": false}
	var hit := ""
	for i in 6:
		var e := GolfSim.step_ball(st4, lay4, i)
		if e == "bounce":
			hit = e
			break
	eq(hit, "bounce")
	check(int(st4["vz"]) > 0 and int(st4["vz"]) < 500, "came back slower: vz %d" % int(st4["vz"]))


func test_the_last_hole_drifts_and_pays_double() -> void:
	var s := GolfSim.new(SEED)
	s.hole = GolfSim.HOLES - 1
	s._new_hole()
	check(int(s.layout["cup_amp"]) > 0, "the cup drifts on the last hole")
	check(s.cup_at(0) != s.cup_at(45), "it moves")
	check(s.frenzy_now())
	eq(s.next_mult(), 2)
	var first := GolfSim.new(SEED)
	eq(int(first.layout["cup_amp"]), 0, "not on the first")


func test_replay_matches_and_bad_logs_fail() -> void:
	var s := _play(SEED, func(x: GolfSim): return GolfSim.auto(x))
	check(s.done)
	check(s.events.size() >= GolfSim.HOLES, "at least one putt a hole: %d" % s.events.size())
	check(s.score > 0, "the auto putter scores something: %d" % s.score)
	check(s.score <= GolfSim.max_score(), "bounded")
	eq(GolfSim.replay(SEED, s.events), s.score, "the log replays to the same score")
	var text := GolfSim.encode_log(s.events)
	var d := GolfSim.decode_log(text)
	check(d["ok"])
	eq(d["log"], s.events, "the compact log round-trips")
	eq(GolfSim.replay(SEED + 1, s.events), -1, "another seed: the log does not fit")
	var early: Array = s.events.duplicate(true)
	early[0][0] = 0
	check(GolfSim.replay(SEED, early) < 0 or GolfSim.replay(SEED, early) != s.score, "a shifted press: another round")
	check(not GolfSim.decode_log("zz.!!").ok)
	check(not GolfSim.decode_log("1").ok)
	eq(GolfSim.replay(SEED, []), 0, "never putting: six holes too slow, score 0")


func test_random_input_stays_in_bounds() -> void:
	for k in 6:
		var r := RandomNumberGenerator.new()
		r.seed = 77 + k
		var s := _play(SEED + k, func(x: GolfSim): return [r.randi_range(-GolfSim.AIM, GolfSim.AIM), 0] if r.randf() < 0.1 else null)
		check(s.done and s.score >= 0 and s.score <= GolfSim.max_score(), "seed %d: score %d" % [k, s.score])


func test_the_lane_fits_the_arcade_roof() -> void:
	check(ArcadeRoof.lane_fits(), "the lane's far edge at the roof's back edge, the tee and sign on the roof")
	check(ArcadeRoof.roof_step().x < ArcadeRoof.BLOCK_HALF_W, "you step off the lift onto the roof")
	check(ArcadeRoof.LIFT_X > ArcadeRoof.BLOCK_HALF_W + ArcadeRoof.LIP, "the lift runs up the outside")


func test_tips_prizes_and_the_room_line() -> void:
	eq(GolfSim.tip(5, 2), GolfSim.tip(5, 2))
	var seen := {}
	for h in 40:
		seen[GolfSim.tip(99, h)] = true
	check(seen.size() > 4, "tips vary by hole")
	eq(GolfSim.prize(0), "")
	check(GolfSim.prize(GolfSim.PAR).begins_with("GRAND PRIZE"))
	check(GolfSim.prize(10) != "")
	var s := _play(SEED, func(x: GolfSim): return GolfSim.auto(x))
	var line := FairBoard.line_text("golf", s.score, TICKET, s.events)
	check(line.begins_with("🎪 golf %d %s v%d:" % [s.score, TICKET, GolfSim.VERSION]), line)
	check(line.length() <= FairBoard.MAX_LEN, "fits a room line: %d" % line.length())
	var p := FairBoard.parse(line)
	eq(p["game"], "golf")
	eq(p["score"], s.score)
	check(p["log_ok"])
	check(FairBoard.replay_check(p)["ok"] == false, "another ticket's seed does not replay this log")
	var mine := FairBoard.parse(FairBoard.line_text("golf", GolfSim.replay(MidwayGame.seed_from_tx(TICKET), []), TICKET, []))
	check(FairBoard.replay_check(mine)["ok"], "the ticket's own seed replays")
	# The ticket check: a golf ticket pays this QING from the signer
	var golf_wei := Prices.ticket_wei(TicketCode.GOLF, 1)
	var lg := {"address": Contracts.AFFECTION, "topics": [Contracts.TOPIC_TRANSFER, "0x000000000000000000000000" + PLAYER.substr(2), "0x000000000000000000000000" + QING.substr(2)],
		"data": BigInt.to_word(BigInt.from_decimal(golf_wei))}
	var rc := {"status": "0x1", "blockNumber": "0x1adb0c0", "logs": [lg]}
	check(FairBoard.ticket_check(rc, PLAYER, QING, "golf")["ok"], FairBoard.ticket_check(rc, PLAYER, QING, "golf")["why"])
	check(not FairBoard.ticket_check(rc, PLAYER, QING, "striker")["ok"], "a golf ticket is not a striker ticket")
	var fair_lg := lg.duplicate()
	fair_lg["data"] = BigInt.to_word(BigInt.from_decimal(Prices.ticket_wei(1, 1)))
	check(not FairBoard.ticket_check({"status": "0x1", "logs": [fair_lg]}, PLAYER, QING, "golf")["ok"], "a striker ticket is not a golf ticket")
	eq(TicketCode.item_text(TicketCode.GOLF), "Galactic Golf")
	eq(Prices.single(TicketCode.GOLF), Prices.PLAY)
	eq(FairProgress.code_of(BigInt.from_decimal(golf_wei)), 0, "golf never counts toward the rocket")
