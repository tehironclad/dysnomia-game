class_name WarCalls
extends RefCounted
## Calls to arms (WP 38.1, LEARNINGS §192; ours). A player marks one cell of a town for their side with a room line in that
## town's room: "⚔ call 2,-1 hold the river". The call stands WINDOW blocks (≈ 6 h of 10 s blocks); it is ANSWERED when a
## proven take (WorldClaims: a VITUS mint in a Code) lands on that cell inside the window by the caller or by anyone who
## fights for the caller's side; LAPSED when the window passes unanswered; OFF when its caller calls again (one call a
## caller) or posts "⚔ call off". Sides are today's (SideRead: a house, a moiety chosen, else the bars), as everywhere in
## the war. Nothing is awarded on chain: a call is an order, its answer the chain's own take.

const TAG := "⚔"
const WINDOW := 2160
const WORDS_MAX := 48  ## bytes
const BLOCK_S := 10


## Pure: a cell offset "2,-1" → Vector2i, or null (not two integers on the board).
static func cell_of_text(t: String):
	var p := t.strip_edges().split(",", false)
	if p.size() != 2 or not p[0].strip_edges().is_valid_int() or not p[1].strip_edges().is_valid_int():
		return null
	var di := int(p[0].strip_edges())
	var dj := int(p[1].strip_edges())
	if absi(di) > WorldRules.BOARD_HALF or absi(dj) > WorldRules.BOARD_HALF:
		return null
	return Vector2i(di, dj)


## Pure: a line → {op: "call", di, dj, words} | {op: "off"} | {}.
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not t.begins_with(TAG):
		return {}
	var rest := t.substr(TAG.length()).strip_edges()
	var parts := rest.split(" ", false, 2)
	if parts.size() < 2 or parts[0].to_lower() != "call":
		return {}
	if parts[1].to_lower() == "off" and parts.size() == 2:
		return {"op": "off"}
	var c = cell_of_text(parts[1])
	if c == null:
		return {}
	var words := " ".join((parts[2] if parts.size() > 2 else "").strip_edges().split(" ", false))
	while words.to_utf8_buffer().size() > WORDS_MAX:
		words = words.left(words.length() - 1)
	return {"op": "call", "di": c.x, "dj": c.y, "words": words}


## Pure: the line that makes a call ("⚔ call 2,-1 hold the river") or ends yours ("⚔ call off").
static func line_for(di: int, dj: int, words: String = "") -> String:
	var w := " ".join(words.strip_edges().split(" ", false))
	return ("%s call %d,%d %s" % [TAG, di, dj, w]).strip_edges()


static func line_off() -> String:
	return "%s call off" % TAG


## Pure: every call, newest first. lines: [{wallet, block, log_index, text, qing, tx}] (room lines, speakers resolved);
## takes: WorldClaims rows ({qing, lat, lon, wallet, block, index}); sides: wallet → {side} (SideRead); cell_of(qing, di, dj)
## → the cell's key (WorldClaims.cell_key; "" unknown); head: the block read to. → [{qing, di, dj, cell, caller, side, words,
## block, until, tx, status: open|answered|lapsed|off, answers: [{wallet, block}]}].
static func replay(lines: Array, takes: Array, sides: Dictionary, cell_of: Callable, head: int) -> Array:
	var ls := lines.duplicate()
	ls.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["log_index"]) < int(b["log_index"])))
	var calls: Array = []
	var live := {}  ## caller → index in calls of their standing call
	for l in ls:
		var p := parse(String(l["text"]))
		if p.is_empty():
			continue
		var w := String(l["wallet"]).to_lower()
		var b := int(l["block"])
		if live.has(w):  # a new call, or "off", ends the standing one at this block
			var old: Dictionary = calls[live[w]]
			old["ended"] = mini(int(old["until"]), b)
			live.erase(w)
		if p["op"] == "off":
			continue
		var q := String(l["qing"]).to_lower()
		calls.append({"qing": q, "di": int(p["di"]), "dj": int(p["dj"]), "cell": String(cell_of.call(q, int(p["di"]), int(p["dj"]))),
			"caller": w, "side": SideWar.side_of(sides, w), "words": String(p["words"]), "block": b, "until": b + WINDOW,
			"ended": b + WINDOW, "tx": String(l.get("tx", "")), "answers": []})
		live[w] = calls.size() - 1
	for c in calls:
		var ans: Array = []
		if String(c["cell"]) != "":
			for r in takes:
				var tb := int(r["block"])
				if tb <= int(c["block"]) or tb > int(c["ended"]) or String(r["qing"]).to_lower() != String(c["qing"]):
					continue
				if WorldClaims.cell_key(String(r["lat"]), String(r["lon"])) != String(c["cell"]):
					continue
				var tw := String(r["wallet"]).to_lower()
				if tw == String(c["caller"]) or (SideWar.is_side(String(c["side"])) and SideWar.side_of(sides, tw) == String(c["side"])):
					ans.append({"wallet": tw, "block": tb})
		c["answers"] = ans
		if not ans.is_empty():
			c["status"] = "answered"
		elif int(c["ended"]) < int(c["until"]):
			c["status"] = "off"
		elif head > int(c["until"]):
			c["status"] = "lapsed"
		else:
			c["status"] = "open"
	calls.reverse()
	return calls


## Pure: the open calls for a side (or every open call: side ""), newest first.
static func open(calls: Array, side: String = "") -> Array:
	return calls.filter(func(c): return String(c["status"]) == "open" and (side == "" or String(c["side"]) == side))


## Pure: "≈ 4 h 10 min" from blocks.
static func left_text(blocks: int) -> String:
	var s := maxi(0, blocks) * BLOCK_S
	if s >= 3600:
		return "≈ %d h %d min" % [s / 3600, (s % 3600) / 60]
	return "≈ %d min" % maxi(1, s / 60)


## Pure: a call in words ("⚔ ■ Raven: take 2,-1 at Zürich QING · ≈ 4 h left · hold the river · by 0x18f6…3111").
static func line(c: Dictionary, town: String, head: int, caller_name: String = "") -> String:
	var who := caller_name if caller_name != "" else NetProto.short_wallet(String(c["caller"]))
	var sd := String(c["side"])
	var side := SideWar.label(sd) if SideWar.is_side(sd) else "no side"
	var st := String(c["status"])
	var state := ""
	match st:
		"open":
			state = left_text(int(c["until"]) - head) + " left"
		"answered":
			var a: Dictionary = c["answers"][0]
			state = "ANSWERED at block %s by %s" % [NetEvents.grouped(int(a["block"])), NetProto.short_wallet(String(a["wallet"]))]
		"lapsed":
			state = "lapsed unanswered"
		_:
			state = "called off"
	return "%s %s: take %d,%d at %s · %s%s · by %s" % [TAG, side, int(c["di"]), int(c["dj"]), town, state,
		(" · " + String(c["words"])) if String(c["words"]) != "" else "", who]


## Pure: the NOW line's goal for your side's newest open call in this town ({text, sub}; {} none or no side).
static func goal_for(calls: Array, side: String, qing: String, head: int) -> Dictionary:
	if not SideWar.is_side(side):
		return {}
	for c in calls:
		if String(c["status"]) == "open" and String(c["side"]) == side and String(c["qing"]) == qing.to_lower():
			return {"text": "⚔ %s calls you: take cell %d,%d here · %s left" % [SideWar.label(side), int(c["di"]), int(c["dj"]), left_text(int(c["until"]) - head)],
				"sub": (("\"%s\" · " % String(c["words"])) if String(c["words"]) != "" else "") + "its beam stands on the cell · click: the war table"}
	return {}
