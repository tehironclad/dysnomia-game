class_name SideWar
extends RefCounted
## Raven against Eagle (WP 32.1, LEARNINGS §186): the whole moon's land as a war of two sides. Pure; SideRead does the reads.
##
## Hers: the two moieties (Moiety: ■ Raven = Hypobar, the communal stator; ◆ Eagle = Epibar, the personal rotor). Ours: the
## war. Each held cell (the last proven take on it, LandRush's rule) counts for its holder's side: the side their own bars lean
## to over every QING, read at one block (Moiety.of_bars). A holder whose bars are equal is "even" (no side); one not read is
## "unread" ("—"), never guessed. A town leans to the side holding more of its cells; its seat (the centre cell) counts apart.
## The war is led by the side with more cells; while the unread cells could close the gap it is "too close to call".
## Nothing is awarded on chain.

const SIDES := ["raven", "eagle"]
const BUCKETS := ["raven", "eagle", "even", "unread"]


## Pure: the side a holder stands on: "raven" | "eagle" | "even" | "unread". sides: wallet → Moiety.of_bars result (or null).
static func side_of(sides: Dictionary, wallet: String) -> String:
	var s = sides.get(wallet.to_lower())
	if not (s is Dictionary):
		return "unread"
	var v := String(s.get("side", ""))
	return v if v != "" else "even"


## Pure: the war. rows = WorldClaims.rows(); sides as above; centres = qing → its centre cell key (LandRush.centre_key).
## → {raven, eagle, even, unread: {cells, seats, towns, holders}, towns: qing → {qing, cells, raven, eagle, even, unread,
## side ("raven"/"eagle"/"" level or none), seat ("" none, else the seat holder's side)}, by_wallet: wallet → cells,
## cells (all held), leader ("raven"/"eagle"/"" level), margin (leader's cells − the other's), call ("lead" | "level" |
## "close": the unread cells could change who leads), complete (no unread holder)}.
static func tally(rows: Array, sides: Dictionary, centres: Dictionary = {}) -> Dictionary:
	var last := {}
	for r in rows:
		var k := String(r["qing"]) + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
		if not last.has(k) or LandRush._newer(r, last[k]):
			last[k] = r
	var out := {"towns": {}, "by_wallet": {}, "cells": last.size()}
	var holders := {}
	for b in BUCKETS:
		out[b] = {"cells": 0, "seats": 0, "towns": 0, "holders": 0}
		holders[b] = {}
	for k in last:
		var r: Dictionary = last[k]
		var w := String(r["wallet"]).to_lower()
		var q := String(r["qing"])
		var s := side_of(sides, w)
		out[s]["cells"] += 1
		holders[s][w] = true
		out["by_wallet"][w] = int(out["by_wallet"].get(w, 0)) + 1
		if not out["towns"].has(q):
			out["towns"][q] = {"qing": q, "cells": 0, "raven": 0, "eagle": 0, "even": 0, "unread": 0, "side": "", "seat": ""}
		var t: Dictionary = out["towns"][q]
		t["cells"] += 1
		t[s] += 1
		if centres.has(q) and String(k) == q + "|" + String(centres[q]):
			t["seat"] = s
			out[s]["seats"] += 1
	for b in BUCKETS:
		out[b]["holders"] = (holders[b] as Dictionary).size()
	for q in out["towns"]:
		var t: Dictionary = out["towns"][q]
		t["side"] = town_side(t)
		if t["side"] != "":
			out[t["side"]]["towns"] += 1
	var r_c := int(out["raven"]["cells"])
	var e_c := int(out["eagle"]["cells"])
	var unread := int(out["unread"]["cells"])
	out["leader"] = "raven" if r_c > e_c else ("eagle" if e_c > r_c else "")
	out["margin"] = absi(r_c - e_c)
	out["complete"] = unread == 0
	out["call"] = "close" if unread >= int(out["margin"]) and unread > 0 else ("level" if r_c == e_c else "lead")
	return out


## Pure: the side a town leans to: the one holding more of its cells; "" when level, or while its unread cells could change it.
static func town_side(t: Dictionary) -> String:
	var r := int(t.get("raven", 0))
	var e := int(t.get("eagle", 0))
	if r == e or int(t.get("unread", 0)) >= absi(r - e):
		return ""
	return "raven" if r > e else "eagle"


## Pure: how many cells the other side needs to take from the leader here to swing the town (each take moves one cell from
## them to you, so ⌊gap ÷ 2⌋ + 1); an empty cell only adds to you, so it takes gap + 1 empty cells. → {retake, empty}.
## 0/0 when the town already leans to `side`.
static func to_swing(t: Dictionary, side: String) -> Dictionary:
	if town_side(t) == side:
		return {"retake": 0, "empty": 0}
	var other := "eagle" if side == "raven" else "raven"
	var gap := maxi(0, int(t.get(other, 0)) - int(t.get(side, 0)))
	return {"retake": gap / 2 + 1, "empty": gap + 1}


## Pure: "■ Raven 212 cells · 9 towns   ◆ Eagle 31 cells · 3 towns" + the call; "—" with no land held.
static func headline(t: Dictionary) -> String:
	if int(t.get("cells", 0)) == 0:
		return "no land held yet: the first claim starts the war"
	var parts: PackedStringArray = []
	for s in SIDES:
		parts.append("%s %s %d cell%s · %d town%s" % [Moiety.GLYPH[s], Moiety.TITLE[s], int(t[s]["cells"]),
			"" if int(t[s]["cells"]) == 1 else "s", int(t[s]["towns"]), "" if int(t[s]["towns"]) == 1 else "s"])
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
	return "%s leads by %d%s" % [Moiety.TITLE[String(t["leader"])], int(t["margin"]), extra]


## Pure: a town's line ("■ Raven holds Zürich QING 167–4 · seat ■").
static func town_line(tw: Dictionary, name: String = "") -> String:
	var n := name if name != "" else "this town"
	var score := "■ %d – ◆ %d" % [int(tw.get("raven", 0)), int(tw.get("eagle", 0))]
	var seat := String(tw.get("seat", ""))
	var seat_w := (" · seat %s" % (Moiety.GLYPH[seat] if Moiety.GLYPH.has(seat) else "—")) if seat != "" else ""
	var s := String(tw.get("side", ""))
	if s == "":
		return "%s is contested: %s%s" % [n, score, seat_w]
	return "%s %s holds %s: %s%s" % [Moiety.GLYPH[s], Moiety.TITLE[s], n, score, seat_w]


## Pure: your place in the war. mine = Moiety.of_bars for you (or null).
static func you_line(t: Dictionary, mine) -> String:
	if not (mine is Dictionary):
		return "your side: — (your bars are not read yet)"
	var s := String(mine.get("side", ""))
	if s == "":
		return "you stand on neither side: your Hypobar and Epibar are level"
	return "you fight for %s %s · it holds %d cell%s and %d town%s" % [Moiety.GLYPH[s], Moiety.TITLE[s], int(t[s]["cells"]),
		"" if int(t[s]["cells"]) == 1 else "s", int(t[s]["towns"]), "" if int(t[s]["towns"]) == 1 else "s"]


## Pure: the NOW line's war note for a land goal: which side your claims count for and how it stands here and across the
## moon ("for ■ Raven · ◆ Eagle holds this town 0–167 · Raven trails by 145"); "" when your side is unread or even.
static func goal_note(t: Dictionary, side: String, qing: String) -> String:
	if not SIDES.has(side) or t.is_empty():
		return ""
	var out := "for %s %s" % [Moiety.GLYPH[side], Moiety.TITLE[side]]
	var tw: Dictionary = t.get("towns", {}).get(qing.to_lower(), {})
	var ts := String(tw.get("side", ""))
	if ts != "" and ts != side:
		var other := "eagle" if side == "raven" else "raven"
		out += " · %s %s holds this town %d–%d" % [Moiety.GLYPH[ts], Moiety.TITLE[ts], int(tw.get(side, 0)), int(tw.get(other, 0))]
	if String(t.get("call", "")) == "lead":
		out += (" · %s leads by %d" if String(t["leader"]) == side else " · %s trails by %d") % [Moiety.TITLE[side], int(t["margin"])]
	return out


## Pure: how a side is chosen, in plain words (the chain's own rule: a Su adds the town's Ω to your Hypobar and your LAU's
## Omicron to your Epibar, LEARNINGS §4).
static func how_sides_work(side: String) -> String:
	if side == "eagle":
		return "◆ Eagle: your Epibar leads. Su with Fornax on your LAU keeps you Eagle; Su at fuelled towns pulls you to Raven"
	if side == "raven":
		return "■ Raven: your Hypobar leads. Su at fuelled towns keeps you Raven; Fornax on your LAU pulls you to Eagle"
	return "your bars choose your side: Su at fuelled towns grows Hypobar (■ Raven), Fornax on your LAU grows Epibar (◆ Eagle)"


# --- The side crown (a closed season) -----------------------------------------------------------------

## Pure: a closed season's side crown from the board at its last block and the holders' sides read AT that block.
## rows: every take; season: its index; sides_at: wallet → Moiety.of_bars at the season's last block (null unread).
## → {season, side ("" level or too close), raven, eagle, unread, block} or {} when no land was held then.
static func crown(rows: Array, season: int, sides_at: Dictionary, centres: Dictionary = {}) -> Dictionary:
	var end := (season + 1) * Season.SEASON_BLOCKS
	var before := rows.filter(func(r): return int(r["block"]) < end)
	if before.is_empty():
		return {}
	var t := tally(before, sides_at, centres)
	return {"season": season, "side": String(t["leader"]) if t["call"] == "lead" else "", "raven": int(t["raven"]["cells"]),
		"eagle": int(t["eagle"]["cells"]), "unread": int(t["unread"]["cells"]), "block": end - 1}


## Pure: the wallets that held land at a season's close (whose sides `crown` needs).
static func holders_at(rows: Array, season: int) -> Array:
	var end := (season + 1) * Season.SEASON_BLOCKS
	var t := tally(rows.filter(func(r): return int(r["block"]) < end), {})
	return (t["by_wallet"] as Dictionary).keys()


static func crown_line(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var s := String(c.get("side", ""))
	var score := "■ %d – ◆ %d" % [int(c["raven"]), int(c["eagle"])]
	if int(c.get("unread", 0)) > 0:
		score += " · %d not read" % int(c["unread"])
	if s == "":
		return "season %d: no side crowned (%s)" % [int(c["season"]), score]
	return "♛ season %d · %s %s (%s)" % [int(c["season"]), Moiety.GLYPH[s], Moiety.TITLE[s], score]
