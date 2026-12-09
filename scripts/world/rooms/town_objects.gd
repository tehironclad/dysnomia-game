class_name TownObjects
extends RefCounted
## The town's searchable objects (WP 17.2, LEARNINGS §99): her rooms you can search (TSVOS Vol 2 §3.1). Every object
## stands at something the town already builds (the Heart, the pylons, the monolith, the plaza lamps, the rim pads, the
## quarter steles, the summits' cairns…), carries her verb mask (HerVerbs) and an EDO-22 step that sounds when you look
## its way. Pure: the catalogue, what a verb does on an object, where the objects stand, and which one you face.
##
## What a verb does is one of:
##   fact:<key>   a line from a read (the territory's facts, each with its source and block; unread = "—")
##   move:<id>    opens that move's own checked panel (su, beat, fuel, world, steward): a verb never signs by itself
##   door:<id>    walks through that door (room, void, arcade, ledger)
##   local:<id>   a change on this computer only (the plaza lamps)
##   note:<key>   sounds the object's note, then the fact
## Every object also takes "walk to" (the body walks there) and "use <cel> on it" (TownFinds' last third).

const REACH_M := 6.0      ## how near an object must be to be in focus
const CONE := 0.35        ## facing·direction above this (≈ 70° either side)

const OBJECTS := [
	{"id": "heart", "name": "the Heart", "nouns": ["heart", "orrery", "core"], "step": 0,
		"verbs": {"look_at": "fact:tier", "read": "fact:hypobar", "use": "move:beat", "push": "move:beat"}},
	{"id": "pylon", "name": "the pylon", "nouns": ["pylon", "rod", "cone", "pylons"], "step": 13,
		"verbs": {"look_at": "fact:omega", "read": "fact:fornax", "use": "move:su", "pull": "move:su"}},
	{"id": "monolith", "name": "the monolith", "nouns": ["monolith", "die", "void"], "step": 7,
		"verbs": {"look_at": "fact:organism", "read": "fact:organism_class", "open": "door:void"}},
	{"id": "room", "name": "the Room's door", "nouns": ["room", "door", "hall", "board"], "step": 9,
		"verbs": {"look_at": "fact:board", "read": "fact:cover", "open": "door:room"}},
	{"id": "lamp", "name": "a plaza lamp", "nouns": ["lamp", "lamps", "banner", "light"], "step": 4,
		"verbs": {"look_at": "fact:banner", "read": "fact:banner", "turn_on": "local:lamps_on", "turn_off": "local:lamps_off"}},
	{"id": "pad", "name": "a rim pad", "nouns": ["pad", "pin", "pads", "rim"], "step": 0,
		"verbs": {"look_at": "fact:pin:%d", "push": "note:pin:%d", "use": "note:pin:%d"}},
	{"id": "stele", "name": "a quarter stele", "nouns": ["stele", "stone", "marker", "quarter"], "step": 16,
		"verbs": {"look_at": "fact:quarter:%d", "read": "fact:quarter:%d"}},
	{"id": "embryo", "name": "the embryo", "nouns": ["embryo", "egg", "spore", "seed"], "step": 20,
		"verbs": {"look_at": "fact:embryo", "talk_to": "fact:embryo"}},
	{"id": "steward", "name": "the Steward", "nouns": ["steward", "keeper", "npc"], "step": 11,
		"verbs": {"look_at": "fact:steward", "talk_to": "move:steward", "give": "move:steward"}},
	{"id": "arcade", "name": "the arcade's door", "nouns": ["arcade", "pub", "cabinet", "camp", "tent"], "step": 18,
		"verbs": {"look_at": "fact:arcade", "read": "fact:daily", "open": "door:arcade"}},
	{"id": "post", "name": "the post office door", "nouns": ["post", "office", "ledger", "booth", "window"], "step": 2,
		"verbs": {"look_at": "fact:room_last", "read": "fact:room_last", "open": "door:ledger"}},
	{"id": "plinth", "name": "the World plinth", "nouns": ["plinth", "world", "war", "table"], "step": 6,
		"verbs": {"look_at": "fact:world", "use": "move:world"}},
	{"id": "fuel", "name": "the fuel inlet", "nouns": ["fuel", "inlet", "tank", "fornax"], "step": 15,
		"verbs": {"look_at": "fact:fornax", "use": "move:fuel", "fix": "move:fuel"}},
	{"id": "cairn", "name": "a summit cairn", "nouns": ["cairn", "summit", "trigram", "peak"], "step": 11,
		"verbs": {"look_at": "fact:summit:%d", "read": "fact:summit:%d", "pick_up": "fact:summit:%d"}},
	{"id": "arena", "name": "the arena's door", "nouns": ["arena", "tournament", "bears", "ring", "stage"], "step": 21,
		"verbs": {"look_at": "fact:arena", "read": "fact:tournament", "open": "door:arena"}},  # WP 18.3
]


static func entry(id: String) -> Dictionary:
	for o in OBJECTS:
		if String(o["id"]) == id:
			return o
	return {}


static func ids() -> Array:
	return OBJECTS.map(func(o): return String(o["id"]))


## Her mask for an object: its verbs, walk to and (for "use <cel> on it") use.
static func mask(id: String) -> int:
	var o := entry(id)
	if o.is_empty():
		return 0
	return HerVerbs.mask_of((o["verbs"] as Dictionary).keys()) | HerVerbs.bit("walk_to") | HerVerbs.bit("use")


## The verbs to offer on the ring and the prompt, in her order.
static func verbs(id: String) -> Array:
	return HerVerbs.verbs_of(mask(id))


## Typed words → an object id ("the monolith", "rod" → "pylon"); "" when none here.
static func resolve(noun: String) -> String:
	var n := noun.strip_edges().to_lower()
	if n == "":
		return ""
	for o in OBJECTS:
		if n == String(o["id"]) or n in (o["nouns"] as Array) or n == String(o["name"]).to_lower().trim_prefix("the ").trim_prefix("a "):
			return String(o["id"])
	for o in OBJECTS:  # "the heart's orrery", "plaza lamp": any word of it
		for w in n.split(" ", false):
			if String(w) in (o["nouns"] as Array):
				return String(o["id"])
	return ""


## The object's note: her EDO-22 step (instances step on: pad k sounds k).
static func step_of(id: String, idx: int = 0) -> int:
	var o := entry(id)
	if o.is_empty():
		return 0
	return posmod(int(o["step"]) + (idx if id in ["pad", "lamp", "stele", "cairn"] else 0), Edo22.STEPS)


## What a verb on an object does: {kind: fact|move|door|local|note|walk|use_with|none, key}. "%d" keys take the instance.
static func action(id: String, verb: String, idx: int = 0) -> Dictionary:
	var o := entry(id)
	if o.is_empty():
		return {"kind": "none", "key": ""}
	if verb == "walk_to":
		return {"kind": "walk", "key": id}
	var a := String((o["verbs"] as Dictionary).get(verb, ""))
	if a == "":
		return {"kind": "use_with", "key": ""} if verb == "use" else {"kind": "none", "key": ""}
	var kind := a.get_slice(":", 0)
	var key := a.substr(kind.length() + 1)
	if key.contains("%d"):
		key = key % idx
	return {"kind": kind, "key": key}


## The line for a verb that can't be done on the object: her mask, said plainly.
static func refuse(id: String, verb: String) -> String:
	var o := entry(id)
	var can: Array = verbs(id).map(func(v): return HerVerbs.words(v).to_lower())
	return "You can't %s %s. You can %s." % [HerVerbs.words(verb).to_lower(), String(o.get("name", id)), ", ".join(can)]


## Where the objects stand (Core-relative x, z), from the town's own anchors (`at`: {heart, pylons[], monolith, room,
## lamps[], pads[], steles[], embryo, steward, arcade, post, plinth, fuel, cairns[], arena}; a missing anchor = no object).
## → [{id, idx, at: Vector2}].
static func spots(at: Dictionary) -> Array:
	var out: Array = []
	for o in OBJECTS:
		var id := String(o["id"])
		var key: String = {"pylon": "pylons", "lamp": "lamps", "pad": "pads", "stele": "steles", "cairn": "cairns"}.get(id, id)
		var v = at.get(key)
		if v is Vector2:
			out.append({"id": id, "idx": 0, "at": v})
		elif v is Array:
			for i in (v as Array).size():
				if v[i] is Vector2:
					out.append({"id": id, "idx": i, "at": v[i]})
	return out


## Which spot you face: the nearest within its reach, inside the view cone, nearer the centre of view first.
## me and facing are Core-relative (facing normalised); -1 = none.
static func focus(spots_in: Array, me: Vector2, facing: Vector2, reach: float = REACH_M) -> int:
	var best := -1
	var best_s := INF
	for i in spots_in.size():
		var d: Vector2 = spots_in[i]["at"] - me
		var r := d.length()
		var lim := reach * (2.4 if String(spots_in[i]["id"]) in ["heart", "monolith", "cairn"] else 1.0)
		if r > lim:
			continue
		var dot := 1.0 if r < 0.8 else facing.dot(d / r)
		if dot < CONE:
			continue
		var s := r * (2.0 - dot)
		if s < best_s:
			best_s = s
			best = i
	return best
