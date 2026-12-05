extends TestCase
## Her YI → LAU → tardigrade timeline (LauEvolution, yi_lau_evolution_dashboard.html): her stages and morph, her YI
## from the registers, the LAU curve at the end equal to Tardigrade.curve, her projection; the tile and the 3-D view.

func _read(foundation: int, channel: int, dynamo: int, base: int) -> Dictionary:
	var words: Array = []
	for n in QfnReactor.FA:
		var v := 7
		match String(n):
			"Foundation": v = foundation
			"Channel": v = channel
			"Base": v = base
		words.append("0x%x" % v)
	return {"lau": "0x142c18fa7617393b7d33aaa1aa7a58d323112326", "R": words, "dynamo": {"rod": "0x%x" % dynamo, "cone": "0x1"},
		"block": 100}


func test_her_timeline() -> void:
	eq(LauEvolution.morph(0.0), 0.0)
	eq(LauEvolution.morph(0.30), 0.0)
	check(absf(LauEvolution.morph(0.65) - 0.5) < 1e-9, "half way at 0.65")
	check(absf(LauEvolution.morph(1.0) - 1.0) < 1e-9, "the LAU at the end")
	eq(LauEvolution.stage(0.1), 0)
	eq(LauEvolution.stage(0.30), 1)
	eq(LauEvolution.stage(0.75), 2)
	eq(LauEvolution.stage(0.95), 3)
	eq(LauEvolution.stage_name(0.95), "Tardigrade photorealization")
	eq(LauEvolution.warp(0.85), 0.0, "no warp before her last stage")
	check(absf(LauEvolution.warp(1.0) - 1.0) < 1e-9, "full warp at the end")


func test_yi_then_lau() -> void:
	var d := Tardigrade.design(_read(1147800265653719, 518463821481030, 144764879981955, 116090639839261))
	eq(int(d["fx"]), 1 + 518463821481030 % 5)
	eq(int(d["fy"]), 1 + 144764879981955 % 5)
	eq(int(d["fz"]), 1 + 1147800265653719 % 5)
	var th := 0.7
	var yi := LauEvolution.point(d, th, 0.0)
	var ph := float(d["phase"])
	check(yi.distance_to(Vector3(135.0 * sin(int(d["fx"]) * th + ph), 135.0 * sin(int(d["fy"]) * th), 135.0 * cos(int(d["fz"]) * th))) < 1e-6,
		"her YI Lissajous")
	# At the end of the morph, the curve is the LAU's (Tardigrade.curve, the same formula).
	var curve := Tardigrade.curve(d, 1, 600)
	check(LauEvolution.point(d, 123 * 4.0 * PI / 600, 1.0).distance_to(curve[123]) < 1e-6, "morph 1: the LAU curve")
	var warped := LauEvolution.points(d, 1.0, 1, 600)
	check(warped[123].distance_to(curve[123]) > 0.01, "the anatomy warp moves it at the end")
	check(absf(LauEvolution.breathe(d, 0.0) - (1.0 + 0.04 * sin(ph))) < 1e-9, "her breathing")


func test_projection_and_views() -> void:
	var cam := LauEvolution.camera(0.5)
	eq(LauEvolution.project(Vector3.ZERO, cam), Vector2.ZERO, "relative to the projected origin")
	check(LauEvolution.project(Vector3(100, 0, 0), cam).length() > 1.0, "a point projects off centre")
	var d := Tardigrade.design(_read(42, 17, 99, 5))
	var tile := LauEvolutionTile.new()
	tile.apply({}, "reading your LAU's curve…")
	eq(tile.stage_line(), "reading your LAU's curve…", "nothing drawn before the read")
	tile.t_fixed = 0.5
	tile.set_tardigrade(d)
	check(tile.stage_line().begins_with("Transitive morphing"), tile.stage_line())
	tile.free()
	var v := LauEvolutionView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(v)
	var ended := [false]
	v.finished.connect(func(): ended[0] = true)
	v.play(d, 1.0)
	v._process(0.6)
	check(not ended[0], "still forming")
	v._process(0.6)
	check(ended[0], "the body forms at the end")
	v.queue_free()
