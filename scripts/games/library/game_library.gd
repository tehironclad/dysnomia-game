class_name GameLibrary
extends RefCounted
## The console (WP 17.5, LEARNINGS §106): every game in the town in one library, with where it lives and what it
## costs. Maria's platform idea ("System0 … 46 titles", "an Open Source XBOX/Playstation/Neo-Geo platform") kept to
## what this game is: a town of rooms, so a library row is a place to go, and Go walks you there. Pure: the rows come
## from the catalogues that build the places (ArcadeCatalog, MidwayGame, AttractionCatalog) and the prices from Prices,
## so a row can never name a game the town doesn't stand or a price it doesn't charge.
##
## Nothing here pays, posts or signs. Go only walks (through a door, or a warp to a QING first); every game then asks
## for its own ticket at its own counter, as it always does.
##
## A row: {id, title, group, blurb, by, door ("" = out in the territory | "arcade" | "void" | "arena"), spot (what the
## place walks you to), where (words), cost (short), cost_more, needs ("" | "hall" | "fair:N" | "tower"), free}.
## Whose it is (`by`): "ours", "hers" (Maria's own), or a mix said plainly ("her cards · our game").

const PENDING_MS := 120000  ## a Go that needs a door or a warp first waits this long for the next scene

## The groups, in the order the library lists them.
const GROUPS := [
	{"id": "today", "title": "TODAY", "blurb": "Today's challenge: one game a day, the same seed for everyone."},
	{"id": "arcade", "title": "THE ARCADE", "blurb": "Cabinets: dive in, pick a game inside its box."},
	{"id": "tables", "title": "TABLES", "blurb": "Sit down with someone: pool, Twenty-One, your bars."},
	{"id": "fair", "title": "THE AFFECTION FAIR", "blurb": "Midway stalls and rides, out on the land."},
	{"id": "sky", "title": "ROOF AND SKY", "blurb": "Golf off a roof, a jump off the tower."},
	{"id": "pad", "title": "THE PAD", "blurb": "Vehicles and the rally round the territory."},
	{"id": "hers", "title": "MARIA'S GAMES", "blurb": "Maria's engines, models, story and bears, played by hand."},
	{"id": "site", "title": "ON SITE", "blurb": "Ported games on enterdysnomia.com: a cabinet opens your browser."},
]

## The fair's levels (FairSite.fair_tier of the Development tier), and the rides each brings (Funfair._build_rides).
const FAIR_NAMES := ["", "Night Market", "Fairground", "Grand Fair"]
const RIDE_FAIR := {"carousel": 1, "wheel": 2, "drop": 2, "rocket": 3}
const TOWER_TIER := 2  ## LandmarkPlan.spec: the skyline tower stands from this Development tier (Settlement)

static var pending := {}  ## {qing, id, at}: where a Go goes once the next scene arrives


# ── the rows ─────────────────────────────────────────────────────────────────────────────────────────────────────────

static func arcade_cost() -> String:
	return Prices.cost_short()


static func arcade_cost_more() -> String:
	return "A play is %s: your own AFFECTION.Upsilon call, %s; a strip of %d is one call. The demo plays itself free." % [
		Prices.play_text(), Prices.mint_note(), Prices.STRIP_PLAYS]


## Every row, grouped and in the library's order.
static func entries() -> Array:
	var out: Array = []
	out.append(_row("daily", "Today's challenge", "today", "One original arcade game a UTC day, seeded by the first block after midnight: the same for everyone. Three scored tries, practice as often as you like.",
		"ours", "arcade", "daily", "free", "Free: %d scored tries a day, practice unlimited on another seed. The front door's card plays it too." % DailyChallenge.ATTEMPTS, "", true,
		"today's cabinet (★ TODAY ★)"))
	# The arcade: every catalogue game in its cabinet (a box's menu picks it).
	var box_of := {}
	for b in ArcadeCatalog.game_boxes():
		for g in b["games"]:
			box_of[String(g["id"])] = String(b["title"])
	for g in ArcadeCatalog.games():
		if String(g.get("kind", "")) == "cartridge" and not bool(g.get("playable", false)):
			continue  # her sprite cartridges are art that plays itself, not games
		var id := String(g["id"])
		var cart := String(g.get("kind", "")) == "cartridge"
		var cab := String(box_of.get(id, "Folklore 6502" if cart else String(g["title"])))
		var by := "ours"
		match id:
			"ssang": by = "Maria's"
			"ssang_two": by = "the keys · our match for two"
			"atlas_duel": by = "the cards · our game"
			"bars_duel": by = "your bars · our game"
		if cart:
			by = "Maria's (the cartridge)"
		out.append(_row(id, String(g["title"]), "arcade", String(g.get("blurb", "")), by, "arcade", "cab:" + id,
			arcade_cost(), arcade_cost_more(), "hall" if cart else "", false, "%s cabinet" % cab))
	for b in ArcadeCatalog.basins():
		out.append(_row(String(b["id"]), String(b["title"]), "arcade", String(b.get("blurb", "")), "Maria's (the TAXON experiment)",
			"arcade", "cab:" + String(b["id"]), arcade_cost(), arcade_cost_more() + " A paid run over the mark keeps the item and basin.", "hall", false, "Eight Basins cabinet"))
	# Tables (first person, practice free; a wager is the players' own, honour-bound).
	var wager := "Free. A wager is the players' own, honour-bound and checked by Transfer logs (up to %s)." % Prices.text(Prices.WAGER_MAX)
	out.append(_row("pool", "Eight-ball pool", "tables", "Sit at the table in first person: aim, set the power, strike. Integer physics, the same shot on every machine.",
		"ours", "arcade", "table:pool", "free", wager, "", true, "the pool table"))
	out.append(_row("twenty_one", "Twenty-One", "tables", "Sit at the card table: the cards are dealt by the chain's block hashes, so nobody shuffles.",
		"ours", "arcade", "table:cards", "free", wager, "", true, "the card table"))
	out.append(_row("bars_table", "Bars Duel across the table", "tables", "Two players' bars as decks: you pick a figure, the block after your pick draws the other card. Twelve rounds, three wounds.",
		"your bars · our game", "arcade", "bars", "free", "Free. Invite a player online (the bell: Bars); post your deck as one room line (gas only). " + wager.trim_prefix("Free. "), "", true, "the card table · /deck"))
	out.append(_row("ssang_rig", "Ssang on the rig", "tables", "Ssang's nozzle at full size on the plaza: play your match over the game server where the town can watch, practise alone, or two at one keyboard.",
		"Maria's game · our rig", "", "ssang_rig", "free", "Free; a match is for the score and the ladder, nothing on chain.", "", true, "the plaza, between the arcade and the vehicle pad"))
	# The fair: its stalls, then its rides.
	for id in MidwayGame.GAMES:
		var g: Dictionary = MidwayGame.GAMES[id]
		out.append(_row("fair_" + id, title_case(String(g["title"])), "fair", String(g.get("how", "")), "ours", "", "stall:" + id,
			Prices.cost_short(), "A play is %s that %s; a strip of %d is one call. Free practice without a wallet. Scores post as room lines anyone can replay." % [
				Prices.play_text(), Prices.mint_note(), Prices.STRIP_PLAYS], "fair:1", false, "its stall on the midway"))
	for id: String in ["carousel", "wheel", "drop", "rocket"]:
		var r: Dictionary = AttractionCatalog.ride(id)
		var rocket: bool = id == "rocket"
		out.append(_row("ride_" + id, String(r.get("name", id)), "fair", String(r.get("blurb", "")), "ours", "", "ride:" + id,
			Prices.cost_short(), ("A flight is %s once your fair plays light its lamps; the practice flight is free. Past 0.97 c a wormhole opens." % Prices.play_text()) if rocket
				else ("A ride is %s; free practice without a wallet." % Prices.play_text()), "fair:%d" % int(RIDE_FAIR[id]), false, "its booth"))
	# Roof and sky.
	var round_cost := Prices.cost_short()
	out.append(_row("golf", "Galactic Golf", "sky", "Six holes off the arcade's roof, the course a hologram out over the territory: a three-press swing under this moon's gravity.",
		"ours", "", "roof:1", round_cost, "A round is %s (its board); practice free, on no board." % Prices.play_text(), "", false, "the arcade's roof · lane 1 (the roof lift)"))
	out.append(_row("golf_dark", "Galactic Golf: THE DARK SIDE", "sky", "The roof's second lane: its own six holes, its own ticket and board.",
		"ours", "", "roof:2", round_cost, "A round is %s, its own ticket; practice free." % Prices.play_text(), "", false, "the arcade's roof · lane 2 (the roof lift)"))
	out.append(_row("golf_tower", "Galactic Golf from the sky deck", "sky", "The same six holes teed off the skyline tower's deck, high over the land.",
		"ours", "", "tower", round_cost, "A round is %s; practice free." % Prices.play_text(), "tower", false, "the skyline tower's sky deck (its glass lift)"))
	out.append(_row("base_jump", "Base jump", "sky", "Off the sky deck or your own tower: freefall in the territory's wind, a wingsuit to glide, a canopy to land.",
		"ours", "", "tower", Prices.cost_short(), "A scored jump from the sky deck is %s; free and scored from your own tower; anything else is practice." % Prices.play_text(), "tower", false, "the skyline tower's sky deck"))
	# The pad.
	out.append(_row("vehicles", "Vehicles", "pad", "Five moon vehicles at the pad. V in and out, R to set one upright.",
		"ours", "", "pad", Prices.cost_short(), "Rent one for the session: %s. Or free, once your own record on the chain unlocks it." % Prices.play_text(), "", false, "the vehicle pad"))
	out.append(_row("rally", "Regolith Rally", "pad", "Drive through the arch, then every checkpoint beam round the four quarters and home. Your best drives beside you as a ghost.",
		"ours", "", "rally", "free", "Free; nothing on chain. Your best times stay on this computer.", "", true, "the start arch past the pad"))
	# Her games.
	out.append(_row("engine", "Engine house", "hers", "Maria's seven engines and the interlock table: stoke, feed, run one. A paid run writes the ledger and posts it for the room's board.",
		"the engines · our game", "", "engine", "free", "Practice free. A scored run for the room's board: %s." % Prices.play_text(), "", true, "the engine house, east quarter"))
	out.append(_row("bog", "Keep the Cedar Bog", "hers", "Cedar Bog Lake model run by hand: keep its plants and animals alive through a year.",
		"the model · our game", "", "bog", "free", "Free; your best stays on this computer.", "", true, "the bog's Sun station"))
	out.append(_row("bog_case", "Combined case", "hers", "GASP IV loop on the Cedar Bog: your stocking interval and spray threshold, one model year, the measures.",
		"the model · our aim", "", "bog_case", "free", "Free; your best stays on this computer.", "", true, "the lectern at the bog's Sun station"))
	out.append(_row("summits", "Trigrams' summits", "hers", "Climb to the cairn on each range's top: the trigrams, raised from this QING's own hexagram. A page of the Specimen Book.",
		"Maria's", "", "summits", "free", "Free: a walk. What you find goes in the Specimen Book on this computer.", "", true, "the ranges' tops"))
	out.append(_row("moniac", "MONIAC by hand", "hers", "Under the Void's glass: work the MONIAC's valves until the chambers stand at their heads.",
		"the machine · our game", "void", "moniac", "free", "Free; nothing posted.", "", true, "the Void · the deck under the Antikythera (the lift)"))
	out.append(_row("court", "Court's dance", "hers", "Five clockwork stuffed bears: wind them, hear the Judge's Beat, dance.",
		"Maria's", "void", "court", "free", "Free. The singers are wound by your real Beat holdings, read from the chain.", "", true, "the Void · the Auncient Court"))
	out.append(_row("breeder", "The Dust Arena", "hers", "Two lines said on the Void's board are the parents: walk the attractor on the floor and fight for one; the child (a line from both parents' words) gets the bear and the sigil. /breed in a town opens the card.",
		"Maria's", "void", "breeder", "free", "Free; nothing on chain unless you post the child as your line. A child stays on this computer.", "", true, "the Void · the floor east of the deck, over the bridge"))
	out.append(_row("growl", "Growl Teacher", "hers", "Nine growl lessons at the Court: hear each target, tune a growl with the sliders until the match reaches 92 %. Your bear can growl what it learns.",
		"Maria's", "void", "growl", "free", "Free; nothing on chain. A pass stays on this computer (/growl anywhere).", "", true, "the Void · the Auncient Court"))
	out.append(_row("seven_colours", "The Seven Colours", "hers", "Parser story at the Void's terminal: type where to go and what to do.",
		"Maria's", "void", "terminal", "free", "Free. The windows show what the chain says, \"—\" where it is unread.", "", true, "the Void · the terminal"))
	out.append(_row("tournament", "Bear tournament", "hers", "Up to eight bears in a bracket, settled by bar cards and the draw block's hash; the house is the Court.",
		"the bears · our bracket", "arena", "desk", "free", "Free. The bracket posts as one room line (gas only), and anyone can replay it.", "", true, "the arena · the stage desk"))
	out.append(_row("nym", "Nym, the acronym game", "hers", "libStrings deals 2–6 letters at a round's block, the same for everyone; answer with a phrase whose words spell them. CheckAcronym judges every answer.",
		"Maria's", "", "nym", "free", "Free to play. An answer is a room line on chain (gas only); nothing is paid or minted.", "", true,
		"its sign on the plaza, beside the vehicle pad (/nym anywhere with a room)"))
	# Her site's games (open the browser at the constant site).
	for s in ArcadeCatalog.site():
		out.append(_row(String(s["id"]), String(s["title"]), "site", String(s.get("blurb", "")), "Maria's (on the site)", "arcade", "cab:" + String(s["id"]),
			"free", "Free: the cabinet opens %s in your browser." % ArcadeCatalog.SITE_BASE.trim_prefix("https://"), "hall", true, "On the Site cabinet"))
	return out


## "WAAT WHEEL OF FORTUNE" → "Waat Wheel of Fortune" (the stalls' signs are in capitals).
static func title_case(s: String) -> String:
	var out: PackedStringArray = []
	for w in s.to_lower().split(" ", false):
		out.append(w if (w in ["of", "the", "a", "and"] and not out.is_empty()) else w.left(1).to_upper() + w.substr(1))
	return " ".join(out)


static func _row(id: String, title: String, group: String, blurb: String, by: String, door: String, spot: String,
		cost: String, cost_more: String, needs: String, free: bool = true, where: String = "") -> Dictionary:
	return {"id": id, "title": title, "group": group, "blurb": blurb, "by": by, "door": door, "spot": spot,
		"cost": cost, "cost_more": cost_more, "needs": needs, "free": free, "where": where}


static func find(id: String, rows: Array = []) -> Dictionary:
	for e in (rows if not rows.is_empty() else entries()):
		if String(e["id"]) == id:
			return e
	return {}


static func group(id: String) -> Dictionary:
	for g in GROUPS:
		if String(g["id"]) == id:
			return g
	return {}


## Rows in a group ("" = all) whose title, blurb, where or cost hold every word of `text`.
static func search(rows: Array, text: String, group_id: String = "") -> Array:
	var words := text.to_lower().split(" ", false)
	return rows.filter(func(e):
		if group_id != "" and String(e["group"]) != group_id:
			return false
		var hay := ("%s %s %s %s %s %s" % [e["title"], e["blurb"], e["where"], e["cost"], e["by"], group(String(e["group"])).get("title", "")]).to_lower()
		for w in words:
			if not hay.contains(w):
				return false
		return true)


# ── where, in a given QING ───────────────────────────────────────────────────────────────────────────────────────────

## What decides whether a row stands in `qing`, from what is known without building it: Sunny's Pub stands for the
## arcade in one QING, the fair and the tower follow its Development tier (-1 = unmeasured). A territory adds what it
## built (`stalls`, `rides`: ids; absent = not known).
static func facts_for(qing: String, tier: int, qing_name: String = "") -> Dictionary:
	var f := {"qing": qing.to_lower(), "name": qing_name, "pub": ArcadeFront.pub_for(qing) if qing != "" else false, "tier": tier}
	if qing != "" and tier >= 0:
		f["stalls"] = Funfair.stalls_for(FairSite.seed_of(qing.to_lower()), FairSite.fair_tier(tier))  # pure: as it builds
	return f


## Another QING where a row stands (WP 18.1): the first of `candidates` (facts, in the caller's order of preference:
## your own QINGs first, then the most developed) other than `here_qing` whose status is "here". {} = none known.
static func elsewhere(e: Dictionary, here_qing: String, candidates: Array) -> Dictionary:
	var hq := here_qing.to_lower()
	for f in candidates:
		if String(f.get("qing", "")) == "" or String(f["qing"]) == hq:
			continue
		if String(status(e, f)["state"]) == "here":
			return f
	return {}


## Why Go would take you to `f` for this row, in plain words: "Your QING Teh Sun · Settlement".
static func elsewhere_why(f: Dictionary) -> String:
	var nm := String(f.get("name", ""))
	if nm == "":
		nm = String(f["qing"]).left(10) + "…"
	var tier := int(f.get("tier", -1))
	var lvl := Development.tier_name(tier) if tier >= 0 else "—"
	return "%s%s · %s" % ["your QING " if bool(f.get("yours", false)) else "", nm, lvl]


## Where a row is in these facts: {state: "here" | "elsewhere" | "unknown", why, where}. Unknown never locks.
static func status(e: Dictionary, f: Dictionary) -> Dictionary:
	var where := String(e["where"])
	var door := String(e["door"])
	var pub := bool(f.get("pub", false))
	if door == "arcade":
		where = "%s · %s" % ["Sunny's Pub" if pub else "the arcade", where]
	var needs := String(e["needs"])
	var tier := int(f.get("tier", -1))
	var out := {"state": "here", "why": "", "where": where}
	if needs == "hall" and pub:
		return {"state": "elsewhere", "why": "Not in Sunny's Pub: it stands in every other QING's arcade.",
			"where": "the arcade · %s" % String(e["where"])}
	if needs.begins_with("fair:"):
		var want := int(needs.substr(5))
		if tier < 0:
			return {"state": "unknown", "why": "The fair opens with %s; this QING's development: —." % _fair_opens(want), "where": where}
		var ft := FairSite.fair_tier(tier)
		if ft < want:
			return {"state": "elsewhere", "why": "Opens with %s (this QING: %s)." % [_fair_opens(want), Development.tier_name(tier)], "where": where}
		var spot := String(e["spot"])
		if spot.begins_with("stall:") and f.get("stalls") is Array and not (f["stalls"] as Array).has(spot.substr(6)):
			if ft < 2 and String(f.get("qing", "")) != "" and Funfair.stalls_for(FairSite.seed_of(String(f["qing"])), 2).has(spot.substr(6)):
				return {"state": "elsewhere", "why": "Its stall opens with %s (this QING: %s)." % [_fair_opens(2), Development.tier_name(tier)], "where": where}
			return {"state": "elsewhere", "why": "This QING's midway has no stall for it: the stalls differ from QING to QING.", "where": where}
		if spot.begins_with("ride:") and f.get("rides") is Array and not (f["rides"] as Array).has(spot.substr(5)):
			return {"state": "elsewhere", "why": "This QING's fair has not built it.", "where": where}
	if needs == "tower":
		if tier < 0:
			return {"state": "unknown", "why": "The skyline tower stands from %s; this QING's development: —." % Development.tier_name(TOWER_TIER), "where": where}
		if tier < TOWER_TIER:
			return {"state": "elsewhere", "why": "The skyline tower stands from %s (this QING: %s)." % [Development.tier_name(TOWER_TIER), Development.tier_name(tier)], "where": where}
	return out


## "the Night Market (Settlement)": the fair level that brings it, and the Development tier that opens that level.
static func _fair_opens(fair_level: int) -> String:
	var t := 0
	while t < 5 and FairSite.fair_tier(t) < fair_level:
		t += 1
	return "the %s (%s)" % [FAIR_NAMES[clampi(fair_level, 0, 3)], Development.tier_name(t)]


# ── going there ──────────────────────────────────────────────────────────────────────────────────────────────────────

## How a Go gets there from here. `here`: {territory: bool (out in a territory), door: the place's door ("" when not
## in one), qing (the territory you are in, "" = none), target (where to warp when you are in none)}.
## → {step: "walk" | "door" | "inside" | "out" | "warp" | "none", qing, why}
static func route(e: Dictionary, here: Dictionary) -> Dictionary:
	var door := String(e["door"])
	var q := String(here.get("qing", "")).to_lower()
	if bool(here.get("territory", false)):
		return {"step": "door" if door != "" else "walk", "qing": q, "why": ""}
	var at := String(here.get("door", ""))
	if at != "" and q != "":
		if at == door:
			return {"step": "inside", "qing": q, "why": ""}
		return {"step": "out", "qing": q, "why": ""}
	var t := q if q != "" else String(here.get("target", "")).to_lower()
	if t == "":
		return {"step": "none", "qing": "", "why": "No QING to go to yet: connect a wallet, or pick one in the Field."}
	return {"step": "warp", "qing": t, "why": ""}


## A Go that continues in the next scene (after a door or a warp).
static func hold(qing: String, id: String, now_ms: int) -> void:
	pending = {"qing": qing.to_lower(), "id": id, "at": now_ms}


## The row a scene should walk to now, if a Go is waiting for it: a territory (door "") takes any row of its QING; a
## place takes the rows behind its own door. Taken once; a stale or foreign Go is dropped.
static func take(qing: String, door: String, now_ms: int) -> Dictionary:
	if pending.is_empty():
		return {}
	if String(pending["qing"]) != qing.to_lower() or now_ms - int(pending["at"]) > PENDING_MS:
		pending = {}
		return {}
	var e := find(String(pending["id"]))
	if e.is_empty():
		pending = {}
		return {}
	if door != "" and String(e["door"]) != door:
		return {}  # not this place's: left for the territory (out of this door) to take
	pending = {}
	return e


# ── walking round things ─────────────────────────────────────────────────────────────────────────────────────────────

const GRID_CELL := 0.25   ## m: the walk's grid inside a place
const GRID_MAX := 180     ## cells a side at most (a bigger room takes bigger cells)

## A walk from `from` to `to` (x, z) that keeps `clear` m off every obstacle: round ones {at: Vector2, r} and long ones
## {a, b: Vector2, r} (a capsule: a wall, a partition, a counter, a bench). A* over a grid of the room, the path pulled
## straight wherever the way is clear: the points to walk through, ending at `to`. An obstacle either end stands in
## is left out (you are at it, or it is what you walk up to). No way through: straight to `to`. Pure.
static func detour(from: Vector2, to: Vector2, obstacles: Array, clear: float = 0.45) -> Array:
	var obs: Array = []
	var lo := Vector2(minf(from.x, to.x), minf(from.y, to.y))
	var hi := Vector2(maxf(from.x, to.x), maxf(from.y, to.y))
	for o in obstacles:
		var a: Vector2 = o.get("a", o.get("at"))
		var b: Vector2 = o.get("b", o.get("at"))
		var r := float(o["r"]) + clear
		if _pt_seg(from, a, b) < r or _pt_seg(to, a, b) < r:
			continue
		obs.append([a, b, r])
		lo = Vector2(minf(lo.x, minf(a.x, b.x) - r), minf(lo.y, minf(a.y, b.y) - r))
		hi = Vector2(maxf(hi.x, maxf(a.x, b.x) + r), maxf(hi.y, maxf(a.y, b.y) + r))
	if obs.is_empty() or _clear_line(from, to, obs):
		return [to]
	lo -= Vector2.ONE * 1.5
	hi += Vector2.ONE * 1.5
	var cell := maxf(GRID_CELL, maxf(hi.x - lo.x, hi.y - lo.y) / float(GRID_MAX))
	var w := int(ceil((hi.x - lo.x) / cell)) + 1
	var h := int(ceil((hi.y - lo.y) / cell)) + 1
	var blocked := PackedByteArray()
	blocked.resize(w * h)
	for o in obs:  # rasterise each inflated capsule over its box
		var a: Vector2 = o[0]
		var b: Vector2 = o[1]
		var r: float = o[2]
		var x0 := clampi(int(floor((minf(a.x, b.x) - r - lo.x) / cell)), 0, w - 1)
		var x1 := clampi(int(ceil((maxf(a.x, b.x) + r - lo.x) / cell)), 0, w - 1)
		var y0 := clampi(int(floor((minf(a.y, b.y) - r - lo.y) / cell)), 0, h - 1)
		var y1 := clampi(int(ceil((maxf(a.y, b.y) + r - lo.y) / cell)), 0, h - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if _pt_seg(lo + Vector2(x, y) * cell, a, b) < r:
					blocked[y * w + x] = 1
	var cell_of := func(p: Vector2) -> Vector2i:
		return Vector2i(clampi(int(round((p.x - lo.x) / cell)), 0, w - 1), clampi(int(round((p.y - lo.y) / cell)), 0, h - 1))
	var s: Vector2i = cell_of.call(from)
	var g: Vector2i = cell_of.call(to)
	blocked[s.y * w + s.x] = 0
	blocked[g.y * w + g.x] = 0
	# A*, 8 neighbours, octile distance; no corner cutting past a blocked cell
	var gi := g.y * w + g.x
	var cost := PackedFloat32Array()
	cost.resize(w * h)
	cost.fill(INF)
	var came := PackedInt32Array()
	came.resize(w * h)
	came.fill(-1)
	var si := s.y * w + s.x
	cost[si] = 0.0
	var open: Array = []  # a binary heap of [f, cell]
	_heap_push(open, [_octile(s, g), si])
	var done := PackedByteArray()
	done.resize(w * h)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	var found := false
	while not open.is_empty():
		var cur: int = _heap_pop(open)[1]
		if done[cur] == 1:
			continue
		done[cur] = 1
		if cur == gi:
			found = true
			break
		var cx := cur % w
		var cy := cur / w
		for d: Vector2i in dirs:
			var nx := cx + d.x
			var ny := cy + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni := ny * w + nx
			if blocked[ni] == 1 or done[ni] == 1:
				continue
			if d.x != 0 and d.y != 0 and (blocked[cy * w + nx] == 1 or blocked[ny * w + cx] == 1):
				continue
			var nc := cost[cur] + (1.41421 if d.x != 0 and d.y != 0 else 1.0)
			if nc < cost[ni]:
				cost[ni] = nc
				came[ni] = cur
				_heap_push(open, [nc + _octile(Vector2i(nx, ny), g), ni])
	if not found:
		return [to]
	var cells: Array = []
	var at := gi
	while at != -1:
		cells.push_front(lo + Vector2(at % w, at / w) * cell)
		at = came[at]
	cells[0] = from
	cells[cells.size() - 1] = to
	# Pull it straight: from each point, the farthest point still in a clear line.
	var out: Array = []
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _clear_line(cells[i], cells[j], obs):
			j -= 1
		out.append(cells[j])
		i = j
	return out


static func _heap_push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) / 2
		if heap[up][0] <= item[0]:
			break
		heap[i] = heap[up]
		i = up
	heap[i] = item


static func _heap_pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	var i := 0
	var n := heap.size()
	while true:
		var c := i * 2 + 1
		if c >= n:
			break
		if c + 1 < n and heap[c + 1][0] < heap[c][0]:
			c += 1
		if last[0] <= heap[c][0]:
			break
		heap[i] = heap[c]
		i = c
	heap[i] = last
	return top


static func _octile(a: Vector2i, b: Vector2i) -> float:
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	return float(maxi(dx, dy)) + 0.41421 * float(mini(dx, dy))


## Does the straight line p–q keep clear of every inflated obstacle?
static func _clear_line(p: Vector2, q: Vector2, obs: Array) -> bool:
	for o in obs:
		if _seg_seg(p, q, o[0], o[1]).x < float(o[2]):
			return false
	return true


## Distance from point `p` to segment a–b.
static func _pt_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## (distance between segments p–q and a–b, where along p–q (0..1) they come closest).
static func _seg_seg(p: Vector2, q: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var r := q - p
	var s := b - a
	var den := r.cross(s)
	if absf(den) > 1e-9:
		var t := (a - p).cross(s) / den
		var u := (a - p).cross(r) / den
		if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
			return Vector2(0.0, t)  # they cross
	var best := Vector2(INF, 0.0)
	for e: Vector2 in [a, b]:  # an end of a–b against p–q
		var t2 := clampf((e - p).dot(r) / maxf(r.length_squared(), 1e-9), 0.0, 1.0)
		var d := e.distance_to(p + r * t2)
		if d < best.x:
			best = Vector2(d, t2)
	for k in 2:  # an end of p–q against a–b
		var d2 := _pt_seg(p if k == 0 else q, a, b)
		if d2 < best.x:
			best = Vector2(d2, float(k))
	return best
