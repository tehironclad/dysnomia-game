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


func test_what_to_do_folds() -> void:
	# The owner (2026-12-06): "this menu needs to be collapsable too". Folded, only its title stays.
	var t := ActTracker.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(t)
	t.set_folded(true)
	check(t._head.visible and t._head.text.begins_with("NOW") and t._head.text.contains(ControlsHelp.key_of("act_tracker")), "the title stays, with its key")
	check(t._now.visible, "folded: the NOW line shows (WP 22.1)")
	for c in t._body:
		check(not (c as Control).visible, "%s hidden while folded" % c.name)
	t.set_folded(false)
	check(t._why.visible and t._acts.visible and t._daily.visible, "unfolded: all of it again")
	t.set_compact(true)
	t.set_folded(true)
	t.set_folded(false)
	check(not t._why.visible and t._acts.visible, "unfolding keeps the compact HUD's rules")
	check(not ControlsHelp.key_of("act_tracker").is_empty(), "its key is bound")
	t.queue_free()


## The owner (2026-12-07, a screenshot): "still overlapping". However tall the territory card grows, the activity feed
## starts under it and gives up lines rather than ride over it or into the room dock (ActivityFeed._place/_fit).
func test_activity_feed_never_covers_the_card() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var card := Control.new()
	card.position = Vector2(HudLayout.MARGIN, HudLayout.MARGIN)
	card.size = Vector2(HudLayout.COL_W, 520)  # taller than the card's old slot (LEFT_MAX_H 330)
	root.add_child(card)
	var f := ActivityFeed.new()
	root.add_child(f)
	for i in 4:
		var l := Label.new()
		l.text = "an online notice %d" % i
		f.slot.add_child(l)
	for i in NetEvents.FEED_MAX:
		f._show({"n": i, "head": "bear", "color": Color.WHITE, "text": "a player did something %d, at some length to wrap the line" % i, "wallet": ""}, 30.0)
	f.follow(card)
	f._place()
	var room_top: float = HudLayout.slots(root.get_visible_rect().size)["room"].position.y
	check(f.position.y >= card.position.y + card.size.y, "the feed starts under the card (%.0f ≥ %.0f)" % [f.position.y, card.position.y + card.size.y])
	check(f.position.y + f.get_combined_minimum_size().y <= room_top + 0.5, "and ends above the room dock (%.0f ≤ %.0f)" % [f.position.y + f.get_combined_minimum_size().y, room_top])
	card.size.y = 200  # a short card: room for the lines again
	f._place()
	var shown := 0
	for r in f._lines.get_children():
		shown += 1 if (r as Control).visible else 0
	check(shown > 0, "with room, lines show again (%d)" % shown)
	f.queue_free()
	card.queue_free()
