class_name BearVoice
extends RefCounted
## Your bear is the voice (WP 17.2, LEARNINGS §99; her "Teddy Bear Is Mind", docs/RESEARCH_VIDEOS_2026-12-08.md §1): it
## says only what a read backs, and says where it came from. Pure: a line is {text, source, block}; a line with no text
## or no source is dropped before it shows, never padded.

const WHO := "YOUR BEAR"
const MAX_LINES := 5


## The lines it may say, in order, at most MAX_LINES.
static func keep(lines: Array) -> Array:
	var out: Array = []
	for l in lines:
		if not (l is Dictionary):
			continue
		if String(l.get("text", "")).strip_edges() == "" or String(l.get("source", "")).strip_edges() == "":
			continue
		out.append(l)
		if out.size() >= MAX_LINES:
			break
	return out


## "The Heart: tier 2 · Town.  (Σ YUE.Bar(QING).Hypobar, block 28,256,961)"
static func format(l: Dictionary) -> String:
	var b := int(l.get("block", -1))
	return "%s  (%s%s)" % [String(l["text"]).strip_edges(), String(l["source"]),
		(", block " + _commas(b)) if b >= 0 else ""]


## What the bear says: the kept lines, one a line; "" when nothing is backed.
static func say(lines: Array) -> String:
	return "\n".join(keep(lines).map(func(l): return format(l)))


static func _commas(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out
