extends TestCase
## Your bear wakes (WP 20.4, BearWake): the figure is her YI Lissajous's face exactly (LauEvolution's first stage), its
## three notes from the curve's registers, nothing without a LAU, one plain tone when unread; the echo nearest first;
## her eight-degree tilt; the pat; the paw reaching its point on a real bear; the pats on the wire.

## The registers of test_tardigrade's read (QfnReader's shape: 13 words in QfnReactor.FA order; Dynamo).
func _des() -> Dictionary:
	var words: Array = []
	for n in QfnReactor.FA:
		var v := 7
		match String(n):
			"Foundation": v = 1147800265653719
			"Channel": v = 518463821481030
			"Base": v = 116090639839261
		words.append("0x%x" % v)
	return Tardigrade.design({"lau": "0x142c18fa7617393b7d33aaa1aa7a58d323112326", "R": words,
		"dynamo": {"rod": "0x%x" % 144764879981955, "cone": "0x1"}, "block": 100})


func test_what_it_does_on_waking() -> void:
	var d := _des()
	eq(BearWake.plan({}, "none"), {}, "no LAU: no bear, nothing")
	eq(String(BearWake.plan({}, "reading").get("kind")), "tone", "registers still unread: one plain tone")
	eq(String(BearWake.plan({}, "failed").get("kind")), "tone", "a failed read: the plain tone")
	eq(String(BearWake.plan(TeddyBear.plain(Color.RED), "ok").get("kind")), "tone", "a plain bear has no curve")
	var p := BearWake.plan(d, "ok")
	eq(String(p["kind"]), "figure")
	eq(p["notes"], [int(d["R"]) % 22, int(d["r"]) % 22, int(d["d"]) % 22], "R, r, d mod 22: steps of her 22")
	eq(int(p["block"]), 100, "the read's block goes with it")


func test_the_figure_is_her_yi() -> void:
	var p := BearWake.plan(_des(), "ok")
	for u in [0.0, 0.13, 0.37, 0.5, 0.81]:
		var yi := LauEvolution.point(_des(), u * TAU, 0.0)
		var f := BearWake.figure(p, u)
		check(absf(f.x - yi.x / LauEvolution.YI_AMP) < 1e-6 and absf(f.y - yi.y / LauEvolution.YI_AMP) < 1e-6,
			"u %s: her YI's face (%s vs %s)" % [u, f, yi])
	check(BearWake.figure(p, 0.0).distance_to(BearWake.figure(p, 1.0)) < 1e-5, "once round, it closes")
	eq(BearWake.figure_points(p, 60).size(), 61)


func test_three_notes_once_round() -> void:
	var heard: Array = []
	var last := -1.0
	var s := 0.0
	while s < BearWake.PAW_IN_S * 2.0 + BearWake.LOOP_S + 0.5:
		var u := BearWake.loop_u(s)
		var k := BearWake.note_between(last, minf(u, 1.0)) if u >= 0.0 else -1
		if k >= 0:
			heard.append(k)
		last = minf(u, 1.0) if u >= 0.0 else -1.0
		s += 1.0 / 60.0
	eq(heard, [0, 1, 2], "each note once, in order")
	eq(BearWake.paw_weight(-0.1), 0.0)
	eq(BearWake.paw_weight(BearWake.PAW_IN_S + 1.0), 1.0, "the paw up through the loop")
	eq(BearWake.paw_weight(BearWake.PAW_IN_S * 2.0 + BearWake.LOOP_S + 0.01), 0.0, "and down after it")


func test_two_bones() -> void:
	var s := Vector3(-0.265, 1.17, 0.02)
	var t := Vector3(-0.2, 1.24, 0.3)
	var ik := BearWake.two_bone(s, t, 0.22, 0.2, Vector3(0, -1, 0))
	check((ik["end"] as Vector3).distance_to(t) < 1e-4, "within reach: the paw on the point")
	check(absf((ik["elbow"] as Vector3).distance_to(s) - 0.22) < 1e-4, "the upper arm keeps its length")
	check(absf((ik["elbow"] as Vector3).distance_to(ik["end"]) - 0.2) < 1e-4, "the forearm keeps its length")
	check((ik["elbow"] as Vector3).y < (s.y + t.y) * 0.5, "the elbow bends down, toward the pole")
	var far := BearWake.two_bone(s, s + Vector3(0, 0, 2), 0.22, 0.2, Vector3(0, -1, 0))
	check(absf((far["end"] as Vector3).distance_to(s) - 0.42) < 1e-3, "out of reach: the arm straight toward it")


func test_the_echo_and_the_tilt() -> void:
	var spots := [{"id": "heart", "at": Vector2(0, 0)}, {"id": "pylon", "at": Vector2(30, 0)}, {"id": "lamp", "at": Vector2(5, 0)},
		{"id": "arcade", "at": Vector2(400, 0)}]
	var e := BearWake.echo(spots, {"heart": true}, Vector2.ZERO)
	eq(e.map(func(x): return x[0]), [2, 1, 3], "nearest first, what you have looked at stays dark")
	check(absf(float(e[0][1]) - 5.0 / BearWake.ECHO_MS) < 1e-9, "the delay is the distance over the echo's speed")
	check(absf(float(e[2][1]) - BearWake.ECHO_FAR_M / BearWake.ECHO_MS) < 1e-9, "the far ones capped")
	eq(BearWake.nearest_unread(spots, {"heart": true}, Vector2.ZERO), 2)
	eq(BearWake.nearest_unread(spots, {"heart": true, "lamp": true, "pylon": true}, Vector2.ZERO), -1, "nothing near: no tilt")
	check(is_equal_approx(rad_to_deg(BearWake.TILT), 8.0), "her eight degrees")
	# Facing north (−Z): a thing to the east is on the bear's right, one to the west on its left.
	eq(BearWake.tilt(Vector2.ZERO, Vector2(0, -1), Vector2(10, -3)), -BearWake.TILT)
	eq(BearWake.tilt(Vector2.ZERO, Vector2(0, -1), Vector2(-10, -3)), BearWake.TILT)


func test_the_pat() -> void:
	var me := Vector2.ZERO
	var north := Vector2(0, -1)
	eq(BearWake.pat_for(me, north, [Vector2(0.2, -1.2)]), {"kind": BearWake.PAT_BEAR, "index": 0}, "a bear right in front")
	eq(String(BearWake.pat_for(me, north, [Vector2(0, 1.2)])["kind"]), BearWake.PAT_HEART, "behind you: your own heart")
	eq(String(BearWake.pat_for(me, north, [Vector2(0, -3.0)])["kind"]), BearWake.PAT_HEART, "too far")
	eq(int(BearWake.pat_for(me, north, [Vector2(0, -1.8), Vector2(0.1, -0.9)])["index"]), 1, "the nearest")
	check(BearWake.pat_point(BearWake.PAT_HEART, 0.3).x > 0.0, "the right paw crosses to the heart on the left")
	# On the wire: appended, so every older anim byte keeps its meaning.
	eq(NetProto.ANIMS.find("Spell_Simple_Shoot"), 14)
	eq(NetProto.ANIMS.slice(-2), [BearWake.PAT_BEAR, BearWake.PAT_HEART])


func test_the_voices() -> void:
	var tonic := Edo22.tonic(13)
	for step in BearWake.notes(_des()):
		var w := BearWake.note_stream(tonic, int(step))
		var hz := Edo22.hz(tonic * 4.0, int(step))
		var on := HerInstruments.energy_at(w, hz, 0.3)
		var off := HerInstruments.energy_at(w, hz * 1.37, 0.3)
		check(on > off * 3.0, "step %d sounds at %.1f Hz (%s vs %s)" % [step, hz, on, off])
		var peak := 0
		for i in range(0, w.data.size(), 2):
			peak = maxi(peak, absi(w.data.decode_s16(i)))
		check(peak > 3000 and peak <= int(BearWake.PEAK * 28000.0) + 1, "heard, never clipped (%d)" % peak)
	var t := BearWake.tone_stream(tonic)
	check(HerInstruments.energy_at(t, tonic * 4.0, 0.3) > HerInstruments.energy_at(t, tonic * 6.0, 0.3) * 20.0, "the plain tone is one sine")


func test_the_paw_reaches_on_a_real_bear() -> void:
	var av := HumanAvatar.new()
	av.chip = true
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	av.set_tardigrade(_des())
	var sk := av.skeleton
	var t := BearWake.paw_point(Vector2(0.4, -0.3))
	av.paw_target = t
	av.paw_w = 1.0
	av._bear_layer(0.016)
	var la := sk.find_bone("lowerarm_r")
	var hd := sk.find_bone("hand_r")
	var elbow := sk.get_bone_global_pose(la).origin
	var rest_dir := (sk.get_bone_global_rest(hd).origin - sk.get_bone_global_rest(la).origin).normalized()
	var fore_dir := sk.get_bone_global_pose(la).basis.orthonormalized() * (sk.get_bone_global_rest(la).basis.orthonormalized().inverse() * rest_dir)
	var l2 := sk.get_bone_global_rest(la).origin.distance_to(sk.get_bone_global_rest(la).origin.lerp(sk.get_bone_global_rest(hd).origin, 0.38)) + 0.06
	var paw := elbow + fore_dir.normalized() * l2
	var want := sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin + t
	check(paw.distance_to(want) < 0.02, "the paw on its point (%.3f m off)" % paw.distance_to(want))
	for k in [BearWake.PAT_BEAR, BearWake.PAT_HEART]:
		for s in [0.0, 0.5, 1.0]:
			check(BearWake.pat_point(k, s).length() < 0.4, "%s at %s within her short arm's reach" % [k, s])
	for f in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		check(BearWake.paw_point(f).length() < 0.4, "the figure's corner %s within reach" % f)
	av.head_tilt = BearWake.TILT
	for i in 60:
		av._bear_layer(0.05)
	var hb := sk.find_bone("Head")
	var up := sk.get_bone_global_pose(hb).basis.orthonormalized() * (sk.get_bone_global_rest(hb).basis.orthonormalized().inverse() * Vector3.UP)
	check(up.x > 0.05, "the head tilted to the bear's left (%s)" % up)
	av.queue_free()
