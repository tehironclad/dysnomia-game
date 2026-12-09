extends TestCase
## The console (WP 17.5): GameLibrary, every game in the town with where it lives and what it costs, the statuses by a
## QING's facts, and the route a Go takes (walk, door, inside, out, warp). Pure; no network.

const Q := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func test_every_catalogue_game_is_a_row() -> void:
	var rows := GameLibrary.entries()
	var ids := {}
	for e in rows:
		check(not ids.has(e["id"]), "one row per game: %s" % e["id"])
		ids[e["id"]] = true
		check(GameLibrary.group(String(e["group"])) != {}, "a known group: %s" % e["group"])
		check(String(e["title"]) != "" and String(e["where"]) != "" and String(e["cost"]) != "" and String(e["cost_more"]) != "", "words for %s" % e["id"])
		check(String(e["door"]) in ["", "arcade", "void", "arena"], "a known door: %s" % e["id"])
		check(String(e["spot"]) != "", "a spot: %s" % e["id"])
	for g in ArcadeCatalog.games():
		if String(g.get("kind", "")) == "cartridge" and not bool(g.get("playable", false)):
			check(not ids.has(g["id"]), "her sprite cartridges are art, not games")
		else:
			check(ids.has(g["id"]), "the arcade's %s is in the library" % g["id"])
	for b in ArcadeCatalog.basins():
		check(ids.has(b["id"]), "her basin %s is in the library" % b["id"])
	for s in ArcadeCatalog.site():
		check(ids.has(s["id"]), "her site's %s is in the library" % s["id"])
	for id in MidwayGame.GAMES:
		check(ids.has("fair_" + id), "the fair's %s stall" % id)
	for id in AttractionCatalog.RIDES:
		check(ids.has("ride_" + id), "the fair's %s ride" % id)
	for id in ["daily", "pool", "twenty_one", "bars_table", "golf", "golf_dark", "golf_tower", "base_jump", "vehicles", "rally",
			"engine", "bog", "bog_case", "summits", "moniac", "court", "seven_colours", "tournament"]:
		check(ids.has(id), "%s is in the library" % id)
	check(rows.size() >= 46, "at least her platform's 46 titles: %d" % rows.size())


func test_groups_come_in_order() -> void:
	var order: Array = GameLibrary.GROUPS.map(func(g): return String(g["id"]))
	var last := -1
	for e in GameLibrary.entries():
		var i := order.find(String(e["group"]))
		check(i >= last, "%s listed with its group" % e["id"])
		last = i


func test_prices_come_from_the_price_table() -> void:
	# Plays are minted (LEARNINGS §115): every paid game's cost is the mint call, from the one table
	for id in ["entropy_drift", "ride_rocket", "ride_wheel", "golf", "golf_dark", "base_jump", "vehicles", "fair_regolith"]:
		eq(GameLibrary.find(id)["cost"], Prices.cost_short(), id)
	check(String(GameLibrary.find("entropy_drift")["cost_more"]).contains(Prices.mint_note()), "what a play mints")
	check(String(GameLibrary.find("entropy_drift")["cost_more"]).contains(str(Prices.STRIP_PLAYS)), "the strip's size")
	check(not String(GameLibrary.find("ride_wheel")["cost_more"]).contains("to this QING"), "a ride pays the QING nothing")
	check(String(GameLibrary.find("pool")["cost_more"]).contains(Prices.text(Prices.WAGER_MAX)), "the wager bound")
	for id in ["rally", "seven_colours", "court", "summits", "daily", "site_star_castle"]:
		var e := GameLibrary.find(id)
		if e.is_empty():
			continue
		eq(e["cost"], "free", "%s is free" % id)
		check(bool(e["free"]))
	check(not bool(GameLibrary.find("fair_striker")["free"]))


func test_the_pub_has_no_hall_cabinets() -> void:
	var pub := GameLibrary.facts_for(ArcadeFront.SUNFLOWER_QING, 3, "TehSunFlowrScioety")
	check(bool(pub["pub"]))
	var cart := {}
	for e in GameLibrary.entries():
		if String(e["needs"]) == "hall":
			cart = e
			break
	check(not cart.is_empty(), "some rows need the arcade hall")
	eq(GameLibrary.status(cart, pub)["state"], "elsewhere")
	check(String(GameLibrary.status(cart, pub)["why"]).contains("Sunny's Pub"))
	var st := GameLibrary.status(GameLibrary.find("entropy_drift"), pub)
	eq(st["state"], "here", "the paid games stand in the pub too")
	check(String(st["where"]).begins_with("Sunny's Pub"), "named as the pub: %s" % st["where"])
	check(String(GameLibrary.status(GameLibrary.find("entropy_drift"), GameLibrary.facts_for(Q, 3))["where"]).begins_with("the arcade"))


func test_the_fair_follows_the_tier() -> void:
	var stall := GameLibrary.find("fair_striker")
	var wheel := GameLibrary.find("ride_wheel")
	var rocket := GameLibrary.find("ride_rocket")
	eq(GameLibrary.status(stall, GameLibrary.facts_for(Q, -1))["state"], "unknown", "unmeasured never locks")
	check(String(GameLibrary.status(stall, GameLibrary.facts_for(Q, -1))["why"]).contains("—"))
	var outpost := GameLibrary.facts_for(Q, 1)
	eq(GameLibrary.status(stall, outpost)["state"], "elsewhere")
	check(String(GameLibrary.status(stall, outpost)["why"]).contains("Settlement"), String(GameLibrary.status(stall, outpost)["why"]))
	var settlement := GameLibrary.facts_for(Q, 2)
	eq(GameLibrary.status(stall, settlement)["state"], "elsewhere", "the Night Market has no striker (WP 18.1: its stalls are known)")
	check(String(GameLibrary.status(stall, settlement)["why"]).contains("Fairground"), String(GameLibrary.status(stall, settlement)["why"]))
	eq(GameLibrary.status(stall, GameLibrary.facts_for(Q, 3))["state"], "here")
	eq(GameLibrary.status(wheel, settlement)["state"], "elsewhere", "the wheel waits for the Fairground")
	eq(GameLibrary.status(wheel, GameLibrary.facts_for(Q, 3))["state"], "here")
	eq(GameLibrary.status(rocket, GameLibrary.facts_for(Q, 3))["state"], "elsewhere", "the rocket waits for the Grand Fair")
	eq(GameLibrary.status(rocket, GameLibrary.facts_for(Q, 4))["state"], "here")


func test_what_a_territory_built_decides() -> void:
	var f := GameLibrary.facts_for(Q, 4)
	f["stalls"] = ["striker", "saat"]
	f["rides"] = ["carousel"]
	eq(GameLibrary.status(GameLibrary.find("fair_striker"), f)["state"], "here")
	eq(GameLibrary.status(GameLibrary.find("fair_waat"), f)["state"], "elsewhere", "no stall here for it")
	eq(GameLibrary.status(GameLibrary.find("ride_rocket"), f)["state"], "elsewhere", "not built here")


func test_the_tower_follows_the_tier() -> void:
	var g := GameLibrary.find("golf_tower")
	eq(GameLibrary.status(g, GameLibrary.facts_for(Q, 1))["state"], "elsewhere")
	eq(GameLibrary.status(g, GameLibrary.facts_for(Q, 2))["state"], "here")
	eq(GameLibrary.status(g, GameLibrary.facts_for(Q, -1))["state"], "unknown")
	eq(GameLibrary.status(GameLibrary.find("golf"), GameLibrary.facts_for(Q, 0))["state"], "here", "the arcade roof's golf is in every territory")


func test_search_and_groups() -> void:
	var rows := GameLibrary.entries()
	var golf := GameLibrary.search(rows, "golf")
	eq(golf.size(), 3, "three golf rows")
	eq(GameLibrary.search(rows, "GOLF dark").size(), 1, "every word, any case")
	eq(GameLibrary.search(rows, "", "pad").size(), 2)
	check(GameLibrary.search(rows, "free", "hers").size() >= 7, "her games are free")
	eq(GameLibrary.search(rows, "zzzz nothing").size(), 0)


func test_routes() -> void:
	var stall := GameLibrary.find("fair_striker")
	var cab := GameLibrary.find("entropy_drift")
	var term := GameLibrary.find("seven_colours")
	var out_t := {"territory": true, "door": "", "qing": Q}
	eq(GameLibrary.route(stall, out_t)["step"], "walk")
	eq(GameLibrary.route(cab, out_t)["step"], "door")
	var in_arcade := {"territory": false, "door": "arcade", "qing": Q}
	eq(GameLibrary.route(cab, in_arcade)["step"], "inside")
	eq(GameLibrary.route(term, in_arcade)["step"], "out", "the Void's terminal: out of the arcade first")
	eq(GameLibrary.route(stall, in_arcade)["step"], "out")
	var front := {"territory": false, "door": "", "qing": "", "target": Q.to_upper().replace("0X", "0x")}
	var w := GameLibrary.route(cab, front)
	eq(w["step"], "warp")
	eq(w["qing"], Q, "lower case")
	var lost := GameLibrary.route(cab, {"territory": false, "door": "", "qing": "", "target": ""})
	eq(lost["step"], "none")
	check(String(lost["why"]) != "", "says why")


func test_pending_is_taken_once_by_the_right_scene() -> void:
	GameLibrary.pending = {}
	GameLibrary.hold(Q, "seven_colours", 1000)
	eq(GameLibrary.take(Q, "arcade", 1500), {}, "not the arcade's: left for the territory")
	check(not GameLibrary.pending.is_empty(), "still waiting")
	eq(GameLibrary.take(Q, "void", 1600)["id"], "seven_colours", "the Void takes it")
	eq(GameLibrary.take(Q, "void", 1700), {}, "taken once")
	GameLibrary.hold(Q, "fair_striker", 1000)
	eq(GameLibrary.take("0x" + "1".repeat(40), "", 1100), {}, "another QING drops it")
	check(GameLibrary.pending.is_empty())
	GameLibrary.hold(Q, "fair_striker", 1000)
	eq(GameLibrary.take(Q, "", 1000 + GameLibrary.PENDING_MS + 1), {}, "a stale Go lapses")
	GameLibrary.hold(Q, "fair_striker", 1000)
	eq(GameLibrary.take(Q, "", 1200)["id"], "fair_striker", "the territory takes an outdoor row")
	GameLibrary.pending = {}


func test_title_case() -> void:
	eq(GameLibrary.title_case("WAAT WHEEL OF FORTUNE"), "Waat Wheel of Fortune")
	eq(GameLibrary.title_case("TEST YOUR AFFECTION"), "Test Your Affection")
	eq(GameLibrary.title_case("OF MICE"), "Of Mice")


## Every leg of a walk keeps `clear` m off every obstacle (less a hair for the grid).
func _legs_clear(from: Vector2, legs: Array, obs: Array, clear: float) -> bool:
	var inflated: Array = []
	for o in obs:
		inflated.append([o.get("a", o.get("at")), o.get("b", o.get("at")), float(o["r"]) + clear - 0.05])
	var p := from
	for q: Vector2 in legs:
		if not GameLibrary._clear_line(p, q, inflated):
			return false
		p = q
	return true


func test_detour_goes_straight_when_clear() -> void:
	eq(GameLibrary.detour(Vector2.ZERO, Vector2(10, 0), []), [Vector2(10, 0)])
	eq(GameLibrary.detour(Vector2.ZERO, Vector2(10, 0), [{"at": Vector2(5, 4), "r": 1.0}]), [Vector2(10, 0)], "beside the line")


func test_detour_walks_round_a_table() -> void:
	var obs := [{"at": Vector2(5, 0), "r": 1.5}]
	var legs := GameLibrary.detour(Vector2.ZERO, Vector2(10, 0), obs)
	check(legs.size() >= 2, "a turn on the way: %s" % str(legs))
	eq(legs[-1], Vector2(10, 0), "ends at the spot")
	check(_legs_clear(Vector2.ZERO, legs, obs, 0.45), "never through the table: %s" % str(legs))


func test_detour_finds_the_gap_in_a_wall() -> void:
	# a partition right across the room at z = 0 (its ends far off), with a gap at x 3..5
	var obs := [{"a": Vector2(-40, 0), "b": Vector2(3, 0), "r": 0.2}, {"a": Vector2(5, 0), "b": Vector2(40, 0), "r": 0.2}]
	var from := Vector2(-6, 6)
	var legs := GameLibrary.detour(from, Vector2(-6, -6), obs)
	check(_legs_clear(from, legs, obs, 0.45), "through the gap: %s" % str(legs))
	var through := false
	var p := from
	for q: Vector2 in legs:
		if signf(p.y) != signf(q.y):
			var x := p.x + (q.x - p.x) * (0.0 - p.y) / (q.y - p.y)
			through = x > 3.0 and x < 5.0
		p = q
	check(through, "crosses z = 0 inside the gap")
	check(legs.size() <= 3, "pulled straight, no zig-zags: %s" % str(legs))


func test_detour_leaves_out_what_you_stand_at() -> void:
	var obs := [{"at": Vector2(10, 0), "r": 1.0}, {"at": Vector2(0, 0), "r": 0.8}]
	eq(GameLibrary.detour(Vector2.ZERO, Vector2(10.5, 0), obs), [Vector2(10.5, 0)], "the cabinet you walk up to and the stool you stand by")


func test_detour_with_no_way_through_goes_straight() -> void:
	var ring := []
	for k in 16:
		var a := TAU * k / 16.0
		var b := TAU * (k + 1) / 16.0
		ring.append({"a": Vector2(cos(a), sin(a)) * 5.0, "b": Vector2(cos(b), sin(b)) * 5.0, "r": 0.3})
	eq(GameLibrary.detour(Vector2(20, 0), Vector2.ZERO, ring), [Vector2.ZERO], "shut in: straight, the walk's timer stops it")


# ── WP 18.1: another QING where it stands ────────────────────────────────────────────────────────────────────────────

func test_fair_stalls_are_known_without_building() -> void:
	var seed := FairSite.seed_of(Q)
	var k := Funfair.stall_kinds(seed)
	eq(k, Funfair.stall_kinds(seed), "the same order every time")
	var sorted := k.duplicate(); sorted.sort()
	var want: Array = Funfair.STALL_KINDS.duplicate(); want.sort()
	eq(sorted, want, "a shuffle of the eight")
	eq(Funfair.stalls_for(seed, 0), [], "the survey lot stands none")
	var games := func(a: Array) -> Array: return a.filter(func(id): return MidwayGame.GAMES.has(id))
	eq(Funfair.stalls_for(seed, 1), games.call([k[4], k[5]]), "the Night Market: the two by the plaza (games only)")
	eq(Funfair.stalls_for(seed, 2), games.call(k + ["striker"]), "the Fairground: the eight's games and the striker")
	for id in Funfair.stalls_for(seed, 3):
		check(MidwayGame.GAMES.has(id), "%s is a game" % id)
	check(Funfair.stalls_for(seed, 3).has("striker"))
	var other := FairSite.seed_of("0x6d5ba1e0d77b8b1a3e8e74fa1ba8f8ce3a2e0f11")
	check(Funfair.stall_kinds(other) != k, "QINGs differ")
	eq(GameLibrary.facts_for(Q, 2)["stalls"], Funfair.stalls_for(seed, FairSite.fair_tier(2)), "facts carry them")
	check(not GameLibrary.facts_for(Q, -1).has("stalls"), "unmeasured: not known")


func test_elsewhere_picks_the_first_qing_that_stands_it() -> void:
	var striker := GameLibrary.find("fair_striker")
	var a := GameLibrary.facts_for("0x00000000000000000000000000000000000000a1", 2, "Low")
	var b := GameLibrary.facts_for("0x00000000000000000000000000000000000000b2", 3, "High")
	b["yours"] = true
	var c := GameLibrary.facts_for("0x00000000000000000000000000000000000000c3", 4, "Higher")
	eq(String(GameLibrary.elsewhere(striker, Q, [a, b, c]).get("qing", "")), String(b["qing"]), "first that has it, in the caller's order")
	eq(GameLibrary.elsewhere(striker, String(b["qing"]), [a, b]), {}, "never the QING you are in")
	eq(GameLibrary.elsewhere(striker, Q, [a]), {}, "none known")
	var why := GameLibrary.elsewhere_why(b)
	check(why.begins_with("your QING High · "), why)
	check(GameLibrary.elsewhere_why(GameLibrary.facts_for(String(c["qing"]), -1)).ends_with("· —"), "unmeasured tier: —")
	# a stall: only a QING whose shuffle put it on its midway
	var night := Funfair.stalls_for(FairSite.seed_of(String(a["qing"])), FairSite.fair_tier(2))
	if night.is_empty():
		return  # both of its plaza stalls are food: nothing to go to
	var row := GameLibrary.find("fair_" + String(night[0]))
	eq(String(GameLibrary.elsewhere(row, Q, [a]).get("qing", "")), String(a["qing"]), "the Night Market's own stall")
	for id in MidwayGame.GAMES:
		if id != "striker" and not night.has(id):
			eq(GameLibrary.elsewhere(GameLibrary.find("fair_" + id), Q, [a]), {}, "%s is not on that midway" % id)
			break


func test_a_hall_cabinet_in_the_pub_qing_is_in_the_arcade() -> void:
	var cart := {}
	for e in GameLibrary.entries():
		if String(e["needs"]) == "hall":
			cart = e
			break
	var f := GameLibrary.facts_for(Q, 3)
	f["pub"] = true
	var st := GameLibrary.status(cart, f)
	eq(st["state"], "elsewhere")
	check(String(st["where"]).begins_with("the arcade · "), "never \"Sunny's Pub · …\" for what the pub has not: %s" % st["where"])

