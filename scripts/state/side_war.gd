class_name SideWar
extends RefCounted
## The land as a war of sides (WP 32.1, LEARNINGS §186; houses WP 33.1, §187). Pure; SideRead does the reads.
##
## Hers: the two moieties (Moiety: ■ Raven = Hypobar, the communal stator; ◆ Eagle = Epibar, the personal rotor). Ours: the
## war, and the houses players found (Houses). Each held cell (the last proven take on it, LandRush's rule) counts for its
## holder's side: a standing house they joined, the moiety they chose, else the side their own bars lean to over every QING,
## read at one block (Moiety.of_bars). A side's key: "raven", "eagle" or Houses.PREFIX + a house key. A holder whose bars are
## level and who chose nothing is "even" (no side); one not read is "unread" ("—"), never guessed. A town leans to the side
## holding most of its cells; its seat (the centre cell) counts apart. The war is led by the side with most cells; while the
## unread cells could close the gap to the runner-up it is "too close to call". Nothing is awarded on chain.

const DEFAULTS := ["raven", "eagle"]

## House names for the side keys in play (set by SideRead from Houses; key → name). Raven and Eagle are named by Moiety.
static var names: Dictionary = {}


## Pure: the side a holder stands on: a side key | "even" | "unread". sides: wallet → {side: key or ""} (SideRead) or null.
static func side_of(sides: Dictionary, wallet: String) -> String:
	var s = sides.get(wallet.to_lower())
	if not (s is Dictionary):
		return "unread"
	var v := String(s.get("side", ""))
	return v if v != "" else "even"


static func is_side(key: String) -> bool:
	return key == "raven" or key == "eagle" or key.begins_with(Houses.PREFIX)


## A side's glyph: ■ Raven, ◆ Eagle, ● a house.
static func glyph_of(key: String) -> String:
	if Moiety.GLYPH.has(key):
		return Moiety.GLYPH[key]
	return "●" if key.begins_with(Houses.PREFIX) else ""


## A side's name: "Raven", "Eagle", a house's name as founded ("a house" when its name is not known here).
static func title_of(key: String) -> String:
	if Moiety.TITLE.has(key):
		return Moiety.TITLE[key]
	return String(names.get(key, "a house")) if key.begins_with(Houses.PREFIX) else "—"


## A side's colour (the tiles', pillars', standards' and the bar's): Raven platinum-blue, Eagle ruby, a house its own.
static func color_of(key: String) -> Color:
	if LandTiles.SIDE.has(key):
		return LandTiles.SIDE[key]
	if key.begins_with(Houses.PREFIX):
		return Houses.color_of_key(key.substr(Houses.PREFIX.length()))
	return Color("#ffd27a")


static func label(key: String) -> String:
	return ("%s %s" % [glyph_of(key), title_of(key)]).strip_edges()


static func _stat() -> Dictionary:
	return {"cells": 0, "seats": 0, "towns": 0, "holders": 0}


## Pure: the war. rows = WorldClaims.rows(); sides as above; centres = qing → its centre cell key (LandRush.centre_key).
## → {sides: key → {cells, seats, towns, holders} (Raven and Eagle always), even, unread: {…}, order: [side keys, most cells
## first], towns: qing → {qing, cells, count: key → cells, even, unread, side ("" level or none), seat ("" none, else the seat
## holder's side, "even" or "unread")}, by_wallet: wallet → cells, cells (all held), leader ("" level), runner, margin (leader's
## cells − the runner-up's), call ("lead" | "level" | "close"), complete (no unread holder)}. Also raven/eagle: their entries.
static func tally(rows: Array, sides: Dictionary, centres: Dictionary = {}) -> Dictionary:
	var last := {}
	for r in rows:
		var k := String(r["qing"]) + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
		if not last.has(k) or LandRush._newer(r, last[k]):
			last[k] = r
	var out := {"sides": {}, "even": _stat(), "unread": _stat(), "towns": {}, "by_wallet": {}, "cells": last.size()}
	for d in DEFAULTS:
		out["sides"][d] = _stat()
	var holders := {}
	for k in last:
		var r: Dictionary = last[k]
		var w := String(r["wallet"]).to_lower()
		var q := String(r["qing"])
		var s := side_of(sides, w)
		var bucket: Dictionary
		if s == "even" or s == "unread":
			bucket = out[s]
		else:
			if not out["sides"].has(s):
				out["sides"][s] = _stat()
			bucket = out["sides"][s]
		bucket["cells"] += 1
		if not holders.has(s):
			holders[s] = {}
		holders[s][w] = true
		out["by_wallet"][w] = int(out["by_wallet"].get(w, 0)) + 1
		if not out["towns"].has(q):
			out["towns"][q] = {"qing": q, "cells": 0, "count": {}, "even": 0, "unread": 0, "side": "", "seat": ""}
		var t: Dictionary = out["towns"][q]
		t["cells"] += 1
		if s == "even" or s == "unread":
			t[s] += 1
		else:
			t["count"][s] = int(t["count"].get(s, 0)) + 1
		if centres.has(q) and String(k) == q + "|" + String(centres[q]):
			t["seat"] = s
			bucket["seats"] += 1
	for s in holders:
		var b: Dictionary = out[s] if (s == "even" or s == "unread") else out["sides"][s]
		b["holders"] = (holders[s] as Dictionary).size()
	for q in out["towns"]:
		var t: Dictionary = out["towns"][q]
		t["side"] = town_side(t)
		if t["side"] != "":
			out["sides"][t["side"]]["towns"] += 1
	var order: Array = out["sides"].keys()
	var sd: Dictionary = out["sides"]
	order.sort_custom(func(a, b): return int(sd[a]["cells"]) > int(sd[b]["cells"]) or (int(sd[a]["cells"]) == int(sd[b]["cells"]) and String(a) < String(b)))
	out["order"] = order
	var top := int(out["sides"][order[0]]["cells"])
	var second := int(out["sides"][order[1]]["cells"]) if order.size() > 1 else 0
	var unread := int(out["unread"]["cells"])
	out["leader"] = String(order[0]) if top > second else ""
	out["runner"] = String(order[1]) if order.size() > 1 else ""
	out["margin"] = top - second
	out["complete"] = unread == 0
	out["call"] = "close" if unread >= int(out["margin"]) and unread > 0 else ("level" if top == second else "lead")
	out["raven"] = out["sides"]["raven"]
	out["eagle"] = out["sides"]["eagle"]
	return out


## Pure: a town's count of cells for a side.
static func count_in(t: Dictionary, side: String) -> int:
	return int(t.get("count", {}).get(side, 0))


## Pure: the side a town leans to: the one holding most of its cells; "" when level at the top, or while its unread cells
## could change it.
static func town_side(t: Dictionary) -> String:
	var c: Dictionary = t.get("count", {})
	var ks: Array = c.keys()
	if ks.is_empty():
		return ""
	ks.sort_custom(func(a, b): return int(c[a]) > int(c[b]) or (int(c[a]) == int(c[b]) and String(a) < String(b)))
	var top := int(c[ks[0]])
	var second := int(c[ks[1]]) if ks.size() > 1 else 0
	if top == 0 or top == second or int(t.get("unread", 0)) >= top - second:
		return ""
	return String(ks[0])


## Pure: how many cells `side` needs to swing a town: from its leader, each retake moves one cell from them to you
## (⌊gap ÷ 2⌋ + 1); an empty cell only adds to you (gap + 1). → {retake, empty}; 0/0 when the town leans to `side` already.
static func to_swing(t: Dictionary, side: String) -> Dictionary:
	var ts := town_side(t)
	if ts == side and ts != "":
		return {"retake": 0, "empty": 0}
	var best := 0
	for s in t.get("count", {}):
		if String(s) != side:
			best = maxi(best, int(t["count"][s]))
	var gap := maxi(0, best - count_in(t, side))
	return {"retake": gap / 2 + 1, "empty": gap + 1}


## Pure: "■ Raven 22 cells · 15 towns   ◆ Eagle 167 cells · 1 town   ● Night Owls 4 cells · 1 town" + the call.
static func headline(t: Dictionary) -> String:
	if int(t.get("cells", 0)) == 0:
		return "no land held yet: the first claim starts the war"
	var parts: PackedStringArray = []
	for s in t.get("order", DEFAULTS):
		var st: Dictionary = t["sides"][s]
		parts.append("%s %d cell%s · %d town%s" % [label(s), int(st["cells"]), "" if int(st["cells"]) == 1 else "s",
			int(st["towns"]), "" if int(st["towns"]) == 1 else "s"])
	return "   ".join(parts) + "   " + call_line(t)


## Pure: who leads, in words.
static func call_line(t: Dictionary) -> String:
	var extra := ""
	if int(t["even"]["cells"]) > 0:
		extra += " · %d held by even players" % int(t["even"]["cells"])
	if int(t["unread"]["cells"]) > 0:
		extra += " · %d not read yet" % int(t["unread"]["cells"])
	match String(t.get("call", "")):
		"close":
			return "too close to call" + extra
		"level":
			return "level" + extra
	return "%s leads by %d%s" % [title_of(String(t["leader"])), int(t["margin"]), extra]


## Pure: a town's score, most cells first ("◆ 167 · ■ 4 · ● 2").
static func score(t: Dictionary) -> String:
	var c: Dictionary = t.get("count", {})
	var ks: Array = c.keys()
	for d in DEFAULTS:
		if not ks.has(d):
			ks.append(d)
	ks.sort_custom(func(a, b): return count_in(t, a) > count_in(t, b) or (count_in(t, a) == count_in(t, b) and String(a) < String(b)))
	var parts: PackedStringArray = []
	for s in ks:
		parts.append("%s %d" % [glyph_of(s), count_in(t, s)])
	return " · ".join(parts)


## Pure: a town's line ("◆ Eagle holds Zürich QING: ◆ 167 · ■ 0 · seat ◆").
static func town_line(tw: Dictionary, name: String = "") -> String:
	var n := name if name != "" else "this town"
	var seat := String(tw.get("seat", ""))
	var seat_w := (" · seat %s" % (glyph_of(seat) if is_side(seat) else "—")) if seat != "" else ""
	var s := String(tw.get("side", ""))
	if s == "":
		return "%s is contested: %s%s" % [n, score(tw), seat_w]
	return "%s holds %s: %s%s" % [label(s), n, score(tw), seat_w]


## Pure: your place in the war. side: your side key ("" even), or null when unread.
static func you_line(t: Dictionary, side) -> String:
	if side == null:
		return "your side: — (your bars are not read yet)"
	var s := String(side)
	if not is_side(s):
		return "you stand on no side: your Hypobar and Epibar are level, and you chose none"
	var st: Dictionary = t.get("sides", {}).get(s, _stat())
	return "you fight for %s · it holds %d cell%s and %d town%s" % [label(s), int(st["cells"]),
		"" if int(st["cells"]) == 1 else "s", int(st["towns"]), "" if int(st["towns"]) == 1 else "s"]


## Pure: the NOW line's war note for a land goal ("for ■ Raven · ◆ Eagle holds this town 0–167 · Raven trails by 145");
## "" when your side is unread or none.
static func goal_note(t: Dictionary, side: String, qing: String) -> String:
	if not is_side(side) or t.is_empty():
		return ""
	var out := "for %s" % label(side)
	var tw: Dictionary = t.get("towns", {}).get(qing.to_lower(), {})
	var ts := String(tw.get("side", ""))
	if ts != "" and ts != side:
		out += " · %s holds this town %d–%d" % [label(ts), count_in(tw, side), count_in(tw, ts)]
	if String(t.get("call", "")) == "lead":
		if String(t["leader"]) == side:
			out += " · %s leads by %d" % [title_of(side), int(t["margin"])]
		else:
			out += " · %s trails %s by %d" % [title_of(side), title_of(String(t["leader"])),
				int(t["sides"][t["leader"]]["cells"]) - int(t["sides"].get(side, _stat())["cells"])]
	return out


## Pure: how a side is chosen, in plain words (the chain's rule: a Su adds the town's Ω to your Hypobar and your LAU's
## Omicron to your Epibar, LEARNINGS §4; houses: Houses).
static func how_sides_work(side: String) -> String:
	if side.begins_with(Houses.PREFIX):
		return "%s: your house. \"%s leave\" in any room returns you to the side your bars give you" % [label(side), Houses.TAG]
	if side == "eagle":
		return "◆ Eagle: your Epibar leads (or you chose it). Su at fuelled towns pulls you to Raven; \"%s house <name>\" founds a house" % Houses.TAG
	if side == "raven":
		return "■ Raven: your Hypobar leads (or you chose it). Fornax on your LAU pulls you to Eagle; \"%s house <name>\" founds a house" % Houses.TAG
	return "your bars choose your side (Su at fuelled towns: ■ Raven; Fornax on your LAU: ◆ Eagle), or a room line: \"%s join raven\", \"%s house <name>\"" % [Houses.TAG, Houses.TAG]


# --- The side crown (a closed season) -----------------------------------------------------------------

## Pure: a closed season's side crown from the board at its last block and the holders' sides AT that block (their bars then,
## and the house lines before it). → {season, side ("" level or too close), counts: key → cells, unread, block} or {}.
static func crown(rows: Array, season: int, sides_at: Dictionary, centres: Dictionary = {}) -> Dictionary:
	var end := (season + 1) * Season.SEASON_BLOCKS
	var before := rows.filter(func(r): return int(r["block"]) < end)
	if before.is_empty():
		return {}
	var t := tally(before, sides_at, centres)
	var counts := {}
	for s in t["sides"]:
		counts[s] = int(t["sides"][s]["cells"])
	return {"season": season, "side": String(t["leader"]) if t["call"] == "lead" else "", "counts": counts,
		"unread": int(t["unread"]["cells"]), "block": end - 1}


## Pure: the wallets that held land at a season's close (whose sides `crown` needs).
static func holders_at(rows: Array, season: int) -> Array:
	var end := (season + 1) * Season.SEASON_BLOCKS
	var t := tally(rows.filter(func(r): return int(r["block"]) < end), {})
	return (t["by_wallet"] as Dictionary).keys()


static func crown_line(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var s := String(c.get("side", ""))
	var counts: Dictionary = c.get("counts", {})
	var ks: Array = counts.keys()
	ks.sort_custom(func(a, b): return int(counts[a]) > int(counts[b]) or (int(counts[a]) == int(counts[b]) and String(a) < String(b)))
	var parts: PackedStringArray = []
	for k in ks:
		parts.append("%s %d" % [glyph_of(k), int(counts[k])])
	var sc := " · ".join(parts)
	if int(c.get("unread", 0)) > 0:
		sc += " · %d not read" % int(c["unread"])
	if s == "":
		return "season %d: no side crowned (%s)" % [int(c["season"]), sc]
	return "♛ season %d · %s (%s)" % [int(c["season"]), label(s), sc]
