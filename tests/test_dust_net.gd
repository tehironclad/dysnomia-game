extends TestCase
## WP 26.2: the Dust Arena for two over the game server: five bits a step through the lockstep, two machines one battle,
## the parents named by player 0, finals that decide (or don't).

const A := "cheers to Sunnys Pub!"
const B := "ichidai to dorrrraaa"
const SEED := 28273875


func test_lockstep_carries_five_bits() -> void:
	var l0 := SsangLockstep.new(0)
	var l1 := SsangLockstep.new(1)
	for i in 12:
		l0.add_local(i % 32 if i % 3 else 31)
	var o := l0.outgoing(true)
	check(String(o["bits"]).contains("v"), "31 is the letter v")
	check(l1.incoming(0, int(o["from"]), String(o["bits"]), o["h"]), "taken by the other machine")
	eq(int(l1.bits[0][SsangLockstep.DELAY + 1]), 1)
	eq(int(l1.bits[0][SsangLockstep.DELAY + 3]), 31)
	check(not l1.incoming(0, 0, "0w", []), "not a digit: refused")
	l0.add_local(true)
	eq(int(l0.bits[0][-1]), 1, "Ssang's key is still 0/1")
	check(not NetSsang.clean({"match": "m", "from": 0, "bits": "01v"}).is_empty(), "the server relays it")
	check(NetSsang.clean({"match": "m", "from": 0, "bits": "0z"}).is_empty(), "and nothing else")


func _match(id: String, lag: int) -> Array:
	var runs := [DustNetRun.new(id, 0, A, B, SEED), DustNetRun.new(id, 1, A, B, SEED)]
	var wire: Array = []
	var last_at := [0, 0]
	var f := 0
	while f < 12000 and not (runs[0].finished and runs[1].finished):
		f += 1
		for i in 2:
			var r: DustNetRun = runs[i]
			var to := 1 - i
			r.tick(1.0 / 60.0, r.demo_bits, func(body):
				var b: Dictionary = body.duplicate()
				b["match"] = id
				b["by"] = i
				last_at[to] = maxi(int(last_at[to]), f + lag)
				wire.append([last_at[to], to, b]))
		var keep: Array = []
		for w in wire:
			if int(w[0]) <= f:
				(runs[int(w[1])] as DustNetRun).receive(w[2])
			else:
				keep.append(w)
		wire = keep
	return [runs[0], runs[1], f]


func test_sides_follow_the_block() -> void:
	var r0 := DustNetRun.new("d3", 0, A, B, SEED, 1)
	var r1 := DustNetRun.new("d3", 1, A, B, SEED, 1)
	eq([r0.team, r1.team], [1, 0], "player 1 cyan, player 0 magenta")


func test_two_machines_one_battle() -> void:
	var out := _match("d1", 6)
	var a: DustNetRun = out[0]
	var b: DustNetRun = out[1]
	check(a.finished and b.finished, "both ended (%d frames)" % out[2])
	eq(a.final_args, b.final_args, "the same end on both machines")
	check(int(a.final_args[2]) >= 0, "no drift")
	check(int(a.final_args[0]) in [0, 1, 2])
	eq(a.parents_digest, DustNetRun.digest_of(A, B))
	print("     dust over the wire: %d frames, %d steps, final %s" % [out[2], a.ls.step, str(a.final_args)])


func test_parents_and_finals_decide() -> void:
	var lines := [{"block": 28273567, "log_index": 4, "tx": "0xa", "text": B}, {"block": 28273875, "log_index": 2, "tx": "0xb", "text": A}]
	var args := DustNetRun.parents_args(lines[1], lines[0])
	eq(args, [73875, 2, 73567, 4])
	eq(String(DustNetRun.find_line(lines, 73875, 2).get("text", "")), A, "found by block mod 100,000 and log index")
	eq(DustNetRun.find_line(lines, 73875, 3), {}, "not read here: none")
	var rec := {"id": "d2", "game": "dust", "players": ["0x" + "1".repeat(40), "0x" + "2".repeat(40)], "names": ["a", "b"],
		"stake": "", "room": "0x" + "3".repeat(40), "door": "void", "created": 1000, "log": []}
	var nm := NetMatch.new(rec)
	check(not nm.apply({"seq": 1, "by": 1, "op": "parents", "a": args, "t": 1500})["ok"], "player 0 names the parents")
	check(nm.hash_anchor({"by": 0, "op": "parents", "t": 1500}) >= 0, "the parents wait for a block")
	check(not nm.apply({"seq": 2, "by": 0, "op": "parents", "a": args, "t": 1500})["ok"], "no block: not yet")
	check(nm.apply({"seq": 3, "by": 0, "op": "parents", "a": args, "t": 1500}, {"hash": "0x" + "ab".repeat(31) + "a7", "number": 28280000})["ok"])
	eq([nm.m["parents"], nm.m["cyan"], nm.m["sides_block"]], [args, 1, 28280000], "an odd last digit: player 1 plays cyan")
	nm.apply({"seq": 4, "by": 0, "op": "final", "a": [1, 900, 1234, 55], "t": 2000})
	check(not nm.over(), "one machine's end decides nothing")
	nm.apply({"seq": 5, "by": 1, "op": "final", "a": [1, 900, 1234, 55], "t": 2100})
	eq(nm.winner_index(), 1, "the final names the winning player")
	check((nm.m["events"] as Array).any(func(x): return String(x) == "cyan survived"), "player 1 played cyan: %s" % str(nm.m["events"]))
	var nm2 := NetMatch.new(rec)
	nm2.apply({"seq": 1, "by": 0, "op": "final", "a": [0, 900, 1234, 55], "t": 2000})
	nm2.apply({"seq": 2, "by": 1, "op": "final", "a": [0, 900, 1234, 56], "t": 2000})
	eq([nm2.winner_index(), nm2.m.get("no_result", false)], [2, true], "other parents read: no result")
	var nm3 := NetMatch.new(rec)
	nm3.apply({"seq": 1, "by": 0, "op": "final", "a": [2, 5400, 77, 55], "t": 2000})
	nm3.apply({"seq": 2, "by": 1, "op": "final", "a": [2, 5400, 77, 55], "t": 2000})
	eq([nm3.over(), nm3.m["push"]], [true, true], "a draw at the bell")
	var book := InviteBook.new()
	check(bool(book.create("i1", rec["players"][0], "a", rec["players"][1], "b", "dust", "", rec["room"], "void", 0)["ok"]), "invited to the Void")
	check(not bool(book.create("i2", rec["players"][0], "a", rec["players"][1], "b", "dust", "5", rec["room"], "void", 0)["ok"]), "no stake")
