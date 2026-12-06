extends TestCase
## Weather from block hashes (WeatherForecast): deterministic, inside its window,
## different per territory, honest about bad input.

const H1 := "0x8f3a1c5b2d4e6f70819a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f70"
const H2 := "0x0000000000000000000000000000000000000000000000000000000000000001"
const A1 := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const A2 := "0x1299bbac80f7038c19c20843f80608bd80c14a74"


func test_windows() -> void:
	eq(WeatherForecast.window_of(0), 0)
	eq(WeatherForecast.window_of(WeatherForecast.WINDOW_BLOCKS - 1), 0)
	eq(WeatherForecast.window_of(WeatherForecast.WINDOW_BLOCKS), 1)
	eq(WeatherForecast.window_start(WeatherForecast.WINDOW_BLOCKS * 7 + 5), WeatherForecast.WINDOW_BLOCKS * 7)


func test_decide_is_deterministic_and_bounded() -> void:
	var start := WeatherForecast.WINDOW_BLOCKS * 1000
	var a := WeatherForecast.decide(H1, A1, start)
	var b := WeatherForecast.decide(H1, A1, start)
	eq(a, b, "same inputs, same forecast")
	check(WeatherForecast.KINDS.has(a["kind"]), "a known kind")
	if a["kind"] != "clear":
		check(int(a["start"]) >= start + WeatherForecast.LEAD_MIN_BLOCKS, "starts after the lead")
		check(int(a["end"]) <= start + WeatherForecast.WINDOW_BLOCKS - WeatherForecast.TAIL_KEEP_BLOCKS, "ends inside the window")
		check(int(a["end"]) > int(a["start"]), "lasts")
		check(float(a["strength"]) >= 0.5 and float(a["strength"]) <= 1.0, "strength 0.5..1")
		check(float(a["azimuth_deg"]) >= 0.0 and float(a["azimuth_deg"]) < 360.0, "azimuth")


func test_every_kind_happens_and_territories_differ() -> void:
	# Over many windows the mix lands on every kind, at the documented rates (±8 %).
	var counts := {"clear": 0, "storm": 0, "meteors": 0, "flare": 0, "frost": 0, "eclipse": 0}
	var differ := 0
	var n := 600
	for i in n:
		var h := "0x%064x" % (i * 7919 + 13)
		var f := WeatherForecast.decide(h, A1, i * WeatherForecast.WINDOW_BLOCKS)
		counts[f["kind"]] += 1
		var g := WeatherForecast.decide(h, A2, i * WeatherForecast.WINDOW_BLOCKS)
		if g["kind"] != f["kind"] or g["start"] != f["start"]:
			differ += 1
	near(float(counts["storm"]) / n, WeatherForecast.STORM_PCT / 100.0, 0.08, "storm rate")
	near(float(counts["meteors"]) / n, WeatherForecast.METEORS_PCT / 100.0, 0.08, "shower rate")
	near(float(counts["flare"]) / n, WeatherForecast.FLARE_PCT / 100.0, 0.05, "solar storm rate")
	near(float(counts["frost"]) / n, WeatherForecast.FROST_PCT / 100.0, 0.05, "frost rate")
	near(float(counts["eclipse"]) / n, WeatherForecast.ECLIPSE_PCT / 100.0, 0.05, "eclipse rate")
	for k in counts:
		check(int(counts[k]) > 0, "%s happens" % k)
	check(differ > n / 2, "two territories read different weather from one hash")


func test_state_phases() -> void:
	var f := {"kind": "storm", "start": 100, "end": 120, "strength": 0.7, "azimuth_deg": 90.0, "elevation_deg": 30.0, "window": 0, "hash": H1}
	eq(WeatherForecast.state_at(f, 90)["phase"], "before")
	eq(WeatherForecast.state_at(f, 90)["blocks_until"], 10)
	eq(WeatherForecast.state_at(f, 100)["phase"], "during")
	eq(WeatherForecast.state_at(f, 119)["blocks_left"], 1)
	eq(WeatherForecast.state_at(f, 120)["phase"], "after")
	eq(WeatherForecast.state_at({"kind": "clear", "start": -1}, 5)["phase"], "clear")


func test_bad_hash_is_clear() -> void:
	eq(WeatherForecast.decide("", A1, 0)["kind"], "clear")
	eq(WeatherForecast.decide("0x12", A1, 0)["kind"], "clear")
	eq(WeatherForecast.sparkle("nope"), {})


func test_sparkle_rate() -> void:
	var hits := 0
	for i in 400:
		if not WeatherForecast.sparkle("0x%064x" % (i * 104729 + 7)).is_empty():
			hits += 1
	near(float(hits) / 400.0, 1.0 / WeatherForecast.SPARKLE_ONE_IN, 0.08, "one block in N throws a star")
	var sp := WeatherForecast.sparkle(H2)
	if not sp.is_empty():
		check(float(sp["elevation_deg"]) >= 20.0, "stars sit above the horizon")


func test_words() -> void:
	eq(WeatherForecast.compass(0.0), "N")
	eq(WeatherForecast.compass(225.0), "SW")
	eq(WeatherForecast.compass(359.0), "N")
	eq(WeatherForecast.minutes(3), "30 s")
	eq(WeatherForecast.minutes(30), "5 min")
	var f := {"kind": "meteors", "start": 100, "end": 120, "strength": 0.7, "azimuth_deg": 90.0, "elevation_deg": 30.0, "window": 0, "hash": H1}
	check(WeatherForecast.describe(f, 90).begins_with("Next: a meteor shower"), "before")
	check(WeatherForecast.describe(f, 110).begins_with("Now: a meteor shower"), "during")
	check(WeatherForecast.describe(f, 130).begins_with("Passed:"), "after")
	check(WeatherForecast.describe({"kind": "clear", "window": 3}, 500).begins_with("Clear until block"), "clear")
	var d := MeteorShower.direction(90.0, 0.0)
	near(d.x, 1.0, 1e-6, "east is +X")
	near(MeteorShower.direction(0.0, 0.0).z, -1.0, 1e-6, "north is -Z")


func test_strikes_craters_and_dust_follow_the_blocks() -> void:
	var f := {"kind": "meteors", "start": 100, "end": 120, "strength": 0.7, "azimuth_deg": 90.0, "elevation_deg": 30.0, "window": 0, "hash": H1}
	var pts := WeatherForecast.strikes(f, A1)
	eq(pts.size(), WeatherForecast.STRIKES)
	eq(pts, WeatherForecast.strikes(f, A1), "the same points every time")
	check(pts != WeatherForecast.strikes(f, A2), "another territory, other points")
	for p in pts:
		check(absf(p.x) <= WeatherForecast.STRIKE_M and absf(p.y) <= WeatherForecast.STRIKE_M, "inside the territory")
	eq(WeatherForecast.strikes({"kind": "storm", "hash": H1}, A1), [], "storms make no craters")
	eq(WeatherForecast.crater_count(f, 99), 0, "none before")
	eq(WeatherForecast.crater_count(f, 120), WeatherForecast.STRIKES, "all once it has passed")
	var mid := WeatherForecast.crater_count(f, 110)
	check(mid > 0 and mid < WeatherForecast.STRIKES, "a share while it rains: %d" % mid)
	var st := {"kind": "storm", "start": 100, "end": 120, "strength": 0.8, "azimuth_deg": 0.0, "elevation_deg": 0.0, "window": 0, "hash": H1}
	near(WeatherForecast.dust_at(st, 110), 0.0, 1e-9, "no settled dust while it blows")
	near(WeatherForecast.dust_at(st, 120), 0.8, 1e-9, "its strength as it ends")
	near(WeatherForecast.dust_at(st, 150), 0.8 * (1.0 - 30.0 / 60.0), 1e-9, "half gone half way to the window's end")
	near(WeatherForecast.dust_at(st, 180), 0.0, 1e-9, "gone with the window")
	near(WeatherForecast.dust_at(f, 130), 0.0, 1e-9, "a shower leaves no dust")


func test_new_kinds_keep_the_old_weather() -> void:
	# The solar storm, the frost and the eclipse came out of the clear share: a storm or shower window is still one.
	for i in 400:
		var h := "0x%064x" % (i * 104729 + 7)
		var roll := WeatherForecast.draw(h, A1, 1) % 100
		var k := String(WeatherForecast.decide(h, A1, i * WeatherForecast.WINDOW_BLOCKS)["kind"])
		if roll < WeatherForecast.STORM_PCT:
			eq(k, "storm")
		elif roll < WeatherForecast.STORM_PCT + WeatherForecast.METEORS_PCT:
			eq(k, "meteors")
		else:
			check(k != "storm" and k != "meteors", "new kinds only where it was clear")


func test_frost_forms_lies_and_sublimates() -> void:
	var w := 10
	var f := {"kind": "frost", "start": w * WeatherForecast.WINDOW_BLOCKS + 20, "end": w * WeatherForecast.WINDOW_BLOCKS + 50,
		"strength": 0.8, "window": w, "hash": H1}
	var s := int(f["start"])
	eq(WeatherForecast.frost_at(f, s - 1), 0.0, "none before")
	check(WeatherForecast.frost_at(f, s) < 0.8 and WeatherForecast.frost_at(f, s) > 0.0, "forming")
	near(WeatherForecast.frost_at(f, s + 10), 0.8, 0.0001, "lying")
	var mid := WeatherForecast.frost_at(f, int(f["end"]) + 40)
	check(mid > 0.0 and mid < 0.8, "sublimating: %f" % mid)
	eq(WeatherForecast.frost_at(f, (w + 1) * WeatherForecast.WINDOW_BLOCKS), 0.0, "gone by the window's end")
	eq(WeatherForecast.frost_at({"kind": "storm", "start": 1, "end": 2}, 1), 0.0, "only frost")


func test_new_kinds_in_words() -> void:
	for k in ["flare", "frost", "eclipse"]:
		var f := {"kind": k, "start": 100, "end": 120, "strength": 0.7, "azimuth_deg": 90.0, "elevation_deg": 30.0, "window": 0, "hash": H1}
		check(WeatherForecast.describe(f, 110).begins_with("Now: "), "%s: %s" % [k, WeatherForecast.describe(f, 110)])
		check(WeatherForecast.name_of(k) != "clear" and WeatherForecast.COLORS.has(k), k)
	eq(WeatherBoard.short_line({"name": "X", "kind": "eclipse", "phase": "before", "blocks_until": 6, "start": 1, "blocks_left": -1}), "X · eclipse in ~60 s")
