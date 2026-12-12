extends TestCase
## WP 26.8: Nym on the plaza: the round's letters on a sign, the board of answers beside it.


func test_tiles() -> void:
	var t := NymSign.tile_text({"state": "read", "letters": "BOW"})
	eq(t.size(), NymSign.SLOTS)
	eq("".join(t), "BOW")
	eq(t.find("B"), (NymSign.SLOTS - 3) / 2, "the letters stand in the middle")
	eq("".join(NymSign.tile_text({"state": "read", "letters": "ABCDEF"})), "ABCDEF", "six fill the sign")
	eq("".join(NymSign.tile_text({"state": "unread"})), "—", "unread: one dash, never a guess")
	eq("".join(NymSign.tile_text({"state": "reverts", "why": "x"})), "—")


func test_board_lines() -> void:
	eq(NymSign.board_lines([], false, "read")[0].begins_with("—"), true, "the room not read back: —")
	eq(NymSign.board_lines([], true, "read")[0].begins_with("None yet"), true, "read and empty: none yet")
	var rows := Nym.board([{"phrase": "Big Old Wolf", "who": "a"}, {"phrase": "Bad", "who": "b"}, {"phrase": "Blue Owl Wings", "who": "c"}],
		{"Big Old Wolf": true, "Bad": false})
	var l := NymSign.board_lines(rows, true, "read")
	check(l[0].begins_with("✓ FIRST · Big Old Wolf"), l[0])
	check(l[1].begins_with("✗ Bad"), l[1])
	check(l[2].begins_with("— Blue Owl Wings"), "an unread verdict is —")
	var many: Array = []
	for i in 10:
		many.append({"mark": "—", "first": false, "phrase": "p%d" % i, "who": "w"})
	eq(NymSign.board_lines(many, true, "read").size(), NymSign.ROWS, "the newest few")


func test_the_sign_draws_a_round() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var s := NymSign.new()
	s.preview = true
	root.add_child(s)
	s.build(0.0)
	check(String(s.get("_info").text).contains("—"), "nothing read: —")
	var n := {"head": 1000, "rnd": 960, "covered": true, "letters": {"state": "read", "letters": "BOW"}, "rows": []}
	s.show_now(n)
	check(String(s.get("_info").text).contains("round 960"), s.get("_info").text)
	var lit := 0
	for t in s.get("_tiles"):
		if (t["mat"] as StandardMaterial3D).emission_energy_multiplier > 0.5:
			lit += 1
	eq(lit, 3, "three lit tiles for three letters")
	check(float(s.get("_bar").scale.x) > 0.0, "the bar shows the blocks left")
	n["rows"] = [{"mark": "✓", "first": true, "phrase": "Big Old Wolf", "who": "a"}]
	s.show_now(n)
	n["rows"] = n["rows"] + [{"mark": "—", "first": false, "phrase": "Blue Owl Wings", "who": "b"}]
	s.show_now(n)
	check(float(s.get("_flash")) > 0.0, "a new answer lights the sign")
	check(String(s.get("_board").text).contains("Blue Owl Wings"))
	root.free()


func test_the_panel_layer_closes_with_a_signal() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var layer := NymLayer.new()
	var got := [false]
	layer.closed.connect(func(_s): got[0] = true)
	tree.root.add_child(layer)
	check(layer.panel != null, "the panel is built in the tree")
	layer.panel.close()
	check(got[0], "closing the panel tells the place (the player is let go)")
	if is_instance_valid(layer):
		layer.free()
