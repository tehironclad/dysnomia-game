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


## The muster (WP 14.5): one mark per party, on the board, from a member; coordination only.
func test_the_party_mark() -> void:
	var bk := NetParty.new()
	bk.join(A, "maria", Q, 0.0)
	eq(bk.mark(A, {"di": 1, "dj": -2}, 1.0), [], "alone: no party, no mark")
	bk.join(B, "bea", Q, 10.0)
	var pid: String = bk.of[A]
	eq(bk.mark(A, NetParty.mark_of({"di": 1.0, "dj": -2.0}), 11.0), [pid], "a member marks a cell")
	eq(bk.mark(B, NetParty.mark_of({"di": 1, "dj": -2}), 12.0), [], "the same cell again changes nothing")
	var body: Dictionary = bk.notice(pid)[1]
	eq(body["party"]["mark"], {"di": 1, "dj": -2, "by": A}, "every member is told the mark")
	var pt := NetParty.clean(body)
	eq(pt["mark"], {"di": 1, "dj": -2, "by": A}, "the client keeps it")
	eq(NetParty.mark_of({"di": NetParty.MARK_HALF + 1, "dj": 0}), {}, "off the board")
	eq(NetParty.mark_of({"di": 0.5, "dj": 0}), {}, "not a cell")
	eq(NetParty.mark_of({"di": "1", "dj": 0}), {}, "not a number")
	eq(bk.mark(C, {"di": 0, "dj": 0}, 13.0), [], "a stranger marks nothing")
	eq(bk.mark(B, NetParty.mark_of({"clear": true}), 14.0), [pid], "any member clears it")
	check(not bk.notice(pid)[1]["party"].has("mark"), "cleared")
	# A mark from someone outside the party is dropped by the client.
	var forged := {"party": {"id": "p1", "qing": Q, "members": [{"w": A, "n": "a"}, {"w": B, "n": "b"}], "mark": {"di": 0, "dj": 0, "by": D}}}
	check(not NetParty.clean(forged).has("mark"), "only a member's mark")
	check(NetParty.size_ok(NetParty.mark_msg(-4, 4)), "the mark message fits")
	check(NetParty.size_ok(NetParty.mark_msg(0, 0, true)), "the clear message fits")


func test_mark_words() -> void:
	var before := {"id": "p1", "qing": Q, "members": [{"w": A, "n": "maria"}, {"w": B, "n": "bea"}]}
	var after := before.duplicate(true)
	after["mark"] = {"di": 1, "dj": -2, "by": B}
	var t := NetParty.mark_text(before, after, A)
	check(t.begins_with("bea marked cell (+1, −2)"), t)
	check(t.contains("not a claim"), "always says what a mark is")
	eq(NetParty.mark_text(after, after, A), "", "no change, no line")
	eq(NetParty.mark_text(after, before, A), "the party's mark is cleared")
	eq(NetParty.cell_words(0, 0), "the centre")
	eq(NetParty.mark_text(before, {}, A), "", "the party ended: change_text says so")


## WP 18.6: the party's pull. Members pass on which town objects they have looked at (ids) and how many cels they have
## found (a count); what nobody in the party has looked at draws them.
func test_the_party_shares_what_it_has_looked_at() -> void:
	var bk := NetParty.new()
	bk.join(A, "maria", Q, 0.0)
	eq(bk.finds(A, NetParty.finds_of({"seen": ["heart"], "cels": 1}), 1.0), [], "alone: nobody to tell")
	bk.join(B, "bea", Q, 10.0)
	var pid: String = bk.of[A]
	eq(bk.finds(B, NetParty.finds_of({"seen": ["pylon", "heart", "pylon", "nonsense"], "cels": 2.0}), 11.0), [pid])
	eq(bk.finds(B, NetParty.finds_of({"seen": ["heart", "pylon"], "cels": 2}), 12.0), [], "the same again: nothing new")
	var body: Dictionary = bk.notice(pid)[1]
	var ms: Array = body["party"]["members"]
	eq(ms[0], {"w": A, "n": "maria", "seen": ["heart"], "cels": 1}, "a member's finds while alone are kept for later")
	eq(ms[1], {"w": B, "n": "bea", "seen": ["heart", "pylon"], "cels": 2}, "ids once, known ones only, sorted")
	var pt := NetParty.clean(body)
	eq(pt["members"][1]["seen"], ["heart", "pylon"])
	# The pull from A's side: the objects present that neither has looked at.
	var present := ["heart", "pylon", "monolith", "lamp"]
	eq(NetParty.pull(pt, A, ["lamp"], present), {"ids": ["monolith"], "told": 2, "of": 2})
	eq(NetParty.pull({}, A, [], present)["ids"], [], "no party, no pull")
	var quiet := NetParty.clean({"party": {"id": "p9", "qing": Q, "members": [{"w": A, "n": "a"}, {"w": C, "n": "c"}]}})
	eq(NetParty.pull(quiet, A, [], present), {"ids": [], "told": 1, "of": 2}, "until another member has said: no pull")
	eq(NetParty.finds_words(pt, A), ["bea has looked at 2 things here and found 2 cels"])
	# Leaving drops a member's finds; a forged count is clamped, a malformed body refused.
	bk.join(C, "cy", Q, 15.0)
	bk.leave(B, 20.0)
	check(not (bk.parties[pid].get("finds", {}) as Dictionary).has(B), "gone with them")
	check((bk.parties[pid]["finds"] as Dictionary).has(A), "the others' stay")
	eq(NetParty.finds_of({"seen": [], "cels": 99})["cels"], TownFinds.COUNT)
	eq(NetParty.finds_of({"seen": "heart"}), {})
	eq(NetParty.finds_of(null), {})
	check(NetParty.size_ok(NetParty.finds_msg(TownObjects.ids(), 12)), "every object at once fits")


func test_look_says_the_party_pull() -> void:
	var lines := RoomFacts.look({"place": "territory", "name": "x", "party": {"unseen": 3, "told": 2, "of": 3,
		"words": ["bea has looked at 2 things here and found 0 cels"]}})
	var texts: Array = lines.map(func(l): return String(l["text"]))
	check("Your party: 3 things here none of you has looked at (lit gold) (2 of 3 have said)." in texts, str(texts))
	check("bea has looked at 2 things here and found 0 cels." in texts, str(texts))
	var all := RoomFacts.look({"place": "territory", "party": {"unseen": 0, "told": 2, "of": 2, "words": []}})
	check(all.any(func(l): return String(l["text"]) == "Your party has looked at everything here."), str(all))
