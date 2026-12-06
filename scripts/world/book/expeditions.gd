class_name Expeditions
extends RefCounted
## Daily Expeditions (2026-12-06, the owner: "something to keep players engaged"): three tasks a UTC day from her
## Specimen Book's catalogue, picked by SHA-256("expedition:<day>:<hash>") of the same block the daily challenge
## seeds from (the first PulseChain block at or after 00:00 UTC, DailySeed), so the same three for everyone, and none
## until that block is read (the screens say "—"). A task is done by going there today: arrive in a territory of
## her organism, walk out into a quarter shaped by her segment or machine, stand by her awake Srung-ma, or finish a
## Regolith Rally. Already in your book counts: the expedition is the going. Three done is the day; days in a row are
## your streak, and streaks and finished book pages earn titles. Your log is yours (user://expeditions.cfg, this
## machine, per wallet); never a chain fact.

const FILE := "user://expeditions.cfg"
const TASKS := 3
const SUMMITS_FROM := "2026-12-07"  ## days from here may ask for one of her trigrams' summits (earlier days kept as they were)
## Titles for a streak of days in a row (the most you have held, not just the current run).
const STREAK_TITLES := [[3, "Field hand"], [7, "Collector"], [14, "Naturalist"], [30, "Her apprentice"]]
## Titles for her book's finished pages.
const PAGE_TITLES := {"organisms": "Keeper of her organisms", "forms": "Surveyor of her quarters", "srungma": "Friend of the Srung-ma", "summits": "Climber of her trigrams"}

static var path := FILE


## Pure: the day's tasks for its seed block hash ("" unread → none): [{id, kind, title, how}].
static func for_day(day: String, block_hash: String) -> Array:
	var hx := block_hash.to_lower()
	if not (hx.begins_with("0x") and hx.length() == 66):
		return []
	var h := ("expedition:%s:%s" % [day, hx]).sha256_text()
	var pick := func(i: int, n: int) -> int: return h.substr(i * 6, 6).hex_to_int() % n
	var out: Array = []
	var k: int = pick.call(0, 19)
	var org := SpecimenBook.entry("org:%d" % k)
	out.append({"id": org.id, "kind": "organism", "title": "Find her %s" % org.name, "what": String(org.what),
		"how": "arrive in a territory of it"})
	var forms: Array = Qingdom.SEGMENTS + Qingdom.MACHINES
	var f: Dictionary = forms[pick.call(1, forms.size())]
	var fe := SpecimenBook.entry("form:" + String(f.id))
	out.append({"id": fe.id, "kind": "form", "title": "Walk out to her %s" % fe.name, "what": String(fe.what),
		"how": "walk out into a quarter shaped by it (past %d m)" % int(SpecimenBook.QUARTER_FROM_M)})
	if day >= SUMMITS_FROM and pick.call(2, 3) == 2:  # her trigrams' summits (Summits), from the day they stood
		var tri: String = QingdomLand.TRIGRAMS[pick.call(4, 8)]
		var se := SpecimenBook.entry("summit:" + tri)
		out.append({"id": se.id, "kind": "summit", "title": "Climb her %s" % se.name, "what": String(se.what),
			"how": "stand on the top of a %s range (a territory whose YI hexagram holds %s)" % [tri.get_slice(":", 1), tri]})
	elif (pick.call(2, 3) if day >= SUMMITS_FROM else pick.call(2, 2)) == 0:
		var can := SpecimenBook.findable_guardians()
		var g: Dictionary = RimGuardians.GUARDIANS[can[pick.call(3, can.size())]]
		out.append({"id": "srungma:" + String(g.stroke), "kind": "srungma", "title": "Stand by her Srung-ma %s" % g.stroke,
			"what": String(g.receiver), "how": "stand by it where it is awake, on the package rim"})
	else:
		out.append({"id": "rally", "kind": "rally", "title": "Finish a Regolith Rally", "what": "any territory, any vehicle",
			"how": "the arch past the vehicle pad: drive through it and press Use"})
	return out


## Pure: which of `tasks` an event `id` completes (the task's own id; "rally" for a finished rally).
static func matches(tasks: Array, id: String) -> Array:
	return tasks.filter(func(t): return String(t.id) == id)


# --- Your log (this machine) ---------------------------------------------------------------------------------------------

static func _section(owner: String, day: String) -> String:
	return "%s|%s" % [owner.to_lower() if owner != "" else "guest", day]


## What `owner` has done on `day`: id → {where, block}.
static func done(owner: String, day: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var sec := _section(owner, day)
	var out := {}
	if cfg.has_section(sec):
		for id in cfg.get_section_keys(sec):
			if not String(id).begins_with("_"):
				out[id] = cfg.get_value(sec, id, {})
	return out


## Marks a task done; true when it is new today. When the day's last one lands the day is marked complete.
static func mark(owner: String, day: String, tasks: Array, id: String, where: String, block: int) -> bool:
	if matches(tasks, id).is_empty():
		return false
	var cfg := ConfigFile.new()
	cfg.load(path)
	var sec := _section(owner, day)
	if cfg.has_section_key(sec, id):
		return false
	cfg.set_value(sec, id, {"where": where, "block": block})
	var n := 0
	for t in tasks:
		if cfg.has_section_key(sec, String(t.id)):
			n += 1
	if n >= tasks.size():
		cfg.set_value(sec, "_complete", true)
	cfg.save(path)
	return true


## The days `owner` completed (all three), as a set: day → true.
static func complete_days(owner: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var pre := (owner.to_lower() if owner != "" else "guest") + "|"
	var out := {}
	for sec in cfg.get_sections():
		if String(sec).begins_with(pre) and bool(cfg.get_value(sec, "_complete", false)):
			out[String(sec).substr(pre.length())] = true
	return out


## Pure: the streak ending today (or yesterday, while today is still open): consecutive complete days.
static func streak(days: Dictionary, today: String) -> int:
	var d := today if days.has(today) else DailyChallenge.prev_day(today)
	var n := 0
	while days.has(d):
		n += 1
		d = DailyChallenge.prev_day(d)
	return n


## Pure: the longest run of consecutive complete days ever (titles are kept once earned).
static func best_streak(days: Dictionary) -> int:
	var best := 0
	for d in days:
		if days.has(DailyChallenge.prev_day(String(d))):
			continue  # not the start of a run
		var n := 0
		var x := String(d)
		while days.has(x):
			n += 1
			x = DailyChallenge.next_day(x)
		best = maxi(best, n)
	return best


## Pure: the titles earned from the best streak and the book's finished pages (`found` from SpecimenBook.found).
static func titles(best: int, found: Dictionary) -> Array:
	var out: Array = []
	for st in STREAK_TITLES:
		if best >= int(st[0]):
			out.append(String(st[1]))
	for page in PAGE_TITLES:
		var pp := SpecimenBook.page_progress(found, page)
		if pp[0] == pp[1]:
			out.append(String(PAGE_TITLES[page]))
	return out


## Pure: the next streak title and the days it needs, or [] past the last.
static func next_title(best: int) -> Array:
	for st in STREAK_TITLES:
		if best < int(st[0]):
			return [String(st[1]), int(st[0])]
	return []


## Today's state for the screens: {state: ok|checking|failed, day, tasks, done, streak, best, left_text}.
static func today(owner: String) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var day := DailyChallenge.day_of(now)
	var seed := DailySeed.peek(day)
	var tasks: Array = for_day(day, String(seed.get("hash", ""))) if seed.get("state") == "ok" else []
	var days := complete_days(owner)
	return {"state": String(seed.get("state", "checking")), "day": day, "tasks": tasks, "done": done(owner, day),
		"streak": streak(days, day), "best": best_streak(days), "left_text": DailyChallenge.left_text(now),
		"block": int(seed.get("block", -1))}
