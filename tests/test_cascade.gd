extends TestCase
## The cascade (WP 9.1) and the bar-lever card (WP 9.2). The revert payloads are real: what the
## chain returned on 2026-12-01 for these calls without the player's wallet as `from`.

const SOUL := "97365173826639"
const WAAT := "378814830703436350975436945425663138519237484768630413256454076449062763743"


func test_order_is_the_authors() -> void:
	var order: Array = []
	for h in Cascade.HOPS:
		order.append("%s.%s" % [h["contract"], h["call"]])
	eq(order, ["QI.ReactSoul", "QI.ReactWaat", "MAI.React", "XIA.Charge", "XIE.Power", "ZI.Spin", "PANG.Push", "META.Beat", "RING.Moments"])
	for h in Cascade.HOPS:
		if h["contract"] == "META":
			eq(h["args"], ["waat"], "META.Beat takes a Waat (§13.8)")
		check(Contracts.SELECTORS.has(h["sig"]), h["sig"] + " has a selector")


func test_calls_encode_soul_and_waat() -> void:
	var cs := Cascade.calls(SOUL, WAAT)
	eq(cs.size(), 9)
	eq(cs[0]["target"], Contracts.QI)
	eq(cs[0]["data"], "0x6ba5a0d9" + BigInt.to_word(BigInt.from_decimal(SOUL)), "ReactSoul(soul)")
	eq(cs[2]["data"], "0x743a3e5e" + BigInt.to_word(BigInt.from_decimal(SOUL)) + BigInt.to_word(BigInt.from_decimal(WAAT)), "MAI.React(soul, waat)")
	eq(cs[7]["target"], Contracts.META)
	eq(cs[7]["data"], "0xd5215e06" + BigInt.to_word(BigInt.from_decimal(WAAT)), "Beat(waat): the Waat survives as a 256-bit word")


func test_parse_hops() -> void:
	var ok := Cascade.parse_hop(Cascade.HOPS[1], {"ok": true, "data": "0x" + "0".repeat(62) + "1a"})
	check(ok["ok"], "a value")
	eq(ok["values"], [["Qi", "26"]], "QI.ReactWaat, as read live")
	var soul_rev := Cascade.parse_hop(Cascade.HOPS[0], {"ok": false, "data": "0xbba4853d0000000000000000000000000000000000000000000000000000588d9899744f"})
	check(not soul_rev["ok"] and soul_rev["error"].contains("SoulNotEntered"), "a revert is named: " + soul_rev["error"])
	var user_rev := Cascade.parse_hop(Cascade.HOPS[3], {"ok": false, "data": "0x647f6a380000000000000000000000000000000000000000000000000000000000000000"})
	check(user_rev["error"].contains("UserNotEntered"), user_rev["error"])
	var lost := Cascade.parse_hop(Cascade.HOPS[4], {"ok": false, "data": "", "chunk_error": {"message": "timeout"}})
	check(lost["error"].contains("not read") and lost["error"].contains("timeout"), "an RPC failure is not a revert")
	var short := Cascade.parse_hop(Cascade.HOPS[4], {"ok": true, "data": "0x" + "0".repeat(64)})
	check(not short["ok"], "Power needs three words")


func test_reach_and_text() -> void:
	var hops: Array = []
	for i in 9:
		hops.append({"key": "k%d" % i, "ok": i < 4, "values": [["X", str(i)]] if i < 4 else [], "error": "" if i < 4 else "reverted: UserNotEntered"})
	eq(Cascade.reach(hops), 4, "the charge stops at the first hop that didn't answer")
	hops[1]["ok"] = false
	eq(Cascade.reach(hops), 1)
	var t := Cascade.text({"ok": true, "block": 123, "soul": SOUL, "waat": WAAT, "hops": hops})
	check(t.contains("block 123") and t.contains("— reverted: UserNotEntered") and t.contains("META.Beat"), "the page names each hop, its value or —, and the block")
	check(Cascade.text({"ok": false, "error": "no LAU"}).contains("—"), "no read, a dash")
	var v := CascadeView.new()
	v.apply({"ok": true, "hops": hops})
	eq(v.reach(), 1)
	v.apply({})
	eq(v.reach(), 0, "nothing animates without a read")
	v.free()


func test_bar_lever_card() -> void:
	var h0 := BigInt.from_int(100)
	var h1 := BigInt.from_int(130)
	var e0 := BigInt.from_int(5)
	var e1 := BigInt.from_int(7)
	var lines := BarLever.card("Illinois", 999, [h0, h1], [e0, e1], BigInt.from_int(3000), BigInt.from_int(40))
	var all := "\n".join(lines)
	check(all.contains("block 999"), "names its block")
	check(all.contains("100 → 130  (+30)") and all.contains("5 → 7  (+2)"), "before → after, both bars")
	check(all.contains("held by the QING (3,000)") and all.contains("on your LAU (40)"), "the two balances that drove them")
	check(all.contains("same for everyone") and all.contains("Yours alone"), "whose number each is")
	check(not all.to_lower().contains("more fornax"), "never 'more Fornax = more range' (§13.4)")
	check(all.contains("own token"), "range points at holding the territory's token")
	var blank := "\n".join(BarLever.card("X", 1, [h0, h1], [e0, e1], PackedInt64Array(), PackedInt64Array()))
	check(blank.contains("(—)"), "an unread balance is a dash")
