extends TestCase
## A season's best round (WP 15.8, SeasonBoard): verified rounds cut by Season; a round counts for the season it was
## posted in only if its ticket was bought in it too; a past season's winner stands; the site's board shape.

const Q := "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"
const A := "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"
const B := "0x2222222222222222222222222222222222222222"
const S := Season.SEASON_BLOCKS


func _row(w: String, game: String, score: int, line_block: int, ticket_block: int, ticket: String, ok: bool = true, idx: int = 0) -> Dictionary:
	return {"wallet": w, "name": "", "game": game, "score": score, "ticket": ticket, "index": -1,
		"play": TicketCode.play_key(ticket, -1), "line_block": line_block, "ticket_block": ticket_block, "log_index": idx,
		"verified": ok, "why": "" if ok else "replay differs", "line_tx": "0x" + ticket.substr(2, 8)}


func test_a_round_belongs_to_one_season() -> void:
	eq(SeasonBoard.season_of(_row(A, "golf", 10, 281 * S + 5, 281 * S + 1, "0x01")), 281)
	eq(SeasonBoard.season_of(_row(A, "golf", 10, 282 * S + 5, 281 * S + 90, "0x02")), -1, "bought in 281, posted in 282: neither")
	eq(SeasonBoard.season_of(_row(A, "golf", 10, 281 * S + 5, 281 * S + 1, "0x03", false)), -1, "unverified never counts")


func test_best_per_wallet_and_ties_to_the_earlier_line() -> void:
	var s := 281 * S
	var rows := [_row(A, "golf", 300, s + 10, s + 9, "0x0a"), _row(A, "golf", 500, s + 20, s + 19, "0x0b"),
		_row(B, "golf", 500, s + 30, s + 29, "0x0c"), _row(B, "striker", 900, s + 40, s + 39, "0x0d"),
		_row(B, "golf", 999, s + 50, s + 49, "0x0b")]  # the same ticket again: one play counts once
	var b := SeasonBoard.board(rows, "golf", 281)
	eq((b["top"] as Array).map(func(r): return [r["wallet"], r["score"]]), [[A, 500], [B, 500]], "A's best; the tie goes to the earlier line")
	eq(b["rounds"], 3, "three golf rounds counted (the reposted play is not)")
	eq(SeasonBoard.board(rows, "golf", 280)["top"], [], "nothing in another season")


func test_only_ended_seasons_have_winners() -> void:
	var rows := [_row(A, "golf", 300, 280 * S + 10, 280 * S + 9, "0x0a"), _row(B, "golf", 400, 281 * S + 10, 281 * S + 9, "0x0b")]
	var w := SeasonBoard.winners(rows, ["golf", "striker"], 281 * S + 500)
	eq(w.size(), 1, "281 is still running")
	eq([w[0]["season"], w[0]["wallet"], w[0]["score"]], [280, A, 300])
	eq(SeasonBoard.pennants(rows, ["golf"], 282 * S), {A: [{"season": 280, "game": "golf"}], B: [{"season": 281, "game": "golf"}]})
	eq(SeasonBoard.pennants([], ["golf"], 282 * S), {}, "no rounds, no pennants")


func test_the_sites_board() -> void:
	eq(SeasonBoard.server_board(Q + "/season:golf"), {"qing": Q, "game": "golf"})
	eq(SeasonBoard.server_board(Q + "/season:striker")["game"], "striker")
	eq(SeasonBoard.server_board(Q + "/season:poker"), {}, "not a game here")
	eq(SeasonBoard.server_board(Q + "/fair:golf"), {}, "the submitted boards stay as they were")
	eq(SeasonBoard.server_board("0x12/season:golf"), {}, "not an address")
	var st := {"ok": true, "scanned_to": 281 * S + 600, "rows": [_row(A, "golf", 300, 281 * S + 10, 281 * S + 9, "0x0a"),
		_row(B, "golf", 200, 280 * S + 10, 280 * S + 9, "0x0b")]}
	var rows := SeasonBoard.server_rows(st, "golf", 10)
	eq(rows.size(), 1, "this season only")
	eq([rows[0]["wallet"], rows[0]["score"], rows[0]["verified"], rows[0]["block"]], [A, 300, true, str(281 * S + 10)])


func test_lines_say_what_they_know() -> void:
	eq(SeasonBoard.panel_line({}, "golf", A), "", "before the first read: nothing")
	var st := {"ok": true, "scanned_to": 281 * S + 600, "rows": [_row(A, "golf", 300, 281 * S + 10, 281 * S + 9, "0x0a"),
		_row(B, "golf", 200, 281 * S + 20, 281 * S + 19, "0x0b")]}
	check(SeasonBoard.panel_line(st, "golf", B).ends_with("you're #2 of 2 (200)"), SeasonBoard.panel_line(st, "golf", B))
	check(SeasonBoard.panel_line(st, "golf", A).ends_with("that's you"))
	check(SeasonBoard.panel_line({"ok": true, "scanned_to": 1, "rows": []}, "golf", A).contains("no verified round yet"))
	check(SeasonBoard.card_line({}, "season 281", 0).contains("—"), "no room read: a dash, never 'none'")
	check(SeasonBoard.card_line({}, "season 281", 2).contains("in the 2 rooms read"))
	eq(SeasonBoard.best_of({Q: st}, B, 281)["score"], 200)
	eq(SeasonBoard.best_of({Q: st}, B, 280), {})
	var sign := SeasonBoard.sign_part("golf", st)
	check(sign.begins_with("THIS SEASON · season 281"), sign)
	for ln in sign.split("\n"):
		check(ln.length() <= 46, "fits the sign: " + ln)
