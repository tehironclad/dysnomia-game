extends TestCase
## The town's post and the till (WP 20.10): Till (a QING's Withdrawal logs, the owner's Withdraw: verdict, plan, pick,
## the receipt's proof) on real chain data (tests/golden/till.json: QING 0xd11f…8457's six withdrawals, its newest
## receipt, Withdraw simulated from its owner and from the test wallet), PostBoxes (her 704 boxes) and PostWall's layout.

var fx: Dictionary


func _init() -> void:
	var f := FileAccess.open("res://tests/golden/till.json", FileAccess.READ)
	fx = JSON.parse_string(f.get_as_text())


func _sim(body_key: String) -> Dictionary:
	return Rpc.classify(HTTPRequest.RESULT_SUCCESS, 200, String(fx[body_key]).to_utf8_buffer())


func test_the_topic_is_the_sites_keccak() -> void:
	var f := FileAccess.open("res://tests/golden/selectors.json", FileAccess.READ)
	var g: Dictionary = JSON.parse_string(f.get_as_text())
	eq(Contracts.TOPIC_QING_WITHDRAWAL, String(g["topics"]["Withdrawal(uint64,uint64,address,uint256)"]))
	eq(Contracts.SELECTORS[Till.SIG], String(g["selectors"][Till.SIG]))


func test_real_withdrawals_newest_first() -> void:
	var q := String(fx["qing"])
	var rs := Till.rows(fx["logs"] + fx["logs"], q)
	eq(rs.size(), 6, "de-duplicated")
	eq(int(rs[0]["block"]), 27510545, "newest first")
	eq(String(rs[0]["token"]), Contracts.AFFECTION)
	eq(String(rs[0]["wei"]), "51520747184814851539618", "51,520.7 AFFECTION: the largest seen")
	eq(String(rs[0]["tx"]), String(fx["receipt"]["transactionHash"]))
	eq(int(rs[5]["block"]), 23890348, "the oldest: its own token")
	eq(String(rs[5]["token"]), q)
	eq(String(rs[5]["wei"]), "10000000000000000000")
	for r in rs:
		eq(String(r["soul"]), "430955136252741")
		eq(String(r["aura"]), SoulBook.aura_of(String(fx["owner"])), "the Aura is the withdrawer's wallet mod MotzkinPrime")
	eq(Till.rows(fx["logs"], "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"), [], "another QING's logs are not this one's")
	var bad: Dictionary = (fx["logs"][0] as Dictionary).duplicate()
	bad["topics"] = [Contracts.TOPIC_TRANSFER]
	eq(Till.parse(bad, q), {}, "not a Withdrawal")
	var short: Dictionary = (fx["logs"][0] as Dictionary).duplicate()
	short["data"] = String(short["data"]).left(130)
	eq(Till.parse(short, q), {}, "short data is no row")


func test_totals_and_tokens() -> void:
	var q := String(fx["qing"])
	var rs := Till.rows(fx["logs"], q)
	var t := Till.totals(rs)
	eq(t.size(), 5, "five tokens")
	var b6: Dictionary = t.filter(func(x): return x["token"] == "0xb6be11f0a788014c1f68c92f8d6ccc1abf78f2ab")[0]
	eq(String(b6["wei"]), "2590000000000000000", "2.09 + 0.5")
	eq(int(b6["count"]), 2)
	var toks := Till.tokens(q, "0x142c18fa7617393b7d33aaa1aa7a58d323112326", rs)
	eq(toks.slice(0, 4), [q, "0x142c18fa7617393b7d33aaa1aa7a58d323112326", Contracts.FORNAX, Contracts.AFFECTION], "its token, its asset, Fuel, tickets")
	eq(toks.size(), 6, "and every other token a withdrawal named, once")
	eq(Till.tokens(q, Till.ZERO, []), [q, Contracts.FORNAX, Contracts.AFFECTION], "no asset: none")


func test_the_simulate_decides() -> void:
	var own := _sim("sim_owner_body")
	var other := _sim("sim_other_body")
	eq(Till.verdict(own), {"may": true, "why": ""}, "its owner: the call returns 0x")
	var v := Till.verdict(other)
	eq(v["may"], false)
	check(String(v["why"]).contains("OwnableUnauthorizedAccount"), v["why"])
	eq(Abi.revert_of(other)["args"][0], String(fx["test_wallet"]), "the origin named in the error")
	eq(Till.verdict({})["may"], null, "not asked: null, never no")
	var down := Rpc.classify(HTTPRequest.RESULT_SUCCESS, 503, PackedByteArray())
	eq(Till.verdict(down)["may"], null, "no answer: null, never no")
	# A read: Withdraw only where may is true.
	var read := {"ok": true, "qing": fx["qing"], "block": 28264051, "meta": {Contracts.AFFECTION: {"symbol": "AFFECTION", "decimals": 18}},
		"rows": [], "holdings": [
			{"token": fx["qing"], "wei": "0", "may": null, "why": "not checked"},
			{"token": Contracts.AFFECTION, "wei": "5000000000000000000", "may": false, "why": Till.verdict(other)["why"]}]}
	eq(Till.may_tokens(read), [])
	check(Till.why_not(read, String(fx["test_wallet"])).contains("not one of its owners"), Till.why_not(read, String(fx["test_wallet"])))
	check(Till.why_not(read, "").contains("Connect a wallet"))
	read["holdings"][1]["may"] = null
	check(Till.why_not(read, String(fx["test_wallet"])).contains("—"), "unread: no Withdraw, said so")
	read["holdings"][1]["may"] = true
	eq(Till.why_not(read, String(fx["test_wallet"])), "")
	eq(Till.may_tokens(read), [{"token": Contracts.AFFECTION, "wei": "5000000000000000000", "name": "AFFECTION"}])
	check(Till.why_not({"ok": false}, "").contains("didn't read"))


func test_pick_and_plan() -> void:
	var q := String(fx["qing"])
	var read := {"ok": true, "qing": q, "block": 1, "meta": {Contracts.AFFECTION: {"symbol": "AFFECTION", "decimals": 18},
		Contracts.FORNAX: {"symbol": "Fornax", "decimals": 18}}, "rows": [], "holdings": [
		{"token": Contracts.AFFECTION, "wei": "5000000000000000000", "may": true, "why": ""}]}
	eq(Till.pick("all", read), {"ok": true, "token": Contracts.AFFECTION, "name": "AFFECTION", "text": "all"}, "the only one")
	eq(Till.pick("2.5 affection", read)["text"], "2.5")
	check(not bool(Till.pick("2 fornax", read)["ok"]), "Fornax is not one you may withdraw")
	read["holdings"].append({"token": Contracts.FORNAX, "wei": "7", "may": true, "why": ""})
	check(String(Till.pick("all", read)["error"]).begins_with("Which token?"), "two: name one")
	eq(Till.pick("all FORNAX", read)["token"], Contracts.FORNAX)
	check(not bool(Till.pick("", read)["ok"]))
	var bal := BigInt.from_decimal("5000000000000000000")
	var p := Till.plan(q, Contracts.AFFECTION, "2.5", 18, bal, "AFFECTION")
	eq(p["ok"], true)
	eq(p["args"], [Contracts.AFFECTION, "2500000000000000000"])
	eq(p["label"], "Withdraw 2.5 AFFECTION from the till")
	eq(Till.plan(q, Contracts.AFFECTION, "all", 18, bal, "AFFECTION")["wei"], "5000000000000000000")
	check(not bool(Till.plan(q, Contracts.AFFECTION, "6", 18, bal, "AFFECTION")["ok"]), "never more than the till holds")
	check(not bool(Till.plan(q, Contracts.AFFECTION, "0", 18, bal, "AFFECTION")["ok"]))
	check(not bool(Till.plan(q, Contracts.AFFECTION, "-1", 18, bal, "AFFECTION")["ok"]))
	eq(Abi.encode_call(Till.SIG, p["args"]).left(10), "0x884edad9")


func test_the_receipt_proves_it() -> void:
	var q := String(fx["qing"])
	var rc: Dictionary = fx["receipt"]
	var owner := String(fx["owner"])
	var v := Till.verify(rc, q, Contracts.AFFECTION, "51520747184814851539618", owner)
	eq(v["ok"], true, str(v))
	eq(v["soul"], "430955136252741")
	check(not bool(Till.verify(rc, q, Contracts.AFFECTION, "1", owner)["ok"]), "another amount")
	check(not bool(Till.verify(rc, q, Contracts.FORNAX, "51520747184814851539618", owner)["ok"]), "another token")
	check(String(Till.verify(rc, q, Contracts.AFFECTION, "51520747184814851539618", String(fx["test_wallet"]))["why"]).contains("Aura"), "someone else's")
	var failed := rc.duplicate(true)
	failed["status"] = "0x0"
	check(not bool(Till.verify(failed, q, Contracts.AFFECTION, "51520747184814851539618", owner)["ok"]))
	var no_pay := rc.duplicate(true)
	no_pay["logs"] = [rc["logs"][1]]
	check(String(Till.verify(no_pay, q, Contracts.AFFECTION, "51520747184814851539618", owner)["why"]).contains("Transfer"), "the token must move to you")
	check(not bool(Till.verify({}, q, Contracts.AFFECTION, "1", owner)["ok"]))


func test_the_board_never_fills_in() -> void:
	var q := String(fx["qing"])
	check(Till.board_text({}, "Q").contains("reading"))
	check(Till.board_text({"ok": false, "error": "the QING's Withdrawal logs could not be read"}, "Q").contains("— ("))
	var read := {"ok": true, "qing": q, "block": 28264051, "rows": Till.rows(fx["logs"], q),
		"meta": {Contracts.AFFECTION: {"symbol": "AFFECTION", "decimals": 18}},
		"holdings": [{"token": q, "wei": null, "may": null}, {"token": Contracts.AFFECTION, "wei": "0", "may": null}]}
	var t := Till.board_text(read, "Zürich QING", {"430955136252741": "→ 0xb644…d465 ✓"})
	check(t.begins_with("THE TILL · ZÜRICH QING"), t)
	check(t.contains("the room's token —"), "an unread balance is —")
	check(t.contains("6 withdrawals"), t)
	check(t.contains("block 27,510,545  51,520.7471 AFFECTION"), t)
	check(t.contains("→ 0xb644…d465 ✓"), t)
	var w := Till.board_text(read, "Zürich QING", {}, 4, true)
	check(w.contains("  … and 2 more") and w.ends_with("Only its owners withdraw: Venue at the Room's door."), w)
	eq(w.split("\n").size(), 9, "the wall's board: head, in it, count, 4 rows, more, rule")
	read["rows"] = []
	check(Till.board_text(read, "Q").contains("No Withdrawal logged by this QING up to block 28,264,051"), "none: up to a block")


func test_her_704_boxes() -> void:
	eq(PostBoxes.BOXES, PostBoxes.STRATA * PostBoxes.PER, "her 704 = 11 × 64")
	eq(PostBoxes.REGISTRY - PostBoxes.BOXES, PostBoxes.DELIVERED, "768 registered = 704 + 64")
	eq(PostBoxes.box_of(String(fx["test_wallet"])), 630)
	eq(PostBoxes.box_of(String(fx["owner"]).to_upper().replace("0X", "0x")), 549, "any case")
	eq(PostBoxes.box_of(""), -1)
	eq(PostBoxes.box_of("0x1234"), -1)
	eq(PostBoxes.cell(630), Vector2i(54, 9))
	eq(PostBoxes.label(630), "№ 630 · stratum 10, slot 55")
	eq(PostBoxes.cell(704), Vector2i(-1, -1))
	# Her wall: every box its own place, the banks either side of the door.
	var seen := {}
	for n in PostBoxes.BOXES:
		var p := PostWall.box_pos(n)
		var k := "%d,%d" % [roundi(p.x * 1000), roundi(p.y * 1000)]
		check(not seen.has(k), "box %d alone" % n)
		seen[k] = true
		check(absf(p.x) >= PostWall.BANK_X0 and absf(p.x) <= PostWall.BANK_X0 + 32 * PostWall.PITCH, "box %d on a bank" % n)
	check(PostWall.box_pos(0).x > PostWall.box_pos(31).x, "slot 1 at the left bank's outer end (left from inside = +x)")
	check(PostWall.box_pos(32).x < 0.0 and PostWall.box_pos(63).x < PostWall.box_pos(32).x, "slots 33–64 on the right bank, outward")
	check(PostWall.box_pos(0).y > PostWall.box_pos(640).y, "stratum 1 on top")


func test_letters_in_your_box() -> void:
	var w := String(fx["test_wallet"])
	eq(PostBoxes.open("", "ready", {"entries": [{"title": "x", "block": 1}]}, [])["state"], "unread", "no wallet: —")
	eq(PostBoxes.open(w, "hidden", {}, [])["state"], "unread")
	check(PostBoxes.status_line(PostBoxes.open(w, "hidden", {}, [])).ends_with("—"), "never empty")
	eq(PostBoxes.open(w, "reading", {}, [])["state"], "reading")
	eq(PostBoxes.open(w, "ready", {"first": true, "block": 28264051, "entries": []}, [])["state"], "first")
	eq(PostBoxes.open(w, "hidden", {"first": true, "block": 28264051, "entries": []}, [])["state"], "first", "as Alerts leaves a first visit")
	var quiet := PostBoxes.open(w, "ready", {"first": false, "since": 28260000, "block": 28264051, "entries": []}, [{"text": "old", "read": true}])
	eq(quiet["state"], "quiet")
	eq(PostBoxes.status_line(quiet), "Box 630: nothing new since block 28,260,000 (read at block 28,264,051)")
	eq(PostBoxes.glow_of(630, quiet), 1)
	eq(PostBoxes.glow_of(629, quiet), 0, "others' boxes stay dark")
	var card := {"first": false, "since": 28260000, "block": 28264051, "entries": [
		{"kind": "room", "title": "3 new lines in Zürich QING", "sub": "latest … · block 28,261,000", "block": 28261000, "tx": "0xaa",
			"go": {"to": "line", "qing": "0xq", "key": "k", "block": 28261000}},
		{"kind": "mention", "title": "Ana named you in RatKing QING", "sub": "…", "block": 28263000, "tx": "0xbb", "go": {"to": "line"}},
		{"kind": "more", "title": "+2 more mentions", "sub": "in the room histories", "block": -1, "tx": "", "go": {}}]}
	var notes := [{"n": 1, "kind": "invite", "text": "an invite to pool", "read": false, "go": {}},
		{"n": 2, "kind": "arrive", "text": "seen", "read": true}]
	var o := PostBoxes.open(w, "ready", card, notes)
	eq(o["state"], "letters")
	eq((o["letters"] as Array).size(), 4, "three from the card, one unread note")
	eq(int(o["letters"][0]["block"]), 28263000, "newest block first")
	eq(String(o["letters"][2]["kind"]), "more")
	eq(String(o["letters"][3]["from"]), "the bell")
	eq(PostBoxes.letter_line(o["letters"][0]), "block 28,263,000 · Ana named you in RatKing QING")
	eq(PostBoxes.letter_line(o["letters"][3]), "the bell · an invite to pool")
	eq(PostBoxes.status_line(o), "Box 630: 4 letters for you")
	eq(PostBoxes.glow_of(630, o), 2)
	var first_with_note := PostBoxes.open(w, "ready", {"first": true, "entries": []}, [notes[0]])
	eq(first_with_note["state"], "letters", "a note under the bell is a letter even on a first visit")
