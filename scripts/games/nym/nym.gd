class_name Nym
extends RefCounted
## Her acronym game, in the room (WP 20.16, LEARNINGS §131; docs/DESIGN_GAPS_2026-12-09.md §2b).
##
## Hers: libStrings (VOID's "strings", `Contracts.STRINGS`) has `RandomAcronym(uint8 MaxLength)` (2 to MaxLength capital
## letters drawn from MATH.Random(); 2 to MaxLength − 1 in fact, sampled at 24 blocks for MaxLength 3, 4, 6 and 7) and `CheckAcronym(string acronym, string phrase)` (view: do the phrase's words
## spell it). Her Nym (SOUL-ATROPA.md §VI, "domain/old"): "A 2-6 Letter Acronym … Each Round Will Last For 10 Minutes".
##
## Ours, on her two functions:
## - A round is ROUND_BLOCKS blocks (≈ her 10 minutes at ≈ 10 s a block) from a block that is a multiple of it. Its
##   letters are `RandomAcronym(MAX_LENGTH)` read as an eth_call AT that block: every caller gets the same letters there
##   (checked from three wallets), and nothing is sent (sent, it would move the shared random sequence and mint MATH).
## - An answer is a room line "🔤 nym <round block> <phrase>" (the chat bar's write path: simulate → sign → receipt).
##   It counts for its round when it was written in blocks round+1 … round+ROUND_BLOCKS.
## - Every client referees each answer with her `CheckAcronym(letters, phrase)` (a call, one Multicall3 for the lot):
##   ✓ her contract said true, ✗ false, "—" unread. `fits` mirrors her rule as the node answers it (words split on single
##   spaces, one word per letter, first bytes compared without ASCII case) for the panel's preview only; it never judges.
## - The first ✓ of a round is marked "first" (ours). Her NYM payouts and votes are not here: nothing is paid or minted.
##
## Pure: rounds, the line, its parse, the mirror, the board.

const ROUND_BLOCKS := 60
const MAX_LENGTH := 7        ## her MaxLength: she deals 2…MaxLength − 1 letters, so 7 deals her Nym's "2-6 letter acronym"
const LETTERS_MAX := MAX_LENGTH - 1
const LINE_HEAD := "🔤 nym "
const PHRASE_MAX := 140      ## a room line's room (ChatDraft) less the head and the block


## The round a block falls in: its first block (a multiple of ROUND_BLOCKS).
static func round_of(block: int) -> int:
	return block - posmod(block, ROUND_BLOCKS) if block > 0 else -1


## Blocks left to answer in `rnd` at `head` (0 = over).
static func blocks_left(rnd: int, head: int) -> int:
	return clampi(rnd + ROUND_BLOCKS - head, 0, ROUND_BLOCKS) if rnd > 0 and head > 0 else 0


## Does a line written at `block` count for round `rnd`?
static func in_round(rnd: int, block: int) -> bool:
	return rnd > 0 and block > rnd and block <= rnd + ROUND_BLOCKS


## RandomAcronym's answer (Chain.rpc result) → {state: "read", letters} | {state: "reverts", why} | {state: "unread"}.
static func letters_of(r: Dictionary) -> Dictionary:
	if r.get("ok", false):
		var v = Abi.decode(["string"], String(r.get("result", "")).trim_prefix("0x")) if String(r.get("result", "")).length() > 2 else null
		if v == null or not (v is Array) or (v as Array).is_empty():
			return {"state": "unread"}
		var t := String(v[0])
		for i in t.length():
			if t.unicode_at(i) < 65 or t.unicode_at(i) > 90:
				return {"state": "unread"}  # her letters are A–Z; anything else is not her answer
		return {"state": "read", "letters": t} if t.length() >= 2 else {"state": "unread"}
	if String(r.get("kind", "")) == "revert":
		var rv := Abi.revert_of(r)
		return {"state": "reverts", "why": String(rv.get("name", "")) if String(rv.get("name", "")) != "" else String(rv.get("selector", "—"))}
	return {"state": "unread"}


## CheckAcronym's answer → true | false | null (unread).
static func verdict_of(r: Dictionary):
	if not r.get("ok", false):
		return null
	var h := String(r.get("result", "")).trim_prefix("0x")
	if h.length() != 64 or not h.is_valid_hex_number():
		return null
	return not BigInt.is_zero(BigInt.from_hex(h))


static func line_of(rnd: int, phrase: String) -> String:
	return "%s%d %s" % [LINE_HEAD, rnd, phrase.strip_edges()]


## A room line's text → {round, phrase} | {} (not an answer). The phrase is kept exactly as written after one space.
static func parse(text: String) -> Dictionary:
	if not text.begins_with(LINE_HEAD):
		return {}
	var rest := text.substr(LINE_HEAD.length())
	var sp := rest.find(" ")
	if sp <= 0:
		return {}
	var b := rest.left(sp)
	if not b.is_valid_int() or int(b) <= 0 or posmod(int(b), ROUND_BLOCKS) != 0:
		return {}
	var phrase := rest.substr(sp + 1)
	if phrase == "" or phrase.length() > PHRASE_MAX:
		return {}
	return {"round": int(b), "phrase": phrase}


static func _fold(c: int) -> int:
	return c + 32 if c >= 65 and c <= 90 else c


## Our mirror of her rule, as the node answered it (tests/golden/nym.json): never the referee, only the panel's preview.
static func fits(letters: String, phrase: String) -> bool:
	var a := letters.to_utf8_buffer()
	if a.is_empty() or phrase == "":
		return false
	var words := phrase.split(" ", true)  # her split: a double space is an empty word
	if words.size() != a.size():
		return false
	for i in words.size():
		var w := String(words[i]).to_utf8_buffer()
		if w.is_empty() or _fold(int(w[0])) != _fold(int(a[i])):
			return false
	return true


## What the mirror says about a draft, in plain words ("" when it fits).
static func hint(letters: String, phrase: String) -> String:
	if letters == "":
		return "the letters aren't read yet"
	if phrase.strip_edges() == "":
		return "one word for each of %s" % " · ".join(letters.split(""))
	if phrase != phrase.strip_edges() or phrase.contains("  "):
		return "single spaces only, none at the ends (the rule)"
	var n := phrase.split(" ", true).size()
	if n != letters.length():
		return "%d word%s for %d letters" % [n, "" if n == 1 else "s", letters.length()]
	if not fits(letters, phrase):
		return "the first letters don't spell %s" % letters
	return ""


## Has the room's history been read back to the round's start? (RoomFeed: loaded_limit > 0, scanned_from, capped, the
## oldest line's block.) Until it has, the board is "—", never "none yet".
static func covered(loaded: bool, scanned_from: int, capped: bool, oldest_block: int, rnd: int) -> bool:
	if not loaded or rnd <= 0:
		return false
	if scanned_from >= 0 and scanned_from <= rnd + 1:
		return true
	return capped and oldest_block >= 0 and oldest_block <= rnd  # the line limit was hit, but already before the round


## The round's answers from room lines ([{text, block, tx, soul?, name?, wallet?}], any order), first per speaker and
## phrase: [{phrase, block, tx, who, key}], oldest first; lines outside the round are left out.
static func answers(lines: Array, rnd: int) -> Array:
	var out: Array = []
	var seen := {}
	for l in lines:
		var p := parse(String(l.get("text", "")))
		if p.is_empty() or int(p["round"]) != rnd:
			continue
		var block := int(l.get("block", -1))
		if not in_round(rnd, block):
			continue
		var soul := String(l.get("soul", ""))
		var who := String(l.get("name", "")) if String(l.get("name", "")) != "" else ("Soul " + soul if soul != "" else "—")
		var k := "%s|%s" % [soul if soul != "" else who, String(p["phrase"]).to_lower()]
		if seen.has(k):
			continue
		seen[k] = true
		out.append({"phrase": String(p["phrase"]), "block": block, "tx": String(l.get("tx", "")), "who": who, "key": k})
	out.sort_custom(func(x, y): return int(x["block"]) < int(y["block"]))
	return out


## The board: each answer with her verdict (verdicts: {phrase: true|false}; missing = "—"), and the first ✓ marked.
static func board(ans: Array, verdicts: Dictionary) -> Array:
	var out: Array = []
	var first := false
	for a in ans:
		var v = verdicts.get(String(a["phrase"]), null)
		var row: Dictionary = a.duplicate()
		row["mark"] = "—" if v == null else ("✓" if v else "✗")
		row["first"] = false
		if v == true and not first:
			row["first"] = true
			first = true
		out.append(row)
	return out


## "W · O · U · V · G"
static func spaced(letters: String) -> String:
	return " · ".join(letters.split("")) if letters != "" else "—"
