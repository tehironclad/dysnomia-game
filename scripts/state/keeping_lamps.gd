class_name KeepingLamps
extends RefCounted
## Keeping lamps (WP 23.2, LEARNINGS §144). Her JTAG creatures have eight care registers: each is kept by being tended,
## and goes low when it is not. Here: eight acts, each lamp lit by the block of YOUR last one and fading over days.
## Nothing is lost when a lamp fades: no bar, token or level moves. It is something to look after, and a reason to come back.
##
## Where each last block comes from (KeepingRead):
##   su       your YUE's mints (Transfer YUE → wallet): a Su (CHOA.Play also mints one),
##   room     CHOA's Transfer to your YUE whose receipt holds a QING's room line,
##   beat     a Beat's receipt read on this computer (a Beat leaves no log: MoveLog),
##   fuel     a Fornax Transfer from your wallet or LAU to a QING,
##   fair     an AFFECTION ticket Transfer to a QING, or a minted ticket's receipt kept on this computer,
##   journey  this computer's journey book (each stop is a Su's receipt),
##   motto    a 📜 room line of yours (Motto), in the room lines read,
##   book     this computer's Specimen Book (the head block when you found it).
## A value per act: {block, …} found; {"none_since": N} = read, and none since block N (cold, never "never");
## {"none_here": true} = none on this computer (its own records); null = unread ("—"). Ages are in blocks; "≈ days" assumes BlockClock.BLOCK_S and always says "≈".
## Pure: no reads, no nodes.

const DAY := 8640          ## ≈ blocks a day (10 s blocks, BlockClock.BLOCK_S)
const WINDOW := 259200     ## ≈ 30 days: how far back the logs are read
const LIT_D := 1           ## days: fully lit
const WARM_D := 3          ## then warm
const FADE_D := 7          ## then fading; embers past it

## id → [name, what lights it, where the block comes from, chain|this computer]
const ACTS := [
	["su", "Su", "make a Su at a town's Heart", "your YUE's mints (a Su; a CHOA.Play also mints)", "chain"],
	["room", "Room line", "say a line in a town's room (T)", "CHOA's Transfer to your YUE + the room line in its receipt", "chain"],
	["beat", "Beat", "Beat at a town's Heart", "a Beat's receipt read on this computer (a Beat leaves no log)", "this computer"],
	["fuel", "Fuel", "fuel a town (/fuel)", "a Fornax Transfer from you to a QING", "chain"],
	["fair", "Fair round", "play a round at the Affection Fair", "a ticket: AFFECTION to a QING, or a minted ticket's receipt", "chain"],
	["journey", "Journey stop", "stamp a stop on a journey (/journey)", "this computer's journey book (each stop a Su's receipt)", "this computer"],
	["motto", "Motto line", "post or back a town's motto (/motto)", "a 📜 room line of yours, in the room lines read", "chain"],
	["book", "Specimen find", "find something for her Specimen Book", "this computer's Specimen Book", "this computer"],
]
const STATES := ["lit", "warm", "fading", "embers", "cold", "unread"]


static func ids() -> Array:
	return ACTS.map(func(a): return a[0])


static func act(id: String) -> Array:
	for a in ACTS:
		if a[0] == id:
			return a
	return []


## Pure: a lamp's state from its value and the head block.
static func state_of(v, head: int) -> String:
	if v == null or not (v is Dictionary) or head < 0:
		return "unread"
	var d: Dictionary = v
	if d.has("none_since") or d.has("none_here"):
		return "cold"
	if not d.has("block") or int(d["block"]) < 0:
		return "unread"
	var age := maxi(0, head - int(d["block"]))
	if age <= LIT_D * DAY:
		return "lit"
	if age <= WARM_D * DAY:
		return "warm"
	if age <= FADE_D * DAY:
		return "fading"
	return "embers"


## Pure: how bright it burns, 0..1 (display only); -1 unread.
static func glow_of(v, head: int) -> float:
	var s := state_of(v, head)
	match s:
		"unread":
			return -1.0
		"cold":
			return 0.0
		"embers":
			return 0.12
	var age := float(maxi(0, head - int(v["block"]))) / DAY
	if age <= LIT_D:
		return 1.0
	if age <= WARM_D:
		return lerpf(1.0, 0.6, (age - LIT_D) / (WARM_D - LIT_D))
	return lerpf(0.6, 0.25, (age - WARM_D) / (FADE_D - WARM_D))


## "≈ 5 h ago", "≈ 3 days ago" from a block age.
static func ago(blocks: int) -> String:
	var s := maxi(0, blocks) * 10
	if s < 3600:
		return "≈ %d min ago" % maxi(1, s / 60)
	if s < 2 * 86400:
		return "≈ %d h ago" % (s / 3600)
	return "≈ %d days ago" % (s / 86400)


## Pure: every lamp. `lasts`: id → value (see the header); missing = unread. `head` = the block they were read at.
## → {lamps: [{id, name, verb, source, where, state, glow, block, tx, text}], lit (lit + warm), kept (anything but cold/unread),
##    read (anything but unread), head}.
static func of(lasts: Dictionary, head: int) -> Dictionary:
	var out := []
	var lit := 0
	var kept := 0
	var read := 0
	for a in ACTS:
		var v = lasts.get(a[0])
		var s := state_of(v, head)
		var row := {"id": a[0], "name": a[1], "verb": a[2], "source": a[3], "where": a[4], "state": s,
			"glow": glow_of(v, head), "block": -1, "tx": "", "text": ""}
		match s:
			"unread":
				row["text"] = "—"
			"cold":
				row["text"] = ("none since block %s" % TokenFormat.group(str(int(v["none_since"])))) if v.has("none_since") \
					else "none on this computer"
			_:
				row["block"] = int(v["block"])
				row["tx"] = String(v.get("tx", ""))
				row["text"] = "block %s · %s" % [TokenFormat.group(str(int(v["block"]))), ago(head - int(v["block"]))]
		if s != "unread":
			read += 1
		if s in ["lit", "warm"]:
			lit += 1
		if not s in ["cold", "unread"]:
			kept += 1
		out.append(row)
	return {"lamps": out, "lit": lit, "kept": kept, "read": read, "head": head}


## Pure: one line for the identity card and the menu: "5 of 8 lamps lit · 2 fading", "—" before any read.
static func line(r: Dictionary) -> String:
	if r.is_empty() or int(r.get("read", 0)) == 0:
		return "Keeping lamps: —"
	var fading := 0
	for l in r["lamps"]:
		if l["state"] == "fading":
			fading += 1
	var unread := ACTS.size() - int(r["read"])
	return "Keeping lamps: %d of %d lit%s%s" % [int(r["lit"]), ACTS.size(), (" · %d fading" % fading) if fading > 0 else "",
		(" · %d unread" % unread) if unread > 0 else ""]


## Pure: the lamp to tend next, for the NOW line: the fading lamp lit longest ago (closest to embers), or "".
## Only a lamp you once lit and that is fading: no nagging about acts never made, and none about embers.
static func goal_for(r: Dictionary) -> String:
	var best := {}
	for l in r.get("lamps", []):
		if l["state"] != "fading":
			continue
		if best.is_empty() or int(l["block"]) < int(best["block"]):
			best = l
	if best.is_empty():
		return ""
	return "◇ Your %s lamp is fading (%s): %s" % [String(best["name"]).to_lower(), ago(int(r["head"]) - int(best["block"])), best["verb"]]


## Pure: the newest {block, …} of several candidates (each a value as above); a found one beats a "none";
## of two "none since", the one read further back wins; all null = null.
static func newest(vals: Array):
	var best = null
	for v in vals:
		if v == null or not (v is Dictionary) or (v as Dictionary).is_empty():
			continue
		if best == null:
			best = v
			continue
		var vf: bool = v.has("block")
		var bf: bool = best.has("block")
		if vf and not bf:
			best = v
		elif vf and bf and int(v["block"]) > int(best["block"]):
			best = v
		elif not vf and not bf and int(v.get("none_since", 1 << 62)) < int(best.get("none_since", 1 << 62)):
			best = v  # read further back and still none: the stronger "none"
	return best


## Pure: the newest log in `logs` as {tx, block}; {} when none.
static func newest_log(logs: Array) -> Dictionary:
	var best := {}
	for lg in logs:
		var b := String(lg.get("blockNumber", "0x0")).hex_to_int()
		if best.is_empty() or b > int(best["block"]):
			best = {"tx": String(lg.get("transactionHash", "")).to_lower(), "block": b}
	return best


## Pure: the last stamped stop of a real journey (practice ones never count) in JourneyBook's journeys, {block, tx};
## {"none_here": true} when this computer holds none.
static func journey_last(js: Array) -> Dictionary:
	var best := {}
	for j in js:
		if not (j is Dictionary) or (j as Dictionary).is_empty() or bool(j.get("practice", false)):
			continue
		for st in j.get("stamps", []):
			if st is Dictionary and int(st.get("block", -1)) >= 0 and (best.is_empty() or int(st["block"]) > int(best["block"])):
				best = {"block": int(st["block"]), "tx": String(st.get("tx", ""))}
	return best if not best.is_empty() else {"none_here": true}


## Pure: the newest find in SpecimenBook.found(…) (id → {block, where}), {block, where}; {"none_here": true} when none
## with a block (a find whose block was unread doesn't light the lamp).
static func book_last(found: Dictionary) -> Dictionary:
	var best := {}
	for id in found:
		var f = found[id]
		if f is Dictionary and int(f.get("block", -1)) >= 0 and (best.is_empty() or int(f["block"]) > int(best["block"])):
			best = {"block": int(f["block"]), "where": String(f.get("where", "")), "id": String(id)}
	return best if not best.is_empty() else {"none_here": true}


## Pure: a 📜 line (Motto's motto or aye) among parsed room lines (ChatLog.parse_room), newest first by block; with
## `soul` only that Soul's. {block, tx} or {}.
static func motto_in(lines: Array, soul := "") -> Dictionary:
	var best := {}
	for l in lines:
		if not (l is Dictionary):
			continue
		var t := String(l.get("text", ""))
		if not (t.begins_with(Motto.TAG) or t.begins_with(Motto.AYE)):
			continue
		if soul != "" and String(l.get("soul", "")) != soul:
			continue
		if best.is_empty() or int(l.get("block", -1)) > int(best["block"]):
			best = {"block": int(l.get("block", -1)), "tx": String(l.get("tx", ""))}
	return best
