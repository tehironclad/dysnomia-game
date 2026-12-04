extends TestCase
## Galactic Golf v2 (GolfSim): a pure deterministic sim with a three-press swing, flight, bounces and
## rolls; its log replays to the same score; the physics does what the rules say; its room line parses
## and verifies through FairBoard like a fair game's.

const SEED := 0x00c0ffee
const TICKET := "0x9f3c2b1a000000000000000000000000000000000000000000000000c0ffee42"
const QING := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"
const PLAYER := "0x1111111111111111111111111111111111111111"
const M := GolfSim.M


## A full swing: start, power at `p_power`, strike at the mark (|meter| ≤ tol), then the ball to rest.
func _swing(s: GolfSim, ax: int, p_club: int, p_power: int, miss_at: int = 0) -> void:
	check(s.press(ax, p_club), "press 1 taken")
	s.step()
	eq(s.phase, "back")
	while s.phase == "back" and s.meter < p_power - 15:
		s.step()
	if s.phase == "back":
		check(s.press(0, 0), "press 2 taken")
		s.step()
	# (at full power the backswing tops out first: an overswing, power 1000, no press 2)
	eq(s.phase, "down")
	while s.phase == "down" and s.meter > miss_at:
		s.step()
	check(s.press(0, 0), "press 3 taken")
	s.step()
	eq(s.phase, "fly", "the ball is away")
	while s.phase == "fly":
		s.step()


func _play(seed_v: int, policy: Callable) -> GolfSim:
	var s := GolfSim.new(seed_v)
	while not s.done and s.tick < GolfSim.MAX_TICKS:
		if s.accepts():
			var a = policy.call(s)
			if a is Array:
				s.press(int(a[0]), int(a[1]))
		s.step()
	return s


func _empty(s: GolfSim, length_m: int, cup_x_m: int = 0) -> void:
	s.layout = {"length": length_m * M, "green": Vector2i(0, length_m * M), "cup": Vector2i(cup_x_m * M, length_m * M), "cup_amp": 0, "cup_ph": 0,
		"bearing": 0, "planets": [], "pools": [], "rough": [], "worm": []}
	s.par = GolfSim.par_of(length_m * M)


func test_holes_come_from_the_seed_with_par_by_length() -> void:
	var a := GolfSim.new(SEED)
	var b := GolfSim.new(SEED)
	eq(a.layout, b.layout, "the same seed: the same hole")
	check(GolfSim.new(SEED + 1).layout != a.layout, "another seed: another hole")
	var s := GolfSim.new(SEED)
	for h in GolfSim.HOLES:
		var lr: Array = GolfSim.LENGTHS[h]
		var L := int(s.layout["length"])
		check(L >= int(lr[0]) * M and L <= int(lr[1]) * M, "hole %d: %d m" % [h + 1, L / M])
		eq(s.par, GolfSim.par_of(L))
		var g: Vector2i = s.layout["green"]
		eq(g.y, L, "the green at the end")
		var cup: Vector2i = s.layout["cup"]
		check(GolfSim.dist2(cup.x, cup.y, g.x, g.y) <= GolfSim.GREEN_R, "the cup on the green")
		eq(s.layout["planets"].size(), 1 + h / 2, "planets by hole")
		check(s.layout["pools"].size() == (0 if h == 0 else 1 + h % 2) or s.layout["pools"].size() < 1 + h % 2, "pools by hole")
		eq(s.layout["worm"].size() in [0, 2], true, "a wormhole pair or none")
		for p in s.layout["planets"]:
			check(GolfSim.dist2(int(p[0]), int(p[1]), cup.x, cup.y) >= int(p[2]) + GolfSim.CUP_R + 15 * M / 10, "a planet never sits on the cup")
		s.hole = h + 1
		if s.hole < GolfSim.HOLES:
			s._new_hole()
	eq(GolfSim.par_of(100 * M), 3)
	eq(GolfSim.par_of(150 * M), 4)
	eq(GolfSim.par_of(230 * M), 5)
	check(int(GolfSim.new(SEED + 3).layout["cup_amp"]) == 0, "the cup is still on hole 1")


func test_the_swing_meter_power_and_the_strike() -> void:
	var s := GolfSim.new(SEED)
	_empty(s, 150)
	check(s.press(100, 0))
	s.step()
	eq(s.phase, "back")
	eq(s.aim, 100)
	eq(s.club, 0)
	for i in GolfSim.BACK_T / 2:
		s.step()
	check(absi(s.meter - 500) <= 25, "half the backswing: half the meter (%d)" % s.meter)
	check(s.press(0, 0))
	s.step()
	eq(s.phase, "down")
	check(absi(s.power - 500) <= 25, "the power is the meter at the press (%d)" % s.power)
	var seen_zero := false
	while s.phase == "down":
		if absi(s.meter) <= 15:
			seen_zero = true
		s.step()
	check(seen_zero, "the needle swept through the mark")
	eq(s.phase, "fly")
	eq(s.miss, -GolfSim.MISS_MAX, "no third press: a full slice")
	# An overswing: no second press → full power
	var o := GolfSim.new(SEED)
	_empty(o, 150)
	o.press(0, 0)
	o.step()
	while o.phase == "back":
		o.step()
	eq(o.phase, "down")
	eq(o.power, 1000)


func test_a_full_driver_carries_what_the_maths_says_then_bounces_and_rolls() -> void:
	var s := GolfSim.new(SEED)
	_empty(s, 400)
	var want := GolfSim.carry(0)
	check(want > 150 * M and want < 260 * M, "a full driver carries %d m" % (want / M))
	var path := s.trace(0, 0, 1000, 900, 1)
	var first := -1
	var top := 0
	for i in path.size():
		top = maxi(top, int(path[i][1]))
		if String(path[i][3]) == "bounce":
			first = i
			break
	check(first > 0, "it lands")
	var landed := int(path[first][2])
	check(absi(landed - want) < want / 10, "lands near the computed carry: %d vs %d m" % [landed / M, want / M])
	check(top > 5 * M, "it flew high: %d m" % (top / M))
	check(path[first][0] == 0, "a straight strike flies straight")
	var last: Array = path[-1]
	eq(String(last[3]), "stop", "then it comes to rest")
	check(int(last[2]) - landed < 60 * M, "a drive rolls out, but not forever: %d m" % ((int(last[2]) - landed) / M))
	check(int(last[2]) > landed, "the roll carries on past the landing")
	# The same stroke, played: aim 0, driver, full power, a strike at the mark
	_swing(s, 0, 0, 1000)
	eq(s.strokes, 1)
	check(s.ball.z > landed and s.ball.y == 0 and not s.air, "at rest on the fairway at %d m" % (s.ball.z / M))
	eq(s.phase, "ready", "the next stroke")
	eq(s.lie, Vector3i(), "the lie was the tee")
	check(s.club != GolfSim.PUTTER, "the caddie suggests a club for the distance left")


func test_a_slice_curves_a_putt_holes_and_the_ace_scores() -> void:
	var s := GolfSim.new(SEED)
	_empty(s, 150)
	var straight := s.trace(0, 0, 1000, 900, 6)
	var sliced := s.trace(0, 0, 1000, 900, 6, -GolfSim.MISS_MAX)
	var lx := int(straight[-1][0])
	var sx := int(sliced[-1][0])
	check(absi(sx - lx) > 5 * M, "a full slice ends %d m to the side" % (absi(sx - lx) / M))
	var hooked := s.trace(0, 0, 1000, 900, 6, 300)
	check(signi(int(hooked[-1][0]) - lx) != signi(sx - lx), "a hook goes the other way")
	# On the green: a putt straight at the cup drops (the black hole takes it at any speed)
	var g := GolfSim.new(SEED)
	_empty(g, 100)
	g.ball = Vector3i(0, 0, 97 * M)
	g.lie = g.ball
	check(g.on_green())
	eq(GolfSim.suggest(3 * M, true), GolfSim.PUTTER)
	_swing(g, 0, GolfSim.PUTTER, 500)
	check(g.holed, "holed")
	eq(g.strokes, 1)
	check(g.last_text.begins_with("ACE!"), g.last_text)
	eq(g.last_points, int(GolfSim.PTS["ace"]))


func test_the_void_and_a_dust_pool_drop_with_a_penalty() -> void:
	var s := GolfSim.new(SEED)
	_empty(s, 150)
	_swing(s, GolfSim.AIM, 0, 1000)  # 45° off with the driver: off the hologram
	eq(s.strokes, 2, "the stroke and the penalty")
	eq(s.ball, Vector3i(), "dropped at the last lie: the tee")
	check(s.note.begins_with("LOST TO THE VOID"), s.note)
	eq(s.phase, "ready")
	var p := GolfSim.new(SEED)
	_empty(p, 400)
	var tr := p.trace(0, 0, 1000, 900, 1)
	var land_z := 0
	for e in tr:
		if String(e[3]) == "bounce":
			land_z = int(e[2])
			break
	p.layout["pools"] = [[0, land_z, 25 * M]]
	_swing(p, 0, 0, 1000)
	eq(p.strokes, 2)
	check(p.note.begins_with("DUST POOL"), p.note)
	eq(p.ball, Vector3i())
	# Three over par: picked up (a par 3: six strokes; a lost ball is two)
	var u := GolfSim.new(SEED)
	_empty(u, 100)
	for i in 3:
		_swing(u, GolfSim.AIM, 0, 1000)
	eq(u.phase, "show")
	eq(u.last_text, "PICKED UP")
	eq(u.score, 0)


func test_planets_pull_rough_slows_and_the_wormhole_moves_the_ball() -> void:
	var lay := {"length": 100 * M, "green": Vector2i(0, 100 * M), "cup": Vector2i(20 * M, 100 * M), "cup_amp": 0, "cup_ph": 0, "bearing": 0,
		"planets": [[-3 * M, 20 * M, 1 * M, 3]], "pools": [], "rough": [], "worm": []}
	var st := {"x": 0, "y": 0, "z": 10 * M, "vx": 0, "vy": 0, "vz": 14000, "air": false, "touched": true, "cool": 0, "assist": false, "latx": 1000, "latz": 0, "curve": 0}
	var bent := false
	for i in 400:
		var ev := GolfSim.step_ball(st, lay, i)
		if int(st["x"]) < -20000:
			bent = true
		if ev in ["holed", "void", "stop", "pool"]:
			break
	check(bent, "a planet to the left pulls a rolling ball left (x %d mm)" % (int(st["x"]) / 100))
	# Rough: the same roll stops sooner in an asteroid field
	var free := {"length": 100 * M, "green": Vector2i(0, 100 * M), "cup": Vector2i(20 * M, 100 * M), "cup_amp": 0, "cup_ph": 0, "bearing": 0, "planets": [], "pools": [], "rough": [], "worm": []}
	var rough := free.duplicate(true)
	rough["rough"] = [[0, 15 * M, 12 * M]]
	var a := {"x": 0, "y": 0, "z": 10 * M, "vx": 0, "vy": 0, "vz": 8000, "air": false, "touched": true, "cool": 0, "assist": false, "latx": 1000, "latz": 0, "curve": 0}
	var b := a.duplicate()
	for i in 900:
		if GolfSim.step_ball(a, free, i) == "stop":
			break
	for i in 900:
		if GolfSim.step_ball(b, rough, i) == "stop":
			break
	check(int(b["z"]) < int(a["z"]), "the rough stops it sooner: %d m vs %d m" % [int(b["z"]) / M, int(a["z"]) / M])
	# A wormhole: in at A, out at B with the speed kept, then a cooldown
	var worm := free.duplicate(true)
	worm["worm"] = [Vector2i(0, 30 * M), Vector2i(5 * M, 70 * M)]
	var w := {"x": 0, "y": 0, "z": 30 * M - GolfSim.WORM_R - 10000, "vx": 0, "vy": 0, "vz": 6000, "air": false, "touched": true, "cool": 0, "assist": false, "latx": 1000, "latz": 0, "curve": 0}
	var warped := false
	for i in 20:
		if GolfSim.step_ball(w, worm, i) == "warp":
			warped = true
			break
	check(warped, "went through")
	check(absi(int(w["x"]) - 5 * M) < 3 * M and int(w["z"]) > 65 * M, "came out at the far end: (%d, %d) m" % [int(w["x"]) / M, int(w["z"]) / M])
	eq(int(w["cool"]), GolfSim.WORM_COOL)
	# A ball in flight sails over a wormhole
	var hi := {"x": 0, "y": 5 * M, "z": 30 * M - GolfSim.WORM_R - 10000, "vx": 0, "vy": 0, "vz": 6000, "air": true, "touched": false, "cool": 0, "assist": false, "latx": 1000, "latz": 0, "curve": 0}
	var over := true
	for i in 4:
		if GolfSim.step_ball(hi, worm, i) == "warp":
			over = false
	check(over, "too high for the wormhole")


func test_the_last_hole_drifts_and_pays_double() -> void:
	var s := GolfSim.new(SEED)
	s.hole = GolfSim.HOLES - 1
	s._new_hole()
	check(int(s.layout["cup_amp"]) > 0, "the cup drifts on the last hole")
	check(s.cup_at(0) != s.cup_at(70), "it moves")
	check(s.frenzy_now())
	eq(s.next_mult(), 2)
	eq(s.par, 5, "the last hole is a par 5")


func test_clubs_and_the_caddie_suggestion() -> void:
	var prev := 1 << 60
	for i in GolfSim.PUTTER:
		var c := GolfSim.carry(i)
		check(c < prev, "%s carries less than the club before (%d m)" % [GolfSim.club_name(i), c / M])
		prev = c
	eq(GolfSim.suggest(300 * M, false), 0, "too far for anything: the driver")
	eq(GolfSim.suggest(GolfSim.carry(3) - M, false), 3, "the 7-iron just covers it")
	eq(GolfSim.suggest(10 * M, false), 5, "a short pitch: the wedge")
	eq(GolfSim.suggest(10 * M, true), GolfSim.PUTTER)
	eq(GolfSim.club_name(99), "PUTTER")
	check(GolfSim.carry(GolfSim.PUTTER) > 5 * M and GolfSim.carry(GolfSim.PUTTER) < 20 * M, "a full putt rolls %d m" % (GolfSim.carry(GolfSim.PUTTER) / M))


func test_replay_matches_and_bad_logs_fail() -> void:
	var s := _play(SEED, func(x: GolfSim): return GolfSim.auto(x))
	check(s.done)
	check(s.tokens.size() >= GolfSim.HOLES, "a token a stroke, a stroke a hole at least: %d" % s.tokens.size())
	check(s.events.size() >= 3 * s.tokens.size() - 2 * s.tokens.size(), "presses per stroke")
	check(s.score > 0, "the auto player scores something: %d" % s.score)
	check(s.score <= GolfSim.max_score(), "bounded")
	eq(GolfSim.replay(SEED, s.tokens), s.score, "the token log replays to the same score")
	var text := GolfSim.encode_log(s.tokens)
	eq(text.length(), 5 * s.tokens.size(), "five characters a stroke")
	var d := GolfSim.decode_log(text)
	check(d["ok"])
	eq(d["log"], s.tokens, "the compact log round-trips")
	check(GolfSim.replay(SEED + 1, s.tokens) != s.score, "another seed: another round (or none)")
	var late: Array = s.tokens.duplicate(true)
	late[0][3] = 60  # a strike at a sweep tick the phase never reaches
	eq(GolfSim.replay(SEED, late), -1, "a press at a tick the phase never reaches: no replay")
	var extra: Array = s.tokens.duplicate(true)
	extra.append([0, 0, 10, 10])
	eq(GolfSim.replay(SEED, extra), -1, "a token left over: no replay")
	check(not GolfSim.decode_log("zz.!!").ok)
	check(not GolfSim.decode_log("1").ok)
	check(not GolfSim.decode_log("00900").ok, "club 9 is no club")
	eq(GolfSim.replay(SEED, []), -1, "never swinging: the hole is lost to the clock, which a log must say")
	var slow := GolfSim.new(SEED)
	while not slow.done:
		slow.step()
	eq(slow.tokens.size(), GolfSim.HOLES, "six holes lost to the clock: six SLOW tokens")
	eq(GolfSim.replay(SEED, slow.tokens), 0, "and they replay to 0")


func test_random_input_stays_in_bounds() -> void:
	for k in 4:
		var r := RandomNumberGenerator.new()
		r.seed = 77 + k
		var s := _play(SEED + k, func(x: GolfSim): return [r.randi_range(-GolfSim.AIM, GolfSim.AIM), r.randi_range(0, 6)] if r.randf() < 0.15 else null)
		check(s.done and s.score >= 0 and s.score <= GolfSim.max_score(), "seed %d: score %d" % [k, s.score])


func test_the_tee_box_fits_the_arcade_roof() -> void:
	check(ArcadeRoof.lane_fits(), "the tee box, its sign, the caddie and the kiosk on the roof; the hologram over the back edge")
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
	var line := FairBoard.line_text("golf", s.score, TICKET, s.tokens)
	check(line.begins_with("🎪 golf %d %s v%d:" % [s.score, TICKET, GolfSim.VERSION]), line)
	check(line.length() <= FairBoard.MAX_LEN, "fits a room line: %d chars (%d strokes)" % [line.length(), s.tokens.size()])
	var p := FairBoard.parse(line)
	eq(p["game"], "golf")
	eq(p["score"], s.score)
	check(p["log_ok"])
	check(FairBoard.replay_check(p)["ok"] == false, "another ticket's seed does not replay this log")
	var own := GolfSim.new(MidwayGame.seed_from_tx(TICKET))
	while not own.done:
		own.step()
	var mine := FairBoard.parse(FairBoard.line_text("golf", own.score, TICKET, own.tokens))
	check(FairBoard.replay_check(mine)["ok"], "the ticket's own seed replays: %s" % FairBoard.replay_check(mine)["why"])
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
