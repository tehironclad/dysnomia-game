class_name HerVerbs
extends RefCounted
## Her fourteen verbs (WP 17.2, LEARNINGS §99; docs/RESEARCH_VIDEOS_2026-12-08.md §1, §3). Her notebook (TSVOS Vol 2
## §3.1–3.2) gives every discoverable object a verb mask out of fourteen: open, close, give, pick up, look at, talk to,
## use, push, pull, walk to, turn on, turn off, fix, read, each matched to an Ogham letter (U+1681…U+168E, Beith to
## Straif; shown by NAME, no font has them). Pure: the verbs, their masks and the typed line's parse.
##
## A typed line: `> open the cabinet`, `/look at the heart`, `> use cel 3 on the monolith`, `> give cel 1 to the steward`,
## `> turn the lamp off`. Three room words stand alone: `look` (or `l`), `exits`, `who`. Nothing here signs or posts:
## ChatFeed tries these before the pack's verbs only when the noun is an object in reach of the town (TownSearch).

const VERBS := ["open", "close", "give", "pick_up", "look_at", "talk_to", "use", "push", "pull", "walk_to", "turn_on",
	"turn_off", "fix", "read"]
const WORDS := {"open": "Open", "close": "Close", "give": "Give", "pick_up": "Pick up", "look_at": "Look at",
	"talk_to": "Talk to", "use": "Use", "push": "Push", "pull": "Pull", "walk_to": "Walk to", "turn_on": "Turn on",
	"turn_off": "Turn off", "fix": "Fix", "read": "Read"}
## Her verb ↔ Ogham pairing, in her order (Qingdom.OGHAM's first fourteen).
const OGHAM := ["Beith", "Luis", "Fearn", "Sail", "Nion", "Uath", "Dair", "Tinne", "Coll", "Ceirt", "Muin", "Gort",
	"nGéadal", "Straif"]
const ROOM := ["look", "exits", "who"]

## One word that is a verb by itself (the first word typed).
const ONE := {"open": "open", "unlock": "open", "close": "close", "shut": "close", "give": "give", "hand": "give",
	"take": "pick_up", "grab": "pick_up", "get": "pick_up", "examine": "look_at", "x": "look_at", "inspect": "look_at",
	"talk": "talk_to", "speak": "talk_to", "ask": "talk_to", "greet": "talk_to", "use": "use", "press": "push",
	"push": "push", "pull": "pull", "tug": "pull", "fix": "fix", "mend": "fix", "repair": "fix", "read": "read",
	"study": "read"}
## Two words (the first two typed).
const TWO := {"pick up": "pick_up", "look at": "look_at", "look in": "look_at", "talk to": "talk_to", "speak to": "talk_to",
	"walk to": "walk_to", "go to": "walk_to", "head to": "walk_to", "turn on": "turn_on", "switch on": "turn_on",
	"light up": "turn_on", "turn off": "turn_off", "switch off": "turn_off", "put out": "turn_off"}
const ARTICLES := ["the", "a", "an", "my", "this", "that", "your"]
## "use X on Y", "give X to Y".
const JOIN := ["on", "with", "to", "at", "into", "in"]


static func bit(verb: String) -> int:
	var i := VERBS.find(verb)
	return (1 << i) if i >= 0 else 0


static func mask_of(verbs: Array) -> int:
	var m := 0
	for v in verbs:
		m |= bit(String(v))
	return m


static func has(mask: int, verb: String) -> bool:
	var b := bit(verb)
	return b != 0 and (mask & b) != 0


## The verbs in a mask, in her order.
static func verbs_of(mask: int) -> Array:
	var out: Array = []
	for i in VERBS.size():
		if mask & (1 << i):
			out.append(VERBS[i])
	return out


static func words(verb: String) -> String:
	return String(WORDS.get(verb, verb))


## "Look at (Nion)": the verb and its letter by name.
static func with_letter(verb: String) -> String:
	var i := VERBS.find(verb)
	return "%s (%s)" % [words(verb), OGHAM[i]] if i >= 0 else words(verb)


## A typed line → {verb, noun, with, why}; {} when it is not a "/" or ">" line or doesn't open with one of her verbs
## or room words. verb is one of VERBS, or "look" / "exits" / "who"; noun and with are the object's words
## (articles dropped); why is set (and verb "") when the shape can't be read.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not (t.begins_with("/") or t.begins_with(">")):
		return {}
	var w: Array = []
	for s in t.substr(1).to_lower().replace(",", " ").replace(".", " ").replace("!", " ").replace("?", " ").split(" ", false):
		w.append(String(s))
	if w.is_empty():
		return {}
	var first := String(w[0])
	if w.size() == 1 and first in ["look", "l"]:
		return {"verb": "look", "noun": "", "with": "", "why": ""}
	if w.size() == 1 and first in ["exits", "exit?", "where"]:
		return {"verb": "exits", "noun": "", "with": "", "why": ""}
	if w.size() == 1 and first in ["who", "people"]:
		return {"verb": "who", "noun": "", "with": "", "why": ""}
	var verb := ""
	var rest: Array = []
	if w.size() >= 2 and TWO.has(first + " " + String(w[1])):
		verb = String(TWO[first + " " + String(w[1])])
		rest = w.slice(2)
	elif first in ["look", "l"]:  # "look heart" = look at
		verb = "look_at"
		rest = w.slice(1)
	elif first in ["turn", "switch"] and w.size() >= 3 and String(w[w.size() - 1]) in ["on", "off"]:  # "turn the lamp off"
		verb = "turn_on" if String(w[w.size() - 1]) == "on" else "turn_off"
		rest = w.slice(1, w.size() - 1)
	elif first == "pick" and w.size() >= 3 and String(w[w.size() - 1]) == "up":  # "pick the cairn up"
		verb = "pick_up"
		rest = w.slice(1, w.size() - 1)
	elif ONE.has(first):
		verb = String(ONE[first])
		rest = w.slice(1)
	else:
		return {}
	var noun_w: Array = []
	var with_w: Array = []
	var second := false
	for s in rest:
		if String(s) in ARTICLES:
			continue
		if String(s) in JOIN and not second and not noun_w.is_empty() and verb in ["use", "give"]:
			second = true
			continue
		(with_w if second else noun_w).append(s)
	var noun := " ".join(noun_w)
	var other := " ".join(with_w)
	if noun == "":
		return {"verb": "", "noun": "", "with": "", "why": "%s what? Name it: “> %s the monolith”." % [words(verb), words(verb).to_lower()]}
	if verb == "give" and other != "":  # "give cel 1 to the steward": the steward is the object, the cel what is given
		return {"verb": verb, "noun": other, "with": noun, "why": ""}
	if verb == "use" and other != "":  # "use cel 3 on the heart": the heart is the object
		return {"verb": verb, "noun": other, "with": noun, "why": ""}
	return {"verb": verb, "noun": noun, "with": "", "why": ""}


## "cel 3", "cel3", "the third cel", "3" → 3; else 0.
static func cel_number(words_in: String) -> int:
	var s := words_in.strip_edges().to_lower().replace("cel", " ").replace("#", " ").strip_edges()
	if s.is_valid_int():
		return int(s)
	var ord := ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
	for i in ord.size():
		if s.begins_with(ord[i]):
			return i + 1
	return 0
