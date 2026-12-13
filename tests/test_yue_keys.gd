extends TestCase
## Keys to your YUE (WP 20.1, LEARNINGS §117): CHAN's opt-in logs, OptedIn rows, the Stop call and the wallet's refusals.
## Fixtures are real logs read 2026-12-09 (CHAN 0xe250…fcd8, topic NewSpenderContractOptIn).

const W1 := "0xebd46d840a05dbd39c79dfe83cd3d9270422ccce"  # opted itself in at 27,566,791 (tx 0xf1e7f2d3…)
const Y1 := "0x9ed80947b1e1e10f2cab4a93015658de32f79b3d"
const TX1 := "0xf1e7f2d347d644de9184e92d453a6f3f006434657463c148923366ac208aa9b1"
const W2 := "0xba01c8f0b9bc4e0198cf0e1f6eb7ff1f95268d85"  # allowed then revoked 0xbef3… two blocks apart
const Y2 := "0x855715fcc8ec59add353ca9bf5bf4dbd0049ee2c"
const C2 := "0xbef33525e6b5ebc2dc940dcb7bbf33dd3fb05355"


static func _w(a: String) -> String:
	return Abi.strip0x(a).lpad(64, "0")


static func _log(origin: String, yue: String, contract: String, allow: bool, block: int, tx: String) -> Dictionary:
	return {"address": Contracts.CHAN, "topics": [Contracts.TOPIC_OPT_IN],
		"data": "0x" + _w(origin) + _w(yue) + _w(contract) + _w("1" if allow else "0"),
		"blockNumber": "0x%x" % block, "transactionHash": tx}


func _logs() -> Array:
	return [
		_log(W2, Y2, C2, true, 27516712, "0xf70155db16fd55a2d523b9d7c19cb9b22c43fbfdb479aff90e2062c313d74c3d"),
		_log(W2, Y2, C2, false, 27516714, "0xe3a5b117af655f4c9de2fc5130dddb54b3d3653add5de76f09bf98925244a94d"),
		_log(W1, Y1, W1, true, 27566791, TX1),
		_log("0xce28607bb80a69c73173a933a25519e745b03ce9", "0x0000000000000000000000000000000000000000", Contracts.CHEON, true, 23601192, "0xd1"),
	]


func test_parse_a_real_log() -> void:
	var r := YueKeys.parse(_logs()[2])
	eq(r["origin"], W1)
	eq(r["yue"], Y1)
	eq(r["contract"], W1)
	eq(r["allow"], true)
	eq(r["block"], 27566791)
	eq(r["tx"], TX1)
	var wrong: Dictionary = _logs()[2].duplicate(true)
	wrong["address"] = Contracts.CHOA
	eq(YueKeys.parse(wrong), {}, "another contract's log is not CHAN's")
	wrong = _logs()[2].duplicate(true)
	wrong["topics"] = [Contracts.TOPIC_TRANSFER]
	eq(YueKeys.parse(wrong), {}, "another event")
	wrong = _logs()[2].duplicate(true)
	wrong["data"] = "0x1234"
	eq(YueKeys.parse(wrong), {}, "short data")


func test_history_and_latest() -> void:
	var h := YueKeys.history(_logs(), W2, Y2)
	eq(h.size(), 2, "only this wallet's")
	var last := YueKeys.latest(h)
	eq(last.size(), 1)
	eq(last[C2]["allow"], false, "allowed then revoked: the newest wins")
	eq(YueKeys.history(_logs(), "0x" + "1".repeat(40), Y1).size(), 1, "a log naming this YUE counts, whoever sent it")
	eq(YueKeys.history(_logs(), "0x" + "1".repeat(40), "0x" + "0".repeat(40)).size(), 0, "a zero YUE matches nothing")


func test_rows_states_and_order() -> void:
	var known := YueKeys.known()
	check(known.has(Contracts.CHEON) and known[Contracts.CHEON] == "CHEON")
	var last := YueKeys.latest(YueKeys.history(_logs(), W1, Y1))
	var cands := YueKeys.candidates(last, known)
	eq(cands[0], W1, "logged contracts first")
	var now := {W1: true}
	for c in known:
		now[c] = false
	now.erase(Contracts.CHOA)  # one answer missing: "—"
	var rs := YueKeys.rows(cands, now, last, W1, known)
	eq(rs.size(), 2, "the allowed one and the unread one; the quiet known ones are left out")
	eq(rs[0]["state"], "allowed")
	eq(rs[0]["name"], "your own wallet")
	eq(rs[0]["set"], "allow")
	eq(rs[0]["block"], 27566791)
	eq(rs[1]["state"], "—")
	eq(rs[1]["name"], "CHOA")
	eq(YueKeys.quiet(cands, now, last), known.size() - 1)
	eq(rs[0]["before_yue"], false)
	eq(rs[0]["self"], true, "your own wallet's key (CHAN.YueWithdraw by you): no Stop for it")
	eq(rs[1]["self"], false)
	var w0 := "0xce28607bb80a69c73173a933a25519e745b03ce9"
	var l0 := YueKeys.latest(YueKeys.history(_logs(), w0, ""))
	var r0 := YueKeys.rows([Contracts.CHEON], {Contracts.CHEON: false}, l0, w0, known)
	eq(r0.size(), 1, "logged once, so shown even though not allowed")
	eq(r0[0]["before_yue"], true, "sent before it had a YUE")


func test_summary_never_guesses() -> void:
	check(YueKeys.summary([], {"ok": false, "error": "x"}).begins_with("Who may draw from your YUE: —"))
	check(YueKeys.summary([], {"ok": true, "block": 5, "has_yue": false}).begins_with("No YUE yet"))
	eq(YueKeys.summary([], {"ok": true, "block": 5, "has_yue": true}), "No contract may draw from your YUE (CHAN.OptedIn, block 5).")
	var rs := [{"name": "CHEON", "state": "allowed"}, {"name": "CHOA", "state": "—"}]
	eq(YueKeys.summary(rs, {"ok": true, "block": 9, "has_yue": true}),
		"1 may move game tokens out of your YUE (CHAN.OptedIn, block 9): CHEON. 1 could not be read (—).")


func test_stop_is_the_only_call_and_the_wallet_refuses_the_rest() -> void:
	var c := YueKeys.stop_call(Contracts.CHEON)
	eq(c["to"], Contracts.CHAN)
	var data := Abi.encode_call(String(c["sig"]), c["args"])
	check(data.begins_with("0xfcfcea45"), data)
	eq(data.length(), 10 + 128)
	eq(data.right(64), "0".repeat(64), "false")
	eq(Wallet.call_refusal(data), "", "taking a key away is allowed")
	check(Wallet.call_summary(Contracts.CHAN, data).contains("stops CHEON from moving tokens out of your YUE"), Wallet.call_summary(Contracts.CHAN, data))
	var allow := Abi.encode_call("OptIn(address,bool)", [Contracts.CHEON, true])
	check(Wallet.call_refusal(allow).contains("never asked for"), "giving a key is refused")
	check(Wallet.call_refusal(allow + "00").contains("malformed"), "trailing bytes")
	var give := Abi.encode_call("TransferYue(address,address)", [Y1, W1])
	check(Wallet.call_refusal(give).contains("never asked for"), "handing a YUE away is refused")


func test_verify_stop_reads_the_receipt() -> void:
	var revoke: Dictionary = _logs()[1]
	eq(YueKeys.verify_stop({"logs": [revoke]}, W2, C2)["ok"], true)
	eq(YueKeys.verify_stop({"logs": [_logs()[0]]}, W2, C2)["ok"], false, "an allow log is not a stop")
	eq(YueKeys.verify_stop({"logs": []}, W2, C2)["ok"], false, "no log, no proof")
	eq(YueKeys.verify_stop({"logs": [revoke]}, W1, C2)["ok"], false, "another wallet's stop")


func test_the_error_has_its_words() -> void:
	check(Contracts.ERRORS.has("0xc1186d56"))
	eq(Contracts.ERRORS["0xc1186d56"][0], "PlayerMustOptIn")
	check(Contracts.ERROR_HINTS.has("PlayerMustOptIn"))
