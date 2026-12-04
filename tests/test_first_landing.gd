extends TestCase
## The first landing tour's steps, the emotes' clips and their wire index.


func test_tour_steps() -> void:
	var st := FirstLanding.steps("E", "T", "M")
	eq(st.size(), 4)
	eq(st[0]["key"], "pylon")
	eq(st[0]["at"], Vector2(-TerritoryCore.PYLON_GAP, 0.0), "the Rod pylon")
	eq(st[1]["at"], Vector2(0.0, TerritoryCore.ROOM_RADIUS), "the Room's door")
	eq(st[2]["at"], Vector2.ZERO, "the Heart")
	eq(st[3]["at"], Vector2(ActLoop.STEWARD_AT.x, ActLoop.STEWARD_AT.z), "the Steward")
	check(String(st[0]["line"]).begins_with("E here is Su"), "the Use key is named: %s" % st[0]["line"])
	check(String(st[1]["line"]).contains("T speaks"), "the chat key is named")
	check(String(st[3]["line"]).contains("M is the Field"), "the Field key is named")
	for s in st:
		check(String(s["line"]).length() < 200, "one card, one breath: %s" % s["key"])
	check(Acts.flags_for("").has("toured"), "the tour's flag is a local flag")


func test_emotes_map_to_rig_clips_and_the_wire() -> void:
	eq(Emotes.spec("emote_wave")["clip"], "Interact")
	eq(bool(Emotes.spec("emote_wave")["hold"]), false, "a wave is a one-shot")
	for a in ["emote_dance", "emote_sit", "emote_talk"]:
		check(bool(Emotes.spec(a)["hold"]), "%s is held until you move" % a)
		check(InputMap.has_action(a), "%s is bound" % a)
		check(NetProto.ANIMS.has(String(Emotes.spec(a)["anim"])), "%s goes over the wire" % a)
	eq(NetProto.ANIMS.find("Interact"), 6, "the wave is the new last entry: older clients clamp it")
	eq(Emotes.spec("nope"), {})
	var b := NetProto.pack_state(Vector3(1, 2, 3), 0.5, 0, NetProto.ANIMS.size() - 1)
	eq(int(NetProto.unpack_state(b, 0)["anim"]), NetProto.ANIMS.size() - 1, "the last anim survives the wire")


func test_rewards_line_is_plain_words() -> void:
	check(ActTracker.REWARDS.contains("+1 YUE"), "Su's reward is said")
	check(not ActTracker.REWARDS.contains("CHEON") and not ActTracker.REWARDS.contains("0x"), "no calls, no hex, in the first line")
	check(PauseMenu.ROWS.has("tour"), "the tour can be replayed from the menu")
