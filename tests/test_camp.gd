extends TestCase
## Build only what exists (WP 13.7): below Outpost (or unmeasured) the arcade is a camp under its scaffold and the post
## office her booth; from Outpost the blocks stand. Sunny's Pub stands always. A camp only ever becomes a block.


func test_the_rule() -> void:
	eq(Development.SHOPS_AT, 1, "the shops are built with the first bars (Outpost)")
	check(Development.is_camp(-1), "unmeasured: the camp, which claims nothing")
	check(Development.is_camp(0), "Wild: the camp")
	check(not Development.is_camp(1), "Outpost: the blocks")
	check(not Development.is_camp(5))


func test_arcade_camp_then_block() -> void:
	var a := ArcadeFront.new()
	a.build("0x1299bbac80f7038c19c20843f80608bd80c14a74", Color.CYAN, {"entropy": "6"}, 0)
	check(a.camp, "Wild: a camp")
	check(a.get_node_or_null("Camp") != null and a.get_node_or_null("Shop") == null)
	check(a.door != null and a.door.style == "curtain", "the tent's door is a light curtain")
	a.set_tier(2)
	check(not a.camp, "Settlement: the block")
	check(a.get_node_or_null("Shop") != null and a.get_node_or_null("Camp") == null, "the camp is taken down")
	eq(a.door.style, "slide")
	a.free()


func test_pub_always_stands() -> void:
	var p := ArcadeFront.new()
	p.build(ArcadeFront.SUNFLOWER_QING, Color.YELLOW, {}, -1)
	check(not p.camp and p.get_node_or_null("Shop") != null, "Sunny's Pub is her venue at any tier")
	p.free()


func test_post_office_booth_then_office() -> void:
	var l := LedgerFront.new()
	l.build({}, -1)
	check(l.camp and l.get_node_or_null("Booth") != null, "unmeasured: her booth")
	l.set_tier(0)
	check(l.get_node_or_null("Booth") != null, "the same form: not rebuilt")
	l.set_tier(1)
	check(not l.camp and l.get_node_or_null("Office") != null and l.get_node_or_null("Booth") == null)
	l.free()


func test_tubes_are_one_mesh() -> void:
	var m := CampKit.tubes([[Vector3.ZERO, Vector3(0, 3, 0)], [Vector3.ZERO, Vector3(2, 0, 0)]], 0.05)
	eq(m.get_surface_count(), 1)
	eq(m.surface_get_array_len(0), 2 * 6 * 6, "six sides, two triangles each, per tube")
