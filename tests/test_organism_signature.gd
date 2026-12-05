extends TestCase
## Her organisms' signature parts (WP 12.13): every organism but ORIGO has one, named; meshes are cached; players and
## the Steward wear theirs, nameless NPCs none.


func test_every_organism_has_a_part() -> void:
	for k in range(1, 19):
		check(not OrganismSignature.recipe(k).is_empty(), "QFN-%02d has parts" % k)
		check(OrganismSignature.trait_of(k) != "", "QFN-%02d is named" % k)
		var m := OrganismSignature.mesh(k)
		check(m != null and m.get_surface_count() == 1, "QFN-%02d: one surface" % k)
		check(OrganismSignature.mesh(k) == m, "cached")
	eq(OrganismSignature.recipe(0), [], "ORIGO, the bare die: none")
	eq(OrganismSignature.mesh(0), null)
	check(OrganismSignature.trait_of(1).contains("sail"), "Velella's sail")
	check(OrganismSignature.trait_of(9).contains("sixteen"), "Gonium's sixteen cells")
	eq(OrganismSignature.recipe(9).size(), 16, "sixteen cells, sixteen pins")


func test_who_wears_it() -> void:
	var av := HumanAvatar.new()
	av.chip = true
	(Engine.get_main_loop() as SceneTree).root.add_child(av)
	var w := "0x00000000000000000000000000000000000000a1"
	av.wear_identity(w)
	var k := int(av.specimen.get("k", 0))
	var sig := av.find_child("Signature", true, false)
	eq(sig != null, k != 0, "a player wears its organism's part (k %d)" % k)
	av.queue_free()
	var npc := HumanAvatar.new()
	npc.chip = true
	npc.civilian = true
	(Engine.get_main_loop() as SceneTree).root.add_child(npc)
	npc.set_outfit("street", 7)
	check(npc.find_child("Signature", true, false) == null, "a nameless NPC wears none")
	npc.queue_free()


func test_qualities_line() -> void:
	eq(PlayerSpecimen.qualities_line({}), "—")
	var spec := {"bank": {"north": -1.0, "east": 1.75, "south": 0.75, "west": 2.5}}
	eq(PlayerSpecimen.qualities_line(spec), "❖ Plant — · ◈ Machine 7 · ▲ Animal 3 · ✦ Fungal 10", "no Waat: north unread")
	var w := PlayerSpecimen.for_wallet("0x00000000000000000000000000000000000000a1")
	check(PlayerSpecimen.qualities_line(w).begins_with("❖ Plant —"), "a player's north is unread")
