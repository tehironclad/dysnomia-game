extends TestCase
## Chip creatures (WP 12.3): every character is her QFN mascot drawn from its wearer's package (ChipCreature), on the
## same rig; the design is pure, the pins sit where her drawing puts them, and every uniform is the wearer's.

const W1 := "0x7a3f9e2c1b5d4e6f8a9b0c1d2e3f4a5b6c7d8e9f"
const W2 := "0x1111111111111111111111111111111111111111"


func _chip(spec: Dictionary, civilian: bool = true) -> HumanAvatar:
	var av := HumanAvatar.new()
	av.chip = true
	av.civilian = civilian
	if not spec.is_empty():
		av.set_specimen(spec)
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	return av


func test_design_without_a_package() -> void:
	var d := ChipCreature.design({})
	eq(d["k"], -1)
	eq(d["mould"], ChipCreature.PEACH, "plain peach-tan: her mascot")
	for L in d["lens"]:
		check(absf(float(L) - 0.032) < 0.0001, "no number: short, unlit pins")


func test_design_from_a_wallet() -> void:
	var spec := PlayerSpecimen.for_wallet(W1)
	var d := ChipCreature.design(spec)
	eq(d["k"], int(spec.k))
	eq(d["metal"], PlayerSpecimen.metal_color(String(spec.material)), "the pins are her laminate")
	# A player has no Waat: the north bank has no number, so its pins are the short unlit ones.
	check(absf(float(d["lens"][0]) - 0.032) < 0.0001, "north: unread")
	for i in [1, 2, 3]:
		var lv := int(round(float(d["levels"][i])))
		check(absf(float(d["lens"][i]) - (0.045 + 0.02 * lv)) < 0.0001, "a bank's level sets its pins' length")
	if int(spec.k) > 0:
		check(d["mould"] != ChipCreature.PEACH, "tinted by the organism's class colour")
	eq(ChipCreature.design(PlayerSpecimen.for_wallet(W1)), d, "pure: the same wallet, the same creature")


func test_bare_die_is_silicon() -> void:
	var spec := PlayerSpecimen.for_wallet(W1).duplicate()
	spec["k"] = 0
	eq(ChipCreature.design(spec)["mould"], ChipCreature.SILICON)


func test_pins_where_her_drawing_puts_them() -> void:
	# Pin 6 (east, second from the top) is the right arm: the wearer's right (−X), above the centre.
	var a := ChipCreature.pin_at(ChipCreature.ARM_R)
	eq(a.side, "east")
	check(float(a.x) < 0.0 and float(a.y) > 0.0, "pin 6: right edge, upper")
	var b := ChipCreature.pin_at(ChipCreature.ARM_L)
	eq(b.side, "west")
	check(float(b.x) > 0.0 and float(b.y) > 0.0, "pin 15: left edge, upper")
	check(absf(float(a.y) - float(b.y)) < 0.0001, "the arms level")
	var r := ChipCreature.pin_at(ChipCreature.LEG_R)
	var l := ChipCreature.pin_at(ChipCreature.LEG_L)
	eq([r.side, l.side], ["south", "south"])
	check(float(r.x) < 0.0 and float(l.x) > 0.0, "pin 10 the right leg, pin 11 the left")
	var p1 := ChipCreature.pin_at(0)
	check(p1.side == "north" and float(p1.x) > 0.0, "pin 1 at the north-west: the wearer's left, seen from behind")


func test_an_avatar_is_a_chip_creature() -> void:
	var spec := PlayerSpecimen.for_wallet(W1)
	var av := _chip(spec)
	check(av.outfit_mesh != null and av.outfit_mesh.name == "Chip", "wears the chip mesh")
	var m := av.outfit_mesh.mesh as ArrayMesh
	eq(m.get_surface_count(), 1, "one surface: one draw call")
	var arr := m.surface_get_arrays(0)
	check(arr[Mesh.ARRAY_BONES] != null and (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() > 0, "skinned to the rig")
	var mat := av.outfit_mesh.material_override as ShaderMaterial
	check(mat != null, "its own material")
	eq(int(mat.get_shader_parameter("organism")), int(spec.k), "the wearer's organism")
	eq(mat.get_shader_parameter("pad_lv"), spec.pads, "the wearer's sixteen pads")
	eq(Color(mat.get_shader_parameter("col_metal")), PlayerSpecimen.metal_color(String(spec.material)))
	av.modulate_grey(true)
	eq(float(mat.get_shader_parameter("grey")), 1.0, "no bars anywhere: drawn grey")
	av.modulate_grey(false)
	eq(float(mat.get_shader_parameter("grey")), 0.0)
	av.queue_free()


func test_shoulders_at_the_package_edge() -> void:
	var av := _chip(PlayerSpecimen.for_wallet(W2))
	var sk := av.skeleton
	var l := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	var r := sk.get_bone_global_rest(sk.find_bone("upperarm_r")).origin
	check(absf(l.x - (ChipCreature.SIDE * 0.5 + 0.03)) < 0.001, "left shoulder at the left edge")
	check(absf(r.x + (ChipCreature.SIDE * 0.5 + 0.03)) < 0.001, "right shoulder at the right edge")
	ChipCreature.shift_arms(sk)
	check(absf(sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin.x - l.x) < 0.0001, "idempotent")
	av.queue_free()


func test_meshes_shared_and_specimen_redresses() -> void:
	var a := _chip(PlayerSpecimen.for_wallet(W1))
	var b := _chip(PlayerSpecimen.for_wallet(W1))
	check(a.outfit_mesh.mesh == b.outfit_mesh.mesh, "one mesh per body and pin lengths")
	check(a.outfit_mesh.material_override != b.outfit_mesh.material_override, "a material each (the wearer's uniforms)")
	b.set_specimen(PlayerSpecimen.for_wallet(W2))
	eq(int((b.outfit_mesh.material_override as ShaderMaterial).get_shader_parameter("organism")),
		int(PlayerSpecimen.for_wallet(W2).k), "a new package redresses the creature")
	a.queue_free()
	b.queue_free()


func test_npc_wears_its_seed() -> void:
	var av := HumanAvatar.new()
	av.chip = true
	av.civilian = true
	av.outfit_seed = 777
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	eq(av.specimen, PlayerSpecimen.for_npc(777), "a civilian nobody named wears its seed's package")
	av.queue_free()
