extends TestCase
## Your name, drawn (WP 17.8): MfPath (METAFONT's path at her tension 22/10), TurtleFont (one stroke a glyph) and
## NameTurtle (her S# turtle plate: 2,352 vertices, 6 stalks × 392, κ/τ + the first frame, redrawn losslessly).


func test_mf_tension_is_hers() -> void:
	eq(MfPath.TENSION, 2.2, "tension 22/10")
	eq(MfPath.TENSION_TEXT, "22/10")
	check(MfPath.TENSION >= 0.75, "METAFONT takes a tension of at least 3/4")


func test_mf_circle_at_tension_one() -> void:
	# four points on the unit circle, `.. cycle` at tension 1: METAFONT's arms are (4/3)·tan(π/8) ≈ 0.5523 of the radius
	var pts := PackedVector2Array([Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)])
	var segs := MfPath.curve(pts, true, 1.0)
	eq(segs.size(), 16, "four pieces")
	for k in 4:
		var arm := segs[k * 4].distance_to(segs[k * 4 + 1])
		check(absf(arm - 0.5523) < 0.001, "arm %d is %.4f" % [k, arm])
		# the arm is tangent to the circle (perpendicular to the radius)
		check(absf((segs[k * 4 + 1] - segs[k * 4]).dot(segs[k * 4])) < 1e-4, "tangent at z%d" % k)
	var taut := MfPath.curve(pts, true)
	check(absf(taut[0].distance_to(taut[1]) - 0.5523 / 2.2) < 0.001, "her tension shortens the arms by 2.2")


func test_mf_open_path_curl_and_straight() -> void:
	# three points: curl 1 at both ends makes the path symmetric about the middle point
	var segs := MfPath.curve(PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(2, 0)]))
	eq(segs.size(), 8)
	var a1 := segs[1] - segs[0]
	var a2 := segs[7] - segs[6]
	check(absf(a1.x - a2.x) < 1e-6 and absf(a1.y + a2.y) < 1e-6, "mirror symmetric")
	check(absf((segs[3] - segs[2]).y) < 1e-6, "horizontal at the top")
	# collinear points stay a straight line
	var st := MfPath.curve(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(3, 0)]))
	for p in st:
		check(absf(p.y) < 1e-9, "straight")
	eq(MfPath.curve(PackedVector2Array([Vector2(0, 0)])).size(), 0, "one point is no path")
	eq(MfPath.curve(PackedVector2Array([Vector2(0, 0), Vector2(1, 0)])).size(), 4, "two points: a straight piece")


func test_font_every_glyph_parses_on_its_grid() -> void:
	for ch in TurtleFont.GLYPHS:
		var g := TurtleFont.glyph(ch)
		var w: float = g[0]
		check(w > 0.0, "%s has a width" % ch)
		check(not (g[1] as Array).is_empty(), "%s has strokes" % ch)
		for c in g[1]:
			var segs: PackedVector2Array = c
			check(segs.size() >= 4 and segs.size() % 4 == 0, "%s: cubics" % ch)
			for p in MfPath.sample(segs, 8):
				check(p.x > -1.5 and p.x < w + 1.6 and p.y > -1.0 and p.y < TurtleFont.TOP + 1.0, "%s stays on its grid: %s" % [ch, p])


func test_font_space_silent_and_unknown() -> void:
	eq(TurtleFont.glyph(" "), [TurtleFont.SPACE, []])
	eq(float(TurtleFont.glyph(String.chr(0x200D))[0]), 0.0, "a joiner draws nothing")
	var u := TurtleFont.glyph("🐻")
	eq(float(u[0]), 5.0, "her die mark")
	eq((u[1] as Array).size(), 1, "one closed diamond")
	check(not TurtleFont.known("🐻") and TurtleFont.known("a") and TurtleFont.known(" "))


func test_unread_or_empty_name_draws_nothing() -> void:
	eq(NameTurtle.of(""), {})
	eq(NameTurtle.of("   "), {})
	eq(NameTurtle.redraw({}).size(), 0)
	eq(NameTurtle.pack({}).size(), 0)


func test_exactly_2352_vertices_in_six_stalks() -> void:
	eq(NameTurtle.VERTICES, 2352)
	eq(NameTurtle.STALKS * NameTurtle.CELLS, NameTurtle.VERTICES, "6 stalks × 392")
	eq(NameTurtle.LIVRPS.size(), NameTurtle.STALKS)
	for name in ["kr0wZ", "Maria", "i", "WWWWWWWWWWWW"]:
		var m := NameTurtle.of(name, "LAU 0xabc Username", 28_250_000)
		eq(int(m["n"]), 2352, name)
		eq((m["kappa"] as PackedFloat64Array).size(), 2352)
		eq((m["tau"] as PackedFloat64Array).size(), 2352)
		eq(NameTurtle.redraw(m).size(), 2352 * 3)
		eq(String(m["source"]), "LAU 0xabc Username", "the source rides on the model")
		eq(int(m["block"]), 28_250_000)
	eq(NameTurtle.stalk_of(0), 0)
	eq(NameTurtle.stalk_of(391), 0)
	eq(NameTurtle.stalk_of(392), 1)
	eq(NameTurtle.stalk_of(2351), 5)


func test_transform_has_six_parameters_and_no_shear() -> void:
	var m := NameTurtle.of("Maria")
	var tf: Dictionary = m["transform"]
	eq(tf.keys().size(), 6)
	for k in ["t_x", "t_y", "t_xx", "t_xy", "t_yx", "t_yy"]:
		check(tf.has(k), k)
	eq(float(tf["t_xy"]), 0.0, "shear 0")
	eq(float(tf["t_yx"]), 0.0, "shear 0")
	eq(float(tf["t_xx"]), float(tf["t_yy"]), "the same scale both ways")
	eq(NameTurtle.apply(tf, Vector2(0, 0)), Vector2(float(tf["t_x"]), float(tf["t_y"])))


func test_equal_steps_and_lossless_round_trip() -> void:
	for name in ["kr0wZ", "Maria", "a🐻b", "WWWWWWWWWWWW"]:
		var lay := NameTurtle.layout(name)
		var walked := NameTurtle.walk(NameTurtle.path3(lay["strokes"]), NameTurtle.VERTICES)
		eq(walked.size(), 2352 * 3, name)
		var m := NameTurtle.measure(walked)
		var ds: float = m["ds"]
		var worst := 0.0
		for i in 2351:
			worst = maxf(worst, absf(NameTurtle._dist(walked, i, i + 1) - ds))
		check(worst < 1e-12 * maxf(ds, 1.0) + 1e-12, "%s: every step the same length (off by %s)" % [name, str(worst)])
		var err := NameTurtle.max_error(NameTurtle.redraw(m), walked)
		check(err < 1e-10, "%s: redrawn from κ/τ + the first frame (error %s)" % [name, str(err)])
		# and again: measuring the redrawn walk and redrawing it gives the same walk
		var again := NameTurtle.redraw(NameTurtle.measure(NameTurtle.redraw(m)))
		check(NameTurtle.max_error(again, walked) < 1e-10, "%s: a second round trip" % name)


func test_stored_form_packs_and_unpacks_exactly() -> void:
	var m := NameTurtle.of("kr0wZ")
	var bytes := NameTurtle.pack(m)
	eq(bytes.slice(0, 4).get_string_from_ascii(), NameTurtle.MAGIC)
	eq(bytes.size(), 8 + 8 * (1 + 3 + 9 + 2 * 2352), "header, ds, origin, frame, κ, τ")
	var u := NameTurtle.unpack(bytes)
	eq(int(u["n"]), 2352)
	eq(NameTurtle.max_error(NameTurtle.redraw(u), NameTurtle.redraw(m)), 0.0, "bit for bit")
	eq(NameTurtle.unpack(PackedByteArray([1, 2, 3])), {}, "not hers: nothing")


func test_strokes_flat_on_the_plate_leaps_in_the_air() -> void:
	var m := NameTurtle.of("Maria")
	var v := NameTurtle.redraw(m)
	var runs := NameTurtle.runs(v)
	eq(runs.size(), int(m["strokes"]), "one pen-down run a stroke")
	var tau: PackedFloat64Array = m["tau"]
	var ds: float = m["ds"]
	for r in runs:
		# on the plate the binormal is the plate's normal: after landing it twists back once, at the first bend
		var twists := 0
		for i in range(int(r[0]) + 1, int(r[1])):
			if absf(tau[i] * ds) > 1e-9:
				twists += 1
		check(twists <= 1, "no torsion along a stroke (%d twists in %s)" % [twists, r])
	var up := 0
	var twist := 0.0
	for i in 2352:
		if not NameTurtle.pen_down(v, i):
			up += 1
			twist = maxf(twist, absf(tau[i] * ds))
	check(up > 0, "the turtle leaps between strokes")
	check(twist > 0.5, "and twists to leap")
	check(v[2351 * 3 + 2] > 0.0, "it ends in the air, lifted off")
	check(NameTurtle.pen_down(v, 0), "it starts on the plate")


func test_letters_not_in_the_font_are_counted() -> void:
	eq(int(NameTurtle.of("kr0wZ")["missing"]), 0)
	eq(int(NameTurtle.of("a🐻b")["missing"]), 1)
	eq(int(NameTurtle.of("é")["missing"]), 1)


func test_frames_are_orthonormal() -> void:
	var m := NameTurtle.of("kr0wZ")
	var f := NameTurtle.frames(m)
	eq(f.size(), 2352 * 9)
	for i in range(0, 2352, 97):
		var t := Vector3(f[i * 9], f[i * 9 + 1], f[i * 9 + 2])
		var b := Vector3(f[i * 9 + 6], f[i * 9 + 7], f[i * 9 + 8])
		check(absf(t.length() - 1.0) < 1e-5 and absf(b.length() - 1.0) < 1e-5 and absf(t.dot(b)) < 1e-5, "frame %d" % i)
