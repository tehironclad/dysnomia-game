class_name Brood
extends RefCounted
## Your brood (WP 20.8, LEARNINGS §128): her Principia plates #28–#35 as companions, one by one as your contracts give them
## life. Pure.
## Hers (TSVOS Vol. 14, Chapter 115, "ShoOTs 4 ATROPA … Animatronic Larvae, and Programmable Agents (#28..#35)"): eight
## specimens, each with its contract, through her six stages E0 180‰, E1 380‰, E2 620‰, E3 820‰, E4 950‰, E5 1000‰:
##   #28 Atropa-Belladonna vaeseniana (LAU, shoots)     #29 Mandragora-Vitis chorea (YUE, shoots)
##   #30 Bombyx-Saturnia sericigera (QING, larva)       #31 Odonata-Anax labialis (GWAT, larva)
##   #32 Myrmeleon-Chrysopa vorax (LAU, larva)          #33 Aurelia-Ephyra strobilata (YUE, larva: built as `Larva`)
##   #34 Trochophora-Nauplius ciliatus (QING, agent)    #35 Vaesen-Atropa agonistes (the 36th guardian's crown)
## Ours: which real read grows each one, and the thresholds. Each stage comes from one read with its source and block;
## not read = no stage ("—"), never E0; a scan that stopped early is a floor ("at least"). #31 lives on GWAT, which is not
## deployed: it stays dark and says so. #35, the crown, shows only when the six living members are all read and at E5.

const PERMILLE := [180, 380, 620, 820, 950, 1000]  ## hers: E0…E5 as a share of the grown body
const FOURFOLD := [0, 1, 4, 16, 64, 256]  ## ours: her ×4 steps (as the larva's, LEARNINGS §46)
const DOUBLING := [0, 1, 2, 4, 8, 16]     ## ours: for counts that stay small (QINGs, days in a row, her tokens)

## Her eight, in her order. `measure` (ours) names the read; `steps` its thresholds.
const MEMBERS := [
	{"n": 28, "code": "ATROPA-28", "taxon": "Atropa-Belladonna vaeseniana", "class": "SHOOTS 4 ATROPA", "contract": "LAU",
		"common": "belladonna shoots", "measure": "firsts", "steps": "firsts",
		"what": "your LAU's firsts (a room line, a Fuel, a fair round, Basilica, DO): one shoot each"},
	{"n": 29, "code": "ATROPA-29", "taxon": "Mandragora-Vitis chorea", "class": "SHOOTS 4 ATROPA", "contract": "YUE",
		"common": "mandrake and vine", "measure": "days", "steps": "fourfold",
		"what": "DysnomiaTime days with a reaction of your YUE (its mints, read from the logs)"},
	{"n": 30, "code": "LARVA-30", "taxon": "Bombyx-Saturnia sericigera", "class": "ANIMATRONIC LARVA", "contract": "QING",
		"common": "silkworm", "measure": "bars", "steps": "doubling",
		"what": "the QINGs your bars stand in (YUE.Bar, one block)"},
	{"n": 31, "code": "LARVA-31", "taxon": "Odonata-Anax labialis", "class": "ANIMATRONIC LARVA", "contract": "GWAT",
		"common": "dragonfly nymph", "measure": "gwat", "steps": "",
		"what": "GWAT is not deployed: no stage can be read"},
	{"n": 32, "code": "LARVA-32", "taxon": "Myrmeleon-Chrysopa vorax", "class": "ANIMATRONIC LARVA", "contract": "LAU",
		"common": "antlion", "measure": "her_tokens", "steps": "doubling",
		"what": "her contracts' own tokens in your wallet (of 21: what fell into its pit)"},
	{"n": 33, "code": "LARVA-33", "taxon": "Aurelia-Ephyra strobilata", "class": "ANIMATRONIC LARVA", "contract": "YUE",
		"common": "ephyra (your larva)", "measure": "mints", "steps": "fourfold",
		"what": "your YUE's mints (every Su and Play), read from the logs"},
	{"n": 34, "code": "AGENT-34", "taxon": "Trochophora-Nauplius ciliatus", "class": "PROGRAMMABLE AGENT", "contract": "QING",
		"common": "trochophore agent", "measure": "streak", "steps": "doubling",
		"what": "your best run of DysnomiaTime days in a row with a reaction"},
	{"n": 35, "code": "AGENT-35", "taxon": "Vaesen-Atropa agonistes", "class": "36TH GUARDIAN CROWN", "contract": "",
		"common": "the crown", "measure": "crown", "steps": "",
		"what": "shows only when the six living members are read and all at E5"},
]


static func steps_of(kind: String) -> Array:
	return FOURFOLD if kind == "fourfold" else DOUBLING


## The stage for a count on a ladder (null = unread → -1).
static func stage_of(count, steps: Array) -> int:
	if count == null:
		return -1
	var s := 0
	for i in steps.size():
		if int(count) >= int(steps[i]):
			s = i
	return s


## The facts the brood grows from (gathered by `facts_from`, or given by a test): {firsts: {room, fuel, fair, basilica,
## do} each true/false/null; mints, days, streak: int or null (+ complete: bool, record_block); bars: int or null
## (+ bars_block); her_tokens: int or null (+ tokens_block); has_lau, has_yue: bool}.
## → {members: [{n, code, taxon, class, contract, common, what, stage, floor, permille, count, source, block, dark}],
##    crown: bool, alive: int, line}.
static func of(f: Dictionary) -> Dictionary:
	var out: Array = []
	var living_e5 := 0
	var living_read := 0
	for m in MEMBERS:
		var e := (m as Dictionary).duplicate()
		e["stage"] = -1
		e["floor"] = false
		e["count"] = null
		e["block"] = -1
		e["dark"] = false
		e["source"] = ""
		match String(m["measure"]):
			"firsts":
				if bool(f.get("has_lau", false)):
					var fs: Dictionary = f.get("firsts", {})
					var known := 0
					var found := 0
					for k in ["room", "fuel", "fair", "basilica", "do"]:
						if fs.get(k) != null:
							known += 1
							found += 1 if bool(fs[k]) else 0
					if known > 0:
						e["count"] = found
						e["stage"] = found
						e["floor"] = known < 5
					e["source"] = "MoveLog (your moves' first logs and receipts)"
					e["block"] = int(f.get("moves_block", -1))
			"mints", "days", "streak":
				if bool(f.get("has_yue", false)) and f.get(String(m["measure"])) != null:
					e["count"] = int(f[String(m["measure"])])
					e["stage"] = stage_of(e["count"], steps_of(String(m["steps"])))
					e["floor"] = not bool(f.get("complete", true))
				e["source"] = "your YUE's mint logs (PlayerRecord)"
				e["block"] = int(f.get("record_block", -1))
			"bars":
				if f.get("bars") != null:
					e["count"] = int(f["bars"])
					e["stage"] = stage_of(e["count"], DOUBLING)
				e["source"] = "YUE.Bar(QING)"
				e["block"] = int(f.get("bars_block", -1))
			"her_tokens":
				if f.get("her_tokens") != null:
					e["count"] = int(f["her_tokens"])
					e["stage"] = stage_of(e["count"], DOUBLING)
					e["floor"] = bool(f.get("tokens_partial", false))
				e["source"] = "balanceOf on your wallet (PlayerState)"
				e["block"] = int(f.get("tokens_block", -1))
			"gwat":
				e["dark"] = true
				e["source"] = "GWAT not deployed"
		e["permille"] = PERMILLE[int(e["stage"])] if int(e["stage"]) >= 0 else 0
		if String(m["measure"]) not in ["gwat", "crown"]:
			if int(e["stage"]) >= 0:
				living_read += 1
				if int(e["stage"]) == 5 and not bool(e["floor"]):
					living_e5 += 1
		out.append(e)
	var crown := living_read == 6 and living_e5 == 6
	var last: Dictionary = out[out.size() - 1]
	if crown:
		last["stage"] = 5
		last["permille"] = 1000
		last["source"] = "the six living members at E5"
	var alive := 0
	for e in out:
		if int(e["stage"]) >= 0 and not bool(e["dark"]) and int(e["n"]) != 35:
			alive += 1
	return {"members": out, "crown": crown, "alive": alive,
		"line": "Your brood: %d of her 6 living specimens read%s" % [alive, " · the crown is yours" if crown else ""]}


## The facts from what Session has read (no reads here). `ps` a PlayerState, `rec` a PlayerRecord, `moves` a MoveLog.
static func facts_from(ps, rec, moves, bars, bars_block: int) -> Dictionary:
	var f := {"has_lau": ps != null and ps.has_lau(), "has_yue": ps != null and ps.has_yue()}
	if moves != null:
		var mf: Dictionary = moves.facts()
		f["firsts"] = {"room": mf.get("room"), "fuel": mf.get("fuel"), "fair": mf.get("fair"), "basilica": mf.get("basilica"), "do": mf.get("do")}
		f["moves_block"] = int(moves.block)
	if rec != null and rec.ok:
		f["mints"] = rec.reactions
		f["days"] = rec.days.size()
		f["streak"] = rec.best
		f["complete"] = rec.complete
		f["record_block"] = rec.block
	if bars is Dictionary and bars_block >= 0:
		f["bars"] = (bars as Dictionary).size()
		f["bars_block"] = bars_block
	if ps != null and not ps.system_read.is_empty():
		var n := 0
		var partial := false
		for sy in ps.system_read:
			if not bool(ps.system_read[sy]):
				partial = true
			elif not BigInt.is_zero(ps.system.get(sy, PackedInt64Array())):
				n += 1
		f["her_tokens"] = n
		f["tokens_partial"] = partial
		f["tokens_block"] = int(ps.block)
	return f


## A member's line: "#30 silkworm · QING · E2 (620‰) · 3 QINGs · YUE.Bar(QING), block N".
static func row_line(e: Dictionary) -> String:
	var head := "#%d %s · %s" % [int(e["n"]), String(e["common"]), String(e["contract"]) if String(e["contract"]) != "" else "crown"]
	if bool(e["dark"]):
		return head + " · dark: GWAT is not deployed"
	if int(e["n"]) == 35:
		return head + (" · E5: the six living members at E5" if int(e["stage"]) == 5 else " · not yet: the six living members must all be read at E5")
	if int(e["stage"]) < 0:
		return head + " · — (%s not read)" % String(e["what"]).split(" (")[0]
	return "%s · %sE%d (%d‰) · %s %s · %s%s" % [head, "at least " if bool(e["floor"]) else "", int(e["stage"]), int(e["permille"]),
		str(e["count"]), _unit(e), String(e["source"]), (", block %s" % TokenFormat.group(str(int(e["block"])))) if int(e["block"]) >= 0 else ""]


static func _unit(e: Dictionary) -> String:
	var c := int(e["count"])
	match String(e["measure"]):
		"firsts": return "of 5 firsts"
		"days": return "day" if c == 1 else "days"
		"streak": return "in a row"
		"bars": return "QING" if c == 1 else "QINGs"
		"her_tokens": return "of her 21 tokens"
		"mints": return "mint" if c == 1 else "mints"
	return ""
