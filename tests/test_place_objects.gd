extends TestCase
## The things inside the places (WP 18.4): PlaceObjects' catalogue (her verb masks, EDO-22 steps, what a verb does),
## the words that find a thing, where they stand, and PlaceSearch's shared facts (every line with its source).

const PLACES := ["arcade", "pub", "hall", "void", "post"]
## Facts each place answers itself (place_fact); every other fact key is PlaceSearch's.
const OWN_FACTS := ["queue", "windows", "lamps", "tally", "boxes", "till"]


func test_every_thing_is_well_formed() -> void:
	for place in PLACES:
		var objs := PlaceObjects.objects(place)
		check(objs.size() >= 3, "%s has things" % place)
		var ids := {}
		for o in objs:
			var id := String(o["id"])
			check(not ids.has(id), "%s.%s once" % [place, id])
			ids[id] = true
			var st := int(o["step"])
			check(st >= 0 and st < Edo22.STEPS, "%s.%s: a step of her 22" % [place, id])
			check(not (o["nouns"] as Array).is_empty(), "%s.%s has words" % [place, id])
			for v in (o["verbs"] as Dictionary).keys():
				check(String(v) in HerVerbs.VERBS, "%s.%s: %s is her verb" % [place, id, v])
				var a := String(o["verbs"][v])
				check(a.get_slice(":", 0) in ["fact", "act", "door"], "%s.%s.%s: %s" % [place, id, v, a])
			check(HerVerbs.has(PlaceObjects.mask(place, id), "walk_to"), "every thing takes walk to")
			check(HerVerbs.has(PlaceObjects.mask(place, id), "look_at"), "every thing can be looked at (Use)")
	eq(PlaceObjects.objects("nowhere"), [])
	eq(PlaceObjects.mask("arcade", "nothing"), 0)


func test_words_find_the_right_thing() -> void:
	eq(PlaceObjects.resolve("arcade", "card table"), "card_table")
	eq(PlaceObjects.resolve("arcade", "the card table".trim_prefix("the ")), "card_table")
	eq(PlaceObjects.resolve("arcade", "pool"), "pool_table")
	eq(PlaceObjects.resolve("arcade", "pool_table"), "pool_table")
	eq(PlaceObjects.resolve("arcade", "dj booth"), "booth", "any word of it")
	eq(PlaceObjects.resolve("arcade", "table"), "", "a table: which? none guessed")
	eq(PlaceObjects.resolve("pub", "sunny"), "bar")
	eq(PlaceObjects.resolve("pub", "tv"), "tv")
	eq(PlaceObjects.resolve("void", "antikythera"), "crank")
	eq(PlaceObjects.resolve("void", "court"), "court")
	eq(PlaceObjects.resolve("post", "joe"), "window")
	eq(PlaceObjects.resolve("post", "scheuchzer's statue".replace("'s", "")), "statue")
	eq(PlaceObjects.resolve("hall", "cipher"), "computer")
	eq(PlaceObjects.resolve("hall", "console"), "", "the arcade's console is not the hall's")
	eq(PlaceObjects.resolve("hall", ""), "")
	# Parsed as the chat bar parses it.
	var hv := HerVerbs.parse("> look at the card table")
	eq(hv["verb"], "look_at")
	eq(PlaceObjects.resolve("arcade", String(hv["noun"])), "card_table")
	eq(PlaceObjects.resolve("post", String(HerVerbs.parse("> read the tally")["noun"])), "tally")
	eq(PlaceObjects.resolve("post", String(HerVerbs.parse("> open my box")["noun"]).trim_prefix("my ")), "boxes", "WP 20.10")
	eq(PlaceObjects.action("post", "boxes", "open"), {"kind": "act", "key": "box"})
	eq(PlaceObjects.resolve("post", "till"), "till")


func test_what_a_verb_does() -> void:
	eq(PlaceObjects.action("arcade", "console", "use"), {"kind": "act", "key": "console"})
	eq(PlaceObjects.action("arcade", "pool_table", "look_at"), {"kind": "fact", "key": "table:pool"})
	eq(PlaceObjects.action("hall", "door", "open"), {"kind": "door", "key": "out"})
	eq(PlaceObjects.action("void", "crank", "pull"), {"kind": "act", "key": "crank"})
	eq(PlaceObjects.action("pub", "bar", "talk_to"), {"kind": "act", "key": "order"})
	eq(PlaceObjects.action("post", "tally", "walk_to"), {"kind": "walk", "key": "tally"})
	eq(PlaceObjects.action("post", "tally", "give"), {"kind": "none", "key": ""})
	eq(PlaceObjects.action("post", "nothing", "read"), {"kind": "none", "key": ""})
	var why := PlaceObjects.refuse("post", "statue", "push")
	check(why.begins_with("You can't push Scheuchzer's statue."), why)
	check(why.contains("look at") and why.contains("walk to"), why)


func test_where_they_stand() -> void:
	var sp := PlaceObjects.spots("hall", {"door": Vector3(0, 2.9, 9.5), "board": Vector3(0, 1.9, -8.6), "stray": Vector3.ONE})
	eq(sp.size(), 2, "only catalogued things that are built")
	eq(String(sp[0]["id"]), "board", "the catalogue's order")
	eq(sp[0]["at"], Vector2(0, -8.6))
	check(is_equal_approx(float(sp[0]["y"]), 1.9))
	eq(float(PlaceObjects.spots("hall", {"computer": Vector2(1, 2)})[0]["y"]), 1.6, "a Vector2 stands at 1.6 m")
	eq(PlaceObjects.names("void", ["terminal"]), "the terminal")
	eq(PlaceObjects.names("void", ["terminal", "seal", "court"]), "the terminal, the seal and her Court")
	eq(PlaceObjects.names("void", []), "")


func test_look_lists_the_things_here() -> void:
	var lines := RoomFacts.look({"place": "post", "name": "Post Office", "board": {"count": 3, "last_block": 100, "head": 120},
		"things": "JOE's window, Scheuchzer's statue and the tally wall", "unseen": 2})
	var texts: Array = lines.map(func(l): return String(l["text"]))
	check("Here: JOE's window, Scheuchzer's statue and the tally wall." in texts, str(texts))
	check(texts.any(func(t): return String(t).begins_with("2 things here you haven't looked at")), str(texts))
	for l in lines:
		check(String(l["source"]) != "", "every line has a source")


## Every fact a verb can ask for has an answer with its source (unread says "—"), from PlaceSearch or the place itself.
func test_every_fact_has_a_sourced_line() -> void:
	var ps := PlaceSearch.new()
	ps.host = Node.new()
	for place in PLACES:
		ps.place = place
		for o in PlaceObjects.objects(place):
			for v in (o["verbs"] as Dictionary).keys():
				var a := PlaceObjects.action(place, String(o["id"]), String(v))
				if String(a["kind"]) != "fact":
					continue
				var key := String(a["key"])
				var f: Dictionary = ps.fact(key)
				if key in OWN_FACTS:
					eq(f, {}, "%s is the place's own" % key)
					continue
				check(not f.is_empty(), "%s.%s answers %s" % [place, o["id"], key])
				check(String(f.get("source", "")) != "" and String(f.get("text", "")) != "", "%s: %s" % [key, str(f)])
				check(BearVoice.say([f]) != "", "the bear says %s" % key)
	check(String(ps.fact("prices")["text"]).contains(Prices.menu_line()), "the counter's prices are Prices'")
	ps.host.free()
	ps.free()


func test_the_record_is_kept_per_room() -> void:
	var path := "user://test_place_search.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	TownFinds.save_record("0xabc", "0xq1/arcade", {"found": {}, "seen": {"console": true}}, path)
	eq((TownFinds.load_record("0xabc", "0xq1/arcade", path)["seen"] as Dictionary).keys(), ["console"])
	eq((TownFinds.load_record("0xabc", "0xq1/pub", path)["seen"] as Dictionary).keys(), [], "another room, its own record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
