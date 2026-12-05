extends TestCase
## Phase 11, players (docs/phase11/players.md): every avatar wears its owner's specimen, her QFN-16 package for the
## WALLET (PlayerSpecimen, from Qingdom.player("", wallet)), and an NPC the package of its seed. No network.

const W1 := "0x75f17e59ef0c97fde04d79f48dcfc444f48885a5"  ## a real creator wallet: QFN-07 Chironex, gold
const W2 := "0xf752ae4bc40ed2abf88a54092a18b753451d044f"  ## QFN-08 Aulacantha, copper
const W3 := "0x765414e37d836d3efde7613d2c576d063a8340be"  ## QFN-01 Velella, copper


func _avatar(civilian: bool = true) -> HumanAvatar:
	var av := HumanAvatar.new()
	av.chip = false  # the people's outfits (chip creatures: test_chip_creature.gd)
	av.civilian = civilian
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	return av


## The material that carries the badge (the tailored surface's).
func _tailored(av: HumanAvatar) -> ShaderMaterial:
	var o := OutfitTailor.build(av.body_kind, av.outfit_kind)
	var i := (o["atlases"] as Array).find("tailored")
	return av.outfit_mesh.get_surface_override_material(i) as ShaderMaterial


func test_a_wallet_specimen_is_the_kernels_and_pure() -> void:
	var s := PlayerSpecimen.for_wallet(W1)
	var k: Dictionary = Qingdom.player("", W1)
	eq(int(s.k), int(k.pkg.k), "organism from the kernel")
	eq(String(s.name), String(k.pkg.name))
	eq(String(s.id), String(k.id))
	eq(String(s.material), String(k.material), "laminate from the kernel")
	eq(int(s.k), 7, "pinned: this wallet is Chironex")
	eq(String(s.material), "gold", "pinned: gold")
	eq(String(s.source), "wallet")
	eq(PlayerSpecimen.for_wallet(W1), s, "the same wallet, the same specimen")
	eq(PlayerSpecimen.for_wallet(W1.to_upper().replace("0X", "0x")), s, "case does not matter")
	eq(PlayerSpecimen.for_wallet("  " + W1 + " "), s, "whitespace does not matter")
	eq(Outfits.for_identity(W1)["specimen"], s, "what everyone sees carries the specimen")
	eq(Outfits.for_identity(W1), Outfits.for_identity(W1.to_upper().replace("0X", "0x")), "identity stays case-blind")
	# Her organisms reach players: a spread over the real creators' wallets.
	var seen := {}
	for w in [W1, W2, W3, "0xf3195bd69dd492ffe2cc3d2d6b6c97566e807458", "0x796fd5276943ebb97473cefe4a1d243e22d3c99c"]:
		seen[int(PlayerSpecimen.for_wallet(w).k)] = true
	eq(seen.size(), 5, "five wallets, five organisms (Chironex, Aulacantha, Velella, Cranchiid, ORIGO)")


func test_north_has_no_number_for_a_player() -> void:
	# A player has no Waat: the north (GWAT, ❖ Plant) bank reads nothing. Its four pads are unread, never guessed.
	for w in [W1, W2, W3]:
		var s := PlayerSpecimen.for_wallet(w)
		for i in 4:
			eq(float(s.pads[i]), -1.0, "%s pin %d unread" % [w.left(8), i + 1])
		eq(float(s.bank.north), -1.0, "north bank: no number")
		# no number, so no form by number; a Plant organism (QFN-01..06) still shows her pair there, pads unread
		var pr = Qingdom.pair(int(Qingdom.player("", w).pkg.get("k", 0)))
		eq(String(s.forms.north), String(pr.segment.name) if pr != null and pr.side == "north" else "", "north: her pair or no form")
		for i in range(4, 16):
			check(float(s.pads[i]) >= 0.0 and float(s.pads[i]) <= 3.0, "pin %d read" % (i + 1))


func test_badge_pads_in_her_pin_order() -> void:
	var lay := PlayerSpecimen.pad_layout()
	eq(lay.size(), 16)
	for j in 16:
		eq(int(lay[j].pin), j + 1, "pin order")
	var at := func(pin: int) -> Vector2: return lay[pin - 1].at
	for p in range(1, 4):  # north 1–4 west → east, above the body
		check(at.call(p + 1).x > at.call(p).x, "north west→east")
	for p in range(5, 8):  # east 5–8 north → south, right of the body
		check(at.call(p + 1).y > at.call(p).y, "east north→south")
	for p in range(9, 12):  # south 9–12 east → west
		check(at.call(p + 1).x < at.call(p).x, "south east→west")
	for p in range(13, 16):  # west 13–16 south → north
		check(at.call(p + 1).y < at.call(p).y, "west south→north")
	# Her pads straddle the body's edge, their outer side OUT beyond it (lib/qfn.js svg()).
	var hp := PlayerSpecimen.PS * 0.5
	for p in range(1, 5):
		near(at.call(p).y - hp, PlayerSpecimen.B0 - PlayerSpecimen.OUT, 1e-4, "north pads stand out above the body")
		near(at.call(p + 4).x + hp, PlayerSpecimen.B1 + PlayerSpecimen.OUT, 1e-4, "east pads right of it")
		near(at.call(p + 8).y + hp, PlayerSpecimen.B1 + PlayerSpecimen.OUT, 1e-4, "south pads below it")
		near(at.call(p + 12).x - hp, PlayerSpecimen.B0 - PlayerSpecimen.OUT, 1e-4, "west pads left of it")
	near(at.call(1).x, 100.0 - 1.5 * PlayerSpecimen.PITCH, 1e-4, "pin 1 is the north-west one")
	var nearest := 0
	for p in range(1, 17):
		if nearest == 0 or at.call(p).distance_to(PlayerSpecimen.PIN1) < at.call(nearest).distance_to(PlayerSpecimen.PIN1):
			nearest = p
	check(nearest == 1 or nearest == 16, "the pin-1 dot is the north-west corner's (nearest %d)" % nearest)
	check(PlayerSpecimen.PIN1.x < 50.0 and PlayerSpecimen.PIN1.y < 50.0, "pin-1 dot north-west")
	# Each pad is lit from its quarter's levels: pin = bank.pins[i] ← quarter.levels[i].
	var s := PlayerSpecimen.for_wallet(W2)
	var k: Dictionary = Qingdom.player("", W2)
	for side in PlayerSpecimen.SIDES:
		var lv = Qingdom.quarter(k, side).levels
		var pins: Array = QfnPackage.bank(side).pins
		for i in 4:
			var want := -1.0 if lv == null else float(lv[i])
			eq(float(s.pads[int(pins[i]) - 1]), want, "%s pin %d" % [side, pins[i]])
	# The shaders get the same: levels and centres in pin order.
	var sp := PlayerSpecimen.shader_params(s)
	eq(sp["pad_lv"], s.pads, "pad_lv")
	eq(sp["pad_at"], PlayerSpecimen.pad_centres(), "pad_at")
	eq(int(sp["organism"]), int(s.k))


func test_the_badge_sits_on_the_chest_in_every_outfit() -> void:
	for body in ["male", "female"]:
		for kind in Outfits.KINDS:
			var o := OutfitTailor.build(body, kind)
			var b: Dictionary = o["anchors"]["badge"]
			var c: Vector3 = b["centre"]
			check(c.x > 0.03, "%s/%s: on the left chest (+X)" % [body, kind])
			check((b["normal"] as Vector3).z > 0.6, "%s/%s: facing forward" % [body, kind])
			check((b["right"] as Vector3).x > 0.7, "%s/%s: u toward the wearer's left" % [body, kind])
			var mesh: ArrayMesh = o["mesh"]
			var si := (o["atlases"] as Array).find("tailored")
			var a := mesh.surface_get_arrays(si)
			var face := 0
			var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			for v in cols.size():
				if int(round(cols[v].r * 15.0)) == OutfitTailor.Slot.BADGE:
					face += 1
					check(uvs[v].x >= 0.0 and uvs[v].x <= 1.0 and uvs[v].y >= 0.0 and uvs[v].y <= 1.0, "face UV 0–1")
			eq(face, 4, "%s/%s: one face quad" % [body, kind])
			for s in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(s)
				var nv := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				eq((arr[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).size(), nv * 4, "%s/%s surface %d rest channel" % [body, kind, s])


func test_different_organisms_different_motifs() -> void:
	var tiles := []
	for k in 19:
		tiles.append(SpecimenMotif.paint(k).get_data())
	for i in 19:
		check((tiles[i] as PackedByteArray).count(0) < tiles[i].size(), "motif %d draws something" % i)
		for j in range(i + 1, 19):
			check(tiles[i] != tiles[j], "motifs %d and %d differ" % [i, j])
	# The baked atlas the game loads is what the painter paints (tools/bake_motifs.gd after a change).
	var tex: Texture2D = load(SpecimenMotif.ATLAS_PATH)
	check(tex != null, "baked atlas")
	if tex:
		var img := tex.get_image()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_L8)
		eq(img.get_size(), Vector2i(SpecimenMotif.TILE * SpecimenMotif.COLS, SpecimenMotif.TILE * SpecimenMotif.ROWS))
		for k in 19:
			var r := Rect2i((k % SpecimenMotif.COLS) * SpecimenMotif.TILE, (k / SpecimenMotif.COLS) * SpecimenMotif.TILE,
				SpecimenMotif.TILE, SpecimenMotif.TILE)
			eq(img.get_region(r).get_data() == tiles[k], true, "atlas tile %d is the painter's" % k)
	# Two wallets of different organisms print different motifs.
	var a := _avatar()
	var b := _avatar()
	a.wear_identity(W1)
	b.wear_identity(W3)
	check(int(_tailored(a).get_shader_parameter("organism")) != int(_tailored(b).get_shader_parameter("organism")), "organism uniform")
	a.free()
	b.free()


func test_laminate_is_the_trim_colour() -> void:
	eq(PlayerSpecimen.metal_color("gold"), Color("#c9962b"))
	eq(PlayerSpecimen.metal_color("copper"), Color("#f09c8b"))
	eq(PlayerSpecimen.metal_color("platinum"), Color("#bfcce3"))
	for m in ["gold", "copper", "platinum"]:
		eq(PlayerSpecimen.metal_color(m), QfnPackage.FOIL[m][2], "%s: her sweep's middle stop" % m)
	var av := _avatar()
	av.wear_identity(W2)  # copper
	av.set_suit_colors(Color.RED, Color.BLUE)  # the bartender's colours: cloth only, the laminate stays
	var want := PlayerSpecimen.metal_color("copper")
	for i in av.outfit_mesh.mesh.get_surface_count():
		var m := av.outfit_mesh.get_surface_override_material(i) as ShaderMaterial
		if m:
			eq(m.get_shader_parameter("col_metal"), want, "surface %d metal is the laminate" % i)
			eq(m.get_shader_parameter("col_main"), Color.RED, "the cloth override still applies")
	eq(String(PlayerSpecimen.shader_params({}).get("col_metal", "none")), "none", "no specimen: the outfit's own metal")
	av.free()


func test_same_wallet_same_look_on_every_avatar() -> void:
	var a := _avatar()
	var b := _avatar(false)  # on duty (the local player's jetpack panel too)
	a.wear_identity(W2)
	b.set_body("female")
	b.set_specimen(PlayerSpecimen.for_wallet(W2))  # a local outfit pick: another design, the same specimen
	b.set_outfit("formal", 1)
	eq(a.specimen, b.specimen, "same wallet, same specimen")
	var ma := _tailored(a)
	var mb := _tailored(b)
	for p in ["organism", "pad_lv", "bank_lv", "col_metal", "foil_0", "foil_1", "foil_2", "spec_on"]:
		eq(ma.get_shader_parameter(p), mb.get_shader_parameter(p), p)
	eq(b.outfit_kind, "formal", "the pick changed the cut only")
	var panel := b.find_child("SpecimenPanel", true, false) as MeshInstance3D
	check(panel != null, "the jetpack's panel")
	if panel:
		eq((panel.material_override as ShaderMaterial).get_shader_parameter("pad_lv"), ma.get_shader_parameter("pad_lv"), "panel pads")
	a.free()
	b.free()


func test_npc_seeds_are_stable() -> void:
	eq(PlayerSpecimen.for_npc(77), PlayerSpecimen.for_npc(77), "same seed, same specimen")
	eq(String(PlayerSpecimen.for_npc(77).source), "npc")
	var ks := {}
	for s in 300:
		ks[int(PlayerSpecimen.for_npc(s).k)] = true
	check(ks.size() >= 8, "a crowd shows the catalogue's spread (%d organisms in 300 seeds)" % ks.size())
	# Outfits.for_npc names the same specimen an avatar dressed with that outfit seed wears.
	var o := Outfits.for_npc(4242)
	eq(o["specimen"], PlayerSpecimen.for_npc(int(o["seed"])))
	eq(Outfits.for_npc(4242), o, "Outfits.for_npc is stable")
	var av := HumanAvatar.new()
	av.chip = false  # the people's outfits (chip creatures: test_chip_creature.gd)
	av.civilian = true
	av.outfit_kind = String(o["kind"])
	av.outfit_seed = int(o["seed"])
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	eq(av.specimen, o["specimen"], "an NPC wears its seed's specimen")
	eq(av.specimen_source, "npc")
	av.set_outfit("robe", 3)  # the Steward's robe: the specimen stays the one it was first dressed with
	eq(av.specimen, o["specimen"], "kept through a re-dress")
	av.free()
	# Someone not an NPC and not named (a player before they connect) wears none.
	var p := _avatar(false)
	eq(p.specimen, {}, "no specimen")
	eq(int(_tailored(p).get_shader_parameter("organism")), -1, "unread badge")
	p.free()


func test_no_specimen_draws_nothing_read() -> void:
	eq(PlayerSpecimen.for_wallet(""), {}, "nobody")
	eq(PlayerSpecimen.for_wallet("guest"), {}, "not an address")
	var sp := PlayerSpecimen.shader_params({})
	eq(bool(sp["spec_on"]), false)
	eq(int(sp["organism"]), -1)
	for v in (sp["pad_lv"] as PackedFloat32Array):
		eq(v, -1.0, "every pad unread")
	eq(sp["bank_lv"], Vector4(-1, -1, -1, -1))
	eq(PlayerSpecimen.tag_line({}), "")


func test_the_tag_names_the_specimen() -> void:
	eq(PlayerSpecimen.sigils(), "❖◈▲✦", "her four kingdoms, north east south west")
	eq(PlayerSpecimen.tag_line(PlayerSpecimen.for_wallet(W1)), "QFN-07 Chironex  ❖◈▲✦")
	eq(PlayerSpecimen.tag_line(PlayerSpecimen.for_wallet("0x796fd5276943ebb97473cefe4a1d243e22d3c99c")), "ORIGO  ❖◈▲✦", "the bare die")
	eq(PlayerSpecimen.title(PlayerSpecimen.for_wallet(W1)), "QFN-07 Chironex")
	eq(PlayerSpecimen.title({}), "")
	check(RemotePlayer.SPEC_PX >= DeepFieldTheme.FS_MIN, "the specimen line is never under FS_MIN")
	var net := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Net")
	if net and net.get("names"):
		net.names.put(W1, {"state": "ok", "username": "enteh"})  # no chain read in a test
	var rp := RemotePlayer.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(rp)
	rp.setup({"id": 7, "wallet": W1, "guest": false, "head": "bear"})
	eq(rp.spec_text(), "QFN-07 Chironex  ❖◈▲✦", "the tag's specimen line")
	eq(rp.avatar.specimen, PlayerSpecimen.for_wallet(W1), "the avatar wears the wallet's")
	rp.apply_info({"id": 7, "wallet": "", "guest": true})
	eq(rp.spec_text(), "", "a guest: no line")
	eq(rp.avatar.specimen, {}, "a guest: no specimen")
	rp.free()


## The Steward wears its territory's own specimen: the territory's qingdom, with the north bank read (Waat ÷ Offset).
func test_territory_specimen() -> void:
	var q := {"entropy": "393752164582214", "waat": str(QfnPackage.OFFSET * 7), "address": "0xD127839B83CBF537C29B7D268C135F745A0DA2E8",
		"creator": "0x18f621662d6a1f23700ea32d146b32195dc33111"}
	var a := PlayerSpecimen.for_territory(q)
	eq(a, PlayerSpecimen.for_territory(q), "same territory, same specimen")
	eq(a.source, "territory")
	eq(a.id, Qingdom.of(q).id)
	check(a.bank.north >= 0.0, "the north bank is read for a territory (Waat ÷ Offset)")
	eq(a.id, "QFN-01", "an even number: Velella")
	eq(a.forms.north, "Equisetum", "her pair: QFN-01 Velella with SEG-01 Equisetum (by number it would be Chara, 7 mod 6 = 1)")
	eq(PlayerSpecimen.for_territory({}), {}, "no territory, no specimen")
