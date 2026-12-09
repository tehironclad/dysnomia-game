class_name NothingPlan
extends RefCounted
## The Nothing (WP 12.16): the beginning levels as a place, for a wallet that checks out as new (connected, read, and
## the beginning not done: Levels.is_new). You arrive as a mote of light in black nothing; each step is a lit thing out
## in the dark, and only the next one glows. Walk to it and Use it, or type the step (T opens the line): both sign the
## same call (OnboardingPanel.tx_for; simulate → sign → receipt → re-read). The world changes only when the chain says a
## step is done (Levels.facts_now): an ember catches, the forge makes your LAU and your body forms from it (your LAU's
## teddy bear, TeddyBear), a floor appears under you, CHO's ring locks, the egg hatches your larva, the heart beats and
## the sky fills, and the gates open on the territories. Maria's own wizard has the same steps ("Deploy LAU via Factory",
## "Enter CHO", "Start YUE Contract", "Activate Play & Mint YUE"); her lore says "Enter the Void. Get a Soul."; her books
## want items "minted in-game via interactive prompts" (ZMachine-style verbs). The place, its words and its verbs are ours.
## Pure: no nodes, no chain.

## Each step's station: where it stands (x, z), its name, its verb (typed), what Use does, and its lines.
const STATIONS := [
	{"id": "gas", "at": Vector2(0.0, -8.0), "name": "AN EMBER", "verb": "CHECK",
		"use": "feel for warmth (your PLS)",
		"line": "Every step here is a transaction, and each burns a little PLS. When your wallet has some, the ember catches."},
	{"id": "forge", "at": Vector2(2.5, -18.0), "name": "THE FORGE", "verb": "FORGE <name> <SYMBOL>",
		"use": "forge your LAU: pick its name and symbol",
		"line": "The forge makes your LAU: a contract of your own, with a Soul, a name and a symbol (its ticker). Your body grows from it."},
	{"id": "name", "at": Vector2(-2.5, -28.0), "name": "THE NAME STONE", "verb": "NAME <name>",
		"use": "carve your name",
		"line": "Up to 12 bytes: a letter is 1, an emoji 4. CHO reads your name when you bind, so carve it first. Names are not unique: your LAU is what makes you you."},
	{"id": "bind", "at": Vector2(-9.0, -31.0), "name": "CHO'S RING", "verb": "BIND",
		"use": "bind your LAU to your wallet",
		"line": "Tell CHO this LAU is yours, so every contract can find it from your wallet. It reads your name, so the stone comes first."},
	{"id": "wake", "at": Vector2(0.0, -38.0), "name": "SEI'S EGG", "verb": "WAKE",
		"use": "wake your YUE",
		"line": "Your YUE keeps your bars at every territory. Something hatches with it."},
	{"id": "play", "at": Vector2(2.5, -48.0), "name": "CHOA'S HEART", "verb": "PLAY",
		"use": "play: your first YUE",
		"line": "Play once and your first YUE is minted: your moves stop being refused."},
	{"id": "affection", "at": Vector2(9.0, -51.0), "name": "THE Ⓐ WELL", "verb": "SWAP",
		"use": "swap PLS for AFFECTION (optional)",
		"line": "Ⓐ is what you give: a round, a tip, a gift. Every play here is minted instead: your call adds Ⓐ to AFFECTION."},
	{"id": "join", "at": Vector2(0.0, -62.0), "name": "THE GATES", "verb": "SU <number>",
		"use": "make your first Su at a territory",
		"line": "Pick a territory and make your first Su at it: a bar there, your tower on its skyline. Then every territory opens."},
]
const SPAWN := Vector3(0.0, 0.1, 4.0)
const REACH := 2.8
const GATES := 6
const GATE_R := 7.0

const HELP := [
	"Walk to the light and press Use, or type what you want to do:",
	"  CHECK · FORGE <name> <SYMBOL> · BIND · NAME <name> · WAKE · PLAY · SWAP · SU <number>",
	"  LOOK (where am I) · NEXT (what now) · LEVELS (the list) · HELP · LEAVE (the front door)",
]


static func station(id: String) -> Dictionary:
	for s in STATIONS:
		if s["id"] == id:
			return s
	return {}


## Pure: the step the beginning asks for now (Levels' ladder): an id, "open" (all done), "checking" (not read), or "".
static func current(facts: Dictionary) -> String:
	if Levels.unlocked(facts) == true:
		return "open"
	for L in Levels.ladder(facts):
		if L["state"] == "current":
			return String(L["id"])
	for L in Levels.ladder(facts):
		if L["state"] == "unknown":
			return "checking"
	return ""


## Pure: how each station shows: "done", "current", "optional" (lit beside the path), "dark" (not yet), "unknown".
static func light(id: String, facts: Dictionary) -> String:
	var v = facts.get(id)
	if v == true:
		return "done"
	if v == null and facts.get("connect") == true:
		return "unknown"
	var cur := current(facts)
	if id == cur:
		return "current"
	var opt := id in ["name", "affection"]
	if opt:
		# An optional stone lights once the step before it is done (name after bind, Ⓐ after the ember).
		return "optional" if facts.get("bind" if id == "name" else "gas") == true else "dark"
	return "dark"


## Pure: what the world shows, from the chain's facts only.
static func world(facts: Dictionary) -> Dictionary:
	return {
		"ember": facts.get("gas") == true,
		"body": facts.get("forge") == true,   # your LAU exists: your bear grows (once its curve is read)
		"floor": facts.get("forge") == true,  # entering the Void: somewhere to stand
		"ring": facts.get("bind") == true,
		"named": facts.get("name") == true,
		"hatched": facts.get("wake") == true,
		"sky": facts.get("play") == true,
		"well": facts.get("affection") == true,
		"gates": facts.get("play") == true or facts.get("join") == true,
		"open": Levels.unlocked(facts) == true,
	}


## Pure: the line to say when a step becomes the current one (plain words first, the verb after).
static func narration(id: String) -> String:
	match id:
		"checking":
			return "Checking who you are on chain… (—)"
		"open":
			return "The qingdom is open. Walk through a gate, or LEAVE for the front door."
		"":
			return "Nothing. Not yet."
	var s := station(id)
	if s.is_empty():
		return ""
	return "%s  Walk to %s and press Use, or type %s." % [s["line"], String(s["name"]).to_lower(), s["verb"]]


## Pure: a typed line → {verb, args} (verb "" for an empty line, "?" for one we don't know). Verbs are case-free; a name
## and a symbol keep their case.
static func parse(text: String) -> Dictionary:
	var words := text.strip_edges().split(" ", false)
	if words.is_empty():
		return {"verb": "", "args": []}
	var v := String(words[0]).to_lower()
	var args: Array = Array(words.slice(1))
	match v:
		"help", "?", "h":
			return {"verb": "help", "args": []}
		"look", "l", "where":
			return {"verb": "look", "args": []}
		"next", "now", "what":
			return {"verb": "next", "args": []}
		"levels", "list", "steps":
			return {"verb": "levels", "args": []}
		"check", "gas", "pls", "warmth", "feel":
			return {"verb": "gas", "args": []}
		"forge", "new", "create":
			return {"verb": "forge", "args": args}
		"bind", "enter", "cho":
			return {"verb": "bind", "args": []}
		"name", "carve", "username":
			return {"verb": "name", "args": args}
		"wake", "start", "sei", "yue":
			return {"verb": "wake", "args": []}
		"play", "choa", "beat", "heart":
			return {"verb": "play", "args": []}
		"swap", "affection", "well", "buy":
			return {"verb": "affection", "args": []}
		"su", "join", "gate", "go":
			return {"verb": "join", "args": args}
		"leave", "quit", "exit", "back":
			return {"verb": "leave", "args": []}
	return {"verb": "?", "args": args, "word": v}


## Pure: FORGE's name and symbol from its words ("FORGE Mote MOTE"; one word: the symbol is its first four letters).
static func forge_args(args: Array) -> Array:
	if args.is_empty():
		return ["", ""]
	var nm := String(args[0])
	var sym := String(args[1]) if args.size() > 1 else nm.left(4).to_upper()  # derived: a ticker; typed: kept as typed
	return [nm.left(LauText.NAME_MAX), sym.left(LauText.SYMBOL_MAX)]


## Pure: where gate i of n stands (an arc ahead of THE GATES' marker).
static func gate_at(i: int, n: int) -> Vector2:
	var c: Vector2 = station("join")["at"]
	var a := deg_to_rad(lerpf(-60.0, 60.0, 0.5 if n <= 1 else float(i) / float(n - 1)))
	return c + Vector2(sin(a), -cos(a)) * GATE_R


## Tools' previews (--nothing=<step>): facts for a new wallet that has done every required step before `upto`.
static func preview_facts(upto: String) -> Dictionary:
	var f := {"connect": true}
	var before := true
	for L in Levels.LEVELS:
		var id := String(L["id"])
		if id == "connect":
			continue
		if id == upto:
			before = false
		f[id] = before
	if upto == "open":
		for L in Levels.LEVELS:
			f[String(L["id"])] = true
	return f
