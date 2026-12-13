extends TestCase
## Stoke (WP 21.2): N CHEON.Su(qing) in one Multicall3 transaction, nothing else in it, checked call by call before the
## wallet sees it and on what was mined; the receipt's YUE reactions count the Su.

const Q := "0x400b55bd0859954d673aba0f5e350d78d8a885ac"  # HoneyPot
const Q2 := "0x81f1088ed450655bddfab444cdcff24d817cc897"
const W := "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"
const Y := "0x4b6133121ca87d9bed75e00ed994947b08bde6c2"


func _b(s: String) -> PackedInt64Array:
	return BigInt.from_decimal(s)


func _batch(calls: Array) -> String:
	return Multicall.encode(calls).to_lower()


func _su(q: String, allow: bool = false, target: String = Contracts.CHEON) -> Dictionary:
	return {"target": target, "allow_failure": allow, "data": Stoke.su_data(q)}


func test_a_stoke_is_n_su_at_one_qing() -> void:
	var t := Stoke.tx(Q, 9)
	eq(t["to"], Contracts.MULTICALL3)
	eq(int(t["n"]), 9)
	eq(Stoke.verify(t["to"], t["data"], Q), "")
	eq(Stoke.verify(t["to"], t["data"], Q, 9), "")
	var calls := Multicall.decode_calls(t["data"])
	eq(calls.size(), 9)
	eq(calls[0]["data"], "0x753a0c09" + "0".repeat(24) + Q.substr(2), "CHEON.Su(HoneyPot)")
	eq(int(Stoke.tx(Q, 40)["n"]), Stoke.MAX, "clamped to MAX")
	eq(int(Stoke.tx(Q, 0)["n"]), 1)


func test_verify_refuses_anything_else() -> void:
	var t := Stoke.tx(Q, 3)
	check(Stoke.verify(Contracts.CHEON, t["data"], Q) != "", "not to Multicall3")
	check(Stoke.verify(t["to"], t["data"], Q2) != "", "another QING")
	check(Stoke.verify(t["to"], t["data"], Q, 4) != "", "not the count asked for")
	check(Stoke.verify(t["to"], _batch([_su(Q), _su(Q, true)]), Q) != "", "a Su that may fail alone")
	check(Stoke.verify(t["to"], _batch([_su(Q), _su(Q, false, Contracts.CHOA)]), Q) != "", "a call to another contract")
	var chat := {"target": Contracts.CHOA, "allow_failure": false, "data": Abi.encode_call("Chat(address,string)", [Q, "hi"])}
	check(Stoke.verify(t["to"], _batch([_su(Q), chat]), Q) != "", "a room line hidden in it")
	var many: Array = []
	for i in Stoke.MAX + 1:
		many.append(_su(Q))
	check(Stoke.verify(t["to"], _batch(many), Q) != "", "more than MAX")
	check(Stoke.verify(t["to"], String(t["data"]) + "00", Q) != "", "not the canonical encoding")
	check(Stoke.verify(t["to"], "0x753a0c09", Q) != "", "not a batch")


func test_su_of_reads_a_plain_su_and_a_stoke() -> void:
	eq(Stoke.su_of(Contracts.CHEON, Stoke.su_data(Q)), {"qing": Q, "n": 1})
	var t := Stoke.tx(Q, 9)
	eq(Stoke.su_of(t["to"], t["data"]), {"qing": Q, "n": 9})
	eq(Stoke.su_of(t["to"], _batch([_su(Q), _su(Q2)])), {}, "two QINGs: not a stoke")
	eq(Stoke.su_of(Contracts.CHOA, Stoke.su_data(Q)), {})
	# The tower etching reads a stoke's QING too (LEARNINGS §87).
	eq(TowerEtch.su_qing(t["to"], t["data"]), Q)
	eq(TowerEtch.su_qing(t["to"], _batch([_su(Q), _su(Q2)])), "?", "a batch it can't vouch for")


func test_choices_offer_the_rising_and_a_pass() -> void:
	var rise := TownRise.of(_b("444789"), _b("63372"))  # HoneyPot: 9 Su to a Town
	var ch := Stoke.choices(rise, "HoneyPot QING", {})
	eq(ch.size(), 1)
	eq(int(ch[0]["n"]), 9)
	eq(ch[0]["why"], "HoneyPot QING rises to a Town")
	var both := Stoke.choices(rise, "HoneyPot QING", {"rank": 3, "gap_su": 4})
	eq(both.map(func(c): return int(c["n"])), [4, 9], "the cheaper first")
	eq(both[0]["why"], "you pass #2 here")
	var same := Stoke.choices(rise, "HoneyPot QING", {"rank": 2, "gap_su": 9})
	eq(same.size(), 1, "one N that does both")
	eq(same[0]["why"], "HoneyPot QING rises to a Town · you pass #1 here")
	var far := Stoke.choices(TownRise.of(_b("2756"), _b("26")), "Illinois Coin", {})
	eq(far, [{"n": Stoke.FEW, "key": "few", "why": "5 Su in one signature"}], "279 Su away: a plain few")
	eq(Stoke.choices(TownRise.of(_b("2756"), _b("0")), "X", {}), [], "no fuel: a stoke adds nothing")
	eq(Stoke.choices(TownRise.of(null, null), "X", {}), [], "unread: nothing offered")
	eq(Stoke.choices(TownRise.of(_b("9999"), _b("1")), "X", {}).map(func(c): return int(c["n"])), [Stoke.FEW], "1 Su away is a plain Su")


func test_reactions_count_the_yues_transfers_to_the_wallet() -> void:
	var tr := Stoke.TRANSFER
	var pad := func(a: String) -> String: return "0x" + "0".repeat(24) + a.substr(2)
	var rec := {"logs": [
		{"address": Contracts.CHEON, "topics": [tr, pad.call(Contracts.CHEON), pad.call(Y)]},  # CHEON → YUE, 0
		{"address": Y, "topics": [tr, pad.call("0x" + "0".repeat(40)), pad.call(Y)]},  # the mint into the YUE
		{"address": Y, "topics": [tr, pad.call(Y), pad.call(W)]},  # YUE → wallet: one Su
		{"address": Y, "topics": [tr, pad.call(Y), pad.call(W)]},
		{"address": Q, "topics": [tr, pad.call(Y), pad.call(W)]},  # another emitter: no
	]}
	eq(Stoke.reactions(rec, Y, W), 2)
	eq(Stoke.reactions({}, Y, W), 0)


func test_outcome_reads_the_last_su() -> void:
	var rets: Array = []
	for i in 3:
		rets.append([true, Abi.encode(["uint256", "uint256", "uint256"], [BigInt.from_int(1), BigInt.from_int(100 + 10 * (i + 1)), BigInt.from_int(50 + i)])])
	var o := Stoke.outcome(Abi.encode(["(bool,bytes)[]"], [rets]), BigInt.from_int(100), BigInt.from_int(40))
	eq(o["ok"], true)
	eq(int(o["n"]), 3)
	eq(BigInt.to_decimal(o["d_hypo"]), "30", "3 × Ω 10")
	eq(BigInt.to_decimal(o["epi_after"]), "52")
	eq(BigInt.to_decimal(o["d_epi"]), "12")
	rets[1] = [false, "0x"]
	eq(Stoke.outcome(Abi.encode(["(bool,bytes)[]"], [rets]), BigInt.from_int(100), BigInt.from_int(40))["ok"], false, "one failed: no outcome")
	eq(Stoke.outcome("0x", BigInt.from_int(1), BigInt.from_int(1))["ok"], false)


func test_the_wallet_checks_every_call_in_a_batch() -> void:
	eq(Wallet.call_refusal(Stoke.tx(Q, 9)["data"]), "", "a stoke goes")
	eq(Wallet.call_refusal(ChatOutbox.encode_batch(Q, ["one", "two"])["data"]), "", "room lines go")
	var spender := "0x" + "5".repeat(40)
	var unlimited := {"target": "0x" + "6".repeat(40), "allow_failure": false,
		"data": Abi.encode_call("approve(address,uint256)", [spender, "0x" + "f".repeat(64)])}
	check(Wallet.call_refusal(_batch([_su(Q), unlimited])).begins_with("inside a batch: an unlimited approval"), "an approval hidden in a batch")
	var nested := {"target": Contracts.MULTICALL3, "allow_failure": false, "data": Stoke.tx(Q, 2)["data"]}
	check(Wallet.call_refusal(_batch([nested])) != "", "a batch inside a batch")
	check(Wallet.call_refusal(String(Stoke.tx(Q, 2)["data"]) + "00") != "", "a batch not in its canonical encoding")
