extends TestCase
## Her YUE-bound larva (WP 12.9): stages only from a mint count read from the chain; never without a YUE.


func test_stages() -> void:
	eq(Larva.stage_for(null, true), -1, "nothing read: no larva")
	eq(Larva.stage_for(40, false), -1, "no YUE: no larva")
	eq(Larva.stage_for(0, true), 0, "E0: a YUE, no mint yet")
	eq(Larva.stage_for(1, true), 1)
	eq(Larva.stage_for(15, true), 2)
	eq(Larva.stage_for(16, true), 3)
	eq(Larva.stage_for(300, true), 5, "E5: her ROM")
	eq(Larva.to_next(5), 11, "to E3 at 16")
	eq(Larva.to_next(256), -1, "nothing past E5")
	eq(Larva.ARMS[4], 8, "the ephyra's eight arms")


func test_node_grows() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var l := Larva.new()
	root.add_child(l)
	l.set_stage(-1)
	check(not l.visible, "hidden with no stage")
	l.set_stage(4)
	check(l.visible, "shown")
	l._process(0.1)
	eq(l._beads.visible_instance_count, 8 * Larva.BEADS, "eight arms of beads")
	root.queue_free()


func test_describe() -> void:
	eq(Larva.describe(5, true, false, 10), "larva  — (it hatches with your YUE)")
	eq(Larva.describe(null, true, true, 10), "larva  —", "not read: a dash, never a stage")
	eq(Larva.describe(5, true, true, 10), "larva  E2 · 5 YUE mints · 11 to E3, block 10")
	eq(Larva.describe(5, false, true, 10), "larva  E2 · at least 5 YUE mints · 11 to E3, block 10", "a stopped scan is a floor")
	eq(Larva.describe(300, true, true, 10), "larva  E5 (ROM) · 300 YUE mints, block 10")
