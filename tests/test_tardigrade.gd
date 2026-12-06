extends TestCase
## Players as her teddy bears grown from their LAU's curve (WP 12.15, TeddyBear): her formulas and her colour, exactly; nothing without a
## read; the mesh, the print and the avatar.

## A read shaped as QfnReader.read gives it (13 words in QfnReactor.FA order; Dynamo).
func _read(foundation: int, channel: int, dynamo: int, base: int) -> Dictionary:
	var words: Array = []
	for n in QfnReactor.FA:
		var v := 7
		match String(n):
			"Foundation": v = foundation
			"Channel": v = channel
			"Base": v = base
		words.append("0x%x" % v)
	return {"lau": "0x142c18fa7617393b7d33aaa1aa7a58d323112326", "shio": "0x7ae73c498a308247be73688c09c96b3fd06ddb84",
		"rod": "0x1e252e64feee09c31e7815f6c5752a3b5cc91c3d", "cone": "0xa653bf4dbaf08898a394104aa53df9ef4ae7d0f4",
		"R": words, "dynamo": {"rod": "0x%x" % dynamo, "cone": "0x1"}, "block": 100}


func test_her_colour_matches_her_code() -> void:
	# getAddressColor from her lau_gallery, run in node (2026-12-05).
	eq(Tardigrade.her_color("0xd32c39fee49391c7952d1b30b15921b0d3b42e69"), Color8(244, 37, 137))
	eq(Tardigrade.her_color("0x142c18fa7617393b7d33aaa1aa7a58d323112326"), Color8(244, 37, 68))
	eq(Tardigrade.her_color("0x0000000000000000000000000000000000000000"), Color8(202, 244, 37))
	eq(Tardigrade.her_color("0xffffffffffffffffffffffffffffffffffffffff"), Color8(37, 244, 230))


func test_her_formulas() -> void:
	var d := Tardigrade.design(_read(1147800265653719, 518463821481030, 144764879981955, 116090639839261))
	eq(int(d["R"]), 100 + 1147800265653719 % 80)
	eq(int(d["r"]), 20 + 518463821481030 % 40)
	eq(int(d["d"]), 30 + 144764879981955 % 60)
	check(absf(float(d["phase"]) - float(116090639839261 % 100) / 100.0 * TAU) < 1e-9, "phase from Base")
	check(int(d["claws"]) >= 3 and int(d["claws"]) <= 5)
	eq(Tardigrade.curve(d, 1, 600).size(), 600)
	var p0 := Tardigrade.curve(d, 1, 600)[0]
	var k := float(d["R"]) - float(d["r"])
	check(absf(p0.x - (k + float(d["d"]) * cos(float(d["phase"])))) < 1e-6 and absf(p0.z - 80.0) < 1e-6, "θ = 0 on her curve")
	eq(Tardigrade.design({}), {}, "no read: no tardigrade")
	eq(Tardigrade.design({"R": null, "dynamo": {"rod": null}}), {}, "a failed read: none")
	for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var gw := TeddyBear.girth(d, t)
		check(gw > 0.1 and gw < 1.4, "girth at %s: %s" % [t, gw])


func test_mesh_print_and_avatar() -> void:
	var d := Tardigrade.design(_read(42, 17, 99, 5))
	var av := HumanAvatar.new()
	av.chip = true
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	av.set_tardigrade(d)
	var body := av.find_child("LauBear", true, false) as MeshInstance3D
	check(body != null and body.mesh != null and body.mesh.get_surface_count() == 1, "one skinned mesh")
	check(av.find_child("Signature", true, false) == null, "no chip signature on a LAU bear")
	var tex := TeddyBear.print_texture(d)
	check(tex.get_width() == TeddyBear.PRINT_W, "the print is baked")
	var img := tex.get_image()
	var lit := 0
	for x in range(0, img.get_width(), 4):
		for y in range(0, img.get_height(), 4):
			if img.get_pixel(x, y).a > 0.5:
				lit += 1
	check(lit > 40, "the curve, the Shio, the Rod and the Cone are drawn (%d)" % lit)
	# The shoulders sit on the body's upper flanks, clear below the head (they once rose to its cheeks).
	var sk := av.skeleton
	for pair in [["upperarm_l", 1.0], ["upperarm_r", -1.0]]:
		var at := sk.get_bone_global_rest(sk.find_bone(pair[0])).origin
		check(at.distance_to(TeddyBear.shoulder_at(pair[1])) < 0.001, "%s on the bear's shoulder" % pair[0])
		var head_bottom := TeddyBear.HEAD_C.y - TeddyBear.HEAD_R.y * TeddyBear.head_scale(d)
		check(at.y < head_bottom - 0.15, "%s %.2f m under the head" % [pair[0], head_bottom - at.y])
	av.set_tardigrade({})
	check(av.find_child("LauBear", true, false) == null, "no design: back to the chip")
	var l := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	check(absf(l.x - (ChipCreature.SIDE * 0.5 + 0.03)) < 0.001, "back to the chip: its shoulders at the package's edge")
	av.queue_free()


func test_her_teddy_bear() -> void:
	# Her heart: the cusp between the lobes, the point below, the lobes above.
	check(TeddyBear.in_heart(0.0, 0.0), "the heart's middle")
	check(TeddyBear.in_heart(0.0, -0.95), "its point")
	check(not TeddyBear.in_heart(0.0, 1.1), "the dip between the lobes is outside")
	check(TeddyBear.in_heart(0.6, 0.9), "a lobe")
	check(not TeddyBear.in_heart(1.3, 0.0), "outside")
	# The curve shapes the bear: R the head, r the ears, the radius the belly; a plain bear has none of it.
	var d := Tardigrade.design(_read(1147800265653719, 518463821481030, 144764879981955, 116090639839261))
	check(TeddyBear.head_scale(d) >= 0.94 and TeddyBear.head_scale(d) <= 1.1, "head from R")
	check(TeddyBear.ear_scale(d) >= 0.85 and TeddyBear.ear_scale(d) <= 1.2, "ears from r")
	var p := TeddyBear.plain(Color("#ef4444"))
	eq(TeddyBear.head_scale(p), 1.0)
	eq(p["sigils"], {}, "a plain bear has no sigils")
	var tex := TeddyBear.print_texture(p).get_image()
	var heart := tex.get_pixel(int(0.375 * TeddyBear.PRINT_W), int(0.33 * TeddyBear.PRINT_H))
	check(heart.r > 0.6 and heart.g < 0.2 and heart.a > 0.9, "her crimson heart on the chest: %s" % heart)
	eq(tex.get_pixel(int(0.875 * TeddyBear.PRINT_W), int(0.45 * TeddyBear.PRINT_H)).a, 0.0, "no curve on a plain bear's back")
