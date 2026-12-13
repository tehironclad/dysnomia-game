class_name RoomVerbs
extends RefCounted
## Every place is a room with a short list of verbs (docs/DESIGN_SPINE_2026-12-07.md §3.2, her MUD / SCUMM rooms; WP 13.5,
## LEARNINGS §75). Pure: one table per place, never more than six verbs (her 14 SCUMM verbs are the ceiling, not the target),
## the same verbs on the HUD (`line`) and as typed lines in the chat bar (`/su`, `/go void`: `parse`). A typed verb is never
## posted to the room: it does what its key does, and nothing signs without its own panel.
##
## Verb: {id, words, key (input action, "" = typed only), nouns ([] = none; else what "go"/"play" take)}.

const MAX := 6

## The places' tables. "territory" is the Core's ring of rooms; the rest are the doors' places.
const TABLES := {
	"territory": [
		{"id": "su", "words": "Su at the pylon: +1 YUE, your bars here grow", "key": "interact", "nouns": []},
		{"id": "beat", "words": "Beat the Heart (all four wheels on)", "key": "interact", "nouns": []},
		{"id": "go", "words": "go to a room", "key": "", "nouns": ["core", "room", "void", "arcade", "pub", "post", "arena", "swap", "fair", "pad", "tower", "back"]},  # back: from a keep to its town (WP 30.1)
		{"id": "chat", "words": "a line in this room (on chain)", "key": "chat", "nouns": []},
		{"id": "journey", "words": "your journey (a Su at each stop)", "key": "journey", "nouns": []},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"hall": [
		{"id": "chat", "words": "a line on the board (on chain)", "key": "chat", "nouns": []},
		{"id": "join", "words": "Join the room (its cover, admitted for a day)", "key": "", "nouns": []},
		{"id": "history", "words": "the board's history", "key": "chat_history", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"void": [
		{"id": "chat", "words": "a line to the Void (on chain)", "key": "chat", "nouns": []},
		{"id": "type", "words": "the terminal: the Seven Colours", "key": "interact", "nouns": []},
		{"id": "crank", "words": "the Antikythera's crank", "key": "interact", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"arcade": [
		{"id": "play", "words": "play a cabinet (dive in)", "key": "interact", "nouns": []},
		{"id": "deck", "words": "your bars as a deck: a Bars Duel across the table, post it, check others'", "key": "", "nouns": []},
		{"id": "chat", "words": "a line in this room (on chain)", "key": "chat", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"pub": [
		{"id": "order", "words": "a drink at the bar", "key": "bar_menu", "nouns": []},
		{"id": "play", "words": "pool or Twenty-One at a table", "key": "interact", "nouns": []},
		{"id": "chat", "words": "a line in this room (on chain)", "key": "chat", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"ledger": [
		{"id": "read", "words": "your book at the counter", "key": "interact", "nouns": []},
		{"id": "chat", "words": "a line in this room (on chain)", "key": "chat", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
	"arena": [
		{"id": "draw", "words": "the bracket at the stage desk (draw, play, post, replay)", "key": "interact", "nouns": []},
		{"id": "chat", "words": "a line in this room (on chain)", "key": "chat", "nouns": []},
		{"id": "go", "words": "go out", "key": "", "nouns": ["out"]},
		{"id": "card", "words": "your report card", "key": "report_card", "nouns": []},
	],
}

## Verbs that are typed only: they parse and `help` lists them, but the HUD's line (MAX) does not.
const TYPED := {
	"territory": [
		{"id": "fuel", "words": "Fornax to this QING: what it buys in Su (WP 21.5)", "key": "", "nouns": []},
	],
}

## Typed words that mean a verb (lower case, after the slash).
const ALIASES := {"go": ["go", "walk", "enter", "leave", "exit", "out"], "su": ["su", "camp", "stoke"], "beat": ["beat"], "chat": ["chat", "say", "post"],
	"journey": ["journey", "trail", "wagon"], "card": ["card", "report", "iris", "thistle"], "join": ["join"], "history": ["history"],
	"type": ["type", "terminal"], "crank": ["crank"], "play": ["play"], "order": ["order", "drink"], "read": ["read", "book"], "draw": ["draw", "bracket", "tournament", "fight"],
	"deck": ["deck", "decks", "bars"], "fuel": ["fuel", "fornax"]}


static func table(place: String) -> Array:
	return TABLES.get(place, [])


## The HUD's line: "HERE · Su E · Beat E · go · chat T · journey F8 · card F9" (keys from ControlsHelp.key_of via `key_of`).
static func line(place: String, key_of: Callable) -> String:
	var parts: Array = []
	for v in table(place):
		var k := String(v["key"])
		parts.append(String(v["id"]) + (("  " + String(key_of.call(k))) if k != "" else ""))
	return ("HERE · " + " · ".join(parts)) if not parts.is_empty() else ""


## A typed line: "/go void" → {verb: "go", noun: "void"}; {} when it is not a slash line; {verb: "", why} when the verb is
## not one of this room's. Never posted.
static func parse(place: String, text: String) -> Dictionary:
	var t := text.strip_edges().to_lower()
	if not t.begins_with("/"):
		return {}
	var w := t.substr(1).split(" ", false)
	if w.is_empty():
		return {"verb": "", "noun": "", "why": help(place)}
	var said := String(w[0])
	var noun := String(w[1]) if w.size() > 1 else ""
	if said in ["leave", "exit", "out"]:
		noun = "out"
	for v in table(place) + TYPED.get(place, []):
		var id := String(v["id"])
		if said == id or said in ALIASES.get(id, []):
			var nouns: Array = v["nouns"]
			if not nouns.is_empty():
				if noun == "" and nouns.size() == 1:
					noun = String(nouns[0])
				if not noun in nouns:
					return {"verb": "", "noun": "", "why": "%s where? %s" % [id, ", ".join(nouns)]}
			return {"verb": id, "noun": noun, "why": ""}
	return {"verb": "", "noun": "", "why": "Not a verb here. " + help(place)}


static func help(place: String) -> String:
	var ids: Array = (table(place) + TYPED.get(place, [])).map(func(v): return "/" + String(v["id"]) + (" <" + "|".join(v["nouns"]) + ">" if (v["nouns"] as Array).size() > 1 else ""))
	return "Here: " + " ".join(ids) if not ids.is_empty() else "No verbs here."
