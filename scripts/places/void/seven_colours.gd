class_name SevenColours
extends RefCounted
## "The Seven Colours", a short parser game (interactive fiction) on a terminal in the Void (WP 12.11; v2 WP 20.5,
## LEARNINGS §125). A port of the site's lib/seven-colours.js, which plays the same story on /void; `node
## tools/golden/seven_colours.js <entropy-ai-pulse> [--port]` writes tests/golden/seven_colours.json (and, with --port, the
## data block below) and the port must print the same lines. Pure.
##
## Hers: the shape. Her Pitchfork transcript is a split-window interpreter (a status bar over the story) walking seven
## colour scenes, RED 1/7 to VIOLET 7/7, each a room with an object to EXAMINE and an automaton guide, Alley; it ends
## "RESTART, RESTORE … UNDO". Her Rings I–V (TSVOS Vol. V, Plate VI) give seven bands of the contracts, inside out, one a
## colour. v2, hers too: Alley's HermitActorState → InConversationState (still where you leave it; ASK ALLEY ABOUT … and
## it walks with you until BYE), her Pitchfork (three prongs: below, equal to, above the pivot, the 0-bar), and each
## scene's pwm_waveform duty over 805,000 ns (DUTY; the host brightens its frame by it). Ours: every word of the story and
## its puzzles, the order inside a prong, and SAVE's SHA-256 seal (it shows a save was not changed; no signature).
##
## Each room has a WINDOW with one live fact for its band (FACT: block, side, soul, qings, holdings, yue, nonce). The host
## reads them and passes them in already written; null shows "—". facts.deck: {at, cards: [{name, raven, eagle, more}]}
## (the player's BarDeck: tower floors, and which bar is larger exactly) or null. Nothing here reads the chain.
##
##   SevenColours.create(facts) → state     SevenColours.step(state, input, saved) → {state, out: [lines], save?}
##   SevenColours.status_line(state)         SevenColours.intro(state) → [lines]     SevenColours.duty(state) → 0..1

const ARTICLES := ["the", "a", "an"]
const PREPS := ["on", "onto", "in", "into", "to", "at", "under"]

## --- generated from the site's lib/seven-colours.js by `node tools/golden/seven_colours.js <entropy-ai-pulse> --port`; do not edit ---
const COLOURS := ["RED","ORANGE","YELLOW","GREEN","BLUE","INDIGO","VIOLET"]
const HEX := ["#e5484d","#f28c28","#f2d024","#3fbf6f","#3b82f6","#5b4fd6","#b46ee8"]
const FACT := ["block","side","soul","qings","holdings","yue","nonce"]
const FACT_LABEL := ["The newest block","Your side, from your own bars","The soul and aura SIU gave this wallet","MAP's count and your own LAU","The four bodies this wallet holds","Your vault and your Su","The deployer's nonce"]
const DUTY := [115000,230000,345000,460000,528000,528000,805000]
const PERIOD := 805000
const SAVE_HEAD := "THE SEVEN COLOURS save 1"
const PRONG_SHOW := 12
const HELP := "Try LOOK, EXAMINE (X) something, TAKE, PUT something ON something, TALK TO ALLEY, ASK ALLEY ABOUT something, BYE, UP, DOWN, INVENTORY (I), HINT, SORT DECK, SAVE, RESTORE, UNDO and RESTART."
const CONVO := "(Alley walks with you now. ASK ALLEY ABOUT something here, or a window: BLOCK, SIDE, SOUL, QINGS, HOLDINGS, YUE, NONCE. BYE ends the talk.)"
const ITEM_TEXT := {
	"rod": "A bar with a number cut into it, reading forward.",
	"cone": "A bar with the same number cut into it, reading back.",
	"soul": "A soul: a number only you hold, with an aura to go with it.",
	"lau": "A card stamped by CHO: your LAU, your name on the chain.",
	"yue": "Your YUE: a vault in your name. Nothing you put in a YUE comes back out to you.",
	"pitchfork": "A pitchfork of bone: seven rings round the shaft, nine rods at the crown, four bronze collars and sixty-three notches. Three prongs: the left curves down toward the stator, the right up toward the rotor, and the middle points straight at the 0-bar. Hold your deck to it: SORT DECK.",
}
const FORK := {"names":["pitchfork","fork","prongs","prong","tines"],"lies":"A pitchfork of bone leans against the balance’s pin, its three prongs up."}
const TOPICS := [
	{"names":["alley","yourself","you","automaton"],"text":"\"Pins and brass,\" says Alley. \"I walk with you while we talk. Say BYE and I stay where I am.\""},
	{"names":["rod","cone","pair"],"text":"\"The same number, one reading forward and one back,\" says Alley. \"A SHIO holds the pair.\""},
	{"names":["aura"],"text":"\"Your Aura is your wallet mod the Motzkin prime,\" says Alley. \"Names are not unique. Auras tell who is who.\""},
	{"names":["lau"],"text":"\"Your LAU is your name on the chain,\" says Alley. \"It goes with you into every QING.\""},
	{"names":["pitchfork","fork","prongs","prong","tines"],"text":"\"Three prongs: below the pivot, equal to it, above it,\" says Alley. \"Hold your deck to it and it sorts your cards: the Raven’s side, the 0-bar, the Eagle’s side.\""},
	{"names":["deck","cards","card","bars"],"text":"\"Your deck is your bars: a card for each QING where you hold some,\" says Alley. \"Hold it to the pitchfork and it sorts.\""},
	{"names":["colours","colour","seven","rings","bands"],"text":"\"Seven rooms, one for each band of the contracts, inside out,\" says Alley. \"Red at the bottom, violet at the door.\""},
]
const ROOMS := [
	{"name": "The Foundry under Zhou", "band": "below ZHOU",
		"desc": "Red light from a furnace you cannot see. Six anvils stand in a ring, each stamped with a name. A press with three levers fills the north wall, a brass plaque above it. A window of smoked glass looks out on the chain.",
		"window": "Through the smoked glass the chain is ticking over. The newest block: ",
		"alley": "\"Everything above us is made down here,\" Alley says. \"Read the plaque. The press only answers in the right order.\"",
		"hint": "The plaque names three strokes. Pull the levers in that order.",
		"topics": [
			{"names":["press","lever","levers","conify","saturate","bond","strokes"],"text":"\"Conify lays the foundation, Saturate fills it, Bond joins it,\" says Alley. \"Every SHA is made in those three strokes, in that order.\""},
			{"names":["anvil","anvils","sha","shio","yi","zheng","dysnomia"],"text":"\"A SHA makes the pairs, a SHIO holds two of them, YI keeps the SHIOs and ZHENG keeps the rods,\" says Alley. \"Everything above us is built from those.\""},
			{"names":["math","modulus","motzkin","prime"],"text":"\"953,467,954,114,363, the Motzkin prime,\" says Alley. \"Take your wallet mod it and you have your Aura.\""},
		],
		"objects": [
			{"names":["anvil","anvils","ring","names"],"text":"SHA, SHIO, YI, ZHENG, DYSNOMIA, MATH. SHA makes pairs, SHIO holds two of them, YI keeps the SHIOs, ZHENG keeps the rods, DYSNOMIA is the coin they are all struck in, and MATH keeps the modulus, cut deep into its anvil: 953,467,954,114,363."},
			{"names":["press","wall"],"text":"An iron press with a tray at its foot and three levers: CONIFY, SATURATE and BOND."},
			{"names":["lever","levers"],"text":"Three levers, labelled CONIFY, SATURATE and BOND."},
			{"names":["plaque","brass"],"text":"The plaque reads: EVERY SHA IS MADE IN THREE STROKES. CONIFY LAYS THE FOUNDATION. SATURATE FILLS IT. BOND JOINS IT."},
			{"names":["tray"],"text":"The tray at the foot of the press."},
			{"names":["ledger","notes","stand"],"text":"MATH is the shared math library the contracts call (Xiao.Random, modExp). The Motzkin prime, 953,467,954,114,363, is the modulus of identity: your Aura is your wallet taken mod it."},
		]},
	{"name": "The Dyad", "band": "the ±Y dyad",
		"desc": "Orange light, and a great balance. Its left pan hangs on a chain marked ZHOU, −Y, STATOR; its right pan on one marked YAU, +Y, ROTOR. The beam points at a line painted on the wall: the 0-bar, where nothing tips. A window.",
		"window": "In the glass, your own side, from your own bars: ",
		"alley": "\"A stator below and a rotor above,\" says Alley. \"The beam only rests when what hangs on each side mirrors the other.\"",
		"hint": "Put the rod on the left pan and the cone on the right one.",
		"topics": [
			{"names":["balance","beam","bar","0-bar","line"],"text":"\"The 0-bar is where nothing tips,\" says Alley. \"A Rod and a Cone rest there only when each is the other read backwards.\""},
			{"names":["left","zhou","stator"],"text":"\"ZHOU is the stator, −Y,\" says Alley. \"It holds still, so the rotor has something to turn against.\""},
			{"names":["right","yau","rotor"],"text":"\"YAU is the rotor, +Y,\" says Alley. \"It turns against the stator.\""},
		],
		"objects": [
			{"names":["balance","beam"],"text":"A brass beam on a pin. It swings at the slightest weight and rests only on the 0-bar."},
			{"names":["left","zhou","stator"],"text":"The left pan: ZHOU, the −Y stator."},
			{"names":["right","yau","rotor"],"text":"The right pan: YAU, the +Y rotor."},
			{"names":["bar","0-bar","line"],"text":"A white line on the wall. Nothing tips there."},
			{"names":["ledger","notes","stand"],"text":"Every SHIO holds two SHAs, a Rod and a Cone. They must mirror each other, or the transaction reverts. Each territory’s Core stands them up as two pylons, c and c̄."},
		]},
	{"name": "The Kronecker Point", "band": "Ring I · YANG, SIU, VOID",
		"desc": "Yellow light falls on a black floor that gives none of it back. A lectern holds an open book. Beyond it is a door made of nothing, marked VOID. Two small engines hum at the walls, YANG and SIU. A window.",
		"window": "In the glass, the soul and aura SIU gave this wallet: ",
		"alley": "\"Here is where everyone starts,\" Alley says. \"The Void takes a name and gives back a soul.\"",
		"hint": "Sign the book.",
		"topics": [
			{"names":["book","lectern","page","pages","name"],"text":"\"Write your name and the Void gives back a soul,\" says Alley. \"It never gives the name back.\""},
			{"names":["door","void","nothing","chat"],"text":"\"Every line written into the Void stays there,\" says Alley. \"LAU.Chat is for good: nobody can take a line back.\""},
			{"names":["engine","engines","yang","siu"],"text":"\"SIU hands out souls and auras,\" says Alley. \"YANG holds the three poles.\""},
		],
		"objects": [
			{"names":["book","lectern","page","pages"],"text":"The pages are empty but for one line at the top: ENTER THE VOID. GET A SOUL. FIND A TERRITORY."},
			{"names":["door","void","nothing"],"text":"A door-shaped absence. Every message ever written into the Void is somewhere behind it, and none of them can be taken back."},
			{"names":["engine","engines","yang","siu"],"text":"YANG turns slowly, holding three poles. SIU is smaller and quicker: it is the one that hands out souls and auras."},
			{"names":["ledger","notes","stand"],"text":"LAU.Chat writes a line into Fomalhaute’s logs: one board for everyone, kept for good. Names are not unique; your Aura, your wallet taken mod the Motzkin prime, tells who is who. LAU.Void(true, true) is not a reset: in simulation, the Soul survived it."},
		]},
	{"name": "The Chart Room", "band": "Ring II · LAU, CHO, HECKE, MAP, QING",
		"desc": "Green lamps over a great chart ruled with ninety meridians. Pins in it mark the QINGs, every one MAP has counted. A clerk-automaton sits at a desk marked CHO, in front of a gate. A window.",
		"window": "In the glass, MAP's count and your own LAU: ",
		"alley": "\"The clerk lets nobody through that it can't name,\" says Alley. \"Show it what the Void gave you.\"",
		"hint": "Show your soul to the clerk.",
		"topics": [
			{"names":["clerk","cho","desk","stamp"],"text":"\"CHO binds a LAU to a wallet,\" says Alley. \"It stamps nothing it cannot check.\""},
			{"names":["chart","meridians","hecke","pins","map","waat"],"text":"\"HECKE turns a Waat into a place, and MAP knows which QING stands on which cell,\" says Alley."},
			{"names":["gate"],"text":"\"The clerk keeps it,\" says Alley. \"Show it what the Void gave you.\""},
		],
		"objects": [
			{"names":["chart","meridians","hecke","pins"],"text":"HECKE's ninety meridians. Every pin is a QING: a room with its own token, its own land and its own door."},
			{"names":["clerk","cho","desk","automaton"],"text":"A thin automaton with a stamp in one hand. It checks every name against its rods before it stamps anything."},
			{"names":["gate"],"text":"A green iron gate. The clerk's desk is in front of it."},
			{"names":["ledger","notes","stand"],"text":"Every territory is a QING, and every QING has a Waat, a number fixed the day it was made. HECKE turns a Waat into a place; MAP knows which QING stands on which cell. CHO.Enter binds your LAU to your wallet. A QING’s door may ask a cover (Join, a day’s admission), and a line said inside is written on chain for good."},
		]},
	{"name": "The Meridian", "band": "Ring III · the SOENG",
		"desc": "Blue water light. A pipe of glass chambers runs the length of the wall: QI, MAI, XIA, XIE, ZI, PANG, and a seventh, GWAT, walled up in bone. The first chamber has a mouthpiece. A window.",
		"window": "In the glass, the four bodies this wallet holds: ",
		"alley": "\"Every Su starts as a breath,\" Alley says, and taps the mouthpiece.",
		"hint": "Blow into the pipe.",
		"topics": [
			{"names":["pipe","chambers","chamber","qi","mai","xia","xie","zi","pang","charge"],"text":"\"Charge goes outward, QI to PANG,\" says Alley. \"With no Fomalhaute on your LAU, XIA's Charge comes out 0.\""},
			{"names":["gwat","bone"],"text":"\"GWAT would close the chain,\" says Alley. \"It is not deployed. Nobody has built it.\""},
			{"names":["mouthpiece"],"text":"\"Every Su starts as a breath,\" says Alley. \"Blow.\""},
		],
		"objects": [
			{"names":["pipe","chambers","chamber","glass"],"text":"QI, MAI, XIA, XIE, ZI, PANG: breath, pulse, gorge, discharge, seed, flank. The seventh, GWAT, is bone: nobody has built it."},
			{"names":["mouthpiece","qi"],"text":"A worn brass mouthpiece on QI, the first chamber."},
			{"names":["gwat","bone"],"text":"Bone, sealed. GWAT is not on the chain."},
			{"names":["ledger","notes","stand"],"text":"Charge travels outward: QI, MAI, XIA, XIE, ZI, PANG. XIA’s Charge is modExp(Qi, Mai, the Fomalhaute on your LAU): no Fomalhaute on your LAU, and Charge is 0. GWAT would close the chain, but GWAT is not deployed."},
		]},
	{"name": "The Heart", "band": "Ring IV · CHAN, SEI, YUE, CHOA, CHEON, RING, META",
		"desc": "Indigo light, and a heart of brass the size of a room, quite still. A vault door in the wall is marked CHAN. Plaques name the rest: SEI starts, CHOA plays and talks, CHEON takes the Su, RING carries it, META beats. A window.",
		"window": "In the glass, your vault and your Su: ",
		"alley": "\"It either beats or it doesn't,\" says Alley. \"It has nothing to fill yet.\"",
		"hint": "Open the vault, then touch the heart.",
		"topics": [
			{"names":["heart","meta","beat"],"text":"\"META.Beat takes a Waat, not an address,\" says Alley. \"Missing one of the four holdings, it panics.\""},
			{"names":["vault","chan"],"text":"\"CHAN.Yan finds your YUE from your wallet, and SEI.Start wakes it,\" says Alley. \"Whatever goes into a YUE stays there.\""},
			{"names":["su","cheon","plaques","plaque"],"text":"\"CHEON.Su is the move,\" says Alley. \"Your Hypobar here grows by the QING's Omega, your Epibar by your own Omicron.\""},
		],
		"objects": [
			{"names":["heart","meta"],"text":"A brass heart, still. It beats only when there is somewhere for the beat to go."},
			{"names":["vault","chan"],"text":"A round door marked CHAN. It opens a vault for whoever stands in front of it."},
			{"names":["plaques","plaque"],"text":"SEI starts. CHOA plays and talks. CHEON takes the Su. RING carries it. META beats."},
			{"names":["ledger","notes","stand"],"text":"CHAN.Yan finds your YUE from your wallet, and SEI.Start wakes it. CHEON.Su is the move: your Hypobar here grows by the QING’s Omega, your Epibar by your own Omicron, and you get one YUE. META.Beat takes a Waat, not an address; missing one of the four holdings, it panics."},
		]},
	{"name": "The Outer Door", "band": "Ring V · not deployed",
		"desc": "Violet, almost white. A door with four seals: WAR, WORLD, VITUS, H2O. It has no handle. A window looks out on a single counter.",
		"window": "In the glass, the counter: the deployer's nonce. ",
		"alley": "\"I have never seen it open,\" says Alley. \"Knock if you like.\"",
		"hint": "Knock on the door.",
		"topics": [
			{"names":["door","seals","seal","world","war","vitus","h2o"],"text":"\"WAR, WORLD, VITUS, H2O: none of them is deployed,\" says Alley. \"There is no address behind any seal.\""},
			{"names":["counter"],"text":"\"Watch the counter,\" says Alley. \"It is the deployer's nonce. When it moves past 712, a WORLD may follow.\""},
		],
		"objects": [
			{"names":["door","seals","seal"],"text":"WAR, WORLD, VITUS, H2O. None of them is on the chain: there is no address behind any seal."},
			{"names":["counter"],"text":"A counter of transactions sent by the one who deploys the contracts. When it moves past 712, a WORLD may follow."},
			{"names":["ledger","notes","stand"],"text":"WORLD.Code would claim a cell around a territory, and WAR.Faa would draw water. Neither is deployed. The game watches the deployer and lights them only when their addresses verify."},
		]},
]
## --- end generated ---


## The deck as the host passes it in, made plain: {at, cards: [{name, raven, eagle, more}]}, or null (unread).
static func _deck_of(d):
	if not (d is Dictionary) or not (d.get("cards") is Array):
		return null
	var cards: Array = []
	for c in d["cards"]:
		var r := int(c.get("raven", 0))
		var e := int(c.get("eagle", 0))
		var m := String(c.get("more", ""))
		if not m in ["raven", "eagle", "even"]:
			m = "raven" if r > e else ("eagle" if e > r else "even")
		cards.append({"name": String(c.get("name", "")), "raven": r, "eagle": e, "more": m})
	return {"at": String(d["at"]) if d.get("at") != null else null, "cards": cards}


static func create(facts: Dictionary = {}) -> Dictionary:
	var f := {}
	for k in FACT:
		f[k] = String(facts[k]) if facts.get(k) != null else null
	f["deck"] = _deck_of(facts.get("deck"))
	return {"room": 0, "moves": 0, "score": 0, "solved": [false, false, false, false, false, false, false], "inv": [],
		"levers": [], "pans": {"left": "", "right": ""}, "over": false, "alley": 0, "talking": false, "log": [], "facts": f, "undo": []}


static func _copy(s: Dictionary) -> Dictionary:
	return {"room": s["room"], "moves": s["moves"], "score": s["score"], "solved": (s["solved"] as Array).duplicate(),
		"inv": (s["inv"] as Array).duplicate(), "levers": (s["levers"] as Array).duplicate(),
		"pans": {"left": s["pans"]["left"], "right": s["pans"]["right"]}, "over": s["over"], "alley": s["alley"],
		"talking": s["talking"], "log": s["log"], "facts": s["facts"], "undo": s["undo"]}


static func status_line(s: Dictionary) -> String:
	var r: int = s["room"]
	return "THE SEVEN COLOURS · %s %d/7 · %s · moves %d · score %d/7" % [COLOURS[r], r + 1, ROOMS[r]["band"], s["moves"], s["score"]]


## Her scene's pwm_waveform: duty ÷ period (RED 1/7 … φ(805)/805 for V–VI … VIOLET 1), how bright the host's frame is.
static func duty(s: Dictionary) -> float:
	return float(DUTY[int(s.get("room", 0))]) / float(PERIOD)


static func look(s: Dictionary) -> Array:
	var ri: int = s["room"]
	var r: Dictionary = ROOMS[ri]
	var out: Array = [String(r["name"]).to_upper() + " (" + COLOURS[ri] + ")", r["desc"]]
	if ri == 1:
		if s["pans"]["left"] != "":
			out.append("On the left pan: the " + s["pans"]["left"] + ".")
		if s["pans"]["right"] != "":
			out.append("On the right pan: the " + s["pans"]["right"] + ".")
		if not _has(s, "pitchfork"):
			out.append(FORK["lies"])
	out.append("A ledger lies open on a stand: what is known of this band.")
	if int(s["alley"]) == ri:
		out.append("Alley stands at your side, listening." if s["talking"] else "Alley, an automaton of pins and brass, stands here, quite still.")
	var ways: Array = []
	if ri < 6:
		ways.append("a stair leads up" if s["solved"][ri] else "the stair up is barred")
	if ri > 0:
		ways.append("a stair leads down")
	if not ways.is_empty():
		var w0: String = ways[0]
		out.append(w0.substr(0, 1).to_upper() + w0.substr(1) + ((", and " + ways[1]) if ways.size() > 1 else "") + ".")
	return out


static func intro(s: Dictionary) -> Array:
	return ["THE SEVEN COLOURS", "A short story in seven rooms, one for each band of the contracts, inside out. Type HELP for the verbs.", ""] + look(s)


## Pure: the input's words, lower case, letters, digits and hyphens only, without articles (as the site's words()).
static func words(input: String) -> Array:
	var low := input.to_lower()
	var clean := ""
	for i in low.length():
		var c := low[i]
		var u := c.unicode_at(0)
		if (u >= 97 and u <= 122) or (u >= 48 and u <= 57) or c == "-" or c == " ":
			clean += c
		else:
			clean += " "
	var out: Array = []
	for w in clean.split(" ", false):
		if not ARTICLES.has(w):
			out.append(w)
	return out


static func _has(s: Dictionary, item: String) -> bool:
	return (s["inv"] as Array).has(item)


static func _find(s: Dictionary, noun: String) -> Dictionary:
	if noun == "":
		return {}
	var r: int = s["room"]
	if noun == "alley" or (noun == "automaton" and r != 3):
		return {"alley": true} if int(s["alley"]) == r else {}
	if noun == "window" or (noun == "glass" and r != 4):
		return {"window": true}
	if noun == "stair" or noun == "stairs":
		return {"stair": true}
	if noun == "pitchfork" and (_has(s, "pitchfork") or r == 1):
		return {"item": "pitchfork"}
	for o in ROOMS[r]["objects"]:
		if (o["names"] as Array).has(noun):
			return {"obj": o}
	if ITEM_TEXT.has(noun) and _has(s, noun):
		return {"item": noun}
	if r == 1 and (s["pans"]["left"] == noun or s["pans"]["right"] == noun):
		return {"item": noun}
	return {}


static func _window(s: Dictionary) -> String:
	var r: int = s["room"]
	var v = s["facts"][FACT[r]]
	return String(ROOMS[r]["window"]) + ("— (not read)" if v == null else String(v)) + "."


static func _examine(s: Dictionary, noun: String) -> Array:
	var o := _find(s, noun)
	var r: int = s["room"]
	if o.is_empty():
		return ["You see no " + noun + " here."]
	if o.has("alley"):
		return ["Alley is an automaton of pins and brass, a little taller than you, with a face like a chip: two closed eyes and a small w of a mouth."]
	if o.has("window"):
		return [_window(s)]
	if o.has("stair"):
		return ["The stair up is barred." if r < 6 and not s["solved"][r] else "A narrow stair."]
	if o.has("item"):
		return [ITEM_TEXT[o["item"]]]
	return [o["obj"]["text"]]


static func _solve(s: Dictionary, out: Array) -> Array:
	var r: int = s["room"]
	if not s["solved"][r]:
		s["solved"][r] = true
		s["score"] = int(s["score"]) + 1
	return out


## The rooms' puzzles: lines, or null when the verb means nothing here.
static func _act(s: Dictionary, verb: String, noun: String, second: String):
	var r: int = s["room"]
	if r == 0 and (verb == "pull" or verb == "push" or verb == "turn"):
		var order := ["conify", "saturate", "bond"]
		if noun == "lever" or noun == "levers" or noun == "":
			return ["Which lever: CONIFY, SATURATE or BOND?"]
		if not order.has(noun):
			return null
		if s["solved"][0]:
			return ["The press is done; the levers stay down."]
		if noun != order[(s["levers"] as Array).size()]:
			s["levers"] = []
			return ["The press coughs and every lever springs back up. (The order matters.)"]
		s["levers"].append(noun)
		if (s["levers"] as Array).size() < 3:
			return ["The " + noun.to_upper() + " lever goes down with a clunk and stays down."]
		s["inv"].append("rod")
		s["inv"].append("cone")
		return _solve(s, ["The BOND lever goes down. The press closes with a sound like a bell, and when it opens two bars lie in the tray: a ROD and a CONE, the same number cut into each, one reading forward and one back. You take them. Somewhere above you, a bar drops away from the stair."])
	if r == 1 and verb == "put":
		if noun == "":
			return ["Put what?"]
		if noun != "rod" and noun != "cone":
			return ["That does not belong on the balance."] if _has(s, noun) else ["You have no " + noun + "."]
		if not _has(s, noun):
			return ["You have no " + noun + "."]
		var side := "left" if ["left", "zhou", "stator"].has(second) else ("right" if ["right", "yau", "rotor"].has(second) else "")
		if side == "":
			return ["On the left pan or the right one?"]
		if s["pans"][side] != "":
			return ["The " + s["pans"][side] + " is already on that pan."]
		(s["inv"] as Array).erase(noun)
		s["pans"][side] = noun
		if s["pans"]["left"] != "" and s["pans"]["right"] != "":
			if s["pans"]["left"] == "rod" and s["pans"]["right"] == "cone":
				s["inv"].append("rod")
				s["inv"].append("cone")
				s["pans"] = {"left": "", "right": ""}
				return _solve(s, ["You set the " + noun + " on the " + side + " pan. The beam swings, slows, and comes to rest on the 0-bar: the rod on the stator’s side, the cone on the rotor’s, each the other read backwards. A hatch opens over the stair. You take the bars back."])
			return ["You set the " + noun + " on the " + side + " pan. The beam swings and will not settle: a cone is no stator. (Take them back and try again.)"]
		return ["You set the " + noun + " on the " + side + " pan. The beam dips toward it."]
	if r == 1 and verb == "take" and (noun == "rod" or noun == "cone") and (s["pans"]["left"] == noun or s["pans"]["right"] == noun):
		if s["pans"]["left"] == noun:
			s["pans"]["left"] = ""
		else:
			s["pans"]["right"] = ""
		s["inv"].append(noun)
		return ["You lift the " + noun + " off the pan."]
	if r == 2 and (verb == "sign" or verb == "write" or (verb == "enter" and (noun == "void" or noun == "door"))):
		if s["solved"][2]:
			return ["Your name is already in the book. The Void does not forget it."]
		if verb == "enter":
			return ["The door is nothing; you cannot get a hold on it. The book on the lectern is open."]
		s["inv"].append("soul")
		return _solve(s, ["You write your name on the empty page. The door of nothing breathes in, and SIU turns once: it gives you a SOUL, a number only you hold, and an AURA to go with it. Above, the stair is clear."])
	if r == 3 and (verb == "show" or verb == "give"):
		if noun == "":
			return ["Show what to whom?"]
		if not _has(s, noun):
			return ["You have no " + noun + "."]
		if second != "" and not ["clerk", "cho", "automaton", "desk"].has(second):
			return ["Nobody else here wants to see it."]
		if noun != "soul":
			return ["The clerk looks at the " + noun + " and shakes its head. \"Who are you?\""]
		if s["solved"][3]:
			return ["\"Already stamped,\" says the clerk."]
		s["inv"].append("lau")
		return _solve(s, ["The clerk checks your soul against its rods, nods, and stamps a card. \"A LAU,\" it says, \"your name on the chain. It goes with you into every QING.\" The gate swings open on the stair up."])
	if r == 3 and verb == "open" and noun == "gate":
		return ["It is open."] if s["solved"][3] else ["The clerk puts a hand on it. \"Who are you?\""]
	if r == 4 and (verb == "blow" or verb == "breathe"):
		if s["solved"][4]:
			return ["The chambers glow again, QI to PANG, and dim. GWAT stays dark."]
		return _solve(s, ["You breathe into QI. The breath becomes a pulse in MAI, pools in the gorge of XIA, discharges through XIE, takes seed in ZI and pushes out at the flank of PANG. GWAT stays dark: nobody has built it. Above, a latch lifts."])
	if r == 5 and verb == "open" and (noun == "vault" or noun == "chan" or noun == "door"):
		if _has(s, "yue"):
			return ["Your vault is already open."]
		s["inv"].append("yue")
		return ["CHAN opens a vault in your name: a YUE. It is yours alone, and whatever goes into it stays there."]
	if r == 5 and (verb == "touch" or verb == "push") and (noun == "heart" or noun == "meta"):
		if not _has(s, "yue"):
			return ["It either beats or it doesn't. It doesn't: there is no vault for it to fill."]
		if s["solved"][5]:
			return ["It beats again, once."]
		return _solve(s, ["The heart beats once. The floor shakes, every plaque rings, and the last stair is clear."])
	if r == 6 and (verb == "knock" or verb == "wait" or (verb == "open" and (noun == "door" or noun == "seals"))):
		var pre := "There is no handle. You knock instead. " if verb == "open" else ("You wait, then knock. " if verb == "wait" else "")
		var was: bool = s["over"]
		s["over"] = true
		var out: Array = [pre + "Nobody answers. The outer ring is not built: there is no WORLD on the chain yet, and nobody can open what is not there. The counter in the window is the one to watch."]
		if not was:
			_solve(s, out)
			out.append("")
			out.append("*** YOU HAVE SEEN THE SEVEN COLOURS ***")
			out.append("Score %d of 7, in %d moves. You can RESTART, RESTORE a save, UNDO, or keep walking." % [s["score"], s["moves"]])
		return out
	if verb == "take" and noun == "pitchfork":
		if _has(s, "pitchfork"):
			return ["You already have the pitchfork."]
		if r != 1:
			return ["You see no pitchfork here."]
		s["inv"].append("pitchfork")
		return ["You take the pitchfork. It is lighter than it looks: bone, three prongs and sixty-three notches."]
	if verb == "sort" or (verb == "use" and noun == "pitchfork"):
		if verb == "sort" and noun != "" and not ["deck", "cards", "card", "bars", "pitchfork"].has(noun):
			return ["The pitchfork sorts only your deck."]
		if not _has(s, "pitchfork"):
			return ["Take the pitchfork first."] if r == 1 else ["You have no pitchfork. One leans against the balance in the Dyad."]
		return _sort_deck(s)
	return null


## Her three prongs over the player's own deck: the pivot is the 0-bar. Each card goes by which bar is larger (exactly, as
## the host read them); inside a prong (ours) by Eagle floors − Raven floors, then the deck's own order.
static func _sort_deck(s: Dictionary) -> Array:
	var d = s["facts"].get("deck")
	if d == null:
		return ["You hold the pitchfork out, but your deck has not been read here: —."]
	var cards: Array = d["cards"]
	if cards.is_empty():
		return ["Your deck is empty: you hold no bars yet. One Su in any QING deals you a card."]
	var idx: Array = range(cards.size())
	idx.sort_custom(func(a: int, b: int) -> bool:
		var ka: int = int(cards[a]["eagle"]) - int(cards[a]["raven"])
		var kb: int = int(cards[b]["eagle"]) - int(cards[b]["raven"])
		return ka < kb if ka != kb else a < b)
	var prongs := {"raven": [], "even": [], "eagle": []}
	for i in idx:
		prongs[cards[i]["more"]].append(cards[i])
	var n := cards.size()
	return ["You hold your deck to the pitchfork: %d %s%s. The pivot is the 0-bar." % [n, "card" if n == 1 else "cards",
			(", read at " + String(d["at"])) if d.get("at") != null and String(d["at"]) != "" else ""],
		"Left prong, below (the Raven’s side, more Hypobar): " + _prong(prongs["raven"]),
		"The 0-bar, equal: " + _prong(prongs["even"]),
		"Right prong, above (the Eagle’s side, more Epibar): " + _prong(prongs["eagle"])]


static func _prong(cs: Array) -> String:
	if cs.is_empty():
		return "none."
	var shown: Array = []
	for c in cs.slice(0, PRONG_SHOW):
		shown.append("%s (Raven %d · Eagle %d)" % [c["name"], c["raven"], c["eagle"]])
	return ", ".join(shown) + ((", and %d more." % (cs.size() - PRONG_SHOW)) if cs.size() > PRONG_SHOW else ".")


# --- Alley (her HermitActorState / InConversationState) -------------------------------------------------------------

static func _absent(s: Dictionary) -> Array:
	var a: int = s["alley"]
	return ["Alley is not here. You left Alley in " + String(ROOMS[a]["name"]) + " (" + COLOURS[a] + ")."]


static func _talk(s: Dictionary, noun: String) -> Array:
	var r: int = s["room"]
	if noun != "" and noun != "alley" and not (noun == "automaton" and r != 3):
		return ["It does not answer."] if not _find(s, noun).is_empty() else ["You see no " + noun + " here."]
	if int(s["alley"]) != r:
		return _absent(s)
	var was: bool = s["talking"]
	s["talking"] = true
	return [ROOMS[r]["alley"]] if was else [ROOMS[r]["alley"], CONVO]


static func _topic_in(list: Array, t: String):
	for x in list:
		if (x["names"] as Array).has(t):
			return x["text"]
	return null


## What Alley says about a topic: a window's fact (as given, or "—"), this room's topics and things, what Alley knows
## anywhere, and where the rest are.
static func _answer(s: Dictionary, topic: String) -> Array:
	var r: int = s["room"]
	var t := topic
	if t == "window" or (t == "glass" and r != 4):
		t = FACT[r]
	var k := FACT.find(t)
	if k >= 0:
		var v = s["facts"][FACT[k]]
		if v == null:
			return ["\"" + FACT_LABEL[k] + ": —,\" says Alley. \"Nothing has been read for it.\""]
		return ["\"" + FACT_LABEL[k] + ": " + String(v) + ",\" says Alley. \"" + ("This window shows it." if k == r else "The window in " + String(ROOMS[k]["name"]) + " shows it.") + "\""]
	var hit = _topic_in(ROOMS[r]["topics"], t)
	if hit != null:
		return [hit]
	for o in ROOMS[r]["objects"]:
		if (o["names"] as Array).has(t):
			return ["\"Look at it yourself,\" says Alley. \"EXAMINE the " + t + ".\""]
	hit = _topic_in(TOPICS, t)
	if hit != null:
		return [hit]
	for i in ROOMS.size():
		if i == r:
			continue
		var here: bool = _topic_in(ROOMS[i]["topics"], t) != null
		for o in ROOMS[i]["objects"]:
			here = here or (o["names"] as Array).has(t)
		if here:
			return ["\"You will find that in " + String(ROOMS[i]["name"]) + " (" + COLOURS[i] + "),\" says Alley. \"Ask me there.\""]
	return ["\"I know nothing about " + t + ",\" says Alley."]


static func _ask(s: Dictionary, rest: Array) -> Array:
	var r: int = s["room"]
	var w := rest.duplicate()
	if not w.is_empty() and (w[0] == "alley" or (w[0] == "automaton" and r != 3)):
		w = w.slice(1)
	elif not w.is_empty() and w[0] != "about":
		return ["It does not answer."] if not _find(s, String(w[0])).is_empty() else ["You see no " + String(w[0]) + " here."]
	if not w.is_empty() and w[0] == "about":
		w = w.slice(1)
	if int(s["alley"]) != r:
		return _absent(s)
	var was: bool = s["talking"]
	s["talking"] = true
	var out: Array = _answer(s, String(w[0])) if not w.is_empty() else [ROOMS[r]["alley"]]
	if not was:
		out.append(CONVO)
	return out


## Up or down a stair: Alley walks with you while you talk, and stays where it is when you don't.
static func _go(s: Dictionary, to: int) -> Array:
	var from: int = s["room"]
	var along: bool = s["talking"]
	s["room"] = to
	if along:
		s["alley"] = to
	var out := look(s)
	if along:
		out.append("Alley follows you.")
	elif int(s["alley"]) == from:
		out.append("Alley stays below." if to > from else "Alley stays above.")
	return out


# --- SAVE and RESTORE: the moves, sealed with SHA-256 ------------------------------------------------------------------

## SHA-256 of the text's 7-bit characters, as lower-case hex (a save is ASCII; the site's sha256() takes the same bytes).
static func sha256(text: String) -> String:
	var b := PackedByteArray()
	b.resize(text.length())
	for i in text.length():
		b[i] = text.unicode_at(i) & 0x7f
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not b.is_empty():  # Godot refuses an empty update; the digest of nothing is the start's
		ctx.update(b)
	return ctx.finish().hex_encode()


static func save_text(state: Dictionary) -> String:
	var lines := PackedStringArray([SAVE_HEAD, "moves %d" % (state["log"] as Array).size()])
	for m in state["log"]:
		lines.append("> " + String(m))
	var body := "\n".join(lines)
	return body + "\nseal sha256 " + sha256(body)


static func _restore(state: Dictionary, saved) -> Dictionary:
	if saved == null or String(saved) == "":
		return {"state": state, "out": ["There is no save here to restore."]}
	var lines := String(saved).split("\n")
	if lines[0] != SAVE_HEAD:
		return {"state": state, "out": ["That is not a save of this story. Nothing is restored."]}
	var seal := RegEx.create_from_string("^seal sha256 ([0-9a-f]{64})$").search(lines[lines.size() - 1])
	if seal == null or lines.size() < 3:
		return {"state": state, "out": ["The save has no seal. Nothing is restored."]}
	if sha256("\n".join(lines.slice(0, lines.size() - 1))) != seal.get_string(1):
		return {"state": state, "out": ["The seal does not match: this save was changed. Nothing is restored."]}
	var n := RegEx.create_from_string("^moves (\\d+)$").search(lines[1])
	var moves := lines.slice(2, lines.size() - 1)
	var no := {"state": state, "out": ["This save does not replay. Nothing is restored."]}
	if n == null or n.get_string(1).length() > 9 or int(n.get_string(1)) != moves.size():
		return no
	var st := create(state["facts"])
	for m in moves:
		if not m.begins_with("> "):
			return no
		var r := step(st, m.substr(2))
		if int(r["state"]["moves"]) != int(st["moves"]) + 1:
			return no
		st = r["state"]
	return {"state": st, "out": ["Restored: %d %s, and the seal holds." % [moves.size(), "move" if moves.size() == 1 else "moves"], ""] + look(st)}


## One command. `saved`: the text a SAVE handed back earlier (the host keeps it), for RESTORE. The result carries
## "save" (that text) after a SAVE.
static func step(state: Dictionary, input: String, saved = null) -> Dictionary:
	var s := _copy(state)
	var w := words(input)
	var out
	if w.is_empty():
		return {"state": state, "out": ["Say something. (HELP lists the verbs.)"]}
	var v: String = w[0]
	var rest: Array = w.slice(1)
	if v == "help" or v == "?":
		return {"state": state, "out": [HELP]}
	if v == "score":
		return {"state": state, "out": ["Score %d of 7, in %d moves." % [state["score"], state["moves"]]]}
	if v == "save":
		var text := save_text(state)
		var seal := text.substr(text.length() - 64)
		var nm: int = (state["log"] as Array).size()
		return {"state": state, "save": text, "out": ["Saved: %d %s, sealed sha256 %s…%s. The seal shows the save has not been changed; it is not a signature." % [
			nm, "move" if nm == 1 else "moves", seal.substr(0, 8), seal.substr(60)]]}
	if v == "restore":
		return _restore(state, saved)
	if v == "undo":
		if (state["undo"] as Array).is_empty():
			return {"state": state, "out": ["Nothing to undo."]}
		var back := _copy((state["undo"] as Array).back())
		back["undo"] = (state["undo"] as Array).slice(0, (state["undo"] as Array).size() - 1)
		return {"state": back, "out": ["Undone."] + look(back)}
	if v == "restart":
		var fresh := create(state["facts"])
		return {"state": fresh, "out": ["Restarted.", ""] + intro(fresh)}
	if v == "l" and rest.is_empty():
		v = "look"
	if (v == "look" or v == "l") and not rest.is_empty() and rest[0] == "at":
		v = "examine"
		rest = rest.slice(1)
	if (v == "look" or v == "l") and not rest.is_empty():
		v = "examine"
	if v in ["x", "read", "inspect", "check"]:
		v = "examine"
	if v == "i" or v == "inv":
		v = "inventory"
	if v == "get" or v == "grab":
		v = "take"
	if v == "pick" and not rest.is_empty() and rest[0] == "up":
		v = "take"
		rest = rest.slice(1)
	if v == "place" or v == "set":
		v = "put"
	if v == "press":
		v = "touch"
	if v == "z":
		v = "wait"
	if v in ["u", "climb", "ascend"]:
		v = "up"
	if v == "d" or v == "descend":
		v = "down"
	if v == "go":
		var first: String = rest[0] if not rest.is_empty() else ""
		v = "up" if first == "up" else ("down" if first == "down" else "go")
		rest = rest.slice(1)
	if v == "speak":
		v = "talk"
	if v == "goodbye":
		v = "bye"
	if v == "hold":
		v = "sort"
	if v == "sort":
		rest = rest.filter(func(x): return x != "my" and x != "your" and x != "with")
	if v in ["blow", "breathe", "knock", "talk", "write"] and not rest.is_empty() and rest[0] in ["into", "in", "on", "to", "with"]:
		rest = rest.slice(1)
	var noun: String = rest[0] if not rest.is_empty() else ""
	var second := ""
	var prep := -1
	for i in range(1, rest.size()):
		if PREPS.has(rest[i]):
			prep = i
			break
	if prep > 0:
		for x in rest.slice(prep + 1):
			if x != "pan" and x != "side":
				second = x
				break
	if noun == "name" and (v == "write" or v == "sign"):
		noun = "book"
	if (FORK["names"] as Array).has(noun):
		noun = "pitchfork"
	var stack: Array = (state["undo"] as Array) + [state]
	s["undo"] = stack.slice(maxi(0, stack.size() - 20))
	s["moves"] = int(s["moves"]) + 1
	s["log"] = (state["log"] as Array) + [" ".join(PackedStringArray(w))]
	var r: int = s["room"]
	if v == "look":
		out = look(s)
	elif v == "examine":
		out = _examine(s, noun) if noun != "" else ["Examine what?"]
	elif v == "inventory":
		if (s["inv"] as Array).is_empty():
			out = ["You carry nothing."]
		else:
			out = ["You carry: " + ", ".join((s["inv"] as Array).map(func(x): return "the " + String(x).to_upper())) + "."]
	elif v == "hint":
		out = [ROOMS[r]["hint"]]
	elif v == "talk":
		out = _talk(s, noun)
	elif v == "ask":
		out = _ask(s, rest)
	elif v == "bye":
		if not s["talking"]:
			out = ["You are not talking to anyone."]
		else:
			s["talking"] = false
			out = ["\"Until you need me,\" says Alley, and goes still. Alley stays here."]
	elif v == "up":
		if r == 6:
			out = ["There is no stair up from here. Only the door."]
		elif not s["solved"][r]:
			out = ["The stair up is barred."]
		else:
			out = _go(s, r + 1)
	elif v == "down":
		if r == 0:
			out = ["There is nothing below the foundry."]
		else:
			out = _go(s, r - 1)
	else:
		out = _act(s, v, noun, second)
		if out == null:
			if v == "take":
				out = ["Take what?"] if noun == "" else (["You already have the " + noun + "."] if _has(s, noun) else (["That stays where it is."] if not _find(s, noun).is_empty() else ["You see no " + noun + " here."]))
			elif v == "drop":
				out = ["Better keep the " + noun + ": you will need it."] if _has(s, noun) else ["You have no " + noun + "."]
			elif v == "wait":
				out = ["Time passes, one block at a time."]
			elif v in ["pull", "push", "turn", "put", "sign", "write", "show", "give", "blow", "breathe", "open", "touch", "knock", "enter", "use"]:
				out = ["Nothing happens."]
			else:
				return {"state": state, "out": ["I don't know the verb \"" + v + "\". (HELP lists the verbs.)"]}
	return {"state": s, "out": out}
