class_name PlaceObjects
extends RefCounted
## The things inside the places (WP 18.4, LEARNINGS §111): her rooms you can search (TSVOS Vol 2 §3.1), carried from the
## town (TownObjects, WP 17.2) indoors. Each place lists what it already builds (the arcade's lectern and tables, the
## pub's bar, the hall's board, the Void's terminal and crank, the post office's window, tally, boxes and till), each with her verb
## mask (HerVerbs) and an EDO-22 step. Pure: the catalogue, what a verb does, and the words for a verb that can't.
##
## What a verb does is one of:
##   fact:<key>   a line the place answers (`place_fact(key)` → {text, source, block}; unread "—", never filled in)
##   act:<key>    the place's own action (`place_act(key)` → "" or why not): the same panel or seat Use opens there,
##                walked up to first; a verb never pays or signs by itself
##   door:out     out of the place's door
## Every object also takes "walk to". Nothing indoors hides a cel: her twelve are the town's (TownFinds).

const REACH_M := 4.5  ## a room is small: nearer than the town's 6 m

const PLACES := {
	"arcade": [
		{"id": "console", "name": "the console", "nouns": ["console", "lectern", "library", "games"], "step": 5,
			"verbs": {"look_at": "fact:console", "read": "fact:console", "use": "act:console"}},
		{"id": "counter", "name": "the credits counter", "nouns": ["counter", "credits", "credit", "prices"], "step": 3,
			"verbs": {"look_at": "fact:prices", "read": "fact:prices"}},
		{"id": "card_table", "name": "the card table", "nouns": ["card table", "cards", "bars", "duel"], "step": 12,
			"verbs": {"look_at": "fact:table:cards", "use": "act:card_table", "pull": "act:card_table"}},
		{"id": "pool_table", "name": "the pool table", "nouns": ["pool table", "pool", "cue", "eight"], "step": 8,
			"verbs": {"look_at": "fact:table:pool", "use": "act:pool_table", "push": "act:pool_table"}},
		{"id": "booth", "name": "the DJ booth", "nouns": ["booth", "dj", "decks", "music"], "step": 17,
			"verbs": {"look_at": "fact:dj", "talk_to": "fact:dj"}},
	],
	"pub": [
		{"id": "bar", "name": "the bar", "nouns": ["bar", "sunny", "menu", "drinks", "tap"], "step": 10,
			"verbs": {"look_at": "fact:menu", "read": "fact:menu", "talk_to": "act:order", "use": "act:order"}},
		{"id": "tv", "name": "the TV", "nouns": ["tv", "screen", "telegram", "television"], "step": 19,
			"verbs": {"look_at": "fact:tv", "read": "fact:tv"}},
		{"id": "card_table", "name": "the card table", "nouns": ["card table", "cards", "bars", "duel"], "step": 12,
			"verbs": {"look_at": "fact:table:cards", "use": "act:card_table", "pull": "act:card_table"}},
		{"id": "pool_table", "name": "the pool table", "nouns": ["pool table", "pool", "cue", "eight"], "step": 8,
			"verbs": {"look_at": "fact:table:pool", "use": "act:pool_table", "push": "act:pool_table"}},
	],
	"hall": [
		{"id": "board", "name": "the board", "nouns": ["board", "lines", "wall", "screen"], "step": 9,
			"verbs": {"look_at": "fact:board", "read": "fact:board_last"}},
		{"id": "computer", "name": "the cipher computer", "nouns": ["computer", "cipher", "terminal", "keyboard"], "step": 14,
			"verbs": {"look_at": "fact:cipher", "use": "act:cipher", "turn_on": "act:cipher"}},
		{"id": "door", "name": "the door", "nouns": ["door", "out", "exit"], "step": 0,
			"verbs": {"look_at": "fact:out", "open": "door:out"}},
	],
	"void": [
		{"id": "terminal", "name": "the terminal", "nouns": ["terminal", "story", "colours", "colors", "parser"], "step": 7,
			"verbs": {"look_at": "fact:story", "read": "fact:story", "use": "act:terminal", "turn_on": "act:terminal"}},
		{"id": "seal", "name": "the seal", "nouns": ["seal", "ring", "prisoner"], "step": 4,
			"verbs": {"look_at": "fact:seal", "use": "act:seal", "push": "act:seal"}},
		{"id": "crank", "name": "the crank", "nouns": ["crank", "antikythera", "wheels", "gears", "machine"], "step": 15,
			"verbs": {"look_at": "fact:wheels", "pull": "act:crank", "use": "act:crank", "turn_on": "act:crank"}},
		{"id": "court", "name": "her Court", "nouns": ["court", "bears", "judge", "jury"], "step": 20,
			"verbs": {"look_at": "fact:court", "talk_to": "fact:court", "use": "act:court"}},
	],
	"post": [
		{"id": "window", "name": "JOE's window", "nouns": ["window", "joe", "counter", "queue", "letters"], "step": 2,
			"verbs": {"look_at": "fact:queue", "read": "fact:windows", "talk_to": "fact:queue"}},
		{"id": "statue", "name": "Scheuchzer's statue", "nouns": ["statue", "scheuchzer", "cardinal", "lamps"], "step": 6,
			"verbs": {"look_at": "fact:lamps", "read": "fact:lamps", "talk_to": "fact:lamps"}},
		{"id": "tally", "name": "the tally wall", "nouns": ["tally", "sticks", "wall", "tallies"], "step": 13,
			"verbs": {"look_at": "fact:tally", "read": "fact:tally", "pick_up": "fact:tally"}},
		{"id": "boxes", "name": "her 704 boxes", "nouns": ["boxes", "box", "mailbox", "mail", "post", "houdini"], "step": 9,
			"verbs": {"look_at": "fact:boxes", "read": "fact:boxes", "open": "act:box", "use": "act:box"}},
		{"id": "till", "name": "the till", "nouns": ["till", "withdrawals", "withdrawal", "takings"], "step": 16,
			"verbs": {"look_at": "fact:till", "read": "fact:till"}},
	],
}


static func objects(place: String) -> Array:
	return PLACES.get(place, [])


static func entry(place: String, id: String) -> Dictionary:
	for o in objects(place):
		if String(o["id"]) == id:
			return o
	return {}


## Her mask for an object here: its verbs and walk to.
static func mask(place: String, id: String) -> int:
	var o := entry(place, id)
	if o.is_empty():
		return 0
	return HerVerbs.mask_of((o["verbs"] as Dictionary).keys()) | HerVerbs.bit("walk_to")


static func verbs(place: String, id: String) -> Array:
	return HerVerbs.verbs_of(mask(place, id))


## Typed words → an object id here ("the card table", "pool" → "pool_table"); "" when none. Whole names and nouns first
## (so "card table" is never the pool table's "table"), then any word of the noun.
static func resolve(place: String, noun: String) -> String:
	var n := noun.strip_edges().to_lower()
	if n == "":
		return ""
	for o in objects(place):
		if n == String(o["id"]) or n in (o["nouns"] as Array) or n == String(o["name"]).to_lower().trim_prefix("the ").trim_prefix("her "):
			return String(o["id"])
	for o in objects(place):
		for w in n.split(" ", false):
			if String(w) in (o["nouns"] as Array):
				return String(o["id"])
	return ""


static func step_of(place: String, id: String) -> int:
	return posmod(int(entry(place, id).get("step", 0)), Edo22.STEPS)


## What a verb does here: {kind: fact|act|door|walk|none, key}.
static func action(place: String, id: String, verb: String) -> Dictionary:
	var o := entry(place, id)
	if o.is_empty():
		return {"kind": "none", "key": ""}
	if verb == "walk_to":
		return {"kind": "walk", "key": id}
	var a := String((o["verbs"] as Dictionary).get(verb, ""))
	if a == "":
		return {"kind": "none", "key": ""}
	var kind := a.get_slice(":", 0)
	return {"kind": kind, "key": a.substr(kind.length() + 1)}


static func refuse(place: String, id: String, verb: String) -> String:
	var o := entry(place, id)
	var can: Array = verbs(place, id).map(func(v): return HerVerbs.words(v).to_lower())
	return "You can't %s %s. You can %s." % [HerVerbs.words(verb).to_lower(), String(o.get("name", id)), ", ".join(can)]


## Where they stand: anchors {id: Vector3 (x, the mote's height, z)} (a Vector2 is (x, z) at 1.6 m); a missing anchor
## = not built here. → [{id, idx, at: Vector2 (x, z), y}], in the catalogue's order.
static func spots(place: String, anchors: Dictionary) -> Array:
	var out: Array = []
	for o in objects(place):
		var v = anchors.get(String(o["id"]))
		if v is Vector3:
			out.append({"id": String(o["id"]), "idx": 0, "at": Vector2(v.x, v.z), "y": v.y})
		elif v is Vector2:
			out.append({"id": String(o["id"]), "idx": 0, "at": v, "y": 1.6})
	return out


## "the console, the credits counter and the card table": what /look lists.
static func names(place: String, ids: Array) -> String:
	var ns: Array = []
	for id in ids:
		ns.append(String(entry(place, String(id)).get("name", id)))
	if ns.size() <= 1:
		return "".join(ns)
	return ", ".join(ns.slice(0, ns.size() - 1)) + " and " + String(ns[-1])
