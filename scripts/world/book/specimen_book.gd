class_name SpecimenBook
extends RefCounted
## Her Specimen Book (2026-12-06, the owner: "sooner or later I'm just walking around the map, what's next"): a field
## guide you fill by exploring. Every territory carries her things, and the book records the ones you have stood by:
##   organisms  her 19 dies (ORIGO the bare die and QFN-01…18; four are her red foils): arrive in a territory of it
##   forms      her 18 segment packages and her 3 machines: walk out into a quarter whose land is shaped by it
##   Srung-ma   her daemon receivers on the package rim: stand by one that is awake (both its pins lit); the north bank's
##              two are hollow everywhere while GWAT() is 0, so six can be found now (findable_guardians)
##   meteorites a chain-rolled shower's strike points (WeatherForecast.strikes): walk into a crater once it has landed
## What each territory holds is pure (Qingdom.of, QfnPackage.of, RimGuardians.wake, WeatherForecast): the same for
## everyone. The record of what YOU found is yours, kept on this machine (user://specimen_book.cfg, one page per wallet,
## "guest" without one), labelled with the territory and the head block when it was found; it is never a chain fact and
## nothing else reads it. The hunt index (where each missing thing lives) comes from the registry, the same pure rules.

const FILE := "user://specimen_book.cfg"
const QUARTER_FROM_M := 130.0  ## where a quarter's segment chain begins (QingdomLand: its chains run 124–318 m out)
const GUARDIAN_REACH_M := 10.0
const METEORITE_REACH_M := 4.5
const PAGES := ["organisms", "forms", "srungma", "summits"]
const PAGE_TITLES := {"organisms": "Her organisms", "forms": "Her segments & machines", "srungma": "Her Srung-ma",
	"summits": "Her trigrams' summits", "meteorites": "Meteorites"}

static var path := FILE  ## tests point this elsewhere


# --- The catalogue (pure) ----------------------------------------------------------------------------------------------

## Every entry the book can hold (meteorites apart: as many as the chain rolls): {id, page, name, what, color, rare, note}.
static func catalogue() -> Array:
	var out: Array = []
	for k in 19:
		out.append({"id": "org:%d" % k, "page": "organisms", "name": OrganismClass.name_of(k), "what": String(Qingdom.ORGANISMS[k][0]),
			"color": OrganismClass.color(k), "rare": OrganismClass.is_foil(k) or k == 0, "note": OrganismClass.word(k)})
	for s in Qingdom.SEGMENTS + Qingdom.MACHINES:
		var kd: Dictionary = Qingdom.KINGDOMS[String(s.kingdom)]
		out.append({"id": "form:" + String(s.id), "page": "forms", "name": String(s.name), "what": String(s.what),
			"color": kd.night, "rare": String(s.kingdom) == "machine", "note": "%s %s · %s" % [kd.sigil, kd.name, String(s.id)]})
	for k in findable_guardians():
		var g: Dictionary = RimGuardians.GUARDIANS[k]
		out.append({"id": "srungma:" + String(g.stroke), "page": "srungma", "name": "%s · %s" % [g.stroke, g.jp],
			"what": String(g.receiver), "color": Color("#c9b6ff"), "rare": false, "note": "%s (%s), with %s" % [g.gloss, RimGuardians.side_of(k), g.tesla]})
	for tri in QingdomLand.TRIGRAMS:  # her eight trigrams' summits (Summits): stand on the top of one of its ranges
		out.append({"id": "summit:" + String(tri), "page": "summits", "name": "%s summit" % String(tri).get_slice(":", 1),
			"what": String(QingdomLand.RANGE_RELIEF[tri]), "color": Color("#ffe6a8"), "rare": tri == "Gen:Mountain",
			"note": "her trigram %s, from her FET cards' table" % tri})
	return out


## Her Srung-ma that can be awake anywhere now: not the north bank's two (Gzhi, Skor), hollow on every territory while
## QING.GWAT() reads 0 (LEARNINGS §57; every Waat is a whole multiple of Offset). They come back when the chain does.
static func findable_guardians() -> Array:
	var out: Array = []
	for k in RimGuardians.GUARDIANS.size():
		if RimGuardians.side_of(k) != "north":
			out.append(k)
	return out


static func entry(id: String) -> Dictionary:
	for e in catalogue():
		if e.id == id:
			return e
	if id.begins_with("meteorite:"):
		return {"id": id, "page": "meteorites", "name": "A meteorite", "what": "from a shower the chain rolled", "color": Color("#ffb46b"),
			"rare": false, "note": ""}
	return {}


## Pure: what a territory holds: its organism, its four quarters' forms (side → id, "" where a quarter has no form),
## and which of the eight Srung-ma stand awake there (their indexes).
static func finds_of(q: Dictionary) -> Dictionary:
	var out := {"org": "", "quarters": {}, "awake": [], "summits": []}
	if q.is_empty():
		return out
	var k := OrganismClass.k_of(q.get("entropy"))
	if k >= 0:
		out.org = "org:%d" % k
	var qd := Qingdom.of(q)
	for x in qd.quarters:
		var f = x.get("form")
		out.quarters[String(x.side)] = ("form:" + String(f.id)) if f is Dictionary and not (f as Dictionary).is_empty() else ""
	var pkg := QfnPackage.of(q)
	var tg := QingdomLand.trigrams(pkg.get("hexagram"))
	if not tg.is_empty():  # her two trigrams' ranges stand here (QingdomLand v3)
		for tri in [tg.upper, tg.lower]:
			if not (out.summits as Array).has("summit:" + String(tri)):
				out.summits.append("summit:" + String(tri))
	for g in RimGuardians.GUARDIANS.size():
		if String(RimGuardians.wake(pkg, g).get("state", "")) == "awake":
			out.awake.append(g)
	return out


## Pure: which quarter a Core-relative point (x, z) stands in once it is out on the land (north is −z), else "".
static func quarter_at(rel: Vector2) -> String:
	if rel.length() < QUARTER_FROM_M:
		return ""
	if absf(rel.y) >= absf(rel.x):
		return "north" if rel.y < 0.0 else "south"
	return "east" if rel.x > 0.0 else "west"


## Pure: a meteorite's id: the territory, the shower's window and the strike's index (one per crater, ever).
static func meteorite_id(address: String, window: int, i: int) -> String:
	return "meteorite:%s:%d:%d" % [address.to_lower(), window, i]


## Pure: the hunt index from registry records: id → [addresses] (organisms, quarter forms, awake Srung-ma).
static func index_of(records: Array) -> Dictionary:
	var idx := {}
	for q in records:
		var a := String(q.get("address", "")).to_lower()
		if a == "":
			continue
		var f := finds_of(q)
		var ids: Array = []
		if f.org != "":
			ids.append(f.org)
		for side in f.quarters:
			if f.quarters[side] != "":
				ids.append(f.quarters[side])
		for g in f.awake:
			ids.append("srungma:" + String(RimGuardians.GUARDIANS[g].stroke))
		for id in ids:
			if not idx.has(id):
				idx[id] = []
			if not (idx[id] as Array).has(a):
				idx[id].append(a)
	return idx


# --- Your record (this machine) ----------------------------------------------------------------------------------------

static func _section(owner: String) -> String:
	return owner.to_lower() if owner != "" else "guest"


## What `owner` (a wallet, "" = guest) has found: id → {at (address), where (name), block, side}.
static func found(owner: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var sec := _section(owner)
	var out := {}
	if not cfg.has_section(sec):
		return out
	for id in cfg.get_section_keys(sec):
		var v = cfg.get_value(sec, id, {})
		out[id] = v if v is Dictionary else {}
	return out


## Records a find; true when it is new. `block` is the head block when it was found (-1 unread).
static func record(owner: String, id: String, at: String, where: String, block: int, side: String = "") -> bool:
	if id == "":
		return false
	var cfg := ConfigFile.new()
	cfg.load(path)  # a first find starts the file
	var sec := _section(owner)
	if cfg.has_section_key(sec, id):
		return false
	cfg.set_value(sec, id, {"at": at.to_lower(), "where": where, "block": block, "side": side})
	cfg.save(path)
	return true


## Pure: the book's count: [found of the catalogue, its size, meteorites], from `found` (id → …).
static func progress(found_ids: Dictionary) -> Array:
	var n := 0
	var cat := catalogue()
	for e in cat:
		if found_ids.has(e.id):
			n += 1
	var met := 0
	for id in found_ids:
		if String(id).begins_with("meteorite:"):
			met += 1
	return [n, cat.size(), met]


## Pure: one page's count [found, size].
static func page_progress(found_ids: Dictionary, page: String) -> Array:
	var n := 0
	var size := 0
	for e in catalogue():
		if e.page == page:
			size += 1
			if found_ids.has(e.id):
				n += 1
	return [n, size]
