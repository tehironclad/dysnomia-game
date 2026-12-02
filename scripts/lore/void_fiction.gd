class_name VoidFiction
extends RefCounted
## Seven scenes, one per layer of the contracts (Phase 9 WP 9.8), in spectrum colours red → violet,
## after the author's seven-scene interactive-fiction template (2026 emails). Played at the Void's
## terminal. Every scene names the layer and contracts it describes, and every fact in it is one
## LEARNINGS already holds as [live] (§4, §13), or is said plainly to be not deployed.

const SCENES := [
	{"layer": "map", "color": "#ff5a5a", "contracts": "MAP · HECKE", "title": "The map",
		"text": "Every territory is a QING, and every QING has a Waat, a number fixed the day it was made. HECKE turns a Waat into a place: Compliment returns longitude, then latitude. MAP knows which QING stands on which cell.",
		"look": "Nobody keeps a count for you: the number of territories is read from the chain, and it keeps growing."},
	{"layer": "dan", "color": "#ff9a3c", "contracts": "CHO · QING", "title": "The door",
		"text": "CHO.Enter binds your LAU to your wallet, and CHO is also the Tethys token. A QING is a territory with a room: its door may ask a cover (Join, a day's admission), and a line said inside is written on chain for good.",
		"look": "Join does not check a bouncer, and Su does not need Join. Ask a QING who owns it and it names itself."},
	{"layer": "sky", "color": "#ffe14d", "contracts": "CHAN · CHOA · RING", "title": "The sky",
		"text": "CHAN.Yan finds your YUE from your wallet. CHOA.Play mints one of your own YUE to you; without it every reaction reverts with ZeroHoldings. RING keeps Moments for each Soul.",
		"look": "Players never call YUE.React: it is the owner's. Your moves are Su, and a line in a room."},
	{"layer": "tang", "color": "#6be37a", "contracts": "SEI · CHEON · META", "title": "The heart",
		"text": "SEI.Start wakes your YUE. CHEON.Su is the move: your Hypobar here grows by the QING's Omega (its Fornax ÷ its Entropy, the same for everyone), your Epibar by your own Omicron, and you get one YUE. Su pays nothing else.",
		"look": "META.Beat takes a Waat, not an address, and answers Dione, Charge, Deimos and Yeo. Missing one of the four holdings, it panics."},
	{"layer": "soeng", "color": "#5aa8ff", "contracts": "QI · MAI · XIA · XIE · ZI · PANG · GWAT", "title": "The current",
		"text": "Charge travels outward: QI, MAI, XIA, XIE, ZI, PANG. XIA's Charge is modExp(Qi, Mai, the Fomalhaute on your LAU). GWAT would close the chain, but GWAT is not deployed.",
		"look": "No Fomalhaute on your LAU, and Charge is 0. None of this QING's token on your LAU, and Charge is 1."},
	{"layer": "world", "color": "#7a6bff", "contracts": "WORLD · WAR (not deployed)", "title": "The world to come",
		"text": "WORLD.Code would claim a cell around a territory, and WAR.Faa would draw water. Both are not deployed yet. The game watches the deployer and lights them only when their addresses verify.",
		"look": "Range is Yeo, and it comes from holding the territory's own token, best on your YUE. More Fornax is not more range."},
	{"layer": "void", "color": "#c46bff", "contracts": "VOID · LAU", "title": "The Void",
		"text": "LAU.Chat writes a line into Fomalhaute's logs: one board for everyone, kept for good. Names are not unique; your Aura, your wallet taken mod the Motzkin prime, tells who is who.",
		"look": "LAU.Void(true, true) is not a reset: in simulation, the Soul survived it."},
]


## Pure: the scene after a choice. 1 = look closer (stay), 2 = outward, 3 = inward. Wraps round.
static func next(i: int, choice: int) -> int:
	match choice:
		2:
			return (i + 1) % SCENES.size()
		3:
			return posmod(i - 1, SCENES.size())
	return i


## Pure: a scene's text (BBCode), with the closer look when asked.
static func page(i: int, looked: bool) -> String:
	var s: Dictionary = SCENES[i]
	var t := "[color=%s][b]%d · %s[/b][/color]   [color=#8e97a9]layer: %s · %s[/color]\n\n%s\n" % [s["color"], i + 1, String(s["title"]).to_upper(), s["layer"], s["contracts"], s["text"]]
	if looked:
		t += "\n[color=%s]%s[/color]\n" % [s["color"], s["look"]]
	t += "\n[color=#8e97a9]1  look closer    2  outward, to %s    3  inward, to %s    Esc  step away[/color]" % [
		SCENES[next(i, 2)]["title"], SCENES[next(i, 3)]["title"]]
	return t
