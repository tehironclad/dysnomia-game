extends TestCase
## WP 23.4: Ssang over the game server. Two machines in lockstep (SsangLockstep, SsangNetRun), the keys relayed
## (NetSsang), the end posted as "final" moves (NetMatch), score-only invites (InviteBook).


func test_lockstep_waits_for_both() -> void:
	var a := SsangLockstep.new(0)
	check(a.ready(), "the first DELAY steps are no key for both")
	for i in SsangLockstep.DELAY:
		a.advanced(0)
	check(not a.ready(), "then the other's keys are needed")
	var ahead := 0
	while a.want_local():
		a.add_local(ahead == 0)
		ahead += 1
	eq(ahead, SsangLockstep.DELAY, "mine are read DELAY ahead, no further")
	check(a.incoming(1, SsangLockstep.DELAY, "1"), "the other's key for the step")
	check(a.ready())
	eq(a.pair(), [1, 1])
	eq(a.input_for(0), ArcadeGame.IN_RIGHT | ArcadeGame.IN_LEFT, "pilot jets, keeper opens")
	check(not a.incoming(1, 100, "1"), "a gap is refused")
	check(not a.incoming(1, 9, "w"), "junk is refused (a key is 0…31: one of SsangLockstep.DIGITS)")
	check(not a.incoming(0, 0, "0"), "my own keys don't come from outside")
	check(a.incoming(1, 8, "10"), "an overlap only adds what is new")
	eq(a.bits[1].size(), 10)


func test_lockstep_batches_and_roles() -> void:
	var a := SsangLockstep.new(1)
	eq(a.outgoing(), {}, "nothing yet")
	a.add_local(true)
	a.add_local(false)
	eq(a.outgoing(), {}, "fewer than a batch wait")
	var f := a.outgoing(true)
	eq([f["from"], f["bits"]], [SsangLockstep.DELAY, "10"], "flushed: from the first unsent step")
	a.incoming(0, SsangLockstep.DELAY, "0")
	for i in SsangLockstep.DELAY:
		a.advanced(0)
	eq(a.input_for(0), ArcadeGame.IN_LEFT, "leg 1: player 2 keeps")
	eq(a.input_for(1), ArcadeGame.IN_RIGHT, "leg 2: player 2 pilots")


func test_lockstep_drift() -> void:
	var a := SsangLockstep.new(0)
	for i in SsangLockstep.CHECK - 1:
		a.advanced(0)
	a.incoming(1, SsangLockstep.DELAY, "", [[SsangLockstep.CHECK, 77]])
	eq(a.drift, -1, "one number alone decides nothing")
	a.advanced(76)
	eq(a.drift, SsangLockstep.CHECK, "two numbers for one step differ: drifted")
	check(not a.ready(), "a drifted game stops")
	var b := SsangLockstep.new(0)
	for i in SsangLockstep.CHECK:
		b.advanced(5)
	b.incoming(1, SsangLockstep.DELAY, "", [[SsangLockstep.CHECK, 5]])
	eq(b.drift, -1, "equal numbers: in step")


## Two machines, a relay with a delay of `lag` frames (and jitter), each machine's demo player at its key.
func _match(id: String, lag: int, frames: int = 30000) -> Array:
	var runs := [SsangNetRun.new(id, 0), SsangNetRun.new(id, 1)]
	var wire: Array = []  # [deliver_at, to, body]
	var last_at := [0, 0]  # the relay keeps each direction's order (one TCP stream each way)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var f := 0
	while f < frames and not (runs[0].finished and runs[1].finished):
		f += 1
		for i in 2:
			var r: SsangNetRun = runs[i]
			var to := 1 - i
			r.tick(1.0 / 60.0, r.demo_key, func(body):
				var b: Dictionary = body.duplicate()
				b["match"] = id
				b["by"] = i
				last_at[to] = maxi(int(last_at[to]), f + lag + rng.randi_range(0, 2))
				wire.append([last_at[to], to, b]))
		var keep: Array = []
		var due: Array = []
		for w in wire:
			(due if int(w[0]) <= f else keep).append(w)
		wire = keep
		for w in due:
			check((runs[int(w[1])] as SsangNetRun).receive(w[2]), "the relay keeps order")
	return [runs[0], runs[1], f]


func test_two_machines_agree() -> void:
	var out := _match("m1", 5)
	var a: SsangNetRun = out[0]
	var b: SsangNetRun = out[1]
	check(a.finished and b.finished, "both games ended (%d frames)" % out[2])
	eq(a.final_args, b.final_args, "both machines end the same: points, steps, keys")
	check(int(a.final_args[3]) >= 0, "no drift")
	eq(a.game.match_.pts, b.game.match_.pts)
	check(a.game.match_.log.size() > 0, "catches were made over the wire")
	print("     over the wire: %d frames, %d steps, %d catches, pts %s, final %s" % [out[2], a.ls.step, a.game.match_.log.size(),
		str(a.game.match_.pts), str(a.final_args)])
	var c := _match("m1", 12)
	eq(int(c[0].final_args[3]) >= 0 and c[0].final_args == c[1].final_args, true, "a slower wire: still the same end")
	for r in out.slice(0, 2) + c.slice(0, 2):
		(r as SsangNetRun).game.free()


func test_finals_decide() -> void:
	var rec := {"id": "s1", "game": "ssang", "players": ["0x" + "1".repeat(40), "0x" + "2".repeat(40)], "names": ["a", "b"],
		"stake": "", "room": "0x" + "3".repeat(40), "door": "arcade", "created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	eq(nm.m["status"], "playing", "no stake: playing at once")
	check(nm.apply({"seq": 1, "by": 0, "op": "final", "a": [900, 840, 7000, 1234], "t": 2000})["ok"])
	check(not nm.over(), "one machine's end decides nothing")
	check(not nm.apply({"seq": 2, "by": 0, "op": "final", "a": [1, 2, 3, 4], "t": 2100})["ok"], "one final each")
	nm.apply({"seq": 3, "by": 1, "op": "final", "a": [900, 840, 7000, 1234], "t": 2200})
	check(nm.over())
	eq(nm.winner_index(), 0, "the points decide")
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "final", "a": [900, 840, 7000, 1234], "t": 2000})
	nm2.apply({"seq": 2, "by": 1, "op": "final", "a": [840, 900, 7000, 1234], "t": 2000})
	eq([nm2.winner_index(), nm2.m.get("no_result", false)], [2, true], "the machines disagree: no result")
	var nm3 := NetMatch.new(rec)
	nm3.apply({"seq": 1, "by": 0, "op": "final", "a": [0, 0, 600, -1], "t": 2000})
	nm3.apply({"seq": 2, "by": 1, "op": "final", "a": [0, 0, 600, -1], "t": 2000})
	eq([nm3.winner_index(), nm3.m.get("no_result", false)], [2, true], "drifted apart: no result")
	var nm4 := NetMatch.new(rec)
	nm4.apply({"seq": 1, "by": 1, "op": "concede", "a": [], "t": 2000})
	eq(nm4.winner_index(), 0, "a concession ends it")
	var st := rec.duplicate()
	st["stake"] = "5"
	eq(NetMatch.new(st).m["stake_state"], "none", "a stake on a score-only game is none")


func test_invites_are_score_only() -> void:
	var book := InviteBook.new()
	var w1 := "0x" + "1".repeat(40)
	var w2 := "0x" + "2".repeat(40)
	var room := "0x" + "3".repeat(40)
	check(not bool(book.create("i1", w1, "a", w2, "b", "ssang", "5", room, "arcade", 0)["ok"]), "no stake on Ssang")
	check(bool(book.create("i2", w1, "a", w2, "b", "ssang", "", room, "arcade", 0)["ok"]), "for the score")
	check(InviteBook.ops_for("ssang").has("final"))
	check(not InviteBook.stakes_ok("ssang") and InviteBook.stakes_ok("pool"))


func test_keys_message() -> void:
	eq(NetSsang.clean({"match": "abc", "from": 8, "bits": "0110", "h": [[60, 12345]]}),
		{"match": "abc", "from": 8, "bits": "0110", "h": [[60, 12345]]})
	eq(NetSsang.clean({"match": "abc", "from": 8, "bits": "01x"}), {}, "only 0 and 1")
	eq(NetSsang.clean({"match": "abc", "from": -1, "bits": "0"}), {})
	eq(NetSsang.clean({"match": "abc", "from": 1, "bits": "0".repeat(65)}), {}, "a batch at most")
	eq(NetSsang.clean({"match": "abc", "from": 1, "bits": "0", "by": 3}), {}, "by is a player")
	var m := NetSsang.msg("abc", {"from": 8, "bits": "01", "h": []})
	check(NetProto.size_ok(m), "the codec accepts it")
	eq(m[0], NetSsang.C_SSANG)


func test_alone_it_waits() -> void:
	var r := SsangNetRun.new("m2", 0)
	var sent: Array = []
	for i in 120:
		r.tick(1.0 / 60.0, func(): return false, func(b): sent.append(b))
	eq(r.ls.step, SsangLockstep.DELAY, "no step without the other's keys: never guessed")
	check(r.stalled(), "and it says it waits")
	var n := 0
	for b in sent:
		n += String(b["bits"]).length()
	eq(n, SsangLockstep.DELAY, "its own keys, DELAY ahead, all sent")
	r.game.free()


## WP 23.6: a spectator who comes in at frame `join_at` gets the server's kept keys (NetSsang.keep / catch_up), then the
## live ones; its machine replays both players' keys and must end exactly where the players do.
func test_a_late_spectator_sees_the_same_match() -> void:
	var id := "m3"
	var runs := [SsangNetRun.new(id, 0), SsangNetRun.new(id, 1)]
	var watcher: SsangNetRun = null
	var store := {}
	var wire: Array = []  # [deliver_at, to (0, 1, or 2 = the watcher), body]
	var last_at := [0, 0, 0]
	var join_at := 1500
	var f := 0
	while f < 30000 and not (runs[0].finished and runs[1].finished and watcher != null and watcher.finished):
		f += 1
		for i in 2:
			var r: SsangNetRun = runs[i]
			r.tick(1.0 / 60.0, r.demo_key, func(body):
				var b: Dictionary = body.duplicate()
				b["match"] = id
				b["by"] = i
				NetSsang.keep(store, id, i, int(b["from"]), String(b["bits"]))  # the server keeps it…
				for to in [1 - i, 2]:  # …and passes it on, to the other player and (once there) to the watcher
					if to == 2 and watcher == null:
						continue
					last_at[to] = maxi(int(last_at[to]), f + 5)
					wire.append([last_at[to], to, b]))
		if f == join_at:
			watcher = SsangNetRun.new(id, -1)
			var caught := 0
			for m in NetSsang.catch_up(store, id):
				var body := NetSsang.clean(NetProto.json_body(m))
				check(watcher.receive(body), "the catch-up follows on")
				caught += String(body["bits"]).length()
			check(caught > 2 * 1000, "the watcher got both players' keys so far (%d)" % caught)
		if watcher != null:
			watcher.tick(1.0 / 60.0, func(): return false, func(_b): check(false, "a watcher sends nothing"))
		var keep: Array = []
		for w in wire:
			if int(w[0]) <= f:
				var to := int(w[1])
				check((watcher if to == 2 else runs[to] as SsangNetRun).receive(w[2]), "in order")
			else:
				keep.append(w)
		wire = keep
	check(watcher != null and watcher.finished, "the spectator saw the end (%d frames)" % f)
	eq(watcher.game.match_.pts, runs[0].game.match_.pts, "the same points as the players")
	eq(watcher.ls.step, runs[0].ls.step, "the same last step")
	eq(watcher.ls.watch_drift, -1, "its game never differed from the players'")
	check(not watcher.catching_up(), "caught up")
	for r in runs + [watcher]:
		(r as SsangNetRun).game.free()


func test_the_server_keeps_keys_in_order() -> void:
	var store := {}
	var d := SsangLockstep.DELAY
	var none := "0".repeat(d)
	NetSsang.keep(store, "x", 0, d, "0101")
	NetSsang.keep(store, "x", 0, d + 2, "0111")  # an overlap adds only what is new
	NetSsang.keep(store, "x", 0, d + 9, "1")     # a gap keeps nothing
	NetSsang.keep(store, "x", 1, d, "1")
	eq(store["x"], [none + "010111", none + "1"], "the first DELAY steps are no key, as every machine has them")
	var msgs := NetSsang.catch_up(store, "x")
	eq(msgs.size(), 2)
	eq(NetSsang.clean(NetProto.json_body(msgs[0])), {"match": "x", "from": 0, "bits": none + "010111", "h": [], "by": 0})
	eq(NetSsang.catch_up(store, "none"), [])
