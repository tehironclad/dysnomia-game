class_name SevenColours
extends RefCounted
## "The Seven Colours", a short parser game (interactive fiction) on a terminal in the Void (WP 12.11; study item 5).
## A port of the site's lib/seven-colours.js, which plays the same story on /void; `node tools/golden/seven_colours.js
## <entropy-ai-pulse>` writes tests/golden/seven_colours.json and the port must print the same lines. Pure.
##
## Hers: the shape. Her Pitchfork transcript is a split-window interpreter (a status bar over the story) walking seven
## colour scenes, RED 1/7 to VIOLET 7/7, each a room with an object to EXAMINE and an automaton guide, Alley, to TALK TO;
## it ends "RESTART … UNDO". Her Rings I–V (TSVOS Vol. V, Plate VI) give seven bands of the contracts, inside out, one a
## colour. Ours: every word of the story and its puzzles, which teach what each band does.
##
## Each room has a WINDOW with one live fact for its band (FACT: block, side, soul, qings, holdings, yue, nonce). The host
## reads them and passes them in already written; null shows "—". Nothing here reads the chain or invents a number.
##
##   SevenColours.create(facts) → state     SevenColours.step(state, input) → {state, out: [lines]}
##   SevenColours.status_line(state)         SevenColours.intro(state) → [lines]

const ARTICLES := ["the", "a", "an"]
const PREPS := ["on", "onto", "in", "into", "to", "at", "under"]

## --- generated from the site's lib/seven-colours.js (ROOMS, HELP, ITEM_TEXT); keep in step with it ---
const COLOURS := ["RED","ORANGE","YELLOW","GREEN","BLUE","INDIGO","VIOLET"]
const HEX := ["#e5484d","#f28c28","#f2d024","#3fbf6f","#3b82f6","#5b4fd6","#b46ee8"]
const FACT := ["block","side","soul","qings","holdings","yue","nonce"]
const HELP := "Try LOOK, EXAMINE (X) something, TAKE, PUT something ON something, TALK TO ALLEY, UP, DOWN, INVENTORY (I), HINT, UNDO and RESTART."
const ITEM_TEXT := {
	"rod": "A bar with a number cut into it, reading forward.",
	"cone": "A bar with the same number cut into it, reading back.",
	"soul": "A soul: a number only you hold, with an aura to go with it.",
	"lau": "A card stamped by CHO: your LAU, your name on the chain.",
	"yue": "Your YUE: a vault in your name. Nothing you put in a YUE comes back out to you.",
}
const ROOMS := [
	{"name": "The Foundry under Zhou", "band": "below ZHOU",
		"desc": "Red light from a furnace you cannot see. Six anvils stand in a ring, each stamped with a name. A press with three levers fills the north wall, a brass plaque above it. A window of smoked glass looks out on the chain.",
		"window": "Through the smoked glass the chain is ticking over. The newest block: ",
		"alley": "\"Everything above us is made down here,\" Alley says. \"Read the plaque. The press only answers in the right order.\"",
		"hint": "The plaque names three strokes. Pull the levers in that order.",
		"objects": [
			{"names": ["anvil","anvils","ring","names"], "text": "SHA, SHIO, YI, ZHENG, DYSNOMIA, MATH. SHA makes pairs, SHIO holds two of them, YI keeps the SHIOs, ZHENG keeps the rods, DYSNOMIA is the coin they are all struck in, and MATH keeps the modulus, cut deep into its anvil: 953,467,954,114,363."},
			{"names": ["press","wall"], "text": "An iron press with a tray at its foot and three levers: CONIFY, SATURATE and BOND."},
			{"names": ["lever","levers"], "text": "Three levers, labelled CONIFY, SATURATE and BOND."},
			{"names": ["plaque","brass"], "text": "The plaque reads: EVERY SHA IS MADE IN THREE STROKES. CONIFY LAYS THE FOUNDATION. SATURATE FILLS IT. BOND JOINS IT."},
			{"names": ["tray"], "text": "The tray at the foot of the press."},
			{"names": ["ledger","notes","stand"], "text": "MATH is the shared math library the contracts call (Xiao.Random, modExp). The Motzkin prime, 953,467,954,114,363, is the modulus of identity: your Aura is your wallet taken mod it."},
		]},
	{"name": "The Dyad", "band": "the ±Y dyad",
		"desc": "Orange light, and a great balance. Its left pan hangs on a chain marked ZHOU, −Y, STATOR; its right pan on one marked YAU, +Y, ROTOR. The beam points at a line painted on the wall: the 0-bar, where nothing tips. A window.",
		"window": "In the glass, your own side, from your own bars: ",
		"alley": "\"A stator below and a rotor above,\" says Alley. \"The beam only rests when what hangs on each side mirrors the other.\"",
		"hint": "Put the rod on the left pan and the cone on the right one.",
		"objects": [
			{"names": ["balance","beam"], "text": "A brass beam on a pin. It swings at the slightest weight and rests only on the 0-bar."},
			{"names": ["left","zhou","stator"], "text": "The left pan: ZHOU, the −Y stator."},
			{"names": ["right","yau","rotor"], "text": "The right pan: YAU, the +Y rotor."},
			{"names": ["bar","0-bar","line"], "text": "A white line on the wall. Nothing tips there."},
			{"names": ["ledger","notes","stand"], "text": "Every SHIO holds two SHAs, a Rod and a Cone. They must mirror each other, or the transaction reverts. Each territory’s Core stands them up as two pylons, c and c̄."},
		]},
	{"name": "The Kronecker Point", "band": "Ring I · YANG, SIU, VOID",
		"desc": "Yellow light falls on a black floor that gives none of it back. A lectern holds an open book. Beyond it is a door made of nothing, marked VOID. Two small engines hum at the walls, YANG and SIU. A window.",
		"window": "In the glass, the soul and aura SIU gave this wallet: ",
		"alley": "\"Here is where everyone starts,\" Alley says. \"The Void takes a name and gives back a soul.\"",
		"hint": "Sign the book.",
		"objects": [
			{"names": ["book","lectern","page","pages"], "text": "The pages are empty but for one line at the top: ENTER THE VOID. GET A SOUL. FIND A TERRITORY."},
			{"names": ["door","void","nothing"], "text": "A door-shaped absence. Every message ever written into the Void is somewhere behind it, and none of them can be taken back."},
			{"names": ["engine","engines","yang","siu"], "text": "YANG turns slowly, holding three poles. SIU is smaller and quicker: it is the one that hands out souls and auras."},
			{"names": ["ledger","notes","stand"], "text": "LAU.Chat writes a line into Fomalhaute’s logs: one board for everyone, kept for good. Names are not unique; your Aura, your wallet taken mod the Motzkin prime, tells who is who. LAU.Void(true, true) is not a reset: in simulation, the Soul survived it."},
		]},
	{"name": "The Chart Room", "band": "Ring II · LAU, CHO, HECKE, MAP, QING",
		"desc": "Green lamps over a great chart ruled with ninety meridians. Pins in it mark the QINGs, every one MAP has counted. A clerk-automaton sits at a desk marked CHO, in front of a gate. A window.",
		"window": "In the glass, MAP's count and your own LAU: ",
		"alley": "\"The clerk lets nobody through that it can't name,\" says Alley. \"Show it what the Void gave you.\"",
		"hint": "Show your soul to the clerk.",
		"objects": [
			{"names": ["chart","meridians","hecke","pins"], "text": "HECKE's ninety meridians. Every pin is a QING: a room with its own token, its own land and its own door."},
			{"names": ["clerk","cho","desk","automaton"], "text": "A thin automaton with a stamp in one hand. It checks every name against its rods before it stamps anything."},
			{"names": ["gate"], "text": "A green iron gate. The clerk's desk is in front of it."},
			{"names": ["ledger","notes","stand"], "text": "Every territory is a QING, and every QING has a Waat, a number fixed the day it was made. HECKE turns a Waat into a place; MAP knows which QING stands on which cell. CHO.Enter binds your LAU to your wallet. A QING’s door may ask a cover (Join, a day’s admission), and a line said inside is written on chain for good."},
		]},
	{"name": "The Meridian", "band": "Ring III · the SOENG",
		"desc": "Blue water light. A pipe of glass chambers runs the length of the wall: QI, MAI, XIA, XIE, ZI, PANG, and a seventh, GWAT, walled up in bone. The first chamber has a mouthpiece. A window.",
		"window": "In the glass, the four bodies this wallet holds: ",
		"alley": "\"Every Su starts as a breath,\" Alley says, and taps the mouthpiece.",
		"hint": "Blow into the pipe.",
		"objects": [
			{"names": ["pipe","chambers","chamber","glass"], "text": "QI, MAI, XIA, XIE, ZI, PANG: breath, pulse, gorge, discharge, seed, flank. The seventh, GWAT, is bone: nobody has built it."},
			{"names": ["mouthpiece","qi"], "text": "A worn brass mouthpiece on QI, the first chamber."},
			{"names": ["gwat","bone"], "text": "Bone, sealed. GWAT is not on the chain."},
			{"names": ["ledger","notes","stand"], "text": "Charge travels outward: QI, MAI, XIA, XIE, ZI, PANG. XIA’s Charge is modExp(Qi, Mai, the Fomalhaute on your LAU): no Fomalhaute on your LAU, and Charge is 0. GWAT would close the chain, but GWAT is not deployed."},
		]},
	{"name": "The Heart", "band": "Ring IV · CHAN, SEI, YUE, CHOA, CHEON, RING, META",
		"desc": "Indigo light, and a heart of brass the size of a room, quite still. A vault door in the wall is marked CHAN. Plaques name the rest: SEI starts, CHOA plays and talks, CHEON takes the Su, RING carries it, META beats. A window.",
		"window": "In the glass, your vault and your Su: ",
		"alley": "\"It either beats or it doesn't,\" says Alley. \"It has nothing to fill yet.\"",
		"hint": "Open the vault, then touch the heart.",
		"objects": [
			{"names": ["heart","meta"], "text": "A brass heart, still. It beats only when there is somewhere for the beat to go."},
			{"names": ["vault","chan"], "text": "A round door marked CHAN. It opens a vault for whoever stands in front of it."},
			{"names": ["plaques","plaque"], "text": "SEI starts. CHOA plays and talks. CHEON takes the Su. RING carries it. META beats."},
			{"names": ["ledger","notes","stand"], "text": "CHAN.Yan finds your YUE from your wallet, and SEI.Start wakes it. CHEON.Su is the move: your Hypobar here grows by the QING’s Omega, your Epibar by your own Omicron, and you get one YUE. META.Beat takes a Waat, not an address; missing one of the four holdings, it panics."},
		]},
	{"name": "The Outer Door", "band": "Ring V · not deployed",
		"desc": "Violet, almost white. A door with four seals: WAR, WORLD, VITUS, H2O. It has no handle. A window looks out on a single counter.",
		"window": "In the glass, the counter: the deployer's nonce. ",
		"alley": "\"I have never seen it open,\" says Alley. \"Knock if you like.\"",
		"hint": "Knock on the door.",
		"objects": [
			{"names": ["door","seals","seal"], "text": "WAR, WORLD, VITUS, H2O. None of them is on the chain: there is no address behind any seal."},
			{"names": ["counter"], "text": "A counter of transactions sent by the one who deploys the contracts. When it moves past 712, a WORLD may follow."},
			{"names": ["ledger","notes","stand"], "text": "WORLD.Code would claim a cell around a territory, and WAR.Faa would draw water. Neither is deployed. The game watches the deployer and lights them only when their addresses verify."},
		]},
]
## --- end generated ---


static func create(facts: Dictionary = {}) -> Dictionary:
	var f := {}
	for k in FACT:
		f[k] = String(facts[k]) if facts.get(k) != null else null
	return {"room": 0, "moves": 0, "score": 0, "solved": [false, false, false, false, false, false, false], "inv": [],
		"levers": [], "pans": {"left": "", "right": ""}, "over": false, "facts": f, "undo": []}


static func _copy(s: Dictionary) -> Dictionary:
	return {"room": s["room"], "moves": s["moves"], "score": s["score"], "solved": (s["solved"] as Array).duplicate(),
		"inv": (s["inv"] as Array).duplicate(), "levers": (s["levers"] as Array).duplicate(),
		"pans": {"left": s["pans"]["left"], "right": s["pans"]["right"]}, "over": s["over"], "facts": s["facts"], "undo": s["undo"]}


static func status_line(s: Dictionary) -> String:
	var r: int = s["room"]
	return "THE SEVEN COLOURS · %s %d/7 · %s · moves %d · score %d/7" % [COLOURS[r], r + 1, ROOMS[r]["band"], s["moves"], s["score"]]


static func look(s: Dictionary) -> Array:
	var ri: int = s["room"]
	var r: Dictionary = ROOMS[ri]
	var out: Array = [String(r["name"]).to_upper() + " (" + COLOURS[ri] + ")", r["desc"]]
	if ri == 1:
		if s["pans"]["left"] != "":
			out.append("On the left pan: the " + s["pans"]["left"] + ".")
		if s["pans"]["right"] != "":
			out.append("On the right pan: the " + s["pans"]["right"] + ".")
	out.append("A ledger lies open on a stand: what is known of this band.")
	out.append("Alley, an automaton of pins and brass, keeps you company.")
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
		return {"alley": true}
	if noun == "window" or (noun == "glass" and r != 4):
		return {"window": true}
	if noun == "stair" or noun == "stairs":
		return {"stair": true}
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
			out.append("Score %d of 7, in %d moves. You can RESTART, UNDO, or keep walking." % [s["score"], s["moves"]])
		return out
	return null


static func step(state: Dictionary, input: String) -> Dictionary:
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
	if v == "ask" or v == "speak":
		v = "talk"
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
	var stack: Array = (state["undo"] as Array) + [state]
	s["undo"] = stack.slice(maxi(0, stack.size() - 20))
	s["moves"] = int(s["moves"]) + 1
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
		if noun == "" or noun == "alley" or (noun == "automaton" and r != 3):
			out = [ROOMS[r]["alley"]]
		else:
			out = ["It does not answer."] if not _find(s, noun).is_empty() else ["You see no " + noun + " here."]
	elif v == "up":
		if r == 6:
			out = ["There is no stair up from here. Only the door."]
		elif not s["solved"][r]:
			out = ["The stair up is barred."]
		else:
			s["room"] = r + 1
			out = look(s)
	elif v == "down":
		if r == 0:
			out = ["There is nothing below the foundry."]
		else:
			s["room"] = r - 1
			out = look(s)
	else:
		out = _act(s, v, noun, second)
		if out == null:
			if v == "take":
				out = ["Take what?"] if noun == "" else (["You already have the " + noun + "."] if _has(s, noun) else (["That stays where it is."] if not _find(s, noun).is_empty() else ["You see no " + noun + " here."]))
			elif v == "drop":
				out = ["Better keep the " + noun + ": you will need it."] if _has(s, noun) else ["You have no " + noun + "."]
			elif v == "wait":
				out = ["Time passes, one block at a time."]
			elif v in ["pull", "push", "turn", "put", "sign", "write", "show", "give", "blow", "breathe", "open", "touch", "knock", "enter"]:
				out = ["Nothing happens."]
			else:
				return {"state": state, "out": ["I don't know the verb \"" + v + "\". (HELP lists the verbs.)"]}
	return {"state": s, "out": out}
