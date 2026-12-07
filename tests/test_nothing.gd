extends TestCase
## The Nothing (WP 12.16): only a wallet that checks out as new walks it; the world lights from the chain's facts; the
## typed verbs mean the same steps as the walked ones.


func test_who_is_new() -> void:
	eq(Levels.is_new({"connect": false}), false, "no wallet: not checked")
	eq(Levels.is_new({"connect": true, "bind": null, "wake": null, "join": null}), false, "not read yet: not new")
	eq(Levels.is_new(NothingPlan.preview_facts("forge")), true, "no LAU yet: new")
	eq(Levels.is_new(NothingPlan.preview_facts("join")), true, "a LAU and a YUE but no QING: still the beginning")
	eq(Levels.is_new(NothingPlan.preview_facts("open")), false, "the qingdom open: never sent back")


func test_world_follows_the_facts() -> void:
	var f := NothingPlan.preview_facts("forge")
	eq(NothingPlan.current(f), "forge")
	var w := NothingPlan.world(f)
	check(w["ember"] and not w["body"] and not w["floor"], "PLS, no LAU: an ember, no body, no floor")
	eq(NothingPlan.light("forge", f), "current")
	eq(NothingPlan.light("bind", f), "dark", "only the next step glows")
	eq(NothingPlan.light("affection", f), "optional", "the Ⓐ well lights once there is gas")
	eq(NothingPlan.light("name", f), "dark", "the name stone after the bind")
	f = NothingPlan.preview_facts("wake")
	w = NothingPlan.world(f)
	check(w["body"] and w["floor"] and w["ring"] and not w["hatched"], "a LAU, bound: a body and a floor; the egg not yet")
	f = NothingPlan.preview_facts("open")
	check(NothingPlan.world(f)["open"] and NothingPlan.current(f) == "open")
	var unread := {"connect": true, "gas": null, "forge": null, "bind": null, "name": null, "wake": null, "play": null, "affection": null, "join": null}
	eq(NothingPlan.current(unread), "checking", "nothing read: checking, never a guess")
	eq(NothingPlan.light("forge", unread), "unknown")


func test_typed_verbs() -> void:
	eq(NothingPlan.parse("FORGE Mote mote")["verb"], "forge")
	eq(NothingPlan.forge_args(["Mote", "mote"]), ["Mote", "mote"], "the name and symbol as typed")
	eq(NothingPlan.forge_args(["Teddy", "🐻"]), ["Teddy", "🐻"], "an emoji symbol is kept")
	eq(NothingPlan.forge_args(["Velella"]), ["Velella", "VELE"], "one word: the symbol is its first four letters")
	eq(NothingPlan.parse("enter cho")["verb"], "bind")
	eq(NothingPlan.parse("start")["verb"], "wake")
	eq(NothingPlan.parse("su 2"), {"verb": "join", "args": ["2"]})
	eq(NothingPlan.parse("  ")["verb"], "")
	eq(NothingPlan.parse("dance")["verb"], "?")
	for s in NothingPlan.STATIONS:
		check(NothingPlan.narration(String(s["id"])).contains(String(s["verb"]).split(" ")[0]), "%s names its verb" % s["id"])
	var ids: Array = NothingPlan.STATIONS.map(func(s): return s["id"])
	for L in Levels.LEVELS:
		if L["id"] != "connect":
			check(ids.has(L["id"]), "a station for level %s" % L["id"])


func test_something_to_stand_on() -> void:
	# The nothing had no floor: you fell through, were lifted 3 m and fell again, every two seconds.
	var scene: Node = (load("res://scenes/places/nothing_place.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(scene)
	var ground := scene.get_node_or_null("Ground") as StaticBody3D
	check(ground != null, "an unseen ground")
	if ground:
		var cs := ground.get_child(0) as CollisionShape3D
		check(cs != null and cs.shape is WorldBoundaryShape3D, "a plane under the whole nothing")
	scene.queue_free()


## LAU text (LauText): the chain's own rules, simulated from a real wallet: any characters in a forge's name and symbol;
## a username of at most 12 UTF-8 bytes (an emoji is 4).
func test_lau_text() -> void:
	eq(ForgeCard.check("Teddy 🐻", "🐻"), "", "an emoji symbol forges")
	eq(ForgeCard.check("★ Kr0wZ ★", "✨🐻"), "", "signs and emoji in both")
	eq(ForgeCard.check("Plush", "Ⓐ$¥"), "", "currency signs")
	eq(ForgeCard.check("mote", "mote"), "", "lower case is kept, not refused")
	check(ForgeCard.check("", "🐻") != "", "a name is needed")
	check(ForgeCard.check("Teddy", " ") != "", "a symbol is needed")
	check(ForgeCard.check("Teddy", "a\nb") != "", "no control characters")
	eq(LauText.bytes_of("🐻🐻🐻"), 12)
	eq(LauText.username_problem("🐻🐻🐻"), "", "three emoji: 12 bytes, as the chain took")
	check(LauText.username_problem("🐻🐻🐻🐻") != "", "four emoji: 16 bytes, as the chain refused")
	check(LauText.username_problem("Teddy ✨🐻") != "", "13 bytes: refused, as the chain did")
	check(LauText.username_problem("éééééééééééé") != "", "12 accented letters are 24 bytes")
	eq(LauText.username_problem("abcdefghijkl"), "", "12 plain letters")
	eq(LauText.username_count("Teddy🐻"), "9 / 12 bytes")
	var tx := OnboardingPanel.tx_for("forge", "", "Teddy 🐻", "🐻")
	check(not tx.has("error"), "the forge's call carries the emoji")
	check(String(tx["data"]).contains("f09f90bb"), "as UTF-8 (🐻 = F0 9F 90 BB)")
	check(OnboardingPanel.tx_for("name", "0x" + "11".repeat(20), "🐻🐻🐻🐻", "").has("error"), "a username over 12 bytes is stopped before the wallet")
	check(not OnboardingPanel.tx_for("name", "0x" + "11".repeat(20), "🐻🐻🐻", "").has("error"), "and 12 bytes goes through")
