extends TestCase
## Remappable keys (KeyMap, pure parts), the score's live notes and footsteps' strides.


func test_keymap_parse_and_conflicts() -> void:
	var c := ConfigFile.new()
	c.set_value("keys", "jump", 75)          # K
	c.set_value("keys", "nope", 80)          # not an action F1 lists
	c.set_value("keys", "interact", "x")     # not a code
	c.set_value("keys", "chat", 0)           # not a key
	var o := KeyMap.parse(c)
	eq(o, {"jump": 75})
	eq(KeyMap.parse(ConfigFile.new()), {})
	var d := {"jump": 32, "interact": 69, "chat": 84}
	eq(KeyMap.conflicts({}, d), {}, "the project's keys don't clash")
	var cf := KeyMap.conflicts({"jump": 69}, d)
	eq(cf.get("jump", []), ["interact"], "jump now shares E with interact")
	eq(cf.get("interact", []), ["jump"])
	check(not cf.has("chat"))
	check(KeyMap.remappable().has("interact") and KeyMap.remappable().has("photo_mode"))
	check(KeyMap.default_key("interact") == KEY_E, "the project's Use key is read from ProjectSettings")


func test_keymap_set_and_restore_in_memory() -> void:
	var before := ControlsHelp.key_of("inspect")
	KeyMap.set_key("inspect", KEY_J, false)
	eq(ControlsHelp.key_of("inspect"), "J", "rebound in the InputMap, every hint follows")
	KeyMap.set_key("inspect", KeyMap.default_key("inspect"), false)
	eq(ControlsHelp.key_of("inspect"), before, "and back")


func test_score_notes_follow_the_hash() -> void:
	var a := ScoreLife.note_freq(110.0, "0x" + "a".repeat(64))
	var b := ScoreLife.note_freq(110.0, "0x" + "b".repeat(64))
	near(a, ScoreLife.note_freq(110.0, "0x" + "a".repeat(64)), 1e-9, "deterministic")
	check(a >= 220.0 and a <= 110.0 * 2.5 * 4.0 + 1.0, "one to two octaves up the ladder: %f" % a)
	check(b >= 220.0, "%f" % b)
	near(ScoreLife.note_freq(110.0, "0x12"), 220.0, 1e-9, "a bad hash: the octave")


func test_footsteps() -> void:
	near(Footsteps.stride_for(1.0), 1.3, 1e-9, "a walk")
	near(Footsteps.stride_for(14.0), 2.2, 1e-9, "a sprint")
	check(Footsteps.stride_for(6.0) > 1.3 and Footsteps.stride_for(6.0) < 2.2)
	eq(Footsteps.surface_at(5.0, 22.0, false), "metal", "on the plaza")
	eq(Footsteps.surface_at(40.0, 22.0, false), "regolith", "on the land")
	eq(Footsteps.surface_at(400.0, 22.0, true), "metal", "indoors")
	var w := Footsteps.render("regolith", 0)
	check(w.data.size() > 2000, "a crunch is rendered")
	check(Footsteps.render("metal", 1).data.size() > w.data.size(), "a tap rings longer")
