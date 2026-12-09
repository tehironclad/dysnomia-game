extends TestCase
## Her instruments, voiced (WP 20.3, LEARNINGS §122): her Doncamatic grid on the eight Srung-ma, her four tube voices, her
## Bessel roots for the Beat's drum and cymbal. The real package is the site's own (tests/golden/qfn_package.json case 0:
## QING 0xd127…e8, detent 13, GWAT() 0). No network.


func _real() -> Dictionary:
	var g = load_json("res://tests/golden/qfn_package.json")
	return g["cases"][0]["out"] if g != null else {}


func _pkg(levels: Dictionary, gwat := true) -> Dictionary:
	var banks: Array = []
	for side in ["north", "east", "south", "west"]:
		banks.append({"side": side, "levels": levels.get(side)})
	return {"banks": banks, "gwat": gwat}


func test_her_grid_as_written() -> void:
	eq(HerInstruments.GRID.size(), 8)
	var hits: Array = []
	for row in HerInstruments.GRID:
		eq(String(row).length(), 16, "16 steps: her 16 QFN pins")
		hits.append(String(row).count("X"))
	eq(hits, [8, 8, 8, 8, 8, 8, 12, 4])
	eq(HerInstruments.GRID[4], "X..XX..XX..XX..X", "Track 4 (#248 Glog-'khyil), DUG/12AX7")
	eq(HerInstruments.GRID[7], "...X...X...X...X", "Track 7 (#251 Dus-'khor), DUS/12AU7")
	for s in 16:
		check(HerInstruments.strikes(0, s) != HerInstruments.strikes(1, s), "tracks 0 and 1 alternate")


func test_her_tracks_are_the_guardians() -> void:
	eq(HerInstruments.TRACK_NO, [244, 245, 246, 247, 248, 249, 250, 251])
	var wylie := RimGuardians.GUARDIANS.map(func(g): return String(g["wylie"]).split("_")[0])
	eq(wylie, ["GZHI", "CHU", "RLANGS", "RTSA", "GLOG", "RANG", "THIG", "DUS"], "her #244..#251 in her order")
	eq([0, 1, 2, 3, 4, 5, 6, 7].map(func(k): return HerInstruments.voice_of(k)), ["TUP", "TUP", "TUN", "TUN", "DUG", "DUG", "DUS", "DUS"])


func test_a_step_sounds_only_on_a_lit_pad() -> void:
	var p := _pkg({"north": [1, 2, 0, 3], "east": [3, 3, 1, 0], "south": null, "west": [2, 1, 1, 1]})
	# Guardian 0 (pins 1 & 2 lit) is awake; its row strikes the even steps.
	eq(HerInstruments.at_step(p, 0, 0), {"sound": true, "level": 1, "why": ""}, "pad 1 at level 1")
	eq(HerInstruments.at_step(p, 0, 1)["why"], "rest")
	eq(HerInstruments.at_step(p, 0, 2)["why"], "pad 3 unlit", "her X on an unlit pad is silent")
	eq(HerInstruments.at_step(p, 0, 8)["why"], "pad 9 unread", "the south bank unread: silent, never guessed")
	eq(HerInstruments.at_step(p, 1, 1)["why"], "asleep", "guardian 1 sleeps (pin 3 at 0): silent")
	eq(HerInstruments.at_step(p, 4, 0)["why"], "unread")
	eq(HerInstruments.pin_level(_pkg({"north": [3, 3, 3, 3]}, false), 1), -1, "the hollow north bank lights nothing")
	eq(HerInstruments.row_line(p, 0), "X.x.X.X.x.x.X.X.")


func test_the_real_package() -> void:
	var pkg := _real()
	if pkg.is_empty():
		return
	eq(String(RimGuardians.wake(pkg, 0)["state"]), "hollow", "GWAT() 0: the north two are hollow")
	eq(String(RimGuardians.wake(pkg, 2)["state"]), "awake", "pins 5 & 6 (east 2, 1)")
	eq(String(RimGuardians.wake(pkg, 7)["state"]), "awake", "pins 15 & 16 (west 3, 2)")
	var n := 0
	for s in 16:
		if bool(HerInstruments.at_step(pkg, 7, s)["sound"]):
			n += 1
	eq(n, 3, "Dus-'khor strikes steps 3, 7, 11, 15: pads 4 (north, hollow: silent), 8 (east 1), 12 (south 3), 16 (west 2)")
	var line := HerInstruments.plate_line(pkg, 7)
	check(line.contains("Track 7 (#251)") and line.contains("DUS/12AU7") and line.contains("Plein Jeu"), line)
	check(HerInstruments.plate_line(pkg, 0).contains("silent (hollow)"))
	check(RimGuardians.plate(7, RimGuardians.wake(pkg, 7), pkg).contains("[...x...X...X...X]"), RimGuardians.plate(7, RimGuardians.wake(pkg, 7), pkg))


func test_her_bessel_roots() -> void:
	var j0 := HerInstruments.ratios(HerInstruments.J0)
	check(absf(j0[1] - 2.2954) < 0.0005 and absf(j0[2] - 3.5985) < 0.0005, str(j0))
	var j1 := HerInstruments.ratios(HerInstruments.J1)
	check(absf(j1[1] - 1.8309) < 0.0005 and absf(j1[2] - 2.6551) < 0.0005, str(j1))


func test_the_drum_rings_on_her_roots() -> void:
	var f := 80.0
	var w := HerInstruments.render(0.6, func(t: float) -> float: return HerInstruments.kettle(f, t))
	var on := HerInstruments.energy_at(w, f * 2.2954)
	var off := HerInstruments.energy_at(w, f * 2.0)
	check(on > off * 20.0, "J0's second root rings, the octave does not (%.1f vs %.1f)" % [on, off])
	check(HerInstruments.energy_at(w, f) > on, "the fundamental leads")


func test_the_voices_sound() -> void:
	for k in 8:
		var w := HerInstruments.track_stream(k, 55.0)
		eq(w.data.size(), HerInstruments.RATE * 2, "1 s of 16-bit")
		var f := Edo22.hz(55.0, int(HerInstruments.PITCH[k]))
		var e := 0.0
		for probe in [0.5, 1.0, 1.5, 2.0]:
			e = maxf(e, HerInstruments.energy_at(w, f * probe, 0.3))
		check(e > 1.0, "track %d sounds near its pitch" % k)
	var tup := HerInstruments.render(0.5, func(t: float) -> float: return HerInstruments.tup(200.0, t))
	check(HerInstruments.energy_at(tup, 100.0) > HerInstruments.energy_at(tup, 400.0), "TUP's 16' under its 8'")


func test_the_turn() -> void:
	eq(HerInstruments.step_at(0.0), 0)
	eq(HerInstruments.step_at(0.49), 0)
	eq(HerInstruments.step_at(0.5), 1)
	eq(HerInstruments.step_at(8.0), 0, "one turn of the 16 pads in 8 s")
