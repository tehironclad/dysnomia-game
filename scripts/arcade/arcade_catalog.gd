class_name ArcadeCatalog
extends RefCounted
## Everything an arcade cabinet can run.
##
## Each entry: {id, title, blurb, script, kind: "game" | "cartridge", playable, [cart, cart_type], [world]}.
##   - world: the ArcadeWorld you dive into (scripts/arcade/dive/); without one the dive shows the
##     cabinet's own screen full-size in a CRT bezel (every cartridge).
##   - kind "game": `load(script).new()` is a ready ArcadeGame.
##   - kind "cartridge": script is folklore_cart.gd; the cabinet MUST call `load_cart(cart)` on the
##     new node before `start(seed)` / `attract()`. Sprite cartridges (cart_type "sprite") are art
##     pieces for attract mode only (`playable: false`); game cartridges are playable.
## Cartridge titles and themes come from assets/arcade/cartridges/manifest.json.

const CART_DIR := "res://assets/arcade/cartridges/"
const CART_SCRIPT := "res://scripts/arcade/folklore_cart.gd"
## manifest.json is the author's cartridges, copied unchanged; ours.json is the game's own
## (tools/carts/build_carts.js), kept apart so hers stay exactly as she made them.
const MANIFESTS := ["manifest.json", "ours.json"]

const GAMES := [
	{
		"id": "entropy_drift", "title": "Entropy Drift",
		"blurb": "Steer the probe, grab gold Fornax motes, dodge shards. Fire: pulse.",
		"script": "res://scripts/arcade/entropy_drift.gd",
		"world": "res://scripts/arcade/dive/entropy_drift_world.gd",
	},
	{
		"id": "void_lanes", "title": "Void Lanes",
		"blurb": "Catch true chat lines; dodge or flag the imposters. Fire: flag.",
		"script": "res://scripts/arcade/void_lanes.gd",
		"world": "res://scripts/arcade/dive/void_lanes_world.gd",
	},
	{
		"id": "bar_raiser", "title": "Bar Raiser",
		"blurb": "Hold fire to grow the Hypobar; release on the gold Epibar mark.",
		"script": "res://scripts/arcade/bar_raiser.gd",
		"world": "res://scripts/arcade/dive/bar_raiser_world.gd",
	},
	{
		"id": "motzkin_sieve", "title": "Motzkin Sieve",
		"blurb": "Shoot composites into prime shards; let primes through. Fire: bolt.",
		"script": "res://scripts/arcade/motzkin_sieve.gd",
		"world": "res://scripts/arcade/dive/motzkin_sieve_world.gd",
	},
	{
		"id": "qing_orbit", "title": "Qing Orbit",
		"blurb": "Ride the QING's rings for Ⓐ; dodge Void rifts. Fire: Hong dash.",
		"script": "res://scripts/arcade/qing_orbit.gd",
		"world": "res://scripts/arcade/dive/qing_orbit_world.gd",
	},
	{
		"id": "yue_courier", "title": "YUE Courier",
		"blurb": "Carry YUE pad to pad before time runs out; dodge Void wisps. Fire: Hong pulse.",
		"script": "res://scripts/arcade/yue_courier.gd",
		"world": "res://scripts/arcade/dive/yue_courier_world.gd",
	},
	{
		"id": "pact_forge", "title": "Pact Forge",
		"blurb": "Forge base^signal mod P bit by bit. Up: square · Fire: square × base.",
		"script": "res://scripts/arcade/pact_forge.gd",
		"world": "res://scripts/arcade/dive/pact_forge_world.gd",
	},
	{
		"id": "folklore_duel", "title": "Folklore Duel",
		"blurb": "NoNukes partners as folklore cards. Pick a stat, beat the Folklore. Game stats, not chain data.",
		"script": "res://scripts/arcade/folklore_duel.gd",
		"world": "res://scripts/arcade/dive/folklore_duel_world.gd",
	},
	{
		"id": "bars_duel", "title": "Bars Duel",
		"blurb": "Your bars are your deck. RAVEN or EAGLE, beat Dysnomia.",
		"script": "res://scripts/arcade/bars_duel.gd",
		"world": "res://scripts/arcade/dive/folklore_duel_world.gd",
	},
	{
		"id": "atlas_duel", "title": "ATLAS Duel",
		"blurb": "Her 5,790 FET cards. Pick EDO, YI or REC, beat the ATLAS.",
		"script": "res://scripts/arcade/atlas_duel.gd",
		"world": "res://scripts/arcade/dive/folklore_duel_world.gd",
	},
	{
		"id": "ssang", "title": "Ssang",
		"blurb": "Her Joseon steam poem: jet the Turtle through the nozzle, open the Zorse's trap. Spill nothing.",
		"script": "res://scripts/arcade/ssang.gd",
		"world": "res://scripts/arcade/dive/ssang_world.gd",
	},
	{
		"id": "ssang_two", "title": "Ssang for two",
		"blurb": "Two at one keyboard: one jets the Turtle (D), one keeps the Zorse's trap (A). Swap seats; the most points wins.",
		"script": "res://scripts/arcade/ssang_two.gd",
		"world": "res://scripts/arcade/dive/ssang_world.gd",
	},
]


## The site's catalogue (WP 12.5): Maria's ported apps that live on enterdysnomia.com/arcade. They are big browser
## programs (and some are ports of existing titles), so the arcade stands each in a cabinet with the site's own cover
## on its screen, and Use opens the site's page in the player's browser (the constant site, never a server's link).
## Free; nothing on chain. Ssang and the NoNukes deck (Folklore Duel) and her cartridges run here natively.
const SITE_BASE := "https://enterdysnomia.com"
const SITE := [
	{"id": "site_star_castle", "title": "Star Castle", "path": "/apps/star-castle.html", "cover": "star-castle.webp",
		"blurb": "Her port of the 1980 vector shooter on an emulated XY monitor: break the rings, hit the core."},
	{"id": "site_gauntlet", "title": "Gauntlet", "path": "/apps/gauntlet.html", "cover": "gauntlet.webp",
		"blurb": "Her port of the 1985 dungeon crawl on a vector CRT: fight, find keys, keep your health up."},
	{"id": "site_hardball", "title": "Hardball Stadium", "path": "/apps/hardball.html", "cover": "hardball.webp",
		"blurb": "Commodore 64 style baseball played by command: pitch, bat and field."},
	{"id": "site_teddy", "title": "Teddy Bear Tournament", "path": "/games/teddy_bear_tournament_3d.html", "cover": "teddy-tournament.webp",
		"blurb": "Teddy bears fight through a 3D bracket: an early build, as it is in her repo."},
	{"id": "site_quaternion", "title": "Quaternion Spaceflight", "path": "/apps/quaternion-fighter.html", "cover": "quaternion-fighter.webp",
		"blurb": "Six-degrees-of-freedom flight with quaternion rotation, an autopilot and live telemetry."},
	{"id": "site_bear_space", "title": "Bear Space Flight", "path": "/apps/bear-space.html", "cover": "bear-space.webp",
		"blurb": "Pilot a teddy bear through a Hamiltonian orbital sandbox."},
]
## Her studios (2026-12-05): the rest of her ported apps on the site's arcade page, the sound and the art: toys and
## tools more than games. Same rule: the site's cover on the screen, Use opens the site's page. None reads the chain.
const STUDIO := [
	{"id": "site_react_synth", "title": "React Sequencer", "path": "/apps/reaction-synthesizer.html", "cover": "reaction-synthesizer.webp",
		"blurb": "A five-voice binaural sequencer: Judge Bear and the jury vote in sound."},
	{"id": "site_crabs", "title": "Overture to Crabs", "path": "/apps/crabs-overture.html", "cover": "crabs-overture.webp",
		"blurb": "A 22-EDO microtonal bass and paradiddle suite, six and a half minutes."},
	{"id": "site_acoustic", "title": "Acoustic Phased Array", "path": "/apps/acoustic-array.html", "cover": "acoustic-array.webp",
		"blurb": "NPN and PNP columns conducting: beam steering by ear."},
	{"id": "site_growl", "title": "Growl Teacher", "path": "/apps/growl-teacher.html", "cover": "growl-teacher.webp",
		"blurb": "Nine growl lessons for a teddy bear: shape the synth until it matches."},
	{"id": "site_sprite", "title": "Sprite Editor", "path": "/apps/sprite-editor.html", "cover": "sprite-editor.webp",
		"blurb": "Paint a 64×64 one-bit sprite and export it as 6502 bytes for a cartridge."},
	{"id": "site_c64_sprite", "title": "C64 Sprite Studio", "path": "/apps/c64-sprite.html", "cover": "c64-sprite.webp",
		"blurb": "A virtual VIC-II: Commodore 64 sprites, drawn the old way."},
	{"id": "site_super8", "title": "Tiger Super8", "path": "/apps/tiger-super8.html", "cover": "tiger-super8.webp",
		"blurb": "A planar mesh editor: warp brush, mirror symmetry, USDA export."},
	{"id": "site_biorhythm", "title": "Biorhythms", "path": "/apps/biorhythm.html", "cover": "biorhythm.webp",  # spine §6: no third-party names in the game's text
		"blurb": "Physical, emotional and intellectual cycles with her Auncient VM's integer sines."},
]
const SITE_COVERS := "res://assets/arcade/site/"


## The site cabinets: {id, title, blurb, kind "site", url, cover (res path), playable false}.
static func site() -> Array:
	return _site_rows(SITE)


## Her studios as cabinets, the same shape as site().
static func studio() -> Array:
	return _site_rows(STUDIO)


static func _site_rows(rows: Array) -> Array:
	var out: Array = []
	for e in rows:
		var d: Dictionary = e.duplicate()
		d["kind"] = "site"
		d["url"] = SITE_BASE + String(e["path"])
		d["cover"] = SITE_COVERS + String(e["cover"])
		d["playable"] = false
		out.append(d)
	return out


## Her eight TAXON basins (WP 12.8, BasinGame): cabinets of their own on the arcade's front wall, left of the door.
## No 3-D world: they dive into the cabinet's screen. All eight, in her order.
const BASINS := [
	{"id": "basin_wason", "title": "Basin 0 · Memory", "basin": 0,
		"blurb": "Her Wason selection: turn only the cards that could break the rule.",
		"script": "res://scripts/arcade/basins/basin_wason.gd"},
	{"id": "basin_linda", "title": "Basin 1 · Decision", "basin": 1,
		"blurb": "Her Linda: pick the more probable claim; A and B is never likelier than A.",
		"script": "res://scripts/arcade/basins/basin_linda.gd"},
	{"id": "basin_frame", "title": "Basin 2 · Perception", "basin": 2,
		"blurb": "Her framing: kept or lost, a count or a share; same fact or different?",
		"script": "res://scripts/arcade/basins/basin_frame.gd"},
	{"id": "basin_iowa", "title": "Basin 3 · Intention", "basin": 3,
		"blurb": "Her Iowa gambling: four decks, sixty draws; learn which pay over time.",
		"script": "res://scripts/arcade/basins/basin_iowa.gd"},
	{"id": "basin_stroop", "title": "Basin 4 · Action", "basin": 4,
		"blurb": "Her Stroop: answer the ink's colour, not the word, by its bank's direction.",
		"script": "res://scripts/arcade/basins/basin_stroop.gd"},
	{"id": "basin_rotate", "title": "Basin 5 · Reflex", "basin": 5,
		"blurb": "Her mental rotation: is the shape turned, or mirrored?",
		"script": "res://scripts/arcade/basins/basin_rotate.gd"},
	{"id": "basin_hanoi", "title": "Basin 6 · Equilibrium", "basin": 6,
		"blurb": "Her Tower of Hanoi: move the stack to the right rod, never a bigger disc on a smaller.",
		"script": "res://scripts/arcade/basins/basin_hanoi.gd"},
	{"id": "basin_pact", "title": "Basin 7 · Seal", "basin": 7,
		"blurb": "Her Prisoner's Dilemma: opt in or out against six automata; both in pays 3 each.",
		"script": "res://scripts/arcade/basins/basin_pact.gd"},
]


static func basins() -> Array:
	var out: Array = []
	for b in BASINS:
		var e: Dictionary = b.duplicate()
		e["kind"] = "basin"
		e["playable"] = true
		out.append(e)
	return out


## The original games, then every Folklore cartridge in the manifest (games before sprites). Her basins are apart
## (basins()): the arcade stands them on its front wall.
static func games() -> Array:
	var out: Array = []
	for g in GAMES:
		var e: Dictionary = g.duplicate()
		e["kind"] = "game"
		e["playable"] = true
		out.append(e)
	var carts := cartridges()
	for want in ["game", "sprite"]:
		for c in carts:
			if c["cart_type"] == want:
				out.append(c)
	return out


## Only the entries a paid credit can start.
static func playable() -> Array:
	return games().filter(func(e): return e["playable"])


static func find(id: String) -> Dictionary:
	for e in games() + basins():
		if e["id"] == id:
			return e
	return {}


# ── boxes: similar games behind one marquee, picked in the dive's menu (2026-12-05, the player's idea) ──────────────

## The game boxes: which originals stand together. Ours.
const GAME_BOXES := [
	{"id": "box_runners", "title": "Void Runners", "blurb": "Steer, catch and dodge: four games of flight through the Void.",
		"ids": ["entropy_drift", "void_lanes", "qing_orbit", "yue_courier"]},
	{"id": "box_numbers", "title": "Number Games", "blurb": "Bars, primes and pacts: three games of her numbers.",
		"ids": ["bar_raiser", "motzkin_sieve", "pact_forge"]},
	{"id": "box_cards", "title": "Card Duels", "blurb": "Pick a figure, beat the house: your own bars, the NoNukes folklore deck or her FET ATLAS.",
		"ids": ["bars_duel", "folklore_duel", "atlas_duel"]},
	{"id": "box_ssang", "title": "Ssang", "blurb": "Her Joseon steam poem: jet the Turtle, open the Zorse's trap. Alone, or two at one keyboard.",
		"ids": ["ssang", "ssang_two"]},
]
## Games that keep a cabinet of their own (WP 23.3: Ssang's became a box, alone or for two).
const SINGLES := []


## A box entry: {id, kind "box", title, blurb, games: [entries]} (games in the given order; ids not found are skipped).
static func make_box(id: String, title: String, blurb: String, entries: Array) -> Dictionary:
	return {"id": id, "kind": "box", "title": title, "blurb": blurb, "games": entries, "playable": true}


static func game_boxes() -> Array:
	var by_id := {}
	for e in games():
		by_id[e["id"]] = e
	var out: Array = []
	for b in GAME_BOXES:
		var es: Array = []
		for id in b["ids"]:
			if by_id.has(id):
				es.append(by_id[id])
		if not es.is_empty():
			out.append(make_box(b["id"], b["title"], b["blurb"], es))
	return out


## What the arcade hall stands: the game boxes, the singles, her cartridges, her basins, the site's games, her studios.
## Every catalogue entry in exactly one cabinet.
static func hall() -> Array:
	var out := game_boxes()
	for id in SINGLES:
		var e := find(id)
		if not e.is_empty():
			out.append(e)
	var carts := games().filter(func(e): return e["kind"] == "cartridge")
	if not carts.is_empty():
		out.append(make_box("box_carts", "Folklore 6502", "Her cartridges on the Folklore CPU: the games take credits, the art plays free.", carts))
	out.append(make_box("box_basins", "Her Eight Basins", "Memory · Decision · Perception · Intention · Action · Reflex · Equilibrium · Seal: her TAXON experiments.", basins()))
	out.append(make_box("box_site", "On the Site", "Her ported games on enterdysnomia.com: pick one, it opens in your browser. Free.", site()))
	out.append(make_box("box_studio", "Her Studios", "Her sound, art and tools on enterdysnomia.com: pick one, it opens in your browser. Free.", studio()))
	return out


## What the pub stands: the game boxes and the singles (the paid games only).
static func pub() -> Array:
	var out := game_boxes()
	for id in SINGLES:
		var e := find(id)
		if not e.is_empty():
			out.append(e)
	return out


## The games behind an entry: a box's, or the entry itself.
static func games_of(e: Dictionary) -> Array:
	return e.get("games", []) if e.get("kind", "") == "box" else [e]


## Cartridge entries from the manifests (empty if they can't be read).
static func cartridges() -> Array:
	var out: Array = []
	var all: Array = []
	for name in MANIFESTS:
		var f := FileAccess.open(CART_DIR + name, FileAccess.READ)
		if f == null:
			continue
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary and j.get("cartridges") is Array:
			all.append_array(j["cartridges"])
	for c in all:
		if not (c is Dictionary) or not c.has("file"):
			continue
		var cart_type := String(c.get("type", "sprite"))
		out.append({
			"id": "cart_" + String(c.get("id", "")).replace("-", "_"),
			"title": String(c.get("title", c["file"])),
			"blurb": String(c.get("theme", "")),
			"script": CART_SCRIPT,
			"kind": "cartridge",
			"cart": CART_DIR + String(c["file"]),
			"cart_type": cart_type,
			"playable": cart_type == "game",
		})
	return out
