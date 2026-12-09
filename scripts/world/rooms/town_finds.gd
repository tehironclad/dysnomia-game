class_name TownFinds
extends RefCounted
## Her twelve-item collection per town (WP 17.2, LEARNINGS §99; TSVOS Vol 2 §3.1: a room set's 12 items, her S-class
## cels 1…12, each naming an organism). Pure: which twelve cels a town hides and where (SHA-256 of the QING's address:
## the same for everyone, never a chain fact), what a verb on an object finds, and your record on this computer.
##
## Cels 1–8 lie behind a verb on an object ("read the stele"); cels 9–12 behind "use cel k on <object>", k an earlier
## cel of this town, so the set is found in order of her coupon collector, never bought. A find pays, mints and claims
## nothing: it goes in your pack labelled "this computer".

const COUNT := 12
const PLAIN := 8           ## cels behind a plain verb; the rest need an earlier cel
const FILE := "user://town_search.cfg"
## No cel behind a verb that opens a move or a door: a find must never wait on a payment or a signature.
const NO_FIND := ["move", "door", "walk", "use_with", "none"]


static func _sha(text: String) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(text.to_utf8_buffer())
	return h.finish()


## The objects the cels may hide behind: 17.2's fourteen. An object added later (the arena, WP 18.3) stands in the town
## but hides no cel, so every town keeps the finds it had; changing this list moves every town's cels.
const FIND_OBJECTS := ["heart", "pylon", "monolith", "room", "lamp", "pad", "stele", "embryo", "steward", "arcade", "post",
	"plinth", "fuel", "cairn"]


## The (object, verb) pairs a plain cel may hide behind (her masks, less moves and doors), in a fixed order.
static func candidates(present: Array = []) -> Array:
	var out: Array = []
	for o in TownObjects.OBJECTS:
		var id := String(o["id"])
		if not id in FIND_OBJECTS or (not present.is_empty() and not id in present):
			continue
		for v in HerVerbs.VERBS:
			if not (o["verbs"] as Dictionary).has(v):
				continue
			if String(TownObjects.action(id, v)["kind"]) in NO_FIND:
				continue
			out.append([id, v])
	return out


## The town's twelve: [{n (1…12), organism (1…18), name, obj, verb, needs (0 = none, else the cel k it takes)}].
## [] for no address. present = the object ids this town stands (TownObjects.spots; [] = all): a cel never hides
## behind an object the town doesn't build. The cels' names don't depend on it.
static func of(qing: String, present: Array = []) -> Array:
	var q := qing.strip_edges().to_lower()
	if q == "":
		return []
	var seed := _sha("dysnomia-town-finds|" + q)
	var more := _sha("dysnomia-town-finds-2|" + q)
	var bytes := seed + more  # 64 bytes, enough for every draw below
	var orgs: Array = range(1, 19)
	var pairs := candidates(present)
	var objs: Array = TownObjects.ids().filter(func(id): return id in FIND_OBJECTS and (present.is_empty() or id in present))
	var out: Array = []
	for k in COUNT:
		var b := int(bytes[k])
		var org = orgs.pop_at(b % orgs.size())
		var e := {"n": k + 1, "organism": int(org), "name": "cel %d · %s" % [k + 1, String(Qingdom.ORGANISMS[int(org)][0])],
			"obj": "", "verb": "", "needs": 0}
		if k < PLAIN:
			var p: Array = pairs.pop_at(int(bytes[16 + k]) % pairs.size())
			e["obj"] = String(p[0])
			e["verb"] = String(p[1])
		else:
			var used := out.filter(func(f): return f.verb == "use").map(func(f): return f.obj)
			var free := objs.filter(func(id): return not id in used)
			e["obj"] = String(free[int(bytes[32 + k]) % free.size()])
			e["verb"] = "use"
			e["needs"] = 1 + int(bytes[48 + k]) % k  # an earlier cel: 1…k
		out.append(e)
	return out


## What a verb finds: the cel's n, or 0. found = {n: true}; with_cel = the cel named in "use cel k on …" (0 = none).
static func hit(finds: Array, found: Dictionary, obj: String, verb: String, with_cel: int = 0) -> int:
	for f in finds:
		var n := int(f["n"])
		if found.has(n) or String(f["obj"]) != obj or String(f["verb"]) != verb:
			continue
		var needs := int(f["needs"])
		if needs == 0 and with_cel == 0:
			return n
		if needs != 0 and with_cel == needs and found.has(needs):
			return n
	return 0


## A hint for a cel still missing (the first in order): where it lies, said as her room would, never the answer
## itself for the plain ones. "" when all are found.
static func hint(finds: Array, found: Dictionary) -> String:
	for f in finds:
		if found.has(int(f["n"])):
			continue
		var o := TownObjects.entry(String(f["obj"]))
		if int(f["needs"]) != 0:
			if found.has(int(f["needs"])):
				return "Cel %d wants cel %d brought to %s." % [int(f["n"]), int(f["needs"]), String(o.get("name", ""))]
			continue
		return "Something here answers to %s." % HerVerbs.words(String(f["verb"])).to_lower()
	return ""


static func _section(wallet: String, qing: String) -> String:
	return "%s|%s" % [wallet.to_lower() if wallet != "" else "visitor", qing.to_lower()]


## Your record here on this computer: {found: {n: true}, seen: {obj id: true}}.
static func load_record(wallet: String, qing: String, path: String = FILE) -> Dictionary:
	var cf := ConfigFile.new()
	var out := {"found": {}, "seen": {}}
	if cf.load(path) != OK:
		return out
	var sec := _section(wallet, qing)
	for n in cf.get_value(sec, "found", []):
		out["found"][int(n)] = true
	for id in cf.get_value(sec, "seen", []):
		out["seen"][String(id)] = true
	return out


static func save_record(wallet: String, qing: String, rec: Dictionary, path: String = FILE) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	var sec := _section(wallet, qing)
	var found: Array = (rec.get("found", {}) as Dictionary).keys()
	found.sort()
	cf.set_value(sec, "found", found)
	cf.set_value(sec, "seen", (rec.get("seen", {}) as Dictionary).keys())
	cf.save(path)


## Every town's cels you hold, for the pack: [{qing, n, name}] (this computer).
static func all_found(wallet: String, path: String = FILE) -> Array:
	var cf := ConfigFile.new()
	var out: Array = []
	if cf.load(path) != OK:
		return out
	var who := wallet.to_lower() if wallet != "" else "visitor"
	for sec in cf.get_sections():
		if sec.get_slice("|", 0) != who:
			continue
		var q := sec.get_slice("|", 1)
		var finds := of(q)
		for n in cf.get_value(sec, "found", []):
			if int(n) >= 1 and int(n) <= finds.size():
				out.append({"qing": q, "n": int(n), "name": String(finds[int(n) - 1]["name"])})
	return out
