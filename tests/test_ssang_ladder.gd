extends TestCase
## WP 23.5: the Ssang ladder (SsangLadder): what counts, the season both machines read, ratings, ranks, the pair cap.

const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const C := "0x3333333333333333333333333333333333333333"


func _rec(log: Array, winner: int, agreed: bool = true) -> Dictionary:
	return {"game": "ssang", "players": [A, B], "log": log, "result": {"winner": winner, "agreed": agreed}}


func _e(by: int, op: String, a: Array = []) -> Dictionary:
	return {"seq": 0, "by": by, "op": op, "a": a, "t": 0}


func test_what_counts() -> void:
	var seas := [_e(0, "season", [282, 12345]), _e(1, "season", [282, 12345])]
	var fin := [_e(0, "final", [900, 840, 7000, 12]), _e(1, "final", [900, 840, 7000, 12])]
	eq(SsangLadder.outcome(_rec(seas + fin, 0)), {"ok": true, "season": 282, "winner": 0, "why": ""}, "the points decide")
	eq(SsangLadder.outcome(_rec(seas + [_e(0, "concede")], 1))["winner"], 1, "a concession counts")
	check(not SsangLadder.outcome(_rec(seas + fin, 0, false))["ok"], "not agreed: nothing")
	check(not SsangLadder.outcome(_rec(fin, 0))["ok"], "no season read: nothing")
	check(not SsangLadder.outcome(_rec([seas[0], _e(1, "season", [283, 1])] + fin, 0))["ok"], "different seasons: nothing")
	var drift := [_e(0, "final", [0, 0, 600, -1]), _e(1, "final", [0, 0, 600, -1])]
	check(not SsangLadder.outcome(_rec(seas + drift, 2))["ok"], "drifted apart: nothing")
	var differ := [_e(0, "final", [900, 840, 7000, 12]), _e(1, "final", [840, 900, 7000, 12])]
	check(not SsangLadder.outcome(_rec(seas + differ, 2))["ok"], "different ends: nothing")
	check(not SsangLadder.outcome(_rec(seas + fin, 1))["ok"], "an agreed winner that is not the log's: nothing")
	var draw := [_e(0, "final", [500, 500, 7000, 3]), _e(1, "final", [500, 500, 7000, 3])]
	eq(SsangLadder.outcome(_rec(seas + draw, 2))["winner"], 2, "a draw")
	var pool := _rec(seas + fin, 0)
	pool["game"] = "pool"
	check(not SsangLadder.outcome(pool)["ok"])


func test_ratings() -> void:
	eq(SsangLadder.delta(1000, 1000, 1.0), 16, "even: half of K")
	eq(SsangLadder.delta(1000, 1000, 0.5), 0, "an even draw moves nothing")
	check(SsangLadder.delta(1000, 1200, 1.0) > SsangLadder.delta(1200, 1000, 1.0), "beating a stronger player is worth more")
	check(SsangLadder.delta(1000, 1200, 0.5) > 0, "a draw lifts the lower rating")
	var l := SsangLadder.new()
	var r := l.add(282, [A, B], ["a", "b"], 0, 10)
	eq([r["counted"], r["rated"], r["d"]], [true, true, 16])
	var t := l.table(282)
	eq(t.size(), 2)
	eq([t[0]["rating"], t[1]["rating"]], [1016, 984], "zero-sum")
	eq([t[0]["rank"], t[1]["rank"]], [0, 0], "unranked until %d matches" % SsangLadder.MIN_MATCHES)


func test_ranks_and_the_pair_cap() -> void:
	var l := SsangLadder.new()
	for i in 3:
		l.add(282, [A, B], ["a", "b"], 0, i)
	for i in 3:
		l.add(282, [C, A], ["c", "a"], 2, 10 + i)
	var b := l.board(282, 10, B)
	eq(b["ranked"], 3, "all three played three")
	eq(b["rows"][0]["wallet"], A, "A won three and drew three")
	eq(b["you"]["wallet"], B)
	eq(b["you"]["rank"], 3)
	eq(l.champion(282)["wallet"], A)
	var before: int = l.table(282).filter(func(r): return r["wallet"] == A)[0]["rating"]
	l.add(282, [A, B], ["a", "b"], 0, 20)
	l.add(282, [A, B], ["a", "b"], 0, 21)
	var r := l.add(282, [A, B], ["a", "b"], 0, 22)
	eq([r["counted"], r["rated"]], [true, false], "a pair's sixth match moves no ratings")
	var row: Dictionary = l.table(282).filter(func(x): return x["wallet"] == A)[0]
	eq(row["w"], 6, "but it is played")
	check(int(row["rating"]) > before, "the fourth and fifth still moved it")
	eq(l.add(282, [A, A], ["a", "a"], 0, 1)["counted"], false, "not against yourself")
	eq(l.board(283)["rows"], [], "another season starts empty")
	eq(l.champion(283), {})


func test_kept() -> void:
	var l := SsangLadder.new()
	l.add(282, [A, B], ["a", "b"], 1, 5)
	var m := SsangLadder.new()
	m.from_json(l.to_json())
	eq(m.table(282), l.table(282), "the file gives back the same ladder")
	for s in range(100, 120):
		m.add(s, [A, B], ["a", "b"], 0, s)
	eq(m.seasons.size(), SsangLadder.KEEP_SEASONS, "the last %d seasons are kept" % SsangLadder.KEEP_SEASONS)
	eq(SsangLadder.season_of_board("ssang:282"), 282)
	eq(SsangLadder.season_of_board("ssang:x"), -1)
	eq(SsangLadder.season_of_board("0xabc/fair:striker"), -1)
	eq(SsangLadder.row_line({"rank": 1, "rating": 1032, "w": 4, "d": 1, "l": 0}, "Ann"), "1. Ann · 1032 · 4–1–0")


func test_season_move() -> void:
	var rec := {"id": "s1", "game": "ssang", "players": [A, B], "names": ["a", "b"], "stake": "", "room": C, "door": "arcade",
		"created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	check(InviteBook.ops_for("ssang").has("season"))
	nm.apply({"seq": 1, "by": 0, "op": "season", "a": [282, 4567], "t": 1100})
	eq(nm.m["season"], -1, "one machine's read decides nothing")
	nm.apply({"seq": 2, "by": 1, "op": "season", "a": [282, 4567], "t": 1200})
	eq(nm.m["season"], 282, "both read the same block")
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "season", "a": [282, 4567], "t": 1100})
	nm2.apply({"seq": 2, "by": 1, "op": "season", "a": [283, 1], "t": 1200})
	eq(nm2.m["season"], -1, "different reads: no season")
