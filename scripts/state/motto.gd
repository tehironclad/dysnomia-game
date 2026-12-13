class_name Motto
extends RefCounted
## A town's motto (WP 23.1, 2026-12-10). The mechanism is hers, taken from her files without her names: a standing word
## is replaced only by one that beats it on TWO measures at once, and the one replaced is kept with the blocks it stood
## between (her tombstone). Here the two measures are chain facts about the people behind each motto in this QING's room:
##   1. backers: how many players (Souls) back it now (one Soul backs one motto: its latest 📜 line);
##   2. their Hypobar here: each backer's YUE.Bar(this QING) Hypobar at the block of THEIR OWN 📜 line (fixed forever,
##      so the past never changes when bars grow later).
## Lines are ordinary room lines (CHOA.Chat: simulate → sign → receipt → re-read, like any line):
##     📜 motto <words>       proposes words (and backs them)
##     📜 aye <tx>            backs the motto posted in that transaction
## The first motto posted stands. After every 📜 line, a motto with strictly MORE backers AND strictly MORE of their
## Hypobar than the standing one replaces it, at that line's block. A tie on either keeps the old one. Lines before
## FROM_BLOCK are just lines (the game began reading mottos there). A measure not read leaves the outcome undecided
## from that line on ("—"), never a guess.
## What it gives a player: their words over the town's Room for everyone to read; something to rally people for (and
## a reason to stoke before you back it: your Hypobar counts as it stands at your line); something to lose.
## Pure: parse, line_for, aye_for, replay, needs, line_text.

const TAG := "📜 motto"
const AYE := "📜 aye"
const WORDS_MAX := 60
const FROM_BLOCK := 28272000  ## the game began reading mottos at this block (2026-12-10); earlier lines are just lines


## "📜 motto <words>" → {kind "motto", words}; "📜 aye <tx>" → {kind "aye", tx}; anything else → {}.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if t.begins_with(TAG):
		var w := clean(t.substr(TAG.length()))
		return {"kind": "motto", "words": w} if w != "" else {}
	if t.begins_with(AYE):
		var x := t.substr(AYE.length()).strip_edges().to_lower()
		if x.length() == 66 and x.begins_with("0x") and x.substr(2).is_valid_hex_number():
			return {"kind": "aye", "tx": x}
	return {}


## Words on one line, single spaces, at most WORDS_MAX characters.
static func clean(words: String) -> String:
	var parts := words.replace("\n", " ").replace("\t", " ").split(" ", false)
	return " ".join(parts).left(WORDS_MAX).strip_edges()


static func line_for(words: String) -> String:
	return "%s %s" % [TAG, clean(words)]


static func aye_for(tx: String) -> String:
	return "%s %s" % [AYE, tx.to_lower()]


## The key a line's measure is kept under: "<tx>#<log index>" (one tx may carry several room lines: ChatOutbox).
static func key_of(l: Dictionary) -> String:
	return "%s#%d" % [String(l.get("tx", "")).to_lower(), int(l.get("log_index", 0))]


## The 📜 lines a replay needs measured: [{key, block, soul}] in chain order (FROM_BLOCK on).
static func to_measure(lines: Array) -> Array:
	var out: Array = []
	for l in sorted(lines):
		if int(l.get("block", 0)) >= FROM_BLOCK and not parse(String(l.get("text", ""))).is_empty():
			out.append({"key": key_of(l), "block": int(l["block"]), "soul": String(l.get("soul", ""))})
	return out


static func sorted(lines: Array) -> Array:
	var s := lines.duplicate()
	s.sort_custom(func(a, b): return int(a.get("block", 0)) < int(b.get("block", 0)) \
		or (int(a.get("block", 0)) == int(b.get("block", 0)) and int(a.get("log_index", 0)) < int(b.get("log_index", 0))))
	return s


## The replay. `lines`: room lines (ChatLog.parse_room: tx, block, log_index, soul, name, text) of ONE room, any order.
## `weights`: key_of(line) → that speaker's Hypobar here at the line's block (BigInt); a key missing = unread.
## → {state: "none" (no motto yet) | "read" | "partial" (undecided from `stopped` on),
##    standing: {tx, words, by, soul, since, backers, hypobar} or {},
##    mottos: [{tx, words, by, soul, block, backers, hypobar (BigInt or null), standing}] in posting order,
##    fallen: [{tx, words, by, from, to, to_tx}] oldest first, stopped: the block where it became undecided (-1)}
static func replay(lines: Array, weights: Dictionary) -> Dictionary:
	var props := {}     # tx → {tx, words, by, soul, block}
	var order: Array = []
	var back := {}      # soul → {tx, key}
	var standing := ""
	var since := -1
	var fallen: Array = []
	var stopped := -1
	for l in sorted(lines):
		var b := int(l.get("block", 0))
		if b < FROM_BLOCK:
			continue
		var p := parse(String(l.get("text", "")))
		if p.is_empty():
			continue
		var soul := String(l.get("soul", ""))
		var tx := String(l.get("tx", "")).to_lower()
		if p["kind"] == "motto":
			if props.has(tx):
				continue  # one motto a transaction: the first
			props[tx] = {"tx": tx, "words": String(p["words"]), "by": String(l.get("name", "")), "soul": soul, "block": b}
			order.append(tx)
			back[soul] = {"tx": tx, "key": key_of(l)}
		else:
			if not props.has(String(p["tx"])):
				continue  # an aye for no motto known here (another room, or before it)
			back[soul] = {"tx": String(p["tx"]), "key": key_of(l)}
		if standing == "":
			standing = order[0]
			since = b
			continue
		var m := measures(props, back, weights)
		var best := ""
		for t in order:
			if t == standing:
				continue
			var c: Dictionary = m[t]
			var s: Dictionary = m[standing]
			if int(c["backers"]) <= int(s["backers"]):
				continue
			if _nil(c["hypobar"]) or _nil(s["hypobar"]):
				stopped = b
				break
			if BigInt.cmp(c["hypobar"], s["hypobar"]) <= 0:
				continue
			if best == "" or int(c["backers"]) > int(m[best]["backers"]) \
					or (int(c["backers"]) == int(m[best]["backers"]) and BigInt.cmp(c["hypobar"], m[best]["hypobar"]) > 0):
				best = t
		if stopped >= 0:
			break
		if best != "":
			fallen.append({"tx": standing, "words": props[standing]["words"], "by": props[standing]["by"], "from": since, "to": b, "to_tx": best})
			standing = best
			since = b
	var out := {"state": "none" if standing == "" else ("partial" if stopped >= 0 else "read"), "standing": {}, "mottos": [],
		"fallen": fallen, "stopped": stopped}
	var mm := measures(props, back, weights)
	for t in order:
		var row: Dictionary = props[t].duplicate()
		row["backers"] = int(mm[t]["backers"])
		row["hypobar"] = mm[t]["hypobar"]
		row["standing"] = t == standing
		out["mottos"].append(row)
		if t == standing:
			out["standing"] = row.duplicate()
			out["standing"]["since"] = since
	return out


## Each motto's backers now and the sum of their weights (null when any one is unread).
static func measures(props: Dictionary, back: Dictionary, weights: Dictionary) -> Dictionary:
	var m := {}
	for t in props:
		m[t] = {"backers": 0, "hypobar": BigInt.zero()}
	for soul in back:
		var t := String(back[soul]["tx"])
		if not m.has(t):
			continue
		m[t]["backers"] = int(m[t]["backers"]) + 1
		var w = weights.get(String(back[soul]["key"]))
		if _nil(w) or _nil(m[t]["hypobar"]):
			m[t]["hypobar"] = null
		else:
			m[t]["hypobar"] = BigInt.add(m[t]["hypobar"], w)
	return m


## What motto `tx` still needs to replace the standing one: {backers, hypobar (BigInt)}, both 0 when it would already
## (it replaces at its next 📜 line), {} when it stands, is unknown, or a measure is unread.
static func needs(r: Dictionary, tx: String) -> Dictionary:
	var st: Dictionary = r.get("standing", {})
	if st.is_empty() or String(st["tx"]) == tx.to_lower():
		return {}
	for row in r.get("mottos", []):
		if String(row["tx"]) == tx.to_lower():
			if _nil(row["hypobar"]) or _nil(st["hypobar"]):
				return {}
			var nb := maxi(0, int(st["backers"]) + 1 - int(row["backers"]))
			var one := BigInt.from_int(1)
			var nh := BigInt.zero()
			if BigInt.cmp(row["hypobar"], st["hypobar"]) <= 0:
				nh = BigInt.add(BigInt.sub(st["hypobar"], row["hypobar"]), one)
			return {"backers": nb, "hypobar": nh}
	return {}


## Plain words for what it needs: "2 more backers and 1,203 more Hypobar here".
static func needs_text(n: Dictionary) -> String:
	if n.is_empty():
		return "—"
	var parts: PackedStringArray = []
	if int(n["backers"]) > 0:
		parts.append("%d more backer%s" % [int(n["backers"]), "" if int(n["backers"]) == 1 else "s"])
	if not BigInt.is_zero(n["hypobar"]):
		parts.append("%s more Hypobar" % TokenFormat.group(BigInt.to_decimal(n["hypobar"])))
	return "nothing more: it takes over at its next 📜 line" if parts.is_empty() else " and ".join(parts) + " behind it"


## One row's measures in words: "3 backers · 12,345 Hypobar".
static func line_text(row: Dictionary) -> String:
	var h = row.get("hypobar")
	return "%d backer%s · %s Hypobar" % [int(row.get("backers", 0)), "" if int(row.get("backers", 0)) == 1 else "s",
		TokenFormat.group(BigInt.to_decimal(h)) if not _nil(h) else "—"]


static func _nil(v) -> bool:
	return typeof(v) == TYPE_NIL


## The motto `soul` posted in `r` (its latest), or {}.
static func posted_by(r: Dictionary, soul: String) -> Dictionary:
	var found := {}
	for row in r.get("mottos", []):
		if String(row["soul"]) == soul:
			found = row
	return found


## Pure: the Room's sign from a read: [words, sub]. No motto yet: the invitation; a failed read: "—".
static func sign_text(r: Dictionary, ok: bool) -> Array:
	if not ok:
		return ["—", "the town's motto: not read"]
	var st: Dictionary = r.get("standing", {})
	if st.is_empty():
		return ["no motto yet", "the first 📜 motto posted here stands · /motto <words>"]
	var others := int(st["backers"]) - 1
	var who := String(st["by"]) if String(st["by"]) != "" else "—"
	var sub := "%s%s · since block %s · /motto" % [who, (" and %d backer%s" % [others, "" if others == 1 else "s"]) if others > 0 else "",
		TokenFormat.group(str(int(st["since"])))]
	if String(r.get("state", "")) == "partial":
		sub += " · later lines —"
	return ["“%s”" % String(st["words"]), sub]


## Pure: the NOW line for `soul` in this room: their own motto is not the one standing and what it needs is read →
## "📜 your motto needs 2 more backers and 1,203 more Hypobar behind it"; else "".
static func goal_for(r: Dictionary, soul: String) -> String:
	if soul == "":
		return ""
	var mine := posted_by(r, soul)
	if mine.is_empty() or bool(mine.get("standing", false)):
		return ""
	var n := needs(r, String(mine["tx"]))
	if n.is_empty():
		return ""
	return "📜 your motto “%s” needs %s" % [String(mine["words"]).left(24), needs_text(n)]

