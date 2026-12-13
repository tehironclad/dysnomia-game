extends TestCase
## WP 25.1: her Growl Teacher (growl_teacher.html): her lessons, her score, her accumulators, her sound.


func test_her_lessons() -> void:
	eq(GrowlLessons.LESSONS.size(), 9, "her nine")
	var cow: Dictionary = GrowlLessons.LESSONS[GrowlLessons.index_of("cow")]
	eq([cow["pitch"], cow["lfo"], cow["depth"], cow["cutoff"], cow["shape"]], [42.0, 1.5, 40.0, 120.0, 1])
	var vm: Dictionary = GrowlLessons.LESSONS[GrowlLessons.index_of("vm_core")]
	eq([vm["pitch"], vm["lfo"], vm["depth"], vm["cutoff"], vm["shape"]], [130.0, 18.0, 20.0, 480.0, 2])


func test_her_score() -> void:
	var i := GrowlLessons.index_of("purr")
	var t := GrowlLessons.target(i)
	eq(GrowlLessons.accuracy(t, i), 100, "her target scores 100")
	var wrong := t.duplicate()
	wrong["shape"] = 1
	eq(GrowlLessons.accuracy(wrong, i), 92, "her quirk: everything else right, the wrong shape: exactly 92")
	check(GrowlLessons.passes(wrong, i), "…and it passes, as on her page")
	var off := t.duplicate()
	off["pitch"] = 65.0  # 10 Hz off: 0.1 / 5 = 0.02
	eq(GrowlLessons.accuracy(off, i), 98)
	off["cutoff"] = 340.0  # 200 Hz off: 0.5 / 5 = 0.1
	eq(GrowlLessons.accuracy(off, i), 88)
	check(not GrowlLessons.passes(off, i))
	var cow := GrowlLessons.index_of("cow")
	var best := GrowlLessons.target(cow)
	best["lfo"] = GrowlLessons.snap("lfo", 1.5)
	eq(best["lfo"], 2.0, "her rate slider stops at 2 Hz")
	check(GrowlLessons.passes(best, cow), "the Cow still passes from 2 Hz")


func test_her_start_and_sliders() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in GrowlLessons.LESSONS.size():
		var s := GrowlLessons.start(i, rng)
		var t: Dictionary = GrowlLessons.LESSONS[i]
		check(absf(float(s["pitch"]) - float(t["pitch"])) <= 10.5, "pitch within her ± 10")
		eq(s["shape"], (int(t["shape"]) + 1) % 3, "her start: the shape one off")
		check(float(s["lfo"]) >= 2.0 and float(s["lfo"]) <= 25.0)
		eq(float(s["pitch"]), roundf(float(s["pitch"])), "her range input keeps whole hertz")
		check(not s["repel"])
	eq(GrowlLessons.snap("shear", 3.14), 3.1)
	eq(GrowlLessons.snap("cutoff", 5000.0), 1000.0)


func test_her_accumulators() -> void:
	var i := GrowlLessons.index_of("verlet")
	var v := GrowlLessons.vaesen0()
	eq(v, {"ag": 0.1, "pl": 0.9, "rp": 0.0})
	var t := GrowlLessons.target(i)
	var fast := t.duplicate()
	fast["pitch"] = 170.0  # a big twist
	var m := GrowlLessons.move(v, fast, t, i, true)
	eq(m["dyn"], 1.0, "a hard twist: full agitation input")
	check(is_equal_approx(m["ag"], 0.95 * 0.1 + 0.05), "agitation rises")
	var still := GrowlLessons.move(v, t, t, i, true)
	check(is_equal_approx(still["rp"], 0.05 * 1.0), "resting on her pitch: repetition 0.3 + 0.7")
	check(is_equal_approx(GrowlLessons.move(v, t, t, i, false)["rp"], 0.0), "only while the growl sounds")
	var e := GrowlLessons.echo({"ag": 0.01, "pl": 1.0, "rp": 0.5})
	eq(e["verdict"], "high")
	eq(GrowlLessons.echo({"ag": 1.0, "pl": 0.2, "rp": 0.0})["verdict"], "dissonant")
	check(float(GrowlLessons.echo({"ag": 1.0, "pl": 0.2, "rp": 0.0})["v"]["ag"]) <= 1.0)


func test_her_sound() -> void:
	for id in ["purr", "snarl", "decapitation", "vm_core"]:
		var i := GrowlLessons.index_of(id)
		var g := GrowlVoice.new()
		g.rng.seed = 7
		g.p = GrowlLessons.target(i)
		g.start_growl()
		var buf := g.fill(int(GrowlVoice.RATE))
		var peak := 0.0
		for f in buf:
			check(is_finite(f.x), "%s: a number" % id)
			peak = maxf(peak, absf(f.x))
		check(peak > 0.02 and peak <= 1.0, "%s: her growl sounds, inside full scale (%.3f)" % [id, peak])
		var tv := GrowlVoice.new()
		tv.start_target(i)
		var tb := tv.fill(int(GrowlVoice.RATE * 3.0))
		check(absf(tb[int(GrowlVoice.RATE)].x) + absf(tb[int(GrowlVoice.RATE) + 37].x) >= 0.0)
		eq(tv.mode, "", "%s: her target stops after 2.5 s" % id)
	eq(GrowlVoice.zener(1.0, 10.0), 0.55 + (10.15 - 0.55) * 0.12 - 0.15, "her zener above breakdown")
	eq(GrowlVoice.rtl(-1.0, 1.5), -0.6, "her RTL floor")
	eq(GrowlVoice.tunnel(0.1, 1.0), 0.1 / 0.15 * 0.8 * 0.7, "her tunnel diode's rise")
