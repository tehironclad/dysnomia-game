extends ArcadeWorld
## Folklore Duel, dived into: the card table (CardTable3D, the one the rooms play Twenty-One on) in a
## dim hall. Your card is dealt to the near seat, the Folklore's to the far one, each showing its
## symbol and the stat in play; the dealer plaque says where the deck comes from and that the stats
## are game stats, not chain data. The 2D game (folklore_duel.gd) rules every round.

var table: CardTable3D
var _shown := [-1, -1, ""]


func controls_list() -> Array:
	return [["%s %s / ← →" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")], "pick a stat"],
		[ControlsHelp.key_of("jump"), "play it"]]


func controls_hint() -> String:
	return "%s/%s pick a stat · %s play it" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right"), ControlsHelp.key_of("jump")]


func _build() -> void:
	make_environment(Color(0.01, 0.008, 0.02), Color(0.03, 0.02, 0.05), 0.01, 1.0)
	make_camera(55.0)
	var key := SpotLight3D.new()
	key.position = Vector3(0, 3.2, 0)
	key.rotation_degrees = Vector3(-90, 0, 0)
	key.spot_angle = 40.0
	key.light_energy = 3.0
	key.spot_range = 6.0
	add_child(key)
	var floor_m := PlaneMesh.new()
	floor_m.size = Vector2(16, 16)
	add_mesh(floor_m, mat(Color(0.04, 0.03, 0.05), 0.9))
	table = CardTable3D.new()
	add_child(table)
	table.build()
	table.face_of = _face
	var g = game
	table.set_dealer(g.dealer_line() if g else "")
	# Between the two seats, close over both hands: the cards read, and the dealer's
	# sign stays at the top of the frame, clear of the round's headline.
	camera.position = Vector3(0, CardTable3D.TOP + 0.62, 1.12)
	camera.look_at(Vector3(0, CardTable3D.TOP, 0.0), Vector3.UP)


## Card id → [its title, the stat in play, ink].
func _face(c: int) -> Array:
	var g = game
	if c < 0 or c >= g.deck_size():
		return ["?", "", Color(0.05, 0.05, 0.05)]
	return [g.card_title(c), "%s %s" % [g.stat_names()[g.pick], g.stat_text(c, g.pick)], g.card_ink(c) if g.has_method("card_ink") else Color(0.08, 0.05, 0.2)]


func _sync(_delta: float) -> void:
	var g = game
	if not g.can_deal():  # Bars Duel with no deck yet: an empty table, nothing dealt
		if _shown[2] != "empty":
			table.show_hands([[], []], false)
			table.set_seats([{"name": "YOU", "total": -1, "total_text": "", "turn": false, "note": ""},
				{"name": g.foe_name(), "total": -1, "total_text": "", "turn": false, "note": ""}])
			_shown = [-1, -1, "empty"]
		return
	var show_theirs: bool = g.phase == "show"
	var key := [g.mine, g.theirs if show_theirs else -1, "%d/%s" % [g.pick, g.phase]]
	if key != _shown:
		var hands := [[g.mine] if g.mine >= 0 else [], [g.theirs] if show_theirs and g.theirs >= 0 else []]
		table.show_hands(hands, key[0] != _shown[0])
		_shown = key
	table.set_seats([{"name": "YOU", "total": int(g.my_stats()[g.pick]), "total_text": g.stat_text(g.mine, g.pick) if g.mine >= 0 else "",
			"turn": g.phase == "pick", "note": g.stat_names()[g.pick] if g.phase == "pick" else ""},  # the verdict names it once shown
		{"name": g.foe_name(), "total": int(g.their_stats()[g.pick]) if show_theirs else -1,
			"total_text": g.stat_text(g.theirs, g.pick) if show_theirs and g.theirs >= 0 else "", "turn": false, "note": ""}])


func hud() -> Dictionary:
	var g = game
	var out := {"stats": PackedStringArray(["ROUND %d" % g.round_n, "CARDS TAKEN %d" % g.wins, "WINS IN A ROW %d" % g.streak]),
		"flash": g.flash, "flash_color": g.flash_c}
	if not g.can_deal():
		var lines: Array = g.empty_lines()
		out["center"] = String(lines[1]) if lines.size() > 1 else ""
	elif g.phase == "pick":
		out["bars"] = [["TURN", clampf(1.0 - g.phase_t / g.TURN_TIME, 0.0, 1.0), ICE]]
	else:
		out["center"] = g.verdict
	return out
