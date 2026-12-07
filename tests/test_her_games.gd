extends TestCase
## Her mini-games (HerGamePanel): the engine house (EngineSim), her summits (Summits), her MONIAC (MoniacPuzzle), her bog
## (BogKeeper) and her clockwork bears (BearDance). Pure rules: deterministic, her figures, a good player can win.


## A steady hand at her engine: keep the head near 0.7 m and the pressure under 11 MPa.
static func _steady(e: EngineSim) -> void:
	e.throttle = 7 if e.pressure > 6000 else (5 if e.pressure > 3000 else 3)
	if e.pressure > 10500:
		e.throttle = 10
	e.inflow = clampi(5 + (700 - e.head) / 60, 0, 10)
	e.bypass = e.condensate > 1500


func test_engine_rules() -> void:
	var a := EngineSim.new(0, 12345)
	var b := EngineSim.new(0, 12345)
	while not a.done():
		_steady(a)
		_steady(b)
		a.step()
		b.step()
	eq(a.score(), b.score(), "the same inputs, the same run")
	check(a.t == EngineSim.TICKS and not a.breached, "a steady hand runs the whole minute")
	print("  engine steady score ", a.score(), " stars ", a.stars(), " trips ", a.trips.size())
	check(a.stars() >= 2, "a steady hand reaches most of her card's Work (%d μJ)" % a.score())
	for i in EngineSim.ENGINES.size():  # every one of her seven can be won
		var e := EngineSim.new(i, 99991)
		while not e.done():
			_steady(e)
			e.step()
		check(not e.breached and e.stars() == 3, "her %s: a steady hand delivers her card's Work (%d μJ)" % [e.engine.name, e.score()])
	# Neglect: no inflow, full throttle → the boiler runs dry → her Tare Breach.
	var c := EngineSim.new(4, 7)
	c.inflow = 0
	c.throttle = 10
	while not c.done():
		c.step()
	check(c.breached, "a dry boiler arcs: her Tare Breach")
	# Full fire, no draw → her 12 MPa relief trips.
	var d := EngineSim.new(6, 9)
	d.throttle = 0
	d.inflow = 0
	for i in 200:
		d.step()
	check(d.trips.any(func(x): return String(x.what).begins_with("Pressure Surge")), "her relief trips at 12 MPa")
	eq(EngineSim.engine_for(6), 6)
	eq(EngineSim.engine_for(13), 6, "YI # mod 7")
	eq(EngineSim.ENGINES.size(), 7, "her seven engines")


func test_moniac_balances_at_her_heads() -> void:
	# With the valves at SOLUTION, every chamber settles to her head (the flows are set so).
	var m := MoniacPuzzle.new(1)
	m.shocks.clear()
	m.valve = MoniacPuzzle.SOLUTION.duplicate()
	for i in MoniacPuzzle.TICKS:
		m.step()
	for k in MoniacPuzzle.ORDER:
		near(float(m.lv[k]), float(MoniacPuzzle.HEADS[k]), float(MoniacPuzzle.HEADS[k]) * MoniacPuzzle.BAND, "%s at her head (%.0f mm)" % [k, float(m.lv[k])])
	check(m.held > 300, "held at her balance once it settles (%d ticks)" % m.held)
	var total := 0.0
	for k in MoniacPuzzle.ORDER:
		total += float(m.lv[k])
	near(total, 1550.0, 0.01, "no water is made or lost")
	var w := MoniacPuzzle.new(1)
	w.shocks.clear()
	w.valve = [20, 20, 0, 0]
	for i in 600:
		w.step()
	eq(w.held, 0, "valves wide open: never her balance")
	eq(MoniacPuzzle.new(77).shocks, MoniacPuzzle.new(77).shocks, "the same seed, the same shocks")


func test_bog_keeper() -> void:
	var a := BogKeeper.new(5)
	while not a.done():
		a.run_season()
	check(not a.collapsed, "left alone, her bog holds (her model is stable)")
	check(a.points >= 24, "and stays mostly in health (%d of 36)" % a.points)
	var b := BogKeeper.new(5)
	b.hunt = 1.4
	b.graze = 1.4
	b.shade = 0.7
	while not b.done():
		b.run_season()
	check(b.points < a.points, "a heavy hand does worse (%d < %d)" % [b.points, a.points])
	eq(BogKeeper.new(9).score(), 0, "nothing scored before a season runs")


func test_bear_dance() -> void:
	var d := BearDance.new(11, 42)
	near(d.bpm, 112.0, 0.001, "90 + 2 × her EDO-22 detent")
	check(d.notes.size() > 60, "a minute of notes (%d)" % d.notes.size())
	var first: Dictionary = d.notes[0]
	eq(d.strike(int(first.lane), float(first.t) + 0.01), "perfect")
	eq(d.combo, 1)
	eq(d.strike(int(first.lane), float(first.t)), "", "a note is struck once")
	d.sweep(BearDance.SONG_S + 1.0)
	check(d.counts.miss > 0 and d.combo == 0, "the rest missed: the combo breaks")
	eq(BearDance.new(11, 42).notes, BearDance.new(11, 42).notes, "the same seed, the same song")


func test_summits() -> void:
	# A hill at (200, -200) in the NE wedge: its top is found and standing on it counts.
	var h := func(x: float, z: float) -> float: return 50.0 - Vector2(x - 200.0, z + 200.0).length() * 0.2
	var tops := Summits.find(h, {"upper": "Gen:Mountain", "lower": "Kan:Water"})
	eq(tops.size(), 4)
	eq(String(tops[0].wedge), "NE")
	eq(String(tops[0].trigram), "Gen:Mountain")
	check((tops[0].at as Vector2).distance_to(Vector2(200, -200)) < 4.0, "the top: %s" % str(tops[0].at))
	eq(Summits.standing_on(tops, Vector2(202, -199), 49.0), "Gen:Mountain", "standing on it")
	eq(Summits.standing_on(tops, Vector2(202, -199), 40.0), "", "not under it")
	eq(Summits.find(h, {}), [], "no trigrams, no summits")
	eq(SpecimenBook.page_progress({}, "summits"), [0, 8], "her eight trigrams' summits in the book")


## Her ledger (LEARNINGS §65): a paid run's controls, posted with its score as one room line, replay to the same score.
func test_engine_ledger_replays() -> void:
	for i in EngineSim.ENGINES.size():
		var e := EngineSim.new(i, 424242 + i)
		while not e.done():
			EnginePanel.steady_hand(e)
			e.step()
		print("  ledger run: engine %d · %d mJ · %d stars · ledger left %d · trips %d" % [i, e.score_mj(), e.stars(), e.ledger_left(), e.trips.size()])
		check(not e.breached and e.stars() == 3, "her %s: a steady hand through her ledger delivers her card's Work" % e.engine.name)
		check(e.ledger_left() >= 0, "the ledger never overflows")
		eq(EngineSim.replay(424242 + i, i, e.ledger), e.score_mj(), "her %s replays from its ledger" % e.engine.name)
		var text := EngineSim.encode_log(i, e.ledger)
		var d := EngineSim.decode_log(text)
		check(d["ok"], "the ledger decodes")
		eq(int(d["engine"]), i)
		eq(EngineSim.replay(424242 + i, i, d["log"]), e.score_mj(), "decoded, it replays the same")
		var line := FairBoard.engine_line_text(e.score_mj(), "0x" + "ab".repeat(32), i, e.ledger)
		check(line.length() <= FairBoard.MAX_LEN, "the room line fits (%d characters)" % line.length())
		var p := FairBoard.parse(line)
		eq(String(p["game"]), "engine")
		eq(int(p["engine"]), i)
		eq(int(p["score"]), e.score_mj())
	print("  steady hand, ledger-limited: ", EngineSim.replay(424242, 0, _steady_ledger(0, 424242)), " mJ")
	# A forged score or a tampered ledger does not replay to the claim.
	var f := EngineSim.new(0, 7)
	while not f.done():
		EnginePanel.steady_hand(f)
		f.step()
	var claim := FairBoard.parse(FairBoard.engine_line_text(f.score_mj() + 1, "0x" + "cd".repeat(32), 0, f.ledger))
	check(not FairBoard.replay_check(claim)["ok"], "a score the ledger does not give is refused")
	eq(EngineSim.replay(7, 0, [[5, "T"], [3, "T"]]), -1, "controls out of order never replay")
	eq(EngineSim.replay(7, 0, [[5, "X"]]), -1, "an unknown control never replays")
	var full: Array = []
	for k in EngineSim.MAX_EVENTS + 1:
		full.append([k, "B"])
	eq(EngineSim.replay(7, 0, full), -1, "more controls than her ledger holds never replay")
	eq(EngineSim.ledger_cost(0), 1)
	eq(EngineSim.ledger_cost(61), 1)
	eq(EngineSim.ledger_cost(62), 2, "a filler for a long silence")
	eq(EngineSim.decode_log(EngineSim.encode_log(3, [[0, "T"], [200, "i"]]))["log"], [[0, "T"], [200, "i"]], "long gaps survive")


static func _steady_ledger(i: int, seed: int) -> Array:
	var e := EngineSim.new(i, seed)
	while not e.done():
		EnginePanel.steady_hand(e)
		e.step()
	return e.ledger


## Her engine house's ticket: TicketCode.ENGINE, one play, its price; strips and other items are refused.
func test_engine_ticket() -> void:
	var qing := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
	var signer := "0x" + "11".repeat(20)
	var amount := BigInt.from_decimal(Prices.ticket_wei(TicketCode.ENGINE, 1))
	var rc := {"status": "0x1", "blockNumber": "0x10", "logs": [{"address": Contracts.AFFECTION,
		"topics": [Contracts.TOPIC_TRANSFER, "0x" + "0".repeat(24) + Abi.strip0x(signer), "0x" + "0".repeat(24) + Abi.strip0x(qing)],
		"data": "0x" + BigInt.to_hex(amount)}]}
	check(FairBoard.ticket_check(rc, signer, qing, "engine")["ok"], "a run's ticket counts")
	check(not FairBoard.ticket_check(rc, signer, qing, "engine", 2)["ok"], "a single ticket has no play number")
	check(not FairBoard.ticket_check(rc, signer, qing, "golf")["ok"], "it is not a golf ticket")
	var rc2 := rc.duplicate(true)
	rc2["logs"][0]["data"] = "0x" + BigInt.to_hex(BigInt.from_decimal(Prices.ticket_wei(TicketCode.GOLF, 1)))
	check(not FairBoard.ticket_check(rc2, signer, qing, "engine")["ok"], "a golf ticket is not a run")
	eq(TicketCode.item_text(TicketCode.ENGINE), "her engine house")
	eq(EngineSim.CODE, TicketCode.ENGINE)


## Her Court (LEARNINGS §65): what winds each singer, and the dance's double lanes.
func test_court_winding() -> void:
	eq(ReactorMoves.fix_for("fornax", "ok"), [], "a held holding needs nothing")
	eq(ReactorMoves.fix_for("fornax", "wrong-place"), ["place"], "held in the wrong place: put it on the LAU")
	eq(ReactorMoves.fix_for("fomalhaute", "missing"), ["buy", "place"], "none: buy it, then put it on the LAU")
	eq(ReactorMoves.fix_for("tethys", "missing"), ["buy"], "Tethys counts anywhere")
	eq(ReactorMoves.fix_for("qzu", "round"), ["buy"], "a round qZů total: a little more")
	eq(ReactorMoves.SINGERS.size(), 4, "four singers, the Judge apart")
	check(not ReactorMoves.SINGERS.has(0), "the Judge keeps the Beat")
	var a := BearDance.new(4, 99)
	var b := BearDance.new(4, 99)
	b.lane_mult = [2, 2, 2, 2]
	for n in a.notes.slice(0, 12):
		a.strike(int(n.lane), float(n.t))
	for n in b.notes.slice(0, 12):
		b.strike(int(n.lane), float(n.t))
	eq(b.points, a.points * 2, "wound singers' lanes score double")
	eq(EngineHouse.heat_of(PackedInt64Array()), 0.15, "an unread furnace is cold")
	check(EngineHouse.heat_of(BigInt.from_decimal("875634")) > EngineHouse.heat_of(BigInt.from_decimal("26")), "a hotter furnace smokes more")


## Her furnaces (LEARNINGS §65): Ω = ⌊Fornax held ÷ Entropy⌋, cold at zero, hotter by its digits.
func test_furnace_map() -> void:
	eq(BigInt.to_decimal(FurnaceMap.omega_of(BigInt.from_decimal("1000"), BigInt.from_decimal("7"))), "142", "Ω is the floor")
	eq(BigInt.to_decimal(FurnaceMap.omega_of(BigInt.from_decimal("1000"), BigInt.from_int(0))), "0", "no entropy: nothing")
	eq(FurnaceMap.heat(BigInt.from_int(0)), 0.0, "a cold furnace")
	eq(FurnaceMap.heat(null), 0.0, "an unread one shows no heat")
	check(FurnaceMap.heat(BigInt.from_decimal("875634")) > FurnaceMap.heat(BigInt.from_decimal("26")), "RatKing's burns hotter than Illinois's")
	eq(FurnaceMap.color_of(null), DeepFieldTheme.DIM, "unread is dim, never a guess")
	check(FurnaceMap.color_of(BigInt.from_int(0)) != FurnaceMap.color_of(BigInt.from_int(5)), "cold and lit differ")
	eq(EngineSim.CODE, 12)
