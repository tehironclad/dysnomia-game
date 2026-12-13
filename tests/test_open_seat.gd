extends TestCase
## WP 27.3: the open seat. The line at a table with no live game pairs its first two; everyone in the QING hears who waits.

const R := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const R2 := "0x2b78000000000000000000000000000000000000"
const W1 := "0x1111111111111111111111111111111111111111"
const W2 := "0x2222222222222222222222222222222222222222"
const W3 := "0x3333333333333333333333333333333333333333"


func test_a_free_table_pairs_the_first_two() -> void:
	var nw := NetWatch.new()
	nw.join(R, "engine2", W1, "Ann", 10.0)
	eq(nw.pair_free(R, "engine2"), {}, "one alone waits")
	nw.join(R, "engine2", W2, "Bea", 20.0)
	nw.join(R, "engine2", W3, "Cy", 30.0)
	var p := nw.pair_free(R, "engine2")
	eq(p, {"first": {"w": W1, "n": "Ann"}, "second": {"w": W2, "n": "Bea"}}, "the first two, in order")
	eq(nw.position(R, "engine2", W3), 1, "the third waits on, first now")
	eq(nw.position(R, "engine2", W1), 0, "the paired leave the line")


func test_free_and_open_rows() -> void:
	var nw := NetWatch.new()
	var matches := {"m1": {"id": "m1", "room": R, "game": "pool", "status": "live", "players": [W2, W3]}}
	check(not NetWatch.table_free(matches, R, "pool"), "a live game: the table is taken")
	check(NetWatch.table_free(matches, R, "cards"), "another table")
	check(NetWatch.table_free({"m1": {"room": R, "game": "pool", "status": "over"}}, R, "pool"), "a game over leaves it free")
	nw.join(R, "pool", W1, "Ann", 0.0)
	nw.join(R, "dance2", W1, "Ann", 100.0)
	nw.join(R2, "moniac2", W2, "Bea", 0.0)
	var rows := nw.open_rows(matches, R, 160.0)
	eq(rows, [{"game": "dance2", "w": W1, "n": "Ann", "age_s": 60}], "waiting at a busy table is the next line, not an open seat")
	eq(nw.open_rows(matches, R2, 160.0).size(), 1, "each QING its own")
	eq(nw.leave_other_rooms(W1, R2).size(), 2, "into another QING: out of every line here")
	eq(nw.open_rows(matches, R, 160.0), [])


func test_messages_and_words() -> void:
	var c := NetWatch.clean({"open": {"room": R, "rows": [{"game": "pool", "w": W1, "n": "Ann", "age_s": 130}, {"game": "x", "w": W2}]},
		"paired": {"room": R, "game": "engine2", "with": {"w": W2, "n": "Bea"}, "invite": "abcd", "role": "from"}})
	eq(c.open.rows.size(), 1, "an unknown game is dropped")
	eq(c.paired, {"room": R, "game": "engine2", "with": {"w": W2, "n": "Bea"}, "invite": "abcd", "role": "from"})
	eq(NetWatch.clean({"paired": {"room": R, "game": "pool", "with": {"w": "Bea"}, "role": "from"}}).has("paired"), false, "no wallet, no pairing")
	eq(NetWatch.open_words(c.open.rows[0], "Ann"), "Ann waits for a partner at pool · 2 min")
	eq(NetWatch.game_of_word("Engine"), "engine2")
	eq(NetWatch.game_of_word("21"), "cards")
	eq(NetWatch.game_of_word("golf"), "", "not a game for two")
	check(NetWatch.FEATURES.has("open_seat"))


func test_the_mark_at_the_place() -> void:
	var name := func(w): return {W1: "Ann", W2: "Bea"}.get(w, "?")
	eq(OpenSeatMark.line_of([], W1, name), "", "nobody waits: no mark")
	eq(OpenSeatMark.line_of([{"w": W1}], W1, name), "You wait for a partner here\nUse: stop waiting")
	eq(OpenSeatMark.line_of([{"w": W2}, {"w": W1}], W1, name), "Bea waits for a partner (+1)\nUse: join them")
