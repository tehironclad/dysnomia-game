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
]


## The original games, then every Folklore cartridge in the manifest (games before sprites).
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
	for e in games():
		if e["id"] == id:
			return e
	return {}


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
