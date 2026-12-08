class_name DeckLine
extends RefCounted
## A deck as one room line (WP 17.4, LEARNINGS §105): Maria's "the 'cards' themselves are just any {json}", kept honest.
## Pure: the line, its parse, and the check against a deck read at the line's block (BarsRead.deck_of).
##
##   🃏 deck {"b":28258795,"n":7,"c":{"a1b2c3d4":[9,7],"0f00aa11":[6,4],…}}
##
## b = the block the deck was read at, n = how many cards the deck had there, c = up to MAX cards, strongest first, each
## a QING's first 8 hex with its RAVEN and EAGLE floors. Who posted it is the line's signer (tx.from), never a name in the
## text. Anyone checks it: the signer's YUE (CHAN.Yan) and YUE.Bar over the territories at block b, card by card. A card
## the read does not show, or shows with other floors, is ✗; a code that matches no QING or two is "—". A deck read after
## the line's own block is refused: a line can't claim bars from its future.

const MARK := "🃏"
const HEAD := "🃏 deck "
const MAX := 12
const MAX_LEN := 280  ## a room line (ChatPanel.MAX_LEN)


static func code_of(qing: String) -> String:
	var q := qing.to_lower()
	return q.substr(2, 8) if q.begins_with("0x") else q.left(8)


## The line for `deck` (BarDeck cards, strongest first) read at `block`. "" for an empty or unread deck.
static func line(deck: Array, block: int) -> String:
	if deck.is_empty() or block <= 0:
		return ""
	var take := mini(deck.size(), MAX)
	while take > 0:
		var parts: Array = []
		for i in take:
			var c: Dictionary = deck[i]
			parts.append("\"%s\":[%d,%d]" % [code_of(String(c["qing"])), int(c["floors"][0]), int(c["floors"][1])])
		var s := "%s{\"b\":%d,\"n\":%d,\"c\":{%s}}" % [HEAD, block, deck.size(), ",".join(parts)]
		if s.length() <= MAX_LEN:
			return s
		take -= 1
	return ""


## A line back into {block, n, cards: [[code, raven, eagle]], …} in the line's order, or {} if it isn't a deck line.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not t.begins_with(HEAD):
		return {}
	var js := JSON.new()
	if js.parse(t.substr(HEAD.length())) != OK:
		return {}
	var j = js.data
	if not (j is Dictionary) or not (j.get("c") is Dictionary):
		return {}
	var b = j.get("b")
	var n = j.get("n")
	if not (b is float) or not (n is float) or b < 1 or n < 1 or b != floor(b) or n != floor(n):
		return {}
	var out: Array = []
	for k in (j["c"] as Dictionary).keys():
		var code := String(k)
		var v = j["c"][k]
		if code.length() != 8 or not code.is_valid_hex_number() or code != code.to_lower():
			return {}
		if not (v is Array) or (v as Array).size() != 2:
			return {}
		for f in v:
			if not (f is float) or f < 0 or f > 16 or f != floor(f):
				return {}
		out.append([code, int(v[0]), int(v[1])])
	if out.is_empty() or out.size() > MAX or out.size() > int(n):
		return {}
	# The JSON object's order is the line's order (Godot keeps insertion order).
	return {"block": int(b), "n": int(n), "cards": out}


## Checks a parsed line against `deck` (the signer's BarDeck cards read at the line's block). `line_block` is the block the
## line was mined in (-1 unknown). {ok (every card and the count match), rows: [{code, claimed, read, mark ✓ ✗ —, why}],
## n_ok, why}
static func check(parsed: Dictionary, deck: Array, line_block: int = -1) -> Dictionary:
	var out := {"ok": false, "rows": [], "n_ok": false, "why": ""}
	if parsed.is_empty():
		out["why"] = "not a deck line"
		return out
	if line_block >= 0 and int(parsed["block"]) > line_block:
		out["why"] = "the deck's block %d is after the line's own block %d" % [int(parsed["block"]), line_block]
		return out
	var by_code := {}
	for c in deck:
		var code := code_of(String(c["qing"]))
		by_code[code] = by_code.get(code, []) + [c]
	var all_ok := true
	for x in parsed["cards"]:
		var code := String(x[0])
		var claimed := [int(x[1]), int(x[2])]
		var hits: Array = by_code.get(code, [])
		var row := {"code": code, "claimed": claimed, "read": [], "mark": "—", "why": "", "qing": ""}
		if hits.size() > 1:
			row["why"] = "two QINGs start %s" % code
			all_ok = false
		elif hits.is_empty():
			row["mark"] = "✗"
			row["why"] = "no bars there at block %d" % int(parsed["block"])
			all_ok = false
		else:
			var c: Dictionary = hits[0]
			row["qing"] = String(c["qing"])
			row["read"] = [int(c["floors"][0]), int(c["floors"][1])]
			row["mark"] = "✓" if row["read"] == claimed else "✗"
			if row["mark"] == "✗":
				row["why"] = "the chain says %d · %d" % [row["read"][0], row["read"][1]]
				all_ok = false
		out["rows"].append(row)
	out["n_ok"] = int(parsed["n"]) == deck.size()
	out["ok"] = all_ok and out["n_ok"]
	if not out["n_ok"]:
		out["why"] = "the line says %d cards; the chain shows %d" % [int(parsed["n"]), deck.size()]
	return out
