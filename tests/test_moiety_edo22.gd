extends TestCase
## WP 12.7: her 22 equal steps for the music (Edo22), and her two moieties from the bars (Moiety).


func _big(n: int) -> PackedInt64Array:
	return BigInt.from_int(n)


func test_edo22_steps() -> void:
	near(Edo22.hz(55.0, 22), 110.0, 1e-9, "22 steps make an octave")
	near(Edo22.hz(55.0, 0), 55.0, 1e-9)
	eq(Edo22.step_of_semis(7), 13, "the fifth: 13 of 22")
	eq(Edo22.step_of_semis(4), 7, "the major third: 7 of 22")
	eq(Edo22.step_of_semis(12), 22, "an octave of 12 is an octave of 22")
	eq(Edo22.step_of_semis(-1), -2, "below the root: the leading tone an octave down")
	# Each 12-tone degree lands within 20 cents of the just interval it stands for.
	var just := [1.0, 16.0 / 15.0, 9.0 / 8.0, 6.0 / 5.0, 5.0 / 4.0, 4.0 / 3.0, sqrt(2.0), 3.0 / 2.0, 8.0 / 5.0, 5.0 / 3.0, 16.0 / 9.0, 15.0 / 8.0]
	for s in 12:
		var cents_just := 1200.0 * log(just[s]) / log(2.0)
		check(absf(Edo22.cents(Edo22.FROM_SEMIS[s]) - cents_just) < 20.0, "degree %d within 20 cents of its just ratio" % s)
	near(Edo22.tonic(null), 55.0, 1e-9, "no detent read: A1")
	near(Edo22.tonic(22), 55.0, 1e-9, "the detent wraps at 22")
	near(Edo22.tonic(11), 55.0 * sqrt(2.0), 1e-6, "eleven steps: half an octave")


func test_music_in_her_22() -> void:
	var q := Registry.get_territory("0xd127839b83cbf537c29b7d268c135f745a0da2e8")
	var p := DeepField.for_territory(q)
	var d = QfnPackage.of(q).get("edo")
	var v := TerritoryScore.voices(p, String(q["entropy"]), d)
	eq(v.size(), 4)
	if d != null:
		# the first partial is the tonic (snapped to whole cycles a loop)
		check(absf(float(v[0]["freq"]) - Edo22.tonic(d)) < 1.0 / TerritoryScore.LOOP_S, "the drone stands on the detent's tonic")
	var other := TerritoryScore.voices(p, String(q["entropy"]), (int(d) + 5) % 22 if d != null else 5)
	check(float(other[0]["freq"]) != float(v[0]["freq"]), "another detent, another key")
	for h in ["0x" + "a".repeat(64), "0x" + "7".repeat(64), "0x" + "c3".repeat(32)]:
		var f := ScoreLife.note_freq(110.0, h)
		var steps := 22.0 * log(f / 110.0) / log(2.0)
		near(steps, roundf(steps), 1e-6, "a block note is a whole step of 22 over the root")
	near(RaveTrack.hz({"root": 0}, 7, 0), Edo22.hz(55.0, 13), 1e-9, "the rave's fifth is 13 of 22")
	near(RaveTrack.hz({"root": 3}, 0, 1), Edo22.hz(110.0, 3), 1e-9, "its key is a step of 22")


func test_moiety_sides() -> void:
	eq(Moiety.side(_big(10), _big(3)), Moiety.RAVEN, "more Hypobar: the communal Raven")
	eq(Moiety.side(_big(3), _big(10)), Moiety.EAGLE, "more Epibar: the personal Eagle")
	eq(Moiety.side(_big(4), _big(4)), "", "even")
	eq(Moiety.of_bars({}, -1), null, "unread: no side")
	var mo = Moiety.of_bars({"0xa": [_big(5), _big(2)], "0xb": [_big(1), _big(9)]}, 100)
	eq(mo.side, Moiety.EAGLE, "summed over every QING: 6 Hypobar vs 11 Epibar")
	eq(BigInt.to_decimal(mo.hypo), "6")
	eq(mo.block, 100)
	eq(Moiety.label(null), "—")
	eq(Moiety.label(""), "even")
	eq(Moiety.label(Moiety.RAVEN), "■ Raven")
	var t := Moiety.tally([{"hypobar": _big(2), "epibar": _big(1)}, {"hypobar": _big(0), "epibar": _big(4)},
		{"hypobar": _big(3), "epibar": _big(3)}, {"hypobar": _big(9), "epibar": _big(0)}])
	eq(t, {"raven": 2, "eagle": 1, "even": 1})
	eq(BarColumns.tower_label(5, "0x1234567890abcdef1234567890abcdef12345678", _big(1), false, Moiety.EAGLE).contains("◆"), true,
		"a tower's tag carries its side")
