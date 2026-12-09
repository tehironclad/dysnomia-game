class_name TurnStrip
extends RefCounted
## Every move is one turn in seven parts (her words: axle, body, rim, tire, 4-box engine, 2-stroke fire, write-back;
## docs/DESIGN_SPINE_2026-12-07.md §3.1; the mapping is ours; WP 13.5, LEARNINGS §75). Pure. The first four say what the
## move is (who · where · what it pays you · the verb), the last three are Cardinal Scheuchzer's lamps (the block it was
## simulated on · sign and send · receipt verified and state re-read). Part 7 is the only place a move counts as done.

const PARTS := [
	{"n": 1, "hers": "axle", "word": "who"},
	{"n": 2, "hers": "body", "word": "where"},
	{"n": 3, "hers": "rim", "word": "pays"},
	{"n": 4, "hers": "tire", "word": "verb"},
	{"n": 5, "hers": "4-box engine", "word": "block"},
	{"n": 6, "hers": "2-stroke fire", "word": "fire"},
	{"n": 7, "hers": "write-back", "word": "write-back"},
]

## Write labels → the verb and what it pays you (ours, in plain words; the chain says the amounts on the move's panel).
const VERBS := [
	["^Su at (.+)$", "Su", "+1 YUE; your bars at %s grow"],
	["^Beat at (.+)$", "Beat", "the Heart beats: your four holdings move"],
	["^The Judge's Beat", "Beat", "the Judge's Beat: your four holdings move"],
	["^(?:Room line|\\d+ room lines) at (.+?)(?: \\(one transaction\\))?$", "Chat", "a line on %s's board; nothing paid but gas"],
	["^Join", "Join", "the door: admitted for a day"],
	["^Approve", "Approve", "an exact allowance, nothing moved yet"],
	["^Fuel", "Fuel", "Fornax to the QING's furnace"],
	["^Tip", "Tip", "1 Ⓐ to a tower's wallet"],
	["^Swap", "Swap", "tokens on PulseX, at least the quoted amount"],
	["^Hong", "Hong", "buy at the YUE Exchange"],
	["^Hung", "Hung", "sell at the YUE Exchange"],
	["^Pay", "Pay", "a ticket: plays on its receipt"],
	["^Affection Fair", "Play", "a fair ticket"],
	["^Move", "Move", "your tokens between wallet and LAU"],
	["^Send", "Send", "to your YUE (one way)"],
	["^Forge your LAU", "Forge", "your person, a LAU"],
	["^Name your LAU", "Name", "your LAU's username"],
	["^Bind your LAU|^Use your LAU", "Bind", "this LAU as you (CHO.Enter)"],
	["^Wake your YUE", "Wake", "your YUE"],
	["^Stop .+ drawing from your YUE", "OptOut", "that contract can no longer move tokens out of your YUE"],
	["^Found your LAU's QING", "New", "your LAU's token gets its QING (MAP.New)"],
	["^Write a line in your journal", "Log", "a public line in your SHIO's journal"],
	["^Keep this name on my LAU", "Alias", "your name for an address, kept on your LAU (+1 LAU into it)"],
]

static var _res: Array = []


## {verb, pays} for a write's label; the label's first word and "—" when it is not one of ours.
static func verb_of(label: String) -> Dictionary:
	if _res.is_empty():
		for v in VERBS:
			_res.append(RegEx.create_from_string(String(v[0])))
	for i in VERBS.size():
		var m: RegExMatch = _res[i].search(label)
		if m != null:
			var pays := String(VERBS[i][2])
			if pays.contains("%s"):
				pays = pays % (m.get_string(1) if m.get_group_count() >= 1 and m.get_string(1) != "" else "this QING")
			return {"verb": String(VERBS[i][1]), "pays": pays}
	var w := label.split(" ", false)
	return {"verb": String(w[0]) if not w.is_empty() else "—", "pays": "—"}


## The seven parts for a Ledger record: [{n, hers, word, text, state: "set" | "lit" | "dim" | "threat"}].
## who/where: names as written ("" = "—"). lamps = Scheuchzer.lamps_of(rec) (0–4); threat: a failure's threat name or "".
static func parts(rec: Dictionary, who: String, where: String, lamps: int, threat: String) -> Array:
	var v := verb_of(String(rec.get("label", "")))
	var out: Array = []
	var texts := [who if who != "" else "—", where if where != "" else "—", v["pays"], v["verb"]]
	for i in 4:
		var p: Dictionary = PARTS[i].duplicate()
		p["text"] = texts[i]
		p["state"] = "set"
		out.append(p)
	# 5 the block (simulate lit), 6 fire (sign lit), 7 write-back (receipt and re-read both lit).
	var blk := int(rec.get("block", -1))
	var lit := [lamps >= 1, lamps >= 2, lamps >= 4]
	var t5 := "simulated" if lit[0] else "—"
	var t6 := "signed, sent" if lit[1] else "—"
	var t7 := ("block %d, re-read" % blk) if lit[2] else (("mined in block %d" % blk) if lamps >= 3 and blk >= 0 else "—")
	var tx := [t5, t6, t7]
	var failed := threat != ""
	for i in 3:
		var p: Dictionary = PARTS[4 + i].duplicate()
		p["text"] = tx[i]
		p["state"] = "lit" if lit[i] else ("threat" if failed and (i == 0 or lit[i - 1]) else "dim")
		out.append(p)
	return out


## True only when part 7 is lit: the one place a move counts as done.
static func done(parts_: Array) -> bool:
	return parts_.size() == 7 and String(parts_[6]["state"]) == "lit"


## One line: "who · where · pays · VERB  ▸  block ✓ · fire ✓ · write-back —".
static func line(parts_: Array) -> String:
	var a: Array = []
	for i in 4:
		a.append(String(parts_[i]["text"]))
	var b: Array = []
	for i in range(4, 7):
		var st := String(parts_[i]["state"])
		b.append("%s %s" % [parts_[i]["word"], {"lit": "✓", "threat": "✗", "dim": "—"}.get(st, "—")])
	return "%s  ▸  %s" % [" · ".join(a), " · ".join(b)]
