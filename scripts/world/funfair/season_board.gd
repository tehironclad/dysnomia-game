class_name SeasonBoard
extends RefCounted
## A season's best round (WP 15.8, LEARNINGS §89; ideas §7c). The fair's and the golf's room boards (FairBoard: room
## lines replayed from their tickets) cut by Season (100,000-block windows): each wallet's best verified round in the
## window, best first. Pure over FairBoard rows; nothing here reads the chain or keeps anything.
##
## Which season a round belongs to: the one its line was posted in, and only if its ticket was bought in that season
## too. A ticket bought in one season and posted in the next counts for neither season (it still counts on the
## all-time board). So a season's board can't change once the season has ended, and its winners stand.
## A past season's winner (its board's first row, ties to the earlier line) gets a pennant on their tower here.

const TOP := 5


## The season a verified row counts for, or -1.
static func season_of(row: Dictionary) -> int:
	var lb := int(row.get("line_block", -1))
	var tb := int(row.get("ticket_block", -1))
	if lb < 0 or tb < 0 or not row.get("verified", false):
		return -1
	var s := Season.index(lb)
	return s if Season.index(tb) == s else -1


## One game's board for one season: each wallet's best round, best first (ties: the earlier line). {top, rounds}.
static func board(rows: Array, game: String, season: int, top: int = TOP) -> Dictionary:
	var best := {}
	var rounds := 0
	for r in FairBoard.dedupe(rows):
		if String(r.get("game", "")) != game or season_of(r) != season:
			continue
		rounds += 1
		var w := String(r.get("wallet", "")).to_lower()
		if not best.has(w) or _better(r, best[w]):
			best[w] = r
	var list: Array = best.values()
	list.sort_custom(func(x, y): return _better(x, y))
	return {"top": list.slice(0, top), "rounds": rounds, "season": season}


static func _better(x: Dictionary, y: Dictionary) -> bool:
	if int(x["score"]) != int(y["score"]):
		return int(x["score"]) > int(y["score"])
	return int(x["line_block"]) < int(y["line_block"]) or (int(x["line_block"]) == int(y["line_block"]) and int(x["log_index"]) < int(y["log_index"]))


## The winners of every season that has ENDED by `head` (its board's first row), oldest first:
## [{season, game, wallet, name, score, line_block}]. A season still running has no winner.
static func winners(rows: Array, games: Array, head: int) -> Array:
	var now := Season.index(head)
	var seasons := {}
	for r in rows:
		var s := season_of(r)
		if s >= 0 and s < now:
			seasons[s] = true
	var keys: Array = seasons.keys()
	keys.sort()
	var out: Array = []
	for s in keys:
		for g in games:
			var b := board(rows, String(g), int(s), 1)
			if not (b["top"] as Array).is_empty():
				var r: Dictionary = b["top"][0]
				out.append({"season": int(s), "game": String(g), "wallet": String(r["wallet"]).to_lower(), "name": String(r.get("name", "")),
					"score": int(r["score"]), "line_block": int(r["line_block"])})
	return out


## wallet → its pennants here [{season, game}] (for the towers).
static func pennants(rows: Array, games: Array, head: int) -> Dictionary:
	var out := {}
	for w in winners(rows, games, head):
		if not out.has(w["wallet"]):
			out[w["wallet"]] = []
		(out[w["wallet"]] as Array).append({"season": w["season"], "game": w["game"]})
	return out


## The games a board covers: the midway's seven, the golf's two lanes, her engine house.
static func games() -> Array:
	var out: Array = ["golf", "dark", "engine"]
	for g in MidwaySim.SPEC:
		out.append(String(g))
	return out


## A wallet's best this season across the rooms read (`states`: qing → FairBoard state): {game, score, qing, line_block}
## or {} when no room read has a round of theirs this season.
static func best_of(states: Dictionary, wallet: String, season: int) -> Dictionary:
	wallet = wallet.to_lower()
	var out := {}
	for q in states:
		var st: Dictionary = states[q]
		for r in FairBoard.dedupe(st.get("rows", [])):
			if String(r.get("wallet", "")).to_lower() != wallet or season_of(r) != season:
				continue
			if out.is_empty() or int(r["score"]) > int(out["score"]):
				out = {"game": String(r["game"]), "score": int(r["score"]), "qing": String(q), "line_block": int(r["line_block"])}
	return out


## The season part of a stall's sign: "THIS SEASON · season 281 · Quiet Lattice" + its best five (≤ 46 characters a line).
static func sign_part(game: String, st: Dictionary) -> String:
	var to := int(st.get("scanned_to", 0))
	var head := "THIS SEASON · %s" % Season.label_known(to)
	var b := board(st.get("rows", []), game, Season.index(to))
	var rows := FairBoard.lines(b["top"], TOP)
	return head + "\n" + ("\n".join(rows) if not rows.is_empty() else "no verified round this season yet")


## One line for a game's result panel: the season's leader and where `wallet` stands ("" before the first read).
static func panel_line(st: Dictionary, game: String, wallet: String) -> String:
	if st.is_empty() or (not st.get("ok", false) and st.get("rows", []).is_empty()):
		return ""
	var to := int(st.get("scanned_to", 0))
	var b := board(st.get("rows", []), game, Season.index(to), 1 << 20)
	var top: Array = b["top"]
	var s := "THIS SEASON (%s, %s blocks left): " % [Season.label_known(to), ArcadeScores.grouped(Season.blocks_left(to))]
	if top.is_empty():
		return s + "no verified round yet: the first one posted leads"
	var lead: Dictionary = top[0]
	s += "leader %s %s" % [_who(lead), ArcadeScores.grouped(int(lead["score"]))]
	wallet = wallet.to_lower()
	for i in top.size():
		if String(top[i]["wallet"]).to_lower() == wallet and wallet != "":
			return s + (" · you're #%d of %d (%s)" % [i + 1, top.size(), ArcadeScores.grouped(int(top[i]["score"]))] if i > 0 else " · that's you")
	return s + " · %d player%s" % [top.size(), "" if top.size() == 1 else "s"]


static func _who(r: Dictionary) -> String:
	var n := String(r.get("name", ""))
	return n.left(12) if n != "" else ArcadeScores.short(String(r["wallet"]))


## The identity card's line (`where`: the best round's QING as shown).
static func card_line(best: Dictionary, season_label: String, rooms_read: int, where: String = "") -> String:
	if rooms_read == 0:
		return "%s · — (no room board read yet)" % season_label
	if best.is_empty():
		return "%s · no verified round of yours in the %d room%s read" % [season_label, rooms_read, "" if rooms_read == 1 else "s"]
	return "%s · best %s %s (%s, block %s)" % [season_label, FairBoard.title_of(String(best["game"])),
		ArcadeScores.grouped(int(best["score"])), where if where != "" else NetProto.short_wallet(String(best["qing"])),
		ArcadeScores.grouped(int(best["line_block"]))]


## The game server's season boards (C_LB_TOP, SERVER.md §5b): "<qing>/season:<game>" → {qing, game}, else {}.
static func server_board(board: String) -> Dictionary:
	var q := board.get_slice("/", 0)
	var g := board.get_slice("/season:", 1) if board.contains("/season:") else ""
	if not (q.begins_with("0x") and q.length() == 42 and q.substr(2).is_valid_hex_number()) or not games().has(g):
		return {}
	return {"qing": q, "game": g}


## Rows in the shape of the server's other boards (Leaderboards): this season's best per wallet, each saying how it was checked.
static func server_rows(st: Dictionary, game: String, n: int) -> Array:
	var to := int(st.get("scanned_to", 0))
	var b := board(st.get("rows", []), game, Season.index(to), n)
	var out: Array = []
	for r in b["top"]:
		out.append({"wallet": String(r["wallet"]).to_lower(), "name": String(r.get("name", "")), "score": int(r["score"]),
			"verified": true, "check": "verified: room line replayed from its ticket (season %d, to block %d)" % [Season.index(to), to],
			"tx": String(r.get("line_tx", "")), "block": str(int(r["line_block"])), "game": game})
	return out
