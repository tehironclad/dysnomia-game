extends TestCase
## WP 27.1: ghost partners. A finished run's half, kept, plays again against a live player from the same seed; the
## server's replay of the two halves ends where the player's machine ended.

const W1 := "0x1111111111111111111111111111111111111111"
const W2 := "0x2222222222222222222222222222222222222222"
const W3 := "0x3333333333333333333333333333333333333333"


## A run for two on two wired machines (the demo's hands on both), as the live game plays it.
func _pair(game: String, id: String, v: int) -> Array:
	var runs := [GhostBook.make_run(game, id, 0, v), GhostBook.make_run(game, id, 1, v)]
	var f := 0
	while f < 12000 and not (runs[0].finished and runs[1].finished):
		f += 1
		var wire: Array = []
		for i in 2:
			var r = runs[i]
			r.tick(1.0 / 60.0, r.demo_code, func(body):
				var b: Dictionary = body.duplicate()
				b["match"] = id
				b["by"] = i
				wire.append([1 - i, b]))
		for w in wire:
			runs[int(w[0])].receive(w[1])
	return runs


func test_keys_round_trip() -> void:
	var bits := PackedByteArray()
	bits.resize(SsangLockstep.DELAY)
	bits.fill(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 3000:
		bits.append(0 if rng.randf() < 0.9 else rng.randi_range(1, 31))
	for i in 700:
		bits.append(0)
	var s := GhostBook.encode(bits)
	eq(GhostBook.decode(s), bits, "decoded as it was")
	check(s.length() < bits.size() / 3, "run-length coded: %d characters for %d steps" % [s.length(), bits.size()])
	eq(GhostBook.encode(PackedByteArray([0, 0, 0, 3, 0])), "0D30", "a run of 3 = D; runs of one carry no count")
	eq(GhostBook.decode("0I"), PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]), "eight steps of no key")


func test_keys_refused() -> void:
	eq(GhostBook.decode("").size(), 0, "empty")
	eq(GhostBook.decode("0Ix").size(), 0, "a character no key is")
	eq(GhostBook.decode("0B").size(), 0, "a count of one is never written")
	eq(GhostBook.decode("0E1").size(), 0, "too short")
	eq(GhostBook.decode("1I").size(), 0, "a key in the first DELAY steps: nobody could have pressed it")
	eq(GhostBook.decode("0AAAB").size(), 0, "a count of four capitals")
	eq(GhostBook.decode("0" + GhostBook._caps(GhostBook.MAX_STEPS + 1)).size(), 0, "longer than any run")


func test_replay_is_the_run() -> void:
	for spec in [["engine2", 3], ["moniac2", 0], ["dance2", 7]]:
		var game: String = spec[0]
		var runs := _pair(game, "n0ghost1", int(spec[1]))
		check(runs[0].finished and runs[1].finished, game + ": both machines ended")
		eq(runs[0].final_args, runs[1].final_args, game + ": the same end on both")
		var k0 := GhostBook.my_half(runs[0])
		var k1 := GhostBook.my_half(runs[1])
		var r := GhostBook.replay(game, "n0ghost1", int(spec[1]), GhostBook.decode(GhostBook.encode(k0)), GhostBook.decode(GhostBook.encode(k1)))
		eq(r, runs[0].final_args, game + ": the server's replay of the two halves ends where the machines did")
		var other := GhostBook.replay(game, "n0ghost2", int(spec[1]), k0, k1)
		check(other != runs[0].final_args, game + ": another seed is another run")
		print("     %s: %d steps, final %s, halves %d + %d characters" % [game, runs[0].ls.step, str(r), GhostBook.encode(k0).length(), GhostBook.encode(k1).length()])
	eq(GhostBook.replay("engine2", "x", 99, PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0]), PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])), [], "no such engine")
	eq(GhostBook.replay("ssang", "x", 0, PackedByteArray(), PackedByteArray()), [], "not a game for ghosts")


func test_play_with_a_ghost() -> void:
	var runs := _pair("moniac2", "n0ghost3", 0)
	var g := {"id": "g1", "game": "moniac2", "v": 0, "role": 0, "seed": "n0ghost3", "w": W1, "n": "Ann",
		"keys": GhostBook.encode(GhostBook.my_half(runs[0])), "score": int(runs[0].final_args[0]), "stars": 1, "at": 1000}
	var mine = GhostBook.ghost_run(g)
	check(mine != null and mine.me == 1, "you play the other role")
	var f := 0
	while not mine.finished and f < 12000:
		f += 1
		mine.tick(1.0 / 60.0, func(): return 0 if f % 90 < 45 else mine.demo_code(), func(_b): pass)
	check(mine.finished, "the run ends with no partner online: the ghost never makes it wait (%d frames)" % f)
	var server := GhostBook.replay("moniac2", "n0ghost3", 0, GhostBook.decode(g.keys), GhostBook.decode(GhostBook.encode(GhostBook.my_half(mine))))
	eq(server, mine.final_args, "the server's replay agrees with the machine")
	# A ghost whose run stopped early: the rest of its half is no key.
	var short := GhostBook.my_half(runs[0]).slice(0, 400)
	var g2 := g.duplicate()
	g2["keys"] = GhostBook.encode(short)
	var m2 = GhostBook.ghost_run(g2)
	var f2 := 0
	while not m2.finished and f2 < 12000:
		f2 += 1
		m2.tick(1.0 / 60.0, m2.demo_code, func(_b): pass)
	check(m2.finished, "a short ghost: the run goes on without its keys")
	eq(GhostBook.replay("moniac2", "n0ghost3", 0, short, GhostBook.my_half(m2)), m2.final_args, "padded alike")


func _ghost(id: String, w: String, score: int, at: int, role: int = 0) -> Dictionary:
	return {"id": id, "game": "engine2", "v": 2, "role": role, "seed": "s" + id, "w": w, "n": "", "keys": "0I1",
		"score": score, "stars": 0, "at": at, "src": "pair"}


func test_book_keeps_the_best_and_the_newest() -> void:
	var b := GhostBook.new()
	var r := b.add(_ghost("a", W1, 100, 1))
	check(r.kept and r.rank == 1, "the first is the best")
	b.add(_ghost("b", W1, 900, 2))
	eq(b.add(_ghost("c", W2, 500, 3)).rank, 2, "ranked among the best, one a wallet")
	for i in 10:
		b.add(_ghost("x%d" % i, "0x%040x" % (100 + i), 10 + i, 100 + i))
	var ids := b.ghosts.keys()
	check(ids.has("b") and ids.has("c"), "the best stay")
	check(not ids.has("a"), "a wallet's lesser half goes once it is neither best nor new")
	check(ids.has("x9") and ids.has("x5"), "the newest stay")
	eq(ids.size(), 7, "the bucket holds its best (5, one a wallet: b c x9 x8 x7) and its newest (5: x9…x5), shared")
	b.add(_ghost("r", W3, 50, 200, 1))
	var rows := b.rows("engine2", 2)
	eq(rows.filter(func(x): return x.role == 0).size(), GhostBook.LIST_BEST + GhostBook.LIST_RECENT, "offered: 3 best + 2 newest a role")
	eq(rows.filter(func(x): return x.role == 1).size(), 1)
	check(not rows[0].has("keys"), "rows go without their keys")
	eq(rows[0].id, "b", "the best first")
	eq(b.rows("engine2", 3).size(), 0, "another engine's halves are its own")
	b.played("b")
	eq(int(b.get_ghost("b").plays), 1)
	var c := GhostBook.new()
	c.from_json(b.to_json())
	eq(c.ghosts.size(), b.ghosts.size(), "kept across a restart")
	eq(c.get_ghost("b").score, 900)
	check(not b.add(_ghost("b", W1, 1, 999)).kept, "an id is kept once")


func test_clean_ghost() -> void:
	var g := _ghost("ok", W1, 5, 1)
	check(not GhostBook.clean_ghost(g).is_empty())
	for bad in [["game", "ssang"], ["v", 9], ["role", 2], ["seed", ""], ["seed", "x".repeat(17)], ["w", "Ann"], ["keys", "1I"]]:
		var b2 := g.duplicate()
		b2[bad[0]] = bad[1]
		eq(GhostBook.clean_ghost(b2), {}, "refused: %s = %s" % [bad[0], str(bad[1])])
	eq(GhostBook.clean_ghost("x"), {})
	eq(GhostBook.clean_ghost(g).src, "pair")
	check(GhostBook.variant_ok("dance2", 21) and not GhostBook.variant_ok("dance2", 22))
	eq(GhostBook.dance_variant(null), 5, "an unread EDO step dances as BearDance's 5")


func test_messages() -> void:
	var m := NetGhost.run_msg("g1", "0I1C", [1, 2, 3, 0])
	check(NetProto.size_ok(m), "a run fits its message")
	var p := NetGhost.parse_run(NetProto.json_body(m))
	eq(p.id, "g1")
	eq(p.final, [1, 2, 3, 0])
	eq(NetGhost.parse_run({"id": "g1", "keys": "1I", "final": [1, 2, 3, 0]}), {}, "not a half")
	eq(NetGhost.parse_run({"id": "g1", "keys": "0I", "final": [1, 2]}), {}, "not an end")
	eq(NetGhost.parse_list({"game": "engine2", "v": 99}), {})
	eq(NetGhost.parse_list({"game": "moniac2", "v": 0}), {"game": "moniac2", "v": 0})
	var big := PackedByteArray([NetGhost.C_GHOST_RUN])
	big.resize(GhostBook.KEYS_MAX + 300)
	check(not NetProto.size_ok(big), "too big")
	var l := NetGhost.clean_list({"game": "engine2", "v": 2, "rows": [_ghost("a", W1, 5, 1), _ghost("b", W1, 5, 1).merged({"v": 3}, true)]})
	eq(l.rows.size(), 1, "rows of another variant dropped")
	check(not l.rows[0].has("keys"))
	var g := _ghost("a", W1, 5200, 0, 0)
	eq(NetGhost.offer_words(g, "Ann", 3 * 3600 * 1000), "Stoke with Ann's ghost · 5,200 mJ ☆☆☆ · 3 h ago")
	eq(GhostBook.score_words("moniac2", 6120), "61 s held")


func test_the_variant_move() -> void:
	check(InviteBook.ops_for("engine2").has("variant") and InviteBook.ops_for("dance2").has("variant"), "a move the server takes")
	var rec := {"id": "e1", "game": "engine2", "players": [W1, W2], "names": ["a", "b"], "stake": "", "room": W3, "door": "",
		"created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	check(nm.apply({"seq": 1, "by": 0, "op": "variant", "a": [6], "t": 1100}).ok)
	check(not nm.apply({"seq": 2, "by": 0, "op": "variant", "a": [2], "t": 1200}).ok, "once a player")
	nm.apply({"seq": 3, "by": 1, "op": "variant", "a": [6], "t": 1300})
	eq(nm.m["variants"], [6, 6])
	nm.apply({"seq": 4, "by": 0, "op": "final", "a": [7000, 3600, 5, 3], "t": 2000})
	nm.apply({"seq": 5, "by": 1, "op": "final", "a": [7000, 3600, 5, 3], "t": 2100})
	check(nm.over() and nm.m["push"] and not nm.m.get("no_result", false), "the run's end is as before")
