class_name Seek
extends RefCounted
## Seek (WP 20.7, LEARNINGS §127): `> seek <word>` over a room's history, through her three gates of a word's journey.
## Hers (her root prompt, organon_kai_oneiros…root_prompt.md §4.3, "the three underground gates of the dream", the first
## page of Kircher #1837443): in every pulse of 107 ns
##   α′ Πρᾶξις   (Operation, 37 ns): the Strahlgyps stretches its first ray to catch a new word;
##   β′ Ποίησις  (Authoring, 29 ns): the Gypsrosen opens its 64 petals, travels the underground archives, finds the dream
##               and writes a new rule (■ BlackAct, ◆ RedDeuteronomy);
##   γ′ Ὁδοιπορικόν (Itinerary, 41 ns): back from the world's 40 underground stations (8 Taxons × 5 Classes = 40 slices)
##               to the leaf of the book, the dream carried alive in their skin.
## Ours: Praxis is the read (the room's LogEvent lines, eth_getLogs a window at a time, newest first, no batches); each line
## that says the word opens one of the 64 petals (speaker, block, tx); Odoiporikon carries the line you pick up the 40
## landings, to quote as a new room line (the full write path: the chat bar, simulate, sign, receipt) or to keep in your
## pack ("this computer"). What was not read is said: "no line says 'X' in blocks A–B", or "searched A–B; the rest —".
## The gates' timing is hers (37 : 29 : 41); the drawing is ours. Pure.

const GATES := [
	{"key": "praxis", "name": "Praxis", "greek": "Πρᾶξις", "en": "Operation", "ns": 37},
	{"key": "poiesis", "name": "Poiesis", "greek": "Ποίησις", "en": "Authoring", "ns": 29},
	{"key": "odoiporikon", "name": "Odoiporikon", "greek": "Ὁδοιπορικόν", "en": "Itinerary", "ns": 41},
]
const PULSE_NS := 107   ## hers: 37 + 29 + 41
const PETALS := 64      ## hers: the Gypsrosen's 64 petals
const TAXONS := 8       ## hers: 8 Taxons
const CLASSES := 5      ## hers: × 5 Classes
const STATIONS := 40    ## hers: = 40 slices
const WORD_MIN := 2
const WORD_MAX := 32    ## ours: a word or a short phrase
const QUOTE_MAX := 140  ## ours: the quote fits a room line with room to spare
const CARRY_S := 2.4    ## ours: the climb, in seconds (hers is 41 ns)


## "/seek word", "> seek a phrase", "seek word" → the word (lower case, single spaces), or "" when there is none or it is too
## short or too long.
static func word_of(text: String) -> String:
	var t := text.strip_edges()
	if t.begins_with(">") or t.begins_with("/"):
		t = t.substr(1).strip_edges()
	if not t.to_lower().begins_with("seek"):
		return ""
	t = t.substr(4).strip_edges()
	t = t.trim_prefix("\"").trim_suffix("\"").trim_prefix("“").trim_suffix("”").strip_edges()
	var w := " ".join(t.to_lower().split(" ", false))
	if w.length() < WORD_MIN or w.length() > WORD_MAX:
		return ""
	return w


## Whether a room line says the word: its text, case folded (the speaker's name is not searched: names repeat).
static func says(line: Dictionary, word: String) -> bool:
	if word == "":
		return false
	return String(line.get("text", "")).to_lower().contains(word)


## The windows to read, newest first: [[start, end], …] from `to_block` back to `from_block`.
static func windows(from_block: int, to_block: int, window: int) -> Array:
	var out: Array = []
	if from_block < 0 or to_block < from_block or window <= 0:
		return out
	var end := to_block
	while end >= from_block:
		var start := maxi(from_block, end - window + 1)
		out.append([start, end])
		end = start - 1
	return out


## A new search: {word, from, to, read_from (the oldest block read so far; to + 1 = nothing yet), found: [], more: 0,
## failed: false, done: false}.
static func start(word: String, from_block: int, to_block: int) -> Dictionary:
	return {"word": word, "from": from_block, "to": to_block, "read_from": to_block + 1, "found": [], "more": 0,
		"failed": false, "done": false}


## One window read: its lines (chain order) go through the word; each line that says it opens the next petal, newest
## first. A failed window stops the search (partial; never "no line"). Returns the new state.
static func take(state: Dictionary, start_block: int, lines: Array, ok: bool) -> Dictionary:
	var s := state.duplicate(true)
	if not ok:
		s["failed"] = true
		s["done"] = true
		return s
	var hits: Array = lines.filter(func(l): return says(l, String(s["word"])))
	hits.reverse()  # newest first, as the windows go
	for l in hits:
		if (s["found"] as Array).size() < PETALS:
			s["found"].append(l)
		else:
			s["more"] = int(s["more"]) + 1
	s["read_from"] = start_block
	if start_block <= int(s["from"]):
		s["done"] = true
	return s


## How far Praxis has gone (0…1): the share of the blocks read.
static func progress(state: Dictionary) -> float:
	var span := int(state["to"]) - int(state["from"]) + 1
	if span <= 0:
		return 1.0
	return clampf(float(int(state["to"]) + 1 - int(state["read_from"])) / float(span), 0.0, 1.0)


## The line under the rose: what was found where, and what was not read.
static func result_line(state: Dictionary) -> String:
	var w := String(state["word"])
	var a := TokenFormat.group(str(int(state["read_from"])))
	var b := TokenFormat.group(str(int(state["to"])))
	var n := (state["found"] as Array).size() + int(state["more"])
	if int(state["read_from"]) > int(state["to"]):
		return "seeking '%s'…" % w if not bool(state["failed"]) else "'%s': — (nothing could be read)" % w
	var said := ("no line says '%s'" % w) if n == 0 else ("%d line%s say%s '%s'" % [n, "" if n == 1 else "s", "s" if n == 1 else "", w])
	var tail := ""
	if bool(state["failed"]):
		tail = "; the rest —"
		return "searched blocks %s–%s: %s%s" % [a, b, said, tail]
	if not bool(state["done"]):
		return "seeking… blocks %s–%s read: %s" % [a, b, said]
	return "%s in blocks %s–%s%s" % [said, a, b, (" (the first %d on the petals)" % PETALS) if int(state["more"]) > 0 else ""]


## Petal k of her 64 (0 = the newest line found): its angle round the rose.
static func petal_angle(k: int) -> float:
	return TAU * float(k % PETALS) / float(PETALS) - PI * 0.5


## Odoiporikon: where the carried line is at time t (0…CARRY_S) → {station 0…39, taxon 1…8, class 1…5, f 0…1}.
## Station 0 is the deepest (where the line was found), 39 the leaf of the book (the top).
static func carry_at(t: float) -> Dictionary:
	var f := clampf(t / CARRY_S, 0.0, 1.0)
	var st := mini(int(f * STATIONS), STATIONS - 1)
	return {"station": st, "taxon": st / CLASSES + 1, "class": st % CLASSES + 1, "f": f}


## The gate lit at a fraction of one pulse (her 37 : 29 : 41).
static func gate_at(f: float) -> String:
	var ns := clampf(f, 0.0, 0.999) * PULSE_NS
	if ns < 37.0:
		return "praxis"
	if ns < 66.0:
		return "poiesis"
	return "odoiporikon"


## The quote a found line becomes (the chat bar's text, posted only by you): “…” — speaker, block N.
static func quote_of(line: Dictionary) -> String:
	var who := String(line.get("name", "")).strip_edges()
	var tail := " — %s, block %d" % [who if who != "" else "someone", int(line.get("block", -1))]
	var text := ChatLines.clean_text(String(line.get("text", "")), QUOTE_MAX - tail.length() - 2)
	return "“%s”%s" % [text, tail]


## A found line in the list: "block 28,264,051 · Ana: …the word… · tx 0xabcd…".
static func row_of(line: Dictionary, width: int = 70) -> String:
	var tx := String(line.get("tx", ""))
	return "block %s · %s: %s%s" % [TokenFormat.group(str(int(line.get("block", -1)))), String(line.get("name", "—")),
		ChatLines.clean_text(String(line.get("text", "")), width), (" · tx %s…" % tx.left(10)) if tx != "" else ""]
