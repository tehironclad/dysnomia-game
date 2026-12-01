class_name SkillCodex
extends RefCounted
## The 528-skill Codex (Phase 9 WP 9.6, LOCAL: no chain claim of its own).
##
## From the author's guardianship engine: a skill id runs 1..804 and is valid iff gcd(id, 805) = 1.
## 805 = 5 · 7 · 23, so there are φ(805) = 4 · 6 · 22 = 528 skills, and by the Chinese remainder
## theorem each one is exactly a triple of non-zero residues:
##   id mod 5  (1..4)  → its role (the author's four-standards bond graph, WP 9.7):
##                       Guardians · LAU (effort source), Skills · QING (capacitance, stores),
##                       Motivations · YUE (inertance, momentum), Regimes · GWAT (resistance, locks)
##   id mod 7  (1..6)  → its rank, I..VI
##   id mod 23 (1..22) → its facet, 1..22
## Skills are not XP. Every skill names one Act (Acts.LEVELS) and is earned exactly when that Act's
## chain predicate (or its chain-confirmed local flag) is done, so the Codex is a catalogue of things
## the player really did. The Regimes · GWAT skills name the two WORLD acts, which stay locked until
## those contracts are live: GWAT is not deployed, and nothing here says it is.

const HUB := 805
const COUNT := 528
const RANKS := ["I", "II", "III", "IV", "V", "VI"]

const ROLES := [
	{"key": "guardians", "title": "Guardians", "contract": "LAU", "element": "effort source",
		"acts": ["forge", "bind", "name", "gather"]},
	{"key": "skills", "title": "Skills", "contract": "QING", "element": "capacitance: stores",
		"acts": ["arrive", "first_su", "open_door", "range"]},
	{"key": "motivations", "title": "Motivations", "contract": "YUE", "element": "inertance: momentum",
		"acts": ["wake", "play", "first_beat"]},
	{"key": "regimes", "title": "Regimes", "contract": "GWAT", "element": "resistance: locks (latent: GWAT is not deployed)",
		"acts": ["first_code", "first_water"]},
]

static var _cache: Array = []


static func gcd(a: int, b: int) -> int:
	while b != 0:
		var r := a % b
		a = b
		b = r
	return a


static func is_skill(id: int) -> bool:
	return id > 0 and id < HUB and gcd(id, HUB) == 1


## One skill by id ({} when the id is not a skill).
static func skill(id: int) -> Dictionary:
	if not is_skill(id):
		return {}
	var role: Dictionary = ROLES[id % 5 - 1]
	var rank := id % 7
	var facet := id % 23
	var acts: Array = role["acts"]
	var act: String = acts[(rank - 1 + facet - 1) % acts.size()]
	return {"id": id, "role": role["key"], "contract": role["contract"], "rank": rank, "facet": facet,
		"act": act, "title": "%s · %s %s · facet %d" % [role["contract"], role["title"], RANKS[rank - 1], facet]}


## All 528, by id.
static func skills() -> Array:
	if _cache.is_empty():
		for id in range(1, HUB):
			if is_skill(id):
				_cache.append(skill(id))
	return _cache


## The Act a skill names, as its Acts.LEVELS entry ({} if missing: a test keeps that from happening).
static func act_of(s: Dictionary) -> Dictionary:
	for l in Acts.LEVELS:
		if l["key"] == s["act"]:
			return l
	return {}


## Earned counts from Acts.evaluate's result: {total, by_role: {key: [earned, of]}}.
static func earned(done: Dictionary) -> Dictionary:
	var by_role := {}
	for r in ROLES:
		by_role[r["key"]] = [0, 0]
	var total := 0
	for s in skills():
		var row: Array = by_role[s["role"]]
		row[1] += 1
		if bool(done.get(s["act"], false)):
			row[0] += 1
			total += 1
	return {"total": total, "by_role": by_role}


## The Guide's Codex lines (BBCode).
static func summary(done: Dictionary) -> String:
	var e := earned(done)
	var t := "[color=#8e97a9]CODEX · SKILLS[/color]  %d / %d\n" % [e["total"], COUNT]
	for r in ROLES:
		var row: Array = e["by_role"][r["key"]]
		t += "  %s · %s  %d / %d  [color=#5d6578](%s)[/color]\n" % [r["title"], r["contract"], row[0], row[1], r["element"]]
	t += "[color=#5d6578]A skill is earned when the act it names is done: no XP, nothing bought.[/color]\n"
	return t
