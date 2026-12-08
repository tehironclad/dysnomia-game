extends TestCase
## Galactic Golf's second lane (WP 16.4, LEARNINGS §97): THE DARK SIDE plays other holes from its own ticket
## (TicketCode.GOLF_DARK, 13) onto its own board (game "dark"); the arcade's roof fits both tees; onlookers stand
## up there only on the game server's word ("roof" place events), never on a chain fact.

const SEED := 0x00c0ffee
const TICKET := "0x9f3c2b1a000000000000000000000000000000000000000000000000c0ffee42"
const QING := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"
const PLAYER := "0x1111111111111111111111111111111111111111"
const OTHER := "0x2222222222222222222222222222222222222222"
const M := GolfSim.M


func _round(seed_v: int, lane: int) -> GolfSim:
	var s := GolfSim.new(seed_v, lane)
	while not s.done and s.tick < GolfSim.MAX_TICKS:
		if s.accepts():
			var a = GolfSim.auto(s)
			if a is Array:
				s.press(int(a[0]), int(a[1]))
		s.step()
	return s


func _receipt(item: int) -> Dictionary:
	var lg := {"address": Contracts.AFFECTION, "topics": [Contracts.TOPIC_TRANSFER, "0x000000000000000000000000" + PLAYER.substr(2),
		"0x000000000000000000000000" + QING.substr(2)], "data": BigInt.to_word(BigInt.from_decimal(Prices.ticket_wei(item, 1)))}
	return {"status": "0x1", "blockNumber": "0x1adb0c0", "logs": [lg]}


func test_the_lanes_have_their_codes_games_and_names() -> void:
	eq(GolfSim.code_of(0), TicketCode.GOLF)
	eq(GolfSim.code_of(GolfSim.DARK), TicketCode.GOLF_DARK)
	eq(TicketCode.GOLF_DARK, 13)
	eq(GolfSim.game_of(0), "golf")
	eq(GolfSim.game_of(GolfSim.DARK), "dark")
	eq(GolfSim.lane_of("golf"), 0)
	eq(GolfSim.lane_of("dark"), GolfSim.DARK)
	eq(GolfSim.lane_of("striker"), -1, "not golf")
	eq(GolfSim.lane_of("engine"), -1)
	eq(GolfSim.title_of(0), "GALACTIC GOLF")
	eq(GolfSim.title_of(GolfSim.DARK), "GALACTIC GOLF · THE DARK SIDE")
	for g in GolfSim.LANE_GAMES:
		eq(String(g).length(), 4, "a lane's word is four letters: a long round fits a room line on either lane")
	check(TicketCode.is_fair(TicketCode.GOLF_DARK), "the Dark Side's ticket is a coded ticket")
	eq(TicketCode.item_text(TicketCode.GOLF_DARK), "Galactic Golf · the Dark Side")
	eq(Prices.single(TicketCode.GOLF_DARK), Prices.PLAY, "the same price as lane 1")
	eq(FairProgress.code_of(BigInt.from_decimal(Prices.ticket_wei(TicketCode.GOLF_DARK, 1))), 0, "never a rocket lamp")


func test_the_dark_side_lays_its_own_holes() -> void:
	var a := GolfSim.new(SEED, GolfSim.DARK)
	eq(a.layout, GolfSim.new(SEED, GolfSim.DARK).layout, "the same ticket: the same hole")
	check(GolfSim.new(SEED, 0).layout != a.layout, "the same ticket on lane 1: another hole")
	eq(GolfSim.new(SEED, 7).lane, GolfSim.DARK, "a lane past the last is the last")
	var s := GolfSim.new(SEED, GolfSim.DARK)
	var pars: Array = []
	var moons := 0
	for h in GolfSim.HOLES:
		var lr: Array = GolfSim.LENGTHS_DARK[h]
		var L := int(s.layout["length"])
		check(L >= int(lr[0]) * M and L <= int(lr[1]) * M, "hole %d: %d m" % [h + 1, L / M])
		pars.append(s.par)
		var bearing := int(s.layout["bearing"])
		check(bearing >= -150 and bearing <= 100, "turned away from lane 1: %d" % bearing)
		var g: Vector2i = s.layout["green"]
		var cup: Vector2i = s.layout["cup"]
		check(GolfSim.dist2(cup.x, cup.y, g.x, g.y) <= GolfSim.GREEN_R, "the cup on the green")
		eq(int(s.layout["cup_amp"]) > 0, h == 2 or h == GolfSim.HOLES - 1, "the cup drifts on holes 3 and 6")
		check(s.layout["pools"].size() >= 1 or h > 0, "a dust pool from the first hole")
		if h == 0:
			eq(s.layout["worm"].size(), 0, "no wormhole on the first")
			eq(s.layout["rough"].size(), 0, "no rough on the first")
		for p in s.layout["planets"]:
			check(GolfSim.dist2(int(p[0]), int(p[1]), cup.x, cup.y) >= int(p[2]) + GolfSim.CUP_R, "never on the cup")
			if int(p[2]) >= 12 * M / 10 and int(p[1]) < L * 70 / 100:
				moons += 1
				check(GolfSim.dist2(int(p[0]), int(p[1]), g.x, g.y) > int(p[2]) + GolfSim.GREEN_R, "the moon is never on the green")
		s.hole = h + 1
		if s.hole < GolfSim.HOLES:
			s._new_hole()
	eq(pars, [3, 4, 3, 5, 4, 5], "par 24, laid out otherwise")
	check(moons >= 3, "a moon on the line on most holes past the first: %d" % moons)


func test_a_dark_round_replays_only_on_its_own_lane() -> void:
	var s := _round(SEED, GolfSim.DARK)
	check(s.done)
	check(s.score > 0, "the auto player scores something: %d" % s.score)
	eq(GolfSim.replay(SEED, s.tokens, GolfSim.DARK), s.score, "the token log replays to the same score")
	check(GolfSim.replay(SEED, s.tokens, 0) != s.score, "the same log on lane 1 is another round (or none)")
	var line := FairBoard.line_text("dark", s.score, TICKET, s.tokens)
	check(line.begins_with("🎪 dark %d %s v%d:" % [s.score, TICKET, GolfSim.VERSION]), line)
	check(line.length() <= FairBoard.MAX_LEN, "fits a room line: %d chars" % line.length())
	var p := FairBoard.parse(line)
	eq(p["game"], "dark")
	check(p["log_ok"])
	check(not FairBoard.replay_check(p)["ok"], "another ticket's seed does not replay this log")
	var own := GolfSim.new(MidwayGame.seed_from_tx(TICKET), GolfSim.DARK)
	while not own.done:
		own.step()
	check(FairBoard.replay_check(FairBoard.parse(FairBoard.line_text("dark", own.score, TICKET, own.tokens)))["ok"], "the ticket's own seed on its lane")
	eq(FairBoard.code_of_game("dark"), TicketCode.GOLF_DARK)
	eq(FairBoard.title_of("dark"), "GALACTIC GOLF · THE DARK SIDE")
	eq(ChatLines.score_text(line).left(28), "🎪 Golf · the Dark Side · %d" % s.score)


## A putt so soft that it launches, stops and is ready again within one step used to fail to replay (the old
## replay waited to see the flight). Seeds that hit it on lane 1 (found by the 40-seed sweep of WP 16.4).
func test_a_soft_putt_still_replays() -> void:
	var s := _round(0x1000 + 10 * 7919, 0)
	check(s.done)
	eq(GolfSim.replay(0x1000 + 10 * 7919, s.tokens, 0), s.score, "the round with the softest putt replays")


func test_each_lanes_ticket_is_its_own() -> void:
	var dark := _receipt(TicketCode.GOLF_DARK)
	var golf := _receipt(TicketCode.GOLF)
	check(FairBoard.ticket_check(dark, PLAYER, QING, "dark")["ok"], FairBoard.ticket_check(dark, PLAYER, QING, "dark")["why"])
	check(FairBoard.ticket_check(golf, PLAYER, QING, "golf")["ok"])
	eq(FairBoard.ticket_check(dark, PLAYER, QING, "golf")["why"], "a ticket for the other lane")
	eq(FairBoard.ticket_check(golf, PLAYER, QING, "dark")["why"], "a ticket for the other lane")
	eq(FairBoard.ticket_check(_receipt(1), PLAYER, QING, "dark")["why"], "not a ticket for the Dark Side")
	check(not FairBoard.ticket_check(dark, PLAYER, QING, "striker")["ok"], "nor a stall's")
	check(SeasonBoard.games().has("dark"), "a season's best on the Dark Side too")
	check(SeasonBoard.games().has("golf"))


func test_both_tees_fit_the_roof() -> void:
	check(ArcadeRoof.lane_fits())
	check(ArcadeRoof.lane2_fits(), "the Dark Side's tee and pylon on the roof, clear of lane 1, the lift, and leaving over the corner")
	var tee := ArcadeRoof.lane2_point(Vector2.ZERO)
	check(tee.is_equal_approx(Vector2(ArcadeRoof.LANE2_AT.x, ArcadeRoof.LANE2_AT.z)))
	var ahead := ArcadeRoof.lane2_point(Vector2(0.0, -10.0)) - tee
	check(ahead.x > 0.0 and ahead.y < 0.0, "it heads out past the back-right corner: %s" % ahead)
	eq(ArcadeRoof.pick_focus(INF, INF, INF, INF), "")
	eq(ArcadeRoof.pick_focus(1.5, INF, INF, INF), "up")
	eq(ArcadeRoof.pick_focus(INF, 1.2, INF, 2.0), "down", "the nearest in reach wins")
	eq(ArcadeRoof.pick_focus(INF, 1.8, INF, 0.9), "tee1")
	eq(ArcadeRoof.pick_focus(INF, INF, 0.5, 2.2), "tee0")


func test_onlookers_only_on_the_servers_word() -> void:
	var t := 1000.0
	var up := {}
	eq(RoofCrowd.players_up(up, t), 0)
	eq(RoofCrowd.onlookers(0), 0, "nobody up there: an empty roof")
	eq(RoofCrowd.onlookers(1), 3)
	eq(RoofCrowd.onlookers(2), 5)
	eq(RoofCrowd.onlookers(9), RoofCrowd.MAX)
	var ev := {"k": "place", "w": OTHER, "room": QING, "place": "roof"}
	up = RoofCrowd.after_event(up, ev, QING, PLAYER, t)
	eq(RoofCrowd.players_up(up, t + 10.0), 1)
	eq(RoofCrowd.players_up(up, t + RoofCrowd.WINDOW_S + 1.0), 0, "up there for a while, not for ever")
	eq(RoofCrowd.after_event({}, {"k": "place", "w": PLAYER, "room": QING, "place": "roof"}, QING, PLAYER, t).size(), 0, "never yourself")
	eq(RoofCrowd.after_event({}, {"k": "place", "w": OTHER, "room": "0x" + "ab".repeat(20), "place": "roof"}, QING, PLAYER, t).size(), 0,
		"another QING's roof")
	eq(RoofCrowd.after_event({}, {"k": "place", "w": OTHER, "room": QING, "place": "arcade"}, QING, PLAYER, t).size(), 0, "the arcade is not its roof")
	eq(RoofCrowd.after_event({}, {"k": "place", "w": OTHER, "room": QING + "/table", "place": "roof"}, QING, PLAYER, t).size(), 1, "a room's sub-room is its QING")
	eq(RoofCrowd.after_event(up, {"k": "offline", "w": OTHER}, QING, PLAYER, t + 5.0).size(), 0, "gone offline: gone")
	eq(RoofCrowd.after_event(up, {"k": "place", "w": OTHER, "room": QING, "place": "pub"}, QING, PLAYER, t + 5.0).size(), 0, "down in the pub")
	eq(RoofCrowd.after_event(up, {"k": "arrive", "w": OTHER, "room": QING}, QING, PLAYER, t + 5.0).size(), 0, "arrived somewhere: off the roof")
	eq(RoofCrowd.after_event(up, {"k": "online", "w": OTHER}, QING, PLAYER, t + 5.0).size(), 1, "other news changes nothing")


func test_the_roof_is_a_place_the_server_knows() -> void:
	check(NetEvents.PLACES.has("roof"))
	check(NetEvents.FEATURES.has(NetEvents.ROOF_FEATURE), "a server says it knows the roof (older servers would strike it)")
	var d := NetEvents.parse_place(NetEvents.place_msg("roof", QING))
	eq(d.get("place", ""), "roof")
	var line := NetEvents.format({"k": "place", "w": OTHER, "n": "", "room": QING, "place": "roof"})
	check(line.contains("went up to the arcade's roof"), line)
