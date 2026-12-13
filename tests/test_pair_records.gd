extends TestCase
## WP 27.2: records for two, each season. The best a pair made together, per game and variant, live pairs and pairs with
## a ghost apart, one row a pair, a new #1 said once.

const W1 := "0x1111111111111111111111111111111111111111"
const W2 := "0x2222222222222222222222222222222222222222"
const W3 := "0x3333333333333333333333333333333333333333"
const W4 := "0x4444444444444444444444444444444444444444"


func test_board_ids() -> void:
	eq(PairRecords.board_id("engine2", 6, 282), "pair:engine2.6:282")
	eq(PairRecords.parse_board("pair:engine2.6:282"), {"game": "engine2", "v": 6, "season": 282})
	eq(Leaderboards.clean_board("pair:engine2.6:282"), "pair:engine2.6:282", "a board id the leaderboards take")
	for bad in ["pair:engine2.9:282", "pair:ssang.0:282", "pair:moniac2.0", "pair:moniac2.0:x", "pairs:moniac2.0:1", "pair:dance2.22:1"]:
		eq(PairRecords.parse_board(bad), {}, "not a board: " + bad)


func test_best_a_pair() -> void:
	var p := PairRecords.new()
	var r := p.add(282, "engine2", 6, "live", {"a": W1, "b": W2, "score": 7000, "stars": 3, "at": 10})
	check(r.rank == 1 and r.first, "the first result is #1")
	r = p.add(282, "engine2", 6, "live", {"a": W2, "b": W1, "score": 6000, "at": 11})
	check(r.rank == 0 and not r.first and r.best == 7000, "a lesser run of the same pair (either order) changes nothing")
	r = p.add(282, "engine2", 6, "live", {"a": W3, "b": W4, "score": 7500, "at": 12})
	check(r.rank == 1 and r.first, "another pair passes: a new #1")
	r = p.add(282, "engine2", 6, "live", {"a": W1, "b": W2, "score": 7200, "at": 13})
	check(r.rank == 2 and not r.first and r.best == 7000, "the pair's better run moves it, one row still")
	var b := p.board(282, "engine2", 6)
	eq(b.live.size(), 2)
	eq([b.live[0].a, b.live[0].score, b.live[1].score], [W3, 7500, 7200])
	eq(b.ghost, [], "the ghost table is its own")
	r = p.add(282, "engine2", 6, "live", {"a": W3, "b": W4, "score": 7600, "at": 14})
	check(r.first, "the leaders bettering themselves: still news")
	check(p.add(282, "engine2", 6, "live", {"a": W1, "b": W1, "score": 9999}).rank == 0, "one wallet is not a pair")
	check(p.add(-1, "engine2", 6, "live", {"a": W1, "b": W2, "score": 1}).rank == 0, "no season, no board")
	check(p.add(282, "ssang", 0, "live", {"a": W1, "b": W2, "score": 1}).rank == 0, "not a game for two together")
	eq(p.board(282, "engine2", 3).live, [], "another engine's board")
	eq(p.board(283, "engine2", 6).live, [], "another season's")


func test_ghost_table_and_top() -> void:
	var p := PairRecords.new()
	p.add(282, "moniac2", 0, "ghost", {"a": W1, "b": W2, "score": 6000, "ghost_of": 0, "at": 1})
	eq(p.board(282, "moniac2", 0).ghost[0].ghost_of, 0, "which role a ghost played")
	eq(p.board(282, "moniac2", 0).live, [])
	for i in 14:
		p.add(282, "moniac2", 0, "live", {"a": "0x%040x" % (100 + i), "b": W4, "score": 100 * i, "at": i})
	var live: Array = p.board(282, "moniac2", 0).live
	eq(live.size(), PairRecords.TOP, "the top ten")
	eq(live[0].score, 1300)
	eq(p.board(282, "moniac2", 0, 3).live.size(), 3)
	for s in range(283, 283 + PairRecords.KEEP_SEASONS):
		p.add(s, "moniac2", 0, "live", {"a": W1, "b": W2, "score": 1})
	check(not p.seasons.has("282"), "old seasons go")


func test_kept_and_cleaned() -> void:
	var p := PairRecords.new()
	p.add(282, "dance2", 7, "live", {"a": W1, "b": W2, "score": 33000, "stars": 2, "at": 5})
	p.add(282, "dance2", 7, "ghost", {"a": W3, "b": W1, "score": 30000, "ghost_of": 1, "at": 6})
	var q := PairRecords.new()
	q.from_json(p.to_json())
	eq(q.board(282, "dance2", 7), p.board(282, "dance2", 7), "kept across a restart")
	var ans := p.board(282, "dance2", 7)
	ans["ghost"].append({"a": "Ann", "b": W2, "score": 1})
	var c := PairRecords.clean_answer(ans)
	eq(c.live.size(), 1)
	eq(c.ghost.size(), 1, "a row that names no wallets is dropped")
	eq(PairRecords.clean_answer({"game": "dance2", "v": 99, "season": 1}), {})
	var names := func(w): return {W1: "Ann", W2: "Bea", W3: "Cy"}.get(w, "?")
	eq(PairRecords.row_words("dance2", c.live[0], names), "1. Ann & Bea · 33,000 points ★★☆")
	eq(PairRecords.row_words("dance2", c.ghost[0], names), "1. Cy & Ann's ghost · 30,000 points ☆☆☆")
	eq(PairRecords.standing(c, "live", W2, W1), "#1 of 1")
	eq(PairRecords.standing(c, "live", W3, W1), "")


func test_the_board_on_the_wall() -> void:
	var names := func(w): return {W1: "Ann", W2: "Bea", W3: "Cy"}.get(w, "?")
	check(PairBoard.text_of("THE MONIAC", "moniac2", {}, names).contains("reading the game server"), "reading")
	check(PairBoard.text_of("THE MONIAC", "moniac2", {"error": "offline"}, names).contains("—  offline"), "unread is a dash, with why")
	var p := PairRecords.new()
	p.add(282, "moniac2", 0, "live", {"a": W1, "b": W2, "score": 6120, "stars": 3, "at": 1})
	var t := PairBoard.text_of("THE MONIAC", "moniac2", PairRecords.clean_answer(p.board(282, "moniac2", 0)), names)
	check(t.begins_with("BEST PAIRS · SEASON 282 · THE MONIAC"), t)
	check(t.contains("TOGETHER\n  1. Ann & Bea · 61 s held ★★★"), t)
	check(t.contains("WITH A GHOST\n  none yet this season"), "an empty table says so")
