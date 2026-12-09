extends TestCase
## Spectators at the tables (WP 15.5, NetWatch): anyone in the QING may watch a live game over the game server; a
## signed-in player may wait in the table's line and is offered the seat (an invite to send) when a game there ends.

const Q := "0x1111111111111111111111111111111111111111"
const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
const C := "0xcccccccccccccccccccccccccccccccccccccccc"
const D := "0xdddddddddddddddddddddddddddddddddddddddd"


func _mr(id: String, game: String = "pool", status: String = "live") -> Dictionary:
	return {"id": id, "game": game, "players": [A, B], "names": ["ann", "bo"], "room": Q, "door": "arcade",
		"created": 1000, "log": [{}, {}], "status": status}


func test_watching_one_game_at_a_time() -> void:
	var w := NetWatch.new()
	check(w.watch(7, "n1"), "a peer watches")
	check(w.watch(8, "n1"))
	eq(w.watchers_of("n1").size(), 2)
	check(w.watch(7, "n2"), "watching another game leaves the first")
	eq(w.watchers_of("n1"), [8])
	eq(w.unwatch(7), "n2")
	check(not w.watchers.has("n2"), "nobody left: forgotten")
	for i in NetWatch.MAX_WATCHERS - 1:
		w.watch(100 + i, "n1")
	check(not w.watch(999, "n1"), "a full game refuses one more")
	w.forget_match("n1")
	check(w.watching.is_empty() and w.watchers.is_empty(), "a forgotten game drops its watchers")


func test_the_line_and_the_offer() -> void:
	var w := NetWatch.new()
	eq(w.join(Q, "pool", "", "guest", 0.0)["ok"], false, "guests can't wait: an offer is an invite between wallets")
	eq(w.join(Q, "darts", C, "cy", 0.0)["ok"], false, "only real tables")
	eq(w.join(Q, "pool", A, "ann", 0.0)["pos"], 1, "a player of the game may wait too")
	eq(w.join(Q, "pool", C, "cy", 1.0)["pos"], 2)
	eq(w.join(Q, "pool", D, "dee", 2.0)["pos"], 3)
	eq(w.join(Q, "pool", C, "cy", 3.0)["pos"], 2, "joining twice keeps the place")
	var o := w.offer(_mr("n1"), 1)
	eq(o["to"], C, "the first in line who did not play it")
	eq(o["against"], [{"w": B, "n": "bo"}], "invite the winner")
	eq(o["door"], "arcade")
	eq(w.position(Q, "pool", A), 1, "a player keeps their place for the next game")
	eq(w.position(Q, "pool", D), 2, "the others move up")
	eq(w.position(Q, "pool", C), 0, "offered: out of the line")
	var push := w.offer(_mr("n2"), 2)
	eq(push["to"], D)
	eq((push["against"] as Array).size(), 2, "after a push (or a dispute) either player")
	eq(w.offer(_mr("n3"), 0), {}, "only players of the game are left: no offer")
	check(w.leave(Q, "pool", A))
	check(not w.queues.has(NetWatch.key(Q, "pool")), "an empty line is forgotten")


func test_lines_are_short_and_end_offline() -> void:
	var w := NetWatch.new()
	for i in NetWatch.MAX_QUEUE:
		w.join(Q, "cards", "0x%040x" % (i + 1), "p%d" % i, float(i))
	eq(w.join(Q, "cards", C, "cy", 9.0)["ok"], false, "a full line")
	w.join(Q, "pool", "0x%040x" % 1, "p0", 0.0)
	eq(w.leave_all("0x%040x" % 1).size(), 2, "offline: out of every line")
	eq(w.queue_notice(Q, "cards", "0x%040x" % 2)["queue"]["you"], 1, "and the next is told their place")


func test_tables_and_the_clients_cleaning() -> void:
	var w := NetWatch.new()
	w.watch(5, "n1")
	w.join(Q, "pool", C, "cy", 0.0)
	var t := w.tables({"n1": _mr("n1"), "n2": _mr("n2", "cards", "over"), "n3": _mr("n3").merged({"room": "0x" + "2".repeat(40)}, true)}, Q)
	var rows: Array = t["tables"]["rows"]
	eq(rows.size(), 1, "live games at this QING only")
	eq(rows[0]["watchers"], 1)
	eq(rows[0]["next"], ["cy"])
	var c := NetWatch.clean({"tables": {"room": Q, "rows": [rows[0], {"id": "x", "game": "darts"}]},
		"queue": {"room": Q, "game": "pool", "names": ["cy"], "you": 99},
		"offer": {"room": Q, "game": "cards", "door": "elsewhere", "against": [{"w": "nope"}, {"w": B, "n": "bo"}], "match": "n2"}})
	eq((c["tables"]["rows"] as Array).size(), 1, "an unknown game is dropped")
	eq(c["queue"]["you"], NetWatch.MAX_QUEUE, "a place is clamped")
	eq(c["offer"]["door"], "arcade", "the door is the game's own, never the server's word")
	eq(c["offer"]["against"], [{"w": B, "n": "bo"}], "only real wallets to invite")
	eq(NetWatch.clean_request({"op": "queue", "room": Q, "game": "pool"}), {"op": "queue", "room": Q, "game": "pool"})
	eq(NetWatch.clean_request({"op": "watch"}), {}, "a watch names its game")
	eq(NetWatch.clean_request({"op": "steal"}), {})
	eq([NetWatch.place_text(1), NetWatch.place_text(2), NetWatch.place_text(3), NetWatch.place_text(11), NetWatch.place_text(22)],
		["1st", "2nd", "3rd", "11th", "22nd"])
	eq(NetWatch.watch_words(rows[0], ["0xaaaa…aaaa", "bo · 0xbbbb…bbbb"]), "watch #n1 · 0xaaaa…aaaa vs bo · 0xbbbb…bbbb · 1 watching · 1 next",
		"the names the game shows (the chain's), never the server's")


func test_a_bars_duel_is_watched_like_the_others() -> void:
	# WP 18.2: the Bars Duel across the table is a NetMatch too: listed, watched, and its table has a line.
	var w := NetWatch.new()
	var t := w.tables({"b1": _mr("b1", "bars"), "p1": _mr("p1", "pool")}, Q)
	var rows: Array = t["tables"]["rows"]
	eq(rows.map(func(r): return String(r["game"])).has("bars"), true, "a live Bars Duel is listed with the tables")
	var c := NetWatch.clean({"tables": {"room": Q, "rows": rows}})
	eq((c["tables"]["rows"] as Array).size(), 2, "the client keeps it")
	eq(w.watch(7, "b1"), true, "watched")
	eq(w.join(Q, "bars", C, "cy", 0.0)["ok"], true, "a line for the card table's Bars Duel")
	var o := w.offer(_mr("b1", "bars", "over"), 0)
	eq(String(o.get("to", "")), C, "when it ends, the first in line is offered the seat")
	eq(String(o.get("game", "")), "bars")
	var row: Dictionary = rows[0] if String(rows[0]["game"]) == "bars" else rows[1]
	check(NetWatch.watch_words(row, ["ann", "bo"]).begins_with("watch the Bars Duel #b1 · ann vs bo"), NetWatch.watch_words(row, ["ann", "bo"]))
