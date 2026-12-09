class_name Wire
extends RefCounted
## The Wire (WP 20.2, LEARNINGS §119): every QING's talk from ONE log read. Room lines are QING.Chat's
## `LogEvent(string,uint64,uint64,string)` (Contracts.TOPIC_ROOM_CHAT); nothing is indexed and anyone can emit the same
## event, so the read asks with no address and keeps only emitters in the registry (the rest are counted, never shown).
## Her email of 28 Feb 2025 asks for "one event monitor". Pure: lines in, rows out; ages are ≈ (10 s a block), the block is
## the fact. A failed read is "—", never "quiet".

const WINDOW := 60480  ## ≈ 7 days of blocks (BlockClock.BLOCK_S = 10)
const BLOCK_S := 10


## Rows per known QING from parsed room lines (ChatLog.parse_room: {qing, block, log_index, tx, name, text, aura}).
## `names`: address → the registry's name, for the known QINGs only. {rows, ignored, lines}: rows newest first.
static func digest(lines: Array, names: Dictionary) -> Dictionary:
	var by := {}
	var ignored := 0
	var n := 0
	for l in lines:
		var q := String(l.get("qing", "")).to_lower()
		if not names.has(q):
			ignored += 1
			continue
		n += 1
		if not by.has(q):
			by[q] = {"qing": q, "name": String(names[q]), "lines": 0, "speakers": {}, "first_block": int(l["block"]),
				"last_block": -1, "last_index": -1, "last_name": "", "last_text": "", "last_tx": ""}
		var r: Dictionary = by[q]
		r["lines"] = int(r["lines"]) + 1
		r["speakers"][String(l.get("aura", "")) + "|" + String(l.get("name", ""))] = true
		r["first_block"] = mini(int(r["first_block"]), int(l["block"]))
		var b := int(l["block"])
		var i := int(l.get("log_index", 0))
		if b > int(r["last_block"]) or (b == int(r["last_block"]) and i > int(r["last_index"])):
			r["last_block"] = b
			r["last_index"] = i
			r["last_name"] = String(l.get("name", ""))
			r["last_text"] = String(l.get("text", ""))
			r["last_tx"] = String(l.get("tx", ""))
	var rows: Array = []
	for q in by:
		var r: Dictionary = by[q]
		r["speakers"] = (r["speakers"] as Dictionary).size()
		rows.append(r)
	rows.sort_custom(func(a, b): return int(a["last_block"]) > int(b["last_block"]) or (int(a["last_block"]) == int(b["last_block"]) and String(a["qing"]) < String(b["qing"])))
	return {"rows": rows, "ignored": ignored, "lines": n}


## "≈ 3 h ago" from blocks (10 s a block): an estimate, always with ≈.
static func ago(block: int, head: int) -> String:
	if block < 0 or head < 0:
		return "—"
	var s := maxi(0, head - block) * BLOCK_S
	if s < 120:
		return "≈ now"
	if s < 7200:
		return "≈ %d min ago" % (s / 60)
	if s < 172800:
		return "≈ %d h ago" % (s / 3600)
	return "≈ %d d ago" % (s / 86400)


## One row as a line: "Illinois Coin QING · 3 lines · 2 speakers · ≈ 2 h ago".
static func short_line(r: Dictionary, head: int) -> String:
	var n := int(r["lines"])
	var k := int(r["speakers"])
	return "%s · %d line%s · %d speaker%s · %s" % [String(r["name"]).trim_suffix(" QING") if String(r["name"]) != "" else AccessGates.short(String(r["qing"])),
		n, "" if n == 1 else "s", k, "" if k == 1 else "s", ago(int(r["last_block"]), head)]


## The tooltip: the newest line, quoted with its block (names are not unique: the speaker's Aura is in the room's history).
static func tip(r: Dictionary) -> String:
	return "Newest: %s: %s\nblock %d · tx %s\n%d room line%s here since block %d (QING.Chat LogEvent; one read of every room)" % [
		String(r["last_name"]) if String(r["last_name"]) != "" else "?", String(r["last_text"]).left(160), int(r["last_block"]),
		AccessGates.short(String(r["last_tx"])), int(r["lines"]), "" if int(r["lines"]) == 1 else "s", int(r["first_block"])]


## The header: what was read, from where to where.
static func header(read: Dictionary) -> String:
	if not bool(read.get("ok", false)):
		return "TALKING NOW · —"
	var rows: Array = read.get("rows", [])
	if rows.is_empty():
		return "TALKING NOW · no room line in ≈ 7 days"
	return "TALKING NOW · %d QING%s spoke in ≈ 7 days" % [rows.size(), "" if rows.size() == 1 else "s"]


static func header_tip(read: Dictionary) -> String:
	if not bool(read.get("ok", false)):
		return "The room lines could not be read (%s): not \"quiet\", unknown." % String(read.get("error", "no answer"))
	return "One eth_getLogs over blocks %d–%d for QING.Chat's LogEvent with no address, kept only for the %d QINGs' own (the registry's); %d line%s from other contracts ignored." % [
		int(read["from"]), int(read["block"]), (read.get("rows", []) as Array).size(), int(read.get("ignored", 0)), "" if int(read.get("ignored", 0)) == 1 else "s"]
