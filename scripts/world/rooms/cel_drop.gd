class_name CelDrop
extends RefCounted
## Her rule from 11 Nov 2026, "pick stuff up in one room and put it down in another" (WP 20.11, LEARNINGS §130):
## `> put cel 3 here` leaves one of her cels you hold (TownFinds) where you stand, in the town or in a place, on this
## computer; `> take cel 3` picks it up again within TAKE_M. A cel left lies there (a small card turning in the air) and is
## not in your hands: the pack says where it lies, and "use cel 3 on …" waits until you take it back. Nothing goes over
## the server or the chain, except, if you choose, the free line "📦 left cel 3 · Chironex here" (the chat bar opens with it
## in SAY; you send it or not).
##
## Pure: the words, the record and which cel a number means.

const FILE := "user://cel_drops.cfg"
const TAKE_M := 3.0
const LINE_HEAD := "📦 left "
const MAX_LEFT := 48
const PLACE_WORDS := {"town": "the town", "arcade": "the arcade", "pub": "Sunny's Pub", "hall": "the Room", "void": "the Void",
	"post": "the post office", "arena": "the arena"}


## "/put cel 3 here", "> drop cel 3", "/leave cel 3", "/put down cel 3" → {op: "put", n}; "/take cel 3", "/pick up cel 3",
## "/get cel 3", "/take cel" → {op: "take", n (0 = the nearest)}; {} when the line is not about a cel.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges().to_lower()
	if t.begins_with(">") or t.begins_with("/"):
		t = t.substr(1).strip_edges()
	var words := t.split(" ", false)
	if words.size() < 2:
		return {}
	var op := ""
	var rest: Array = []
	if words[0] in ["put", "drop", "leave"]:
		op = "put"
		rest = Array(words.slice(1))
	elif words[0] in ["take", "get"]:
		op = "take"
		rest = Array(words.slice(1))
	elif words[0] == "pick" and words.size() >= 3 and words[1] == "up":
		op = "take"
		rest = Array(words.slice(2))
	else:
		return {}
	rest = rest.filter(func(w): return not w in ["down", "here", "the", "up", "it"])
	if rest.is_empty() or rest[0] != "cel":
		return {}
	if rest.size() == 1:
		return {"op": op, "n": 0} if op == "take" else {"op": "put", "n": 0, "why": "Put which cel? “> put cel 3 here”."}
	var n := int(String(rest[1])) if String(rest[1]).is_valid_int() else 0
	if n < 1 or n > TownFinds.COUNT:
		return {"op": op, "n": 0, "why": "Her cels are numbered 1 to %d." % TownFinds.COUNT}
	return {"op": op, "n": n}


static func _who(wallet: String) -> String:
	return wallet.to_lower() if wallet != "" else "visitor"


## Your cels lying somewhere: [{town (the cel's QING), n, name, qing (where it lies), place, x, y, z (the town: from the
## Core; a place: its own frame), at (unix s)}].
static func load_left(wallet: String, path: String = FILE) -> Array:
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return []
	return cf.get_value(_who(wallet), "left", [])


static func save_left(wallet: String, left: Array, path: String = FILE) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	cf.set_value(_who(wallet), "left", left.slice(maxi(0, left.size() - MAX_LEFT)))
	cf.save(path)


static func is_left(left: Array, town: String, n: int) -> Dictionary:
	for e in left:
		if String(e["town"]) == town.to_lower() and int(e["n"]) == n:
			return e
	return {}


## Which held cel "cel n" means: this town's first, else the only town's; held = TownFinds.all_found rows, less those left.
## {town, n, name} | {why}.
static func pick(held: Array, left: Array, n: int, here_town: String) -> Dictionary:
	var mine: Array = held.filter(func(c): return int(c["n"]) == n and is_left(left, String(c["qing"]), n).is_empty())
	if mine.is_empty():
		var lying: Array = left.filter(func(e): return int(e["n"]) == n)
		if not lying.is_empty():
			return {"why": "Cel %d lies in %s: take it first (“> take cel %d” where it lies)." % [n, where_words(lying[0]), n]}
		return {"why": "You don't hold a cel %d (your pack: %s)." % [n, ControlsHelp.key_of("pack")]}
	for c in mine:
		if String(c["qing"]) == here_town.to_lower():
			return {"town": String(c["qing"]), "n": n, "name": String(c["name"])}
	return {"town": String(mine[0]["qing"]), "n": n, "name": String(mine[0]["name"])}


## Leave a cel: the record with it added (at = where you stand: the town's from the Core, a place's in its own frame).
static func put(left: Array, c: Dictionary, qing: String, place: String, at: Vector3, now_s: int) -> Array:
	var out := left.filter(func(e): return not (String(e["town"]) == String(c["town"]) and int(e["n"]) == int(c["n"])))
	out.append({"town": String(c["town"]), "n": int(c["n"]), "name": String(c["name"]), "qing": qing.to_lower(), "place": place,
		"x": snappedf(at.x, 0.01), "y": snappedf(at.y, 0.01), "z": snappedf(at.z, 0.01), "at": now_s})
	return out


## The cel to take here: the nearest of yours within TAKE_M in this QING and place (n = 0: any number). {} = none.
static func nearest(left: Array, qing: String, place: String, me: Vector2, n: int = 0) -> Dictionary:
	var best := {}
	var bd := TAKE_M
	for e in left:
		if String(e["qing"]) != qing.to_lower() or String(e["place"]) != place or (n != 0 and int(e["n"]) != n):
			continue
		var d := me.distance_to(Vector2(float(e["x"]), float(e["z"])))
		if d <= bd:
			bd = d
			best = e
	return best


static func take(left: Array, e: Dictionary) -> Array:
	return left.filter(func(x): return not (String(x["town"]) == String(e["town"]) and int(x["n"]) == int(e["n"])))


## The cels lying in this QING's `place` (to draw them).
static func lying_in(left: Array, qing: String, place: String) -> Array:
	return left.filter(func(e): return String(e["qing"]) == qing.to_lower() and String(e["place"]) == place)


static func where_words(e: Dictionary) -> String:
	var t: Dictionary = {}
	var reg: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Registry") if Engine.get_main_loop() is SceneTree else null
	if reg:
		t = reg.call("get_territory", String(e.get("qing", "")))
	var town := String(t.get("name", "")) if String(t.get("name", "")) != "" else NetProto.short_wallet(String(e.get("qing", "")))
	var p := String(e.get("place", "town"))
	return ("%s's town" % town) if p == "town" else "%s of %s" % [String(PLACE_WORDS.get(p, p)), town]


## The free line offered after a put: "📦 left cel 3 · Chironex here".
static func line_of(c: Dictionary) -> String:
	return LINE_HEAD + String(c.get("name", "cel")) + " here"
