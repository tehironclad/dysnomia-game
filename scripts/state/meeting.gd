class_name Meeting
extends RefCounted
## Pure (WP 15.2): a meeting called in a room. The only clock every player shares is the block number, so a meeting
## is an ordinary room line that names a future block:
##
##     📅 meet 25123456 tea at the Heart
##
## posted like any line (CHOA.Chat: simulate → sign → receipt → re-read; nothing else is signed). Everyone who reads
## that room sees the same meeting at the same block. Times in minutes are estimates from PulseChain's 10 s block
## (BlockClock.BLOCK_S) and always say "≈"; the block is the fact.
##
## A line counts as a meeting when its block is after the line's own block and at most AHEAD_MAX later (a week): a
## "meeting" named in the past when it was posted is just a line. States, by the head block:
##   upcoming  more than SOON_BLOCKS away
##   soon      within SOON_BLOCKS (~10 min): the alert
##   now       within NOW_BLOCKS either side (~5 min): the beacon at the Core
##   past      over (dropped from lists)
##   —         the head is not read

const TAG := "📅 meet"
const BLOCK_S := 10
const NOW_BLOCKS := 30          ## ±5 min at 10 s
const SOON_BLOCKS := 60         ## ~10 min before
const AHEAD_MAX := 60480        ## a week of blocks
const LOOKBACK := 60480         ## how far back the first look reads (a meeting called up to a week ahead)
const WORDS_MAX := 80
const MAX_LIST := 3


## "📅 meet <block> <words>" → {block, words}; anything else → {}.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not t.begins_with(TAG):
		return {}
	var rest := t.substr(TAG.length()).strip_edges()
	var parts := rest.split(" ", false, 1)
	if parts.is_empty() or not parts[0].is_valid_int() or parts[0].begins_with("-") or parts[0].begins_with("+"):
		return {}
	var b := parts[0].to_int()
	if b <= 0:
		return {}
	var words := String(parts[1]).strip_edges() if parts.size() > 1 else ""
	return {"block": b, "words": words.left(WORDS_MAX)}


## The room line for a meeting at `block`.
static func line_for(block: int, words: String) -> String:
	var w := words.strip_edges().left(WORDS_MAX)
	return ("%s %d %s" % [TAG, block, w]).strip_edges()


## A chain room line (ChatLog.parse_room: text, block, name, tx…; `by` is the log's name) in `qing` → a meeting, or {} when it is not one.
static func from_line(l: Dictionary, qing: String) -> Dictionary:
	var p := parse(String(l.get("text", "")))
	var posted := int(l.get("block", -1))
	if p.is_empty() or posted <= 0:
		return {}
	var at := int(p["block"])
	if at <= posted or at - posted > AHEAD_MAX:
		return {}
	return {"key": "%s@%d" % [qing.to_lower(), at], "qing": qing.to_lower(), "block": at, "words": String(p["words"]),
		"by": ChatLines.speaker(l), "posted": posted, "tx": String(l.get("tx", ""))}


static func state(m: Dictionary, head: int) -> String:
	if head <= 0:
		return "—"
	var d := int(m["block"]) - head
	if d < -NOW_BLOCKS:
		return "past"
	if d <= NOW_BLOCKS:
		return "now"
	if d <= SOON_BLOCKS:
		return "soon"
	return "upcoming"


## "in ≈ 2 h 05 min" / "now" / "ended" / "—": an estimate from the head, never a clock.
static func when_text(m: Dictionary, head: int) -> String:
	var st := state(m, head)
	match st:
		"—": return "—"
		"past": return "ended"
		"now": return "now"
	return "in ≈ " + duration((int(m["block"]) - head) * BLOCK_S)


static func duration(s: int) -> String:
	if s < 60:
		return "1 min"
	var m := s / 60
	if m < 60:
		return "%d min" % m
	var h := m / 60
	if h < 48:
		return "%d h %02d min" % [h, m % 60]
	return "%d days %d h" % [h / 24, h % 24]


## The meetings worth listing at `head`: not past, soonest first, ties by QING; one per key (the first line wins).
static func upcoming(meetings: Array, head: int, n: int = MAX_LIST) -> Array:
	var out: Array = []
	var seen := {}
	for m in meetings:
		var k := String(m["key"])
		if seen.has(k) or state(m, head) in ["past", "—"]:
			continue
		seen[k] = true
		out.append(m)
	out.sort_custom(func(a, b):
		if int(a["block"]) != int(b["block"]):
			return int(a["block"]) < int(b["block"])
		return String(a["qing"]) < String(b["qing"]))
	return out.slice(0, n)


## The verb typed in the chat bar: "/meet in 30 <words>", "/meet 2h <words>", "/meet 90m", "/meet #25123456 <words>"
## (or the block bare when it is over a million). → {block, words} or {why}. `head` must be read (> 0).
static func from_verb(text: String, head: int) -> Dictionary:
	var t := text.strip_edges()
	if t.to_lower().begins_with("/meet"):
		t = t.substr(5).strip_edges()
	if head <= 0:
		return {"why": "The head block is not read yet (—): a meeting names a block, so try again in a moment."}
	var parts := t.split(" ", false)
	if parts.is_empty():
		return {"why": "Say when: /meet in 30 tea at the Heart (minutes), /meet 2h …, or /meet #<block> …"}
	var i := 0
	if parts[0].to_lower() == "in":
		i = 1
	if i >= parts.size():
		return {"why": "Say when: /meet in 30 … (minutes)"}
	var w := String(parts[i]).to_lower()
	var at := -1
	if w.begins_with("#") and w.substr(1).is_valid_int():
		at = w.substr(1).to_int()
	elif w.ends_with("h") and w.trim_suffix("h").is_valid_int():
		at = head + ceili(w.trim_suffix("h").to_int() * 3600.0 / BLOCK_S)
	elif w.ends_with("m") and w.trim_suffix("m").is_valid_int():
		at = head + ceili(w.trim_suffix("m").to_int() * 60.0 / BLOCK_S)
	elif w.is_valid_int():
		var n := w.to_int()
		at = n if n > 1000000 else head + ceili(n * 60.0 / BLOCK_S)
	else:
		return {"why": "Say when: /meet in 30 … (minutes), /meet 2h …, or /meet #<block> …"}
	if at <= head + 1:
		return {"why": "That block has passed (the head is %s): name a later one." % TokenFormat.group(str(head))}
	if at - head > AHEAD_MAX:
		return {"why": "At most a week ahead (%s blocks)." % TokenFormat.group(str(AHEAD_MAX))}
	var words := " ".join(parts.slice(i + 1)).strip_edges()
	return {"block": at, "words": words.left(WORDS_MAX)}


## The one line a meeting reads as, for the tracker and the front door:
## "📅 Tea at the Heart · Ganymede · block 25,123,456 · in ≈ 25 min"
static func row_text(m: Dictionary, place: String, head: int) -> String:
	var words := String(m["words"]) if String(m["words"]) != "" else "a meeting"
	return "📅 %s · %s · block %s · %s" % [words, place, TokenFormat.group(str(int(m["block"]))), when_text(m, head)]
