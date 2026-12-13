class_name Errand
extends RefCounted
## Three of you, one errand (WP 20.11, LEARNINGS §130; docs/DESIGN_GAPS_2026-12-09.md §3.6). Her 3-Kid Coop given
## something to do: a party of three in a town (NetParty) shares one errand with three roles,
##   the key    find cel k of this town (her twelve, TownFinds) where it hides: the verb on its object (held before or not);
##   the lock   open a locked thing indoors (a PlaceObjects thing, its verb): it stays locked until the key is in;
##   the route  walk four of the town's objects in order, each within STOP_M, the last within ROUTE_S of the first.
## Her rule "undo isolated" (repro proof :1101, :1124): each member's undo takes back only their own last step, never
## another's; a lock opened stays open if the key is taken back (the errand then waits for the key again).
##
## Ours: the roles, the lock and the route come from SHA-256 of the QING, the server's party id and the members (sorted),
## so every member works out the same errand from what the server told them; the server checks only that a step is
## yours and in order. Progress goes over the server as op names only (NetParty.C_PARTY_ERRAND): "key", "lock", "r1"…"r4",
## each a member's word, never proven, never a chain fact, never a score. Nothing pays, signs, mints or claims.
##
## Pure: the plan, who may take which step, the progress and the words.

const ROLES := ["key", "lock", "route"]
const OPS := ["key", "lock", "r1", "r2", "r3", "r4"]
const OPS_OF := {"key": ["key"], "lock": ["lock"], "route": ["r1", "r2", "r3", "r4"]}
const NEED := 3            ## three of you: a party of two has no errand
const ROUTE_S := 240       ## the route's last stop within this many seconds of its first (this computer's clock)
const STOP_M := 6.0        ## a stop is reached within this of its object (TownObjects.REACH_M)
## Locked things indoors: [place, PlaceObjects id, her verb]. Only places of the party's own QING that every town has
## (the Room, the post office, the arcade; never the Void, whose room is VOID's: walking in would end the party) and only
## verbs that act: the thing stays shut for the lock's holder until the key is in.
const LOCKS := [["hall", "door", "open"], ["hall", "computer", "turn_on"], ["post", "boxes", "open"], ["arcade", "card_table", "pull"]]
## The route's stops: town objects every town builds once (one instance each, TownObjects.spots).
const ROUTE_POOL := ["heart", "room", "embryo", "steward", "arcade", "post", "plinth", "fuel"]
const PLACE_NAMES := {"hall": "the Room", "post": "the post office", "arcade": "the arcade"}


static func _sha(text: String) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(text.to_utf8_buffer())
	return h.finish()


static func _sorted(members: Array) -> Array:
	var ws: Array = []
	for m in members:
		var w := (String(m["w"]) if m is Dictionary else String(m)).to_lower()
		if w != "" and not w in ws:
			ws.append(w)
	ws.sort()
	return ws


static func seed_of(qing: String, pid: String, members: Array) -> PackedByteArray:
	return _sha("dysnomia-errand|%s|%s|%s" % [qing.to_lower(), pid, ",".join(_sorted(members))])


## wallet → role for a party of exactly three; {} otherwise.
static func roles(qing: String, pid: String, members: Array) -> Dictionary:
	var ws := _sorted(members)
	if ws.size() != NEED or qing == "" or pid == "":
		return {}
	var s := seed_of(qing, pid, ws)
	var rot := int(s[0]) % NEED
	var out := {}
	for i in NEED:
		out[ws[i]] = ROLES[(i + rot) % NEED]
	return out


## The party's errand: {qing, pid, roles, key_cel (1…TownFinds.PLAIN: a cel behind a plain verb), lock: {place, id, verb},
## route: [4 TownObjects ids], route_s}; {} without a party of three here.
static func plan(qing: String, pid: String, members: Array) -> Dictionary:
	var r := roles(qing, pid, members)
	if r.is_empty():
		return {}
	var s := seed_of(qing, pid, members)
	var lk: Array = LOCKS[int(s[2]) % LOCKS.size()]
	var pool: Array = ROUTE_POOL.duplicate()
	var route: Array = []
	for i in 4:
		route.append(pool.pop_at(int(s[3 + i]) % pool.size()))
	return {"qing": qing.to_lower(), "pid": pid, "roles": r, "key_cel": 1 + int(s[1]) % TownFinds.PLAIN,
		"lock": {"place": String(lk[0]), "id": String(lk[1]), "verb": String(lk[2])}, "route": route, "route_s": ROUTE_S}


## The party (cleaned, NetParty.clean) → its plan here, or {} (no party, not three, or another QING).
static func of_party(pt: Dictionary, qing: String) -> Dictionary:
	if pt.is_empty() or String(pt.get("qing", "")) != qing.to_lower():
		return {}
	return plan(String(pt["qing"]), String(pt.get("id", "")), pt.get("members", []))


## Pure: a C_PARTY_ERRAND body → {op} | {undo: true} | {} (malformed).
static func body_of(b) -> Dictionary:
	if not (b is Dictionary):
		return {}
	if b.get("undo", false) == true:
		return {"undo": true}
	var op = b.get("op")
	if op is String and String(op) in OPS:
		return {"op": String(op)}
	return {}


## Pure: each member's ops, cleaned: {wallet: [ops in the order taken]} (unknown ops and repeats dropped).
static func ops_of(pt: Dictionary) -> Dictionary:
	var out := {}
	for m in pt.get("members", []):
		var mine: Array = []
		for o in m.get("ops", []):
			if o is String and String(o) in OPS and not String(o) in mine:
				mine.append(String(o))
		out[String(m["w"])] = mine
	return out


static func _all(ops_by: Dictionary) -> Dictionary:
	var done := {}
	for w in ops_by:
		for o in ops_by[w]:
			done[String(o)] = String(w)
	return done


## "" when `wallet` may take step `op` now; else why not. roles: Errand.roles; ops_by: {wallet: [ops]}.
static func may(r: Dictionary, wallet: String, op: String, ops_by: Dictionary) -> String:
	var w := wallet.to_lower()
	if r.is_empty():
		return "no errand: it takes a party of three in one town"
	if not r.has(w):
		return "not in this party"
	if not op in OPS:
		return "no such step"
	var role := String(r[w])
	if not op in (OPS_OF[role] as Array):
		for other in ROLES:
			if op in (OPS_OF[other] as Array):
				return "that step is the %s's" % other
		return "no such step"
	var done := _all(ops_by)
	if done.has(op):
		return "already done"
	if op == "lock" and not done.has("key"):
		return "locked: the key isn't in yet"
	if op.begins_with("r") and op != "r1":
		var prev := "r%d" % (int(op.substr(1)) - 1)
		if not (ops_by.get(w, []) as Array).has(prev):
			return "the route goes in order"
	return ""


## {key: wallet|"", lock: wallet|"", route: 0…4, done}.
static func progress(ops_by: Dictionary) -> Dictionary:
	var d := _all(ops_by)
	var n := 0
	for i in range(1, 5):
		if d.has("r%d" % i):
			n = i
		else:
			break
	return {"key": String(d.get("key", "")), "lock": String(d.get("lock", "")), "route": n,
		"done": d.has("key") and d.has("lock") and n == 4}


## Undo isolated: your own ops less your last; [] stays [].
static func undo(mine: Array) -> Array:
	var out := mine.duplicate()
	if not out.is_empty():
		out.pop_back()
	return out


# --- Words ---------------------------------------------------------------------------------------------------------------

static func lock_words(p: Dictionary) -> String:
	var lk: Dictionary = p.get("lock", {})
	var o := PlaceObjects.entry(String(lk.get("place", "")), String(lk.get("id", "")))
	return "%s %s in %s" % [HerVerbs.words(String(lk.get("verb", ""))).to_lower(), String(o.get("name", "—")),
		String(PLACE_NAMES.get(String(lk.get("place", "")), "—"))]


static func route_words(p: Dictionary) -> String:
	return " → ".join((p.get("route", []) as Array).map(func(id): return String(TownObjects.entry(String(id)).get("name", id))))


## What your role asks of you, in plain words.
static func role_words(p: Dictionary, role: String) -> String:
	match role:
		"key":
			return "THE KEY: find cel %d of this town where it hides (a verb on one of the town's things; held before counts when you do it again)" % int(p["key_cel"])
		"lock":
			var lk: Dictionary = p["lock"]
			return "THE LOCK: %s, once the key is in (the verb there: “> %s %s”, or hold %s)" % [lock_words(p),
				HerVerbs.words(String(lk["verb"])).to_lower(), String(PlaceObjects.entry(String(lk["place"]), String(lk["id"])).get("nouns", ["it"])[0]),
				_radial_key()]
		"route":
			return "THE ROUTE: walk %s, in order, the last within %d min of the first" % [route_words(p), int(p["route_s"]) / 60]
	return ""


## The radial menu's key, looked up at run time: NetParty (the game server) uses this class, and ControlsHelp reads the
## KeyMap autoload, which `-s` tools don't have at parse time.
static func _radial_key() -> String:
	var ch: Script = load("res://scripts/ui/controls_help.gd")
	return String(ch.call("key_of", "radial")) if ch != null else "the radial key"


## The HUD tracker's line: "◇ ERRAND · key ✓ · lock · · route 2/4 · you: the lock".
static func status_line(p: Dictionary, ops_by: Dictionary, me: String) -> String:
	if p.is_empty():
		return ""
	var g := progress(ops_by)
	if bool(g["done"]):
		return "◇ ERRAND DONE · the three of you"
	return "◇ ERRAND · key %s · lock %s · route %d/4 · you: the %s" % ["✓" if String(g["key"]) != "" else "·",
		"✓" if String(g["lock"]) != "" else "·", int(g["route"]), String((p["roles"] as Dictionary).get(me.to_lower(), "—"))]


## `/errand`: the whole errand, who holds what, and what is done. names: {wallet: name}.
static func lines(p: Dictionary, ops_by: Dictionary, me: String, names: Dictionary = {}) -> Array:
	if p.is_empty():
		return ["No errand: it takes a party of three in one town (arrive together, or Join me)."]
	var g := progress(ops_by)
	var out: Array = ["The errand (ours: drawn from the party and this QING; the steps are the members' word over the server, never a chain fact):"]
	var who := func(w: String) -> String: return "you" if w == me.to_lower() else String(names.get(w, NetProto.short_wallet(w)))
	for w in p["roles"]:
		var role := String(p["roles"][w])
		var mark := ""
		match role:
			"key":
				mark = "✓" if String(g["key"]) != "" else "·"
			"lock":
				mark = "✓" if String(g["lock"]) != "" else "·"
			"route":
				mark = "%d/4" % int(g["route"])
		out.append("%s %s · %s" % [mark, who.call(String(w)), role_words(p, role)])
	out.append("Done: the three of you." if bool(g["done"]) else "“/errand undo” takes back your own last step, never another's.")
	return out


## The party note at the end: "The errand is done: maria found the key, …".
static func done_note(p: Dictionary, ops_by: Dictionary, me: String, names: Dictionary = {}) -> String:
	var g := progress(ops_by)
	var who := func(w: String) -> String: return "you" if w == me.to_lower() else String(names.get(w, NetProto.short_wallet(w)))
	var router := ""
	for w in p.get("roles", {}):
		if String(p["roles"][w]) == "route":
			router = String(w)
	return "The errand is done in %s: %s found cel %d, %s opened %s, %s walked the route. Three of you, one errand." % [
		String(names.get(String(p.get("qing", "")), "this town")), who.call(String(g["key"])), int(p.get("key_cel", 0)),
		who.call(String(g["lock"])), String(PlaceObjects.entry(String(p["lock"]["place"]), String(p["lock"]["id"])).get("name", "—")),
		who.call(router)]


# --- Your errands, kept on this computer (the book's page) -------------------------------------------------------------

const FILE := "user://errands.cfg"
const KEEP_MAX := 60


## Keeps a finished errand for `wallet`: {qing, pid, role, key_cel, with: [the others' wallets], at (unix s)}.
static func keep(wallet: String, entry: Dictionary, path: String = FILE) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	var who := wallet.to_lower() if wallet != "" else "visitor"
	var list: Array = cf.get_value(who, "done", [])
	for e in list:
		if String(e.get("pid", "")) == String(entry.get("pid", "")) and String(e.get("qing", "")) == String(entry.get("qing", "")):
			return  # once per party and town
	list.append(entry)
	if list.size() > KEEP_MAX:
		list = list.slice(list.size() - KEEP_MAX)
	cf.set_value(who, "done", list)
	cf.save(path)


static func kept(wallet: String, path: String = FILE) -> Array:
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return []
	return cf.get_value(wallet.to_lower() if wallet != "" else "visitor", "done", [])


## The entry kept for `me` from a finished errand.
static func entry_of(p: Dictionary, me: String, at_s: int) -> Dictionary:
	var others: Array = (p.get("roles", {}) as Dictionary).keys().filter(func(w): return String(w) != me.to_lower())
	return {"qing": String(p.get("qing", "")), "pid": String(p.get("pid", "")), "role": String(p["roles"].get(me.to_lower(), "")),
		"key_cel": int(p.get("key_cel", 0)), "with": others, "at": at_s}
