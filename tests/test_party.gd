extends TestCase
## Parties (WP 13.10, her "3-Kid Coop"): up to three signed-in players who arrive in a QING together share one, formed by
## the server; a "Join me" accepted joins the inviter's; the QING's places keep it; leaving or another QING ends it.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const A := "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
const C := "0xcccccccccccccccccccccccccccccccccccccccc"
const D := "0xdddddddddddddddddddddddddddddddddddddddd"


func _members(bk: NetParty, w: String) -> Array:
	var pid: String = bk.of.get(w, "")
	return [] if pid == "" else (bk.parties[pid]["members"] as Array)


func test_arrivals_together_form_a_party_of_three() -> void:
	var bk := NetParty.new()
	bk.join(A, "maria", Q, 0.0)
	eq(bk.notice(bk.of[A])[1]["party"]["members"], [], "alone is no party")
	bk.join(B, "bea", Q, 30.0)
	bk.join(C, "cy", Q + "/arcade", 60.0)
	eq(_members(bk, A), [A, B, C], "three arrived within the window, one into a place of the QING")
	bk.join(D, "dee", Q, 61.0)
	check(bk.of[D] != bk.of[A], "a fourth starts another")
	eq(_members(bk, D), [D])


func test_the_window_closes() -> void:
	var bk := NetParty.new()
	bk.join(A, "a", Q, 0.0)
	bk.join(B, "b", Q, NetParty.WINDOW_S + 1.0)
	check(bk.of[A] != bk.of[B], "too late to be together")
	bk.join(C, "c", Q2, 1.0)
	check(bk.of[C] != bk.of[A], "another QING is another party")


func test_join_me_joins_the_inviter() -> void:
	var bk := NetParty.new()
	bk.join(A, "a", Q, 0.0)
	bk.expect_join(B, A, 500.0)
	bk.join(B, "b", Q, 600.0)
	eq(_members(bk, A), [A, B], "the window is long closed, but B was invited")
	bk.expect_join(C, A, 700.0)
	bk.join(C, "c", Q, 700.0 + NetParty.EXPECT_S + 1.0)
	eq(_members(bk, A), [A, B], "an old invitation lapses")


func test_places_keep_the_party_and_leaving_ends_it() -> void:
	var bk := NetParty.new()
	bk.join(A, "a", Q, 0.0)
	bk.join(B, "b", Q, 1.0)
	var pid: String = bk.of[A]
	eq(bk.join(A, "a", Q + "/hall", 200.0), [], "walking into the hall changes nothing")
	eq(bk.of[A], pid)
	var changed := bk.join(B, "b", Q2, 210.0)
	check(changed.has(pid), "B's old party is told")
	check(not bk.parties.has(pid), "one member left = no party")
	check(not bk.of.has(A), "A goes on alone")
	var n := bk.notice(pid, B)
	check((n[0] as Array).has(A) and (n[0] as Array).has(B), "both hear it")
	eq(n[1]["party"]["members"], [], "the notice says none")


func test_leave_from_three_keeps_two() -> void:
	var bk := NetParty.new()
	for w in [A, B, C]:
		bk.join(w, w.right(2), Q, 1.0)
	var pid: String = bk.of[A]
	eq(bk.leave(C, 5.0), [pid])
	eq(_members(bk, A), [A, B])
	var n := bk.notice(pid, C)
	eq((n[1]["party"]["members"] as Array).size(), 2)
	check((n[0] as Array).has(C), "the one who left is told they are out")


func test_clean_keeps_only_real_parties() -> void:
	eq(NetParty.clean({}), {})
	eq(NetParty.clean({"party": {"id": "p1", "qing": Q, "members": [{"w": A, "n": "a"}]}}), {}, "one is none")
	eq(NetParty.clean({"party": {"id": "p1", "qing": "nope", "members": [{"w": A}, {"w": B}]}}), {}, "a QING is an address")
	var c := NetParty.clean({"party": {"id": "p1", "qing": Q, "members": [{"w": A, "n": "a"}, {"w": A}, {"w": "x"}, {"w": B, "n": "b"},
			{"w": C}, {"w": D}]}})
	eq((c["members"] as Array).map(func(m): return m["w"]), [A, B, C], "no doubles, no junk, at most three")


func test_words() -> void:
	var pt := {"id": "p1", "qing": Q, "members": [{"w": A, "n": "maria"}, {"w": B, "n": "s⊕vereign"}]}
	check(NetParty.row(pt, A).begins_with("🐻 PARTY · s⊕vereign"), "the others, names as written")
	eq(NetParty.row({}, A), "")
	eq(NetParty.change_text({}, pt, A), "s⊕vereign arrived with you · a party of 2")
	eq(NetParty.change_text(pt, {}, A), "your party ended: you go on alone")
	var three := {"id": "p1", "qing": Q, "members": pt["members"] + [{"w": C, "n": ""}]}
	check(NetParty.change_text(pt, three, A).contains("arrived with you · a party of 3"), "a short wallet for no name")
	eq(NetParty.change_text(pt, pt, A), "", "nothing new")
	eq(NetParty.change_text({}, {}, A), "")


func test_leave_message_fits() -> void:
	check(NetParty.size_ok(NetParty.leave_msg()))
	check(NetProto.size_ok(NetParty.leave_msg()), "the server's gate lets it through")
