extends TestCase
## Rooms you can search (WP 17.2): her fourteen verbs (HerVerbs), the town's objects (TownObjects), her twelve cels a
## town (TownFinds), look/exits/who from real state (RoomFacts) and the bear that says only what a read backs (BearVoice).

const Q := "0x1d6ecf62e0a6d8c4b9c4dd5f4e5b7d0d6b2d1c11"
const Q2 := "0x2c1d8f7e6a5b4c3d2e1f0a9b8c7d6e5f4a3b2c1d"


func test_verbs_and_masks() -> void:
	eq(HerVerbs.VERBS.size(), 14, "her fourteen")
	eq(HerVerbs.OGHAM.size(), 14)
	eq(HerVerbs.OGHAM, Qingdom.OGHAM.slice(0, 14), "her letters in her order")
	var m := HerVerbs.mask_of(["open", "read", "nonsense"])
	check(HerVerbs.has(m, "open") and HerVerbs.has(m, "read") and not HerVerbs.has(m, "close"))
	eq(HerVerbs.verbs_of(m), ["open", "read"])
	eq(HerVerbs.with_letter("look_at"), "Look at (Nion)")


func test_parse() -> void:
	eq(HerVerbs.parse("> open the cabinet"), {"verb": "open", "noun": "cabinet", "with": "", "why": ""})
	eq(HerVerbs.parse("/look at the Heart"), {"verb": "look_at", "noun": "heart", "with": "", "why": ""})
	eq(HerVerbs.parse("> look heart")["verb"], "look_at")
	eq(HerVerbs.parse("> x monolith")["verb"], "look_at", "x is look at when the noun is an object")
	eq(HerVerbs.parse("> turn the lamp off"), {"verb": "turn_off", "noun": "lamp", "with": "", "why": ""})
	eq(HerVerbs.parse("/switch on lamp")["verb"], "turn_on")
	eq(HerVerbs.parse("> pick the cairn up"), {"verb": "pick_up", "noun": "cairn", "with": "", "why": ""})
	eq(HerVerbs.parse("> use cel 3 on the monolith"), {"verb": "use", "noun": "monolith", "with": "cel 3", "why": ""})
	eq(HerVerbs.parse("> give cel 1 to the Steward"), {"verb": "give", "noun": "steward", "with": "cel 1", "why": ""})
	eq(HerVerbs.parse("> walk to the post office")["verb"], "walk_to")
	eq(HerVerbs.parse("> talk to steward")["noun"], "steward")
	for t in ["/look", "> l", "/LOOK"]:
		eq(HerVerbs.parse(t)["verb"], "look", t)
	eq(HerVerbs.parse("/exits")["verb"], "exits")
	eq(HerVerbs.parse("> who")["verb"], "who")
	eq(String(HerVerbs.parse("> open")["verb"]), "", "open what?")
	check(String(HerVerbs.parse("> open")["why"]).contains("Open what"))
	eq(HerVerbs.parse("open the door"), {}, "only a / or > line")
	eq(HerVerbs.parse("/su"), {}, "a room's verb is left to RoomVerbs")
	eq(HerVerbs.parse("/put 5 fornax in lau"), {}, "the pack's put is the pack's")
	eq(HerVerbs.cel_number("cel 3"), 3)
	eq(HerVerbs.cel_number("third cel"), 3)
	eq(HerVerbs.cel_number("cel12"), 12)
	eq(HerVerbs.cel_number("lamp"), 0)


func test_objects() -> void:
	eq(TownObjects.resolve("the monolith".trim_prefix("the ")), "monolith")
	eq(TownObjects.resolve("rod"), "pylon")
	eq(TownObjects.resolve("post office"), "post")
	eq(TownObjects.resolve("fornax"), "fuel", "the fuel inlet answers to fornax")
	eq(TownObjects.resolve("cabinet"), "arcade")
	eq(TownObjects.resolve("spaceship"), "")
	eq(TownObjects.resolve(""), "")
	for o in TownObjects.OBJECTS:
		var id := String(o["id"])
		var vs := TownObjects.verbs(id)
		check(vs.has("walk_to") and vs.has("use"), id + ": every object takes walk to and use … on it")
		check(vs.size() >= 3 and vs.size() <= 8, id + ": a short mask")
		for v in (o["verbs"] as Dictionary).keys():
			check(String(v) in HerVerbs.VERBS, "%s.%s is one of her verbs" % [id, v])
			var a := TownObjects.action(id, String(v), 2)
			check(String(a["kind"]) in ["fact", "move", "door", "local", "note"], "%s.%s: %s" % [id, v, a])
			check(not String(a["key"]).contains("%"), "instance filled in")
		check(TownObjects.step_of(id, 30) >= 0 and TownObjects.step_of(id, 30) < Edo22.STEPS)
	eq(TownObjects.action("pad", "push", 5), {"kind": "note", "key": "pin:5"})
	eq(TownObjects.action("heart", "use"), {"kind": "move", "key": "beat"}, "a verb that would change the chain opens its panel")
	eq(TownObjects.action("monolith", "use")["kind"], "use_with")
	eq(TownObjects.action("monolith", "walk_to")["kind"], "walk")
	eq(TownObjects.action("monolith", "fix")["kind"], "none")
	check(TownObjects.refuse("monolith", "fix").begins_with("You can't fix the monolith. You can"))
	eq(TownObjects.step_of("pad", 3), 3)


func test_spots_and_focus() -> void:
	var sp := TownObjects.spots({"heart": Vector2.ZERO, "pylons": [Vector2(-9, 0), Vector2(9, 0)], "lamps": [Vector2(23, 0)],
		"monolith": "not a place"})
	eq(sp.size(), 4, "a missing or wrong anchor is no object")
	eq(sp[1], {"id": "pylon", "idx": 0, "at": Vector2(-9, 0)})
	# Facing the Rod pylon from 3 m east of it: the pylon, not the Heart behind you.
	eq(TownObjects.focus(sp, Vector2(-6, 0), Vector2(-1, 0)), 1)
	eq(TownObjects.focus(sp, Vector2(-6, 0), Vector2(0, -1)), -1, "neither in view")
	eq(TownObjects.focus(sp, Vector2(40, 40), Vector2(-1, 0)), -1, "out of reach")
	eq(TownObjects.focus(sp, Vector2(2, 0), Vector2(-1, 0)), 0, "the Heart")


func test_finds_are_the_towns() -> void:
	var a := TownFinds.of(Q)
	eq(a.size(), 12, "her twelve")
	eq(TownFinds.of(Q.to_upper().replace("0X", "0x")), a, "the same for everyone (case folded)")
	check(TownFinds.of(Q2) != a, "another town hides another set")
	eq(TownFinds.of(""), [])
	var orgs := {}
	var pairs := {}
	for f in a:
		check(int(f["organism"]) >= 1 and int(f["organism"]) <= 18, "one of her organisms, never the bare die")
		orgs[int(f["organism"])] = true
		check(String(f["name"]).begins_with("cel %d · " % int(f["n"])))
		var kind := String(TownObjects.action(String(f["obj"]), String(f["verb"]))["kind"])
		if int(f["n"]) <= TownFinds.PLAIN:
			eq(int(f["needs"]), 0)
			check(not kind in TownFinds.NO_FIND, "never behind a move or a door: %s" % f)
			pairs[String(f["obj"]) + "." + String(f["verb"])] = true
		else:
			eq(String(f["verb"]), "use")
			check(int(f["needs"]) >= 1 and int(f["needs"]) < int(f["n"]), "takes an earlier cel")
	eq(orgs.size(), 12, "twelve different organisms")
	eq(pairs.size(), TownFinds.PLAIN, "each behind its own verb")
	# Only objects the town builds.
	var some := TownFinds.of(Q, ["heart", "pylon", "monolith", "room", "lamp"])
	for f in some:
		check(String(f["obj"]) in ["heart", "pylon", "monolith", "room", "lamp"], "%s" % f)
	eq(some.map(func(f): return f.name), a.map(func(f): return f.name), "the cels' names don't depend on the town's build")


func test_hit_in_order() -> void:
	var a := TownFinds.of(Q)
	var found := {}
	var f1: Dictionary = a[0]
	eq(TownFinds.hit(a, found, String(f1.obj), String(f1.verb)), 1)
	eq(TownFinds.hit(a, found, String(f1.obj), String(f1.verb), 4), 0, "a plain cel isn't behind use-with")
	found[1] = true
	eq(TownFinds.hit(a, found, String(f1.obj), String(f1.verb)), 0, "found once")
	var f9: Dictionary = a[8]
	var needs := int(f9.needs)
	eq(TownFinds.hit(a, found, String(f9.obj), "use", needs if needs != 1 else 2), 0, "the wrong cel")
	if not found.has(needs):
		eq(TownFinds.hit(a, found, String(f9.obj), "use", needs), 0, "a cel you don't hold")
	found[needs] = true
	eq(TownFinds.hit(a, found, String(f9.obj), "use", needs), 9, "the right cel brought to it")
	check(TownFinds.hint(a, {}).begins_with("Something here answers to "))
	var all := {}
	for f in a:
		all[int(f.n)] = true
	eq(TownFinds.hint(a, all), "")


func test_record_on_this_computer() -> void:
	var path := "user://test_town_search.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	eq(TownFinds.load_record("0xAbC", Q, path), {"found": {}, "seen": {}})
	TownFinds.save_record("0xAbC", Q, {"found": {3: true, 1: true}, "seen": {"heart": true}}, path)
	var r := TownFinds.load_record("0xabc", Q, path)
	eq(r["found"], {1: true, 3: true})
	eq(r["seen"], {"heart": true})
	eq(TownFinds.load_record("0xdef", Q, path)["found"], {}, "per wallet")
	eq(TownFinds.load_record("", Q, path)["found"], {}, "a visitor's own")
	var held := TownFinds.all_found("0xABC", path)
	eq(held.size(), 2)
	eq(String(held[0]["name"]), String(TownFinds.of(Q)[0]["name"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_room_facts_never_fill_in() -> void:
	var s := {"place": "territory", "name": "Aster"}
	var look := RoomFacts.look(s)
	check(String(look[0]["text"]).contains("—"), "tier unread = —")
	check(String(look[1]["text"]).contains("—"), "board unread = —")
	s["tier"] = {"text": "tier 2 · Town", "source": "Σ YUE.Bar(QING).Hypobar", "block": 100}
	s["board"] = {"count": 3, "last_block": 98, "head": 100}
	s["cels"] = {"found": 2, "total": 12}
	s["unseen"] = 5
	look = RoomFacts.look(s)
	eq(look[0], {"text": "Aster: tier 2 · Town.", "source": "Σ YUE.Bar(QING).Hypobar", "block": 100})
	eq(String(look[1]["text"]), "The room's board: 3 lines, the last at block 98.")
	eq(String(look[2]["source"]), "this computer")
	eq(RoomFacts.who({})[0]["text"], "Who else is here: — (the game server isn't answering).")
	eq(RoomFacts.who({"players": {"online": true, "names": []}})[0]["text"], "Nobody else is here right now.")
	eq(RoomFacts.who({"players": {"online": true, "names": ["kr0wZ", "guest"]}})[0]["text"], "Here with you: kr0wZ, guest.")
	eq(RoomFacts.exits({"place": "territory", "exits": [{"name": "VOID", "m": 26.4}, {"name": "POST", "m": 32}]})[0]["text"],
		"Exits: VOID 26 m, POST 32 m.")
	eq(String(RoomFacts.exits({})[0]["source"]), "this room's doors")
	var f := Fact.loading("QING.CoverCharge()")
	eq(RoomFacts.from_fact(f, "Cover"), {"text": "Cover: — (not read yet).", "source": "QING.CoverCharge()", "block": -1})
	f = Fact.unavailable("QING.CoverCharge()", "the node timed out")
	check(String(RoomFacts.from_fact(f, "Cover")["text"]).contains("—"), "a failed read is —, never 0")
	f = Fact.ok(7, "⌊Fornax(QING) / QING.Entropy()⌋", 555)
	eq(RoomFacts.from_fact(f, "Ω", func(v): return "%d Ω" % v), {"text": "Ω: 7 Ω.", "source": "⌊Fornax(QING) / QING.Entropy()⌋", "block": 555})


func test_bear_says_only_what_a_read_backs() -> void:
	var lines := [
		{"text": "The Heart: tier 2.", "source": "Σ YUE.Bar(QING).Hypobar", "block": 28256961},
		{"text": "It feels warm today.", "source": ""},
		{"text": "", "source": "QING.Entropy()"},
		"not a line",
		{"text": "Lamps off.", "source": "this computer"},
	]
	var kept := BearVoice.keep(lines)
	eq(kept.size(), 2, "a sentence with no fact behind it is dropped")
	eq(BearVoice.format(kept[0]), "The Heart: tier 2.  (Σ YUE.Bar(QING).Hypobar, block 28,256,961)")
	eq(BearVoice.format(kept[1]), "Lamps off.  (this computer)")
	eq(BearVoice.say([{"text": "no source", "source": ""}]), "", "nothing backed, nothing said")
	var many: Array = []
	for i in 9:
		many.append({"text": "l%d" % i, "source": "s"})
	eq(BearVoice.keep(many).size(), BearVoice.MAX_LINES)


func test_pack_shows_the_towns_cels() -> void:
	var a := TownFinds.of(Q)
	var rows := Pack.local({"cels": [{"qing": Q, "n": 3, "name": a[2].name}, {"qing": Q, "n": 1, "name": a[0].name}],
		"town_names": {Q: "Aster QING"}})
	eq(rows.size(), 1, "one row a town")
	eq(String(rows[0]["name"]), "Her cels · Aster QING · 2 of 12")
	eq(String(rows[0]["where"]), Pack.THIS_COMPUTER)
	check(String(rows[0]["what"]).begins_with("Found searching the town: cel 1 · "), "in order")
	check(not Pack.movable(String(rows[0]["key"])), "a cel never moves on the chain")
	var unnamed := Pack.local({"cels": [{"qing": Q, "n": 2, "name": a[1].name}]})
	check(String(unnamed[0]["name"]).begins_with("Her cels · 0x"), "no name read: the short address")


func test_the_arena_stands_but_hides_no_cel() -> void:
	# WP 18.3: the arena's door is searchable (her verbs; open walks in), and every town keeps the cels it had.
	eq(TownObjects.resolve("arena"), "arena")
	eq(TownObjects.resolve("tournament"), "arena")
	eq(TownObjects.action("arena", "open"), {"kind": "door", "key": "arena"})
	eq(TownObjects.action("arena", "read"), {"kind": "fact", "key": "tournament"})
	eq(TownObjects.spots({"arena": Vector2(-28, 0)}), [{"id": "arena", "idx": 0, "at": Vector2(-28, 0)}])
	check(not "arena" in TownFinds.FIND_OBJECTS)
	for f in TownFinds.of(Q) + TownFinds.of(Q2):
		check(String(f["obj"]) in TownFinds.FIND_OBJECTS, "%s" % f)
	# 17.2's draw for one town, pinned: adding an object moved nothing.
	eq(",".join(TownFinds.of("0xd127839b83cbf537c29b7d268c135f745a0da2e8").map(func(f): return "%s.%s.%d" % [f.obj, f.verb, f.needs])),
		"embryo.look_at.0,stele.read.0,embryo.talk_to.0,heart.read.0,pylon.look_at.0,lamp.turn_on.0,heart.look_at.0,pad.look_at.0,pylon.use.4,steward.use.3,room.use.1,stele.use.4")
	eq(BearTournament.who("h0"), "her Court's Judge Bear")
	eq(BearTournament.who("1a2b3c4d"), "0x1a2b3c4d…")
