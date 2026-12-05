extends TestCase
## Players as tardigrades grown from their LAU's curve (WP 12.15): her formulas and her colour, exactly; nothing without a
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
		var gw := Tardigrade.girth(d, t)
		check(gw > 0.1 and gw < 1.3, "girth at %s: %s" % [t, gw])


func test_mesh_print_and_avatar() -> void:
	var d := Tardigrade.design(_read(42, 17, 99, 5))
	var av := HumanAvatar.new()
	av.chip = true
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	av.set_tardigrade(d)
	var body := av.find_child("Tardigrade", true, false) as MeshInstance3D
	check(body != null and body.mesh != null and body.mesh.get_surface_count() == 1, "one skinned mesh")
	check(av.find_child("Signature", true, false) == null, "no chip signature on a tardigrade")
	var tex := Tardigrade.print_texture(d)
	check(tex.get_width() == Tardigrade.PRINT_W, "the print is baked")
	var img := tex.get_image()
	var lit := 0
	for x in range(0, img.get_width(), 4):
		for y in range(0, img.get_height(), 4):
			if img.get_pixel(x, y).a > 0.5:
				lit += 1
	check(lit > 40, "the curve, the Shio, the Rod and the Cone are drawn (%d)" % lit)
	av.set_tardigrade({})
	check(av.find_child("Tardigrade", true, false) == null, "no design: back to the chip")
	av.queue_free()
