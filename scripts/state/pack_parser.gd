class_name PackParser
extends RefCounted
## Her typed verbs for your pack (WP 17.1, LEARNINGS §98): her "inventory items … transformed in-game via interactive
## prompts (> TAKE RECEPTACLE)". Pure: a typed line → what it asks. A line here is never posted and never signs: the
## chat bar routes a line that starts with "/" or ">" to the verbs (ChatFeed.run_verb), and a move only opens
## "Where to keep it" (HoldingsPanel) preset to it, where the player checks it and presses Move.
##
##   i · inv · inventory · pack · bag           → {verb: "inventory"}
##   x <item> · examine <item>                  → {verb: "examine", item}
##   put [n|all] <item> in|into|on|to lau       → {verb: "move", item, amount, dir: 0}  (wallet → LAU)
##   take [n|all] <item> from|out of|off lau    → {verb: "move", item, amount, dir: 1}  (LAU → wallet)
##   put [n|all] <item> in wallet               → the same as take
##   drop|put|give [n|all] <item> in|into|to yue → {verb: "move", item, amount, dir: 2}  (wallet → YUE, ONE WAY)
##
## {} = not a pack line (another verb may take it); {verb: "", why} = a pack verb said in a way it can't be read.
## `amount` is the typed text ("" = none said: the panel asks), "all", or a number as typed; HoldingsMoves.amount_wei
## checks it against the balance at Move. `dir` indexes HoldingsMoves.DIRECTIONS.

const INVENTORY := ["i", "inv", "inventory", "pack", "bag"]
const EXAMINE := ["x", "examine", "inspect"]
const PUT := ["put", "place", "move", "store", "keep"]
const TAKE := ["take", "withdraw", "get"]
const DROP := ["drop", "give", "sell"]
const FILLER := ["the", "my", "your", "a", "an", "some", "of"]
const PLACE_WORDS := {"lau": "lau", "wallet": "wallet", "yue": "yue"}
const INTO := ["in", "into", "on", "onto", "to"]
const OUT_OF := ["from", "off", "out"]


## The line as words: "/" or ">" in front taken off, lower case, the fillers dropped.
static func words(text: String) -> PackedStringArray:
	var t := text.strip_edges().to_lower()
	while t.begins_with("/") or t.begins_with(">"):
		t = t.substr(1).strip_edges()
	var out := PackedStringArray()
	for w in t.split(" ", false):
		if not w in FILLER:
			out.append(w)
	return out


static func parse(text: String) -> Dictionary:
	var w := words(text)
	if w.is_empty():
		return {}
	var v := w[0]
	if v in INVENTORY and w.size() == 1:
		return {"verb": "inventory"}
	if v in EXAMINE:
		if w.size() < 2:
			return {"verb": "", "why": "Examine what? Say x and a thing in your pack (i lists it)."}
		return {"verb": "examine", "item": " ".join(w.slice(1))}
	if v in PUT or v in TAKE or v in DROP:
		return _move(v, w.slice(1))
	return {}


static func _is_amount(s: String) -> bool:
	if s == "all" or s == "everything":
		return true
	if s.begins_with("-") or s == "" or s == ".":
		return false
	var parts := s.split(".")
	if parts.size() > 2:
		return false
	for p in parts:
		if p != "" and not p.is_valid_int():
			return false
	return true


static func _move(v: String, rest: PackedStringArray) -> Dictionary:
	var amount := ""
	if not rest.is_empty() and rest[0].begins_with("-"):
		return {"verb": "", "why": "An amount above zero, or all: %s 5 fornax %s." % [v, _example_place(v)]}
	if not rest.is_empty() and _is_amount(rest[0]):
		amount = "all" if rest[0] == "everything" else rest[0]
		rest = rest.slice(1)
	# The place: the last word; the preposition before it ("out of" ends in "of", a filler already gone).
	var place := ""
	var prep := ""
	if rest.size() >= 2 and PLACE_WORDS.has(rest[rest.size() - 1]) and (rest[rest.size() - 2] in INTO or rest[rest.size() - 2] in OUT_OF):
		place = PLACE_WORDS[rest[rest.size() - 1]]
		prep = rest[rest.size() - 2]
		rest = rest.slice(0, rest.size() - 2)
	var item := " ".join(rest)
	if item == "":
		return {"verb": "", "why": "%s what? Say the token: %s 5 fornax %s." % [v.capitalize(), v, _example_place(v)]}
	var out_of := prep in OUT_OF
	if v in TAKE:
		if place == "":
			return {"verb": "", "why": "Take it from where? take %s from lau (a YUE gives nothing back)." % item}
		if not out_of:
			return {"verb": "", "why": "Take %s from where? take %s from lau." % [item, item]}
	elif place == "":
		return {"verb": "", "why": "%s it where? %s %s %s." % [v.capitalize(), v, item, _example_place(v)]}
	var dir := -1
	if out_of:
		match place:
			"lau":
				dir = 1
			"yue":
				return {"verb": "", "why": "A YUE gives nothing back to a player: what sits there stays there."}
			"wallet":
				return {"verb": "", "why": "From your wallet to where? put %s in lau, or drop %s in yue." % [item, item]}
	else:
		match place:
			"lau":
				dir = 0
			"yue":
				dir = 2
			"wallet":
				dir = 1  # put … in wallet = take it out of the LAU
	if v in DROP and dir != 2:
		return {"verb": "", "why": "Drop is for the YUE (one way): drop %s in yue. Your LAU: put %s in lau." % [item, item]}
	return {"verb": "move", "item": item, "amount": amount, "dir": dir}


static func _example_place(v: String) -> String:
	return "in yue" if v in DROP else ("from lau" if v in TAKE else "in lau")
