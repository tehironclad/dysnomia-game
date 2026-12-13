class_name LandRush
extends RefCounted
## The land rush (WP 28.1, LEARNINGS §168): who holds WORLD's land, read from the chain's own claims index (WorldClaims:
## every proven take, a VITUS mint in a Code transaction, all QINGs). Pure; LandRushRead does the reads.
##
## WORLD keeps no owner per cell, only a value (Bun) and credits (Buzz). "Holds" here means the last proven take on a cell,
## the same rule as the war table's king of the hill: who coded it last, by block and position in the block. A cell is
## the pair (QING, Code's two arguments). This season = takes whose block falls in the head's season (Season: 100,000
## blocks). Nothing is awarded on chain: the board is ours, a frame round what the chain records. Unread = "—", never 0.

const TOP := 5


## Pure: the board. rows = WorldClaims.rows() (each {tx, block, index, wallet, yue, qing, lat, lon}); head = the block the
## index read to (its season is "this season"). → {players: [{wallet, cells, towns, since}], towns: [{qing, cells,
## holders, top}], takes, cells, season: {index, takes, first, takers}}. players: most cells first, a tie to who has
## held their newest the longest (the lower block), then the wallet; towns: most cells first, then the address.
## WP 29.4: centres (qing → WorldClaims.cell_key of its centre cell, the cell every reach covers) adds each player's seats
## (centres where theirs is the last take) and each town's seat holder ("" none); a QING missing from it counts no seat.
static func board(rows: Array, head: int, centres: Dictionary = {}) -> Dictionary:
	var last := {}   ## "qing|cell" → the newest take
	var first := {}  ## "qing|cell" → the oldest take
	var season := Season.index(head)
	var s_takes := 0
	var s_takers := {}
	for r in rows:
		var k := String(r["qing"]) + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
		if not last.has(k) or _newer(r, last[k]):
			last[k] = r
		if not first.has(k) or _newer(first[k], r):
			first[k] = r
		if Season.index(int(r["block"])) == season:
			s_takes += 1
			s_takers[String(r["wallet"])] = true
	var by_w := {}
	var by_q := {}
	for k in last:
		var r: Dictionary = last[k]
		var w := String(r["wallet"])
		var q := String(r["qing"])
		if not by_w.has(w):
			by_w[w] = {"wallet": w, "cells": 0, "towns": {}, "since": -1, "seats": 0}
		by_w[w]["cells"] += 1
		var is_seat: bool = centres.has(q) and String(k) == q + "|" + String(centres[q])
		if is_seat:
			by_w[w]["seats"] += 1
		by_w[w]["towns"][q] = true
		by_w[w]["since"] = maxi(int(by_w[w]["since"]), int(r["block"]))
		if not by_q.has(q):
			by_q[q] = {"qing": q, "cells": 0, "holders": {}, "seat": ""}
		if is_seat:
			by_q[q]["seat"] = w
		by_q[q]["cells"] += 1
		by_q[q]["holders"][w] = int(by_q[q]["holders"].get(w, 0)) + 1
	var players: Array = []
	for w in by_w:
		var p: Dictionary = by_w[w]
		players.append({"wallet": w, "cells": int(p["cells"]), "towns": (p["towns"] as Dictionary).size(), "since": int(p["since"]), "seats": int(p["seats"])})
	players.sort_custom(func(a, b): return int(a["cells"]) > int(b["cells"]) or (int(a["cells"]) == int(b["cells"])
		and (int(a["since"]) < int(b["since"]) or (int(a["since"]) == int(b["since"]) and String(a["wallet"]) < String(b["wallet"])))))
	var towns: Array = []
	for q in by_q:
		var t: Dictionary = by_q[q]
		var top := ""
		var most := 0
		for w in t["holders"]:
			var n := int(t["holders"][w])
			if n > most or (n == most and String(w) < top):
				most = n
				top = String(w)
		towns.append({"qing": q, "cells": int(t["cells"]), "holders": (t["holders"] as Dictionary).size(), "top": top, "seat": String(t["seat"])})
	towns.sort_custom(func(a, b): return int(a["cells"]) > int(b["cells"]) or (int(a["cells"]) == int(b["cells"]) and String(a["qing"]) < String(b["qing"])))
	var s_first := 0
	for k in first:
		if Season.index(int(first[k]["block"])) == season:
			s_first += 1
	return {"players": players, "towns": towns, "takes": rows.size(), "cells": last.size(),
		"season": {"index": season, "takes": s_takes, "first": s_first, "takers": s_takers.size()}}


static func _newer(a: Dictionary, b: Dictionary) -> bool:
	return int(a["block"]) > int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) > int(b["index"]))


## Pure: a wallet's place on the board: {rank (1…, 0 = holds none), cells, towns, of} (of = how many hold land).
static func standing(b: Dictionary, wallet: String) -> Dictionary:
	var w := wallet.to_lower()
	var ps: Array = b.get("players", [])
	for i in ps.size():
		if String(ps[i]["wallet"]) == w:
			return {"rank": i + 1, "cells": int(ps[i]["cells"]), "towns": int(ps[i]["towns"]), "of": ps.size()}
	return {"rank": 0, "cells": 0, "towns": 0, "of": ps.size()}


## Pure: a town's row ({} when no land is held there).
static func town(b: Dictionary, qing: String) -> Dictionary:
	for t in b.get("towns", []):
		if String(t["qing"]) == qing.to_lower():
			return t
	return {}


## Pure: a player's line ("1. enteh · 4 cells in 2 towns").
static func player_line(rank: int, p: Dictionary, name: String) -> String:
	var seats := int(p.get("seats", 0))
	return "%d. %s · %d cell%s in %d town%s%s" % [rank, name, int(p["cells"]), "" if int(p["cells"]) == 1 else "s",
		int(p["towns"]), "" if int(p["towns"]) == 1 else "s", (" · ♛ %d seat%s" % [seats, "" if seats == 1 else "s"]) if seats > 0 else ""]


## Pure (WP 29.4): a QING's centre cell key (WorldClaims.cell_key) from its registry words, for `board`'s centres; "" unknown.
static func centre_key(lat_word: String, lon_word: String) -> String:
	if lat_word == "" or lon_word == "":
		return ""
	var c := LaunchSmoke.centre_args(String(WorldRules.LAUNCH.get("order", "")), BigInt.word_to_signed_hex(lat_word), BigInt.word_to_signed_hex(lon_word))
	return WorldClaims.cell_key(String(c[0]), String(c[1]))


## Pure: a town's line ("Zürich QING · 6 cells held by 3").
static func town_line(t: Dictionary, name: String) -> String:
	return "%s · %d cell%s held by %d" % [name, int(t["cells"]), "" if int(t["cells"]) == 1 else "s", int(t["holders"])]


## Pure: the season's line ("this season: 9 takes by 4 players, 7 cells claimed for the first time").
static func season_line(b: Dictionary) -> String:
	var s: Dictionary = b.get("season", {})
	if int(s.get("takes", 0)) == 0:
		return "no land taken yet this season: the first Code on an empty cell takes it"
	return "this season: %d take%s by %d player%s, %d cell%s claimed for the first time" % [int(s["takes"]),
		"" if int(s["takes"]) == 1 else "s", int(s["takers"]), "" if int(s["takers"]) == 1 else "s", int(s["first"]),
		"" if int(s["first"]) == 1 else "s"]


## Pure: a wallet's standing in words, for the war table and the NOW line.
static func standing_line(st: Dictionary) -> String:
	if int(st.get("of", 0)) == 0:
		return "nobody holds land yet: the first take is still open"
	if int(st.get("rank", 0)) == 0:
		return "you hold no land yet · %d player%s do" % [int(st["of"]), "" if int(st["of"]) == 1 else "s"]
	return "you hold %d cell%s in %d town%s · #%d of %d" % [int(st["cells"]), "" if int(st["cells"]) == 1 else "s",
		int(st["towns"]), "" if int(st["towns"]) == 1 else "s", int(st["rank"]), int(st["of"])]



# --- The land crown (WP 30.2, LEARNINGS §180) -------------------------------------------------------

## Pure: each finished season's land crown: who held the most land at the season's last block (the board over every take
## before the next season's first block; land taken in earlier seasons still counts while it is held). Seasons from the
## first take's to the one before `head`'s. → [{season, wallet, cells, towns, seats, takes}], oldest first; a season with no
## land held yet has no crown. Ours: nothing is awarded on chain.
static func crowns(rows: Array, head: int, centres: Dictionary = {}) -> Array:
	if rows.is_empty() or head < 0:
		return []
	var first := Season.index(int(rows[0]["block"]))
	for r in rows:
		first = mini(first, Season.index(int(r["block"])))
	var out: Array = []
	for s in range(first, Season.index(head)):
		var end := (s + 1) * Season.SEASON_BLOCKS
		var before := rows.filter(func(r): return int(r["block"]) < end)
		if before.is_empty():
			continue
		var b := board(before, end - 1, centres)
		var top: Dictionary = b["players"][0]
		out.append({"season": s, "wallet": String(top["wallet"]), "cells": int(top["cells"]), "towns": int(top["towns"]),
			"seats": int(top.get("seats", 0)), "takes": before.size()})
	return out


## Pure: how many land crowns a wallet wears.
static func crowns_of(cs: Array, wallet: String) -> int:
	var n := 0
	for c in cs:
		if String(c["wallet"]) == wallet.to_lower():
			n += 1
	return n


## Pure: the season's closing line ("season 282 closes in 3,200 blocks (block 28,300,000): the most land then wears its crown").
static func closing_line(head: int) -> String:
	if head < 0:
		return ""
	return "season %d closes in %s blocks (block %s): who holds the most land then wears its land crown" % [Season.index(head),
		TokenFormat.group(str(Season.blocks_left(head))), TokenFormat.group(str((Season.index(head) + 1) * Season.SEASON_BLOCKS))]


## Pure: a crown in words ("♛ season 282 · enteh · 26 cells in 16 towns").
static func crown_line(c: Dictionary, name: String) -> String:
	return "♛ season %d · %s · %d cell%s in %d town%s" % [int(c["season"]), name, int(c["cells"]), "" if int(c["cells"]) == 1 else "s",
		int(c["towns"]), "" if int(c["towns"]) == 1 else "s"]
