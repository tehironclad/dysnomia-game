extends TestCase
## Towers you can read (WP 15.6, TowerEtch): the floors and the block of the wallet's latest Su here, etched; a Su's
## logs never name the QING, so its calldata (CHEON.Su(address)) decides; unknown is never a guess.

const Q := "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"
const Q2 := "0x1111111111111111111111111111111111111111"
const W := "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"
const Y := "0x4b6133121ca87d9bed75e00ed994947b08bde6c2"


func _log(emitter: String, from: String, to: String, block: int, tx: String, idx: int = 0) -> Dictionary:
	return {"address": emitter, "topics": [Contracts.TOPIC_TRANSFER, PlayerRecord.topic_of(from), PlayerRecord.topic_of(to)],
		"blockNumber": "0x%x" % block, "transactionHash": tx, "logIndex": "0x%x" % idx}


func test_the_calldata_names_the_qing() -> void:
	# the real Su of block 28,251,850 (to CHEON, Su(address) = 0x753a0c09)
	var input := "0x753a0c09" + "0".repeat(24) + Q.substr(2)
	eq(TowerEtch.su_qing(Contracts.CHEON, input), Q)
	eq(TowerEtch.su_qing(Contracts.CHOA, "0x12345678"), "", "a CHOA.Play mints too, but is no Su")
	eq(TowerEtch.su_qing("0x" + "9".repeat(40), input), "?", "through another contract: can't tell")
	eq(TowerEtch.su_qing(Contracts.CHEON, "0xdeadbeef"), "", "another CHEON call is no Su")
	# Through a player's own batcher (RatKing's City: 0x93c5dc5a(qing, 20)): the reaction proves a Su; the calldata naming
	# exactly one registered QING says where. None or several stay unknown.
	var batch := "0x93c5dc5a" + "0".repeat(24) + Q.substr(2) + "14".lpad(64, "0")
	var reg := {Q: true, Q2: true}
	eq(TowerEtch.su_qing("0x" + "9".repeat(40), batch, reg), Q)
	eq(TowerEtch.su_qing("0x" + "9".repeat(40), batch + "0".repeat(24) + Q2.substr(2), reg), "?", "two QINGs named")
	eq(TowerEtch.su_qing("0x" + "9".repeat(40), "0x12345678" + "14".lpad(64, "0"), reg), "?", "none named")
	eq(TowerEtch.su_qing("", "0x6080" + "0".repeat(24) + Q.substr(2), reg), Q, "a constructor naming one QING")


func test_reactions_only_count_a_yues_own_transfer_to_its_wallet() -> void:
	var logs := [_log(Y, Y, W, 100, "0xa"), _log(Y, "0x" + "0".repeat(40), Y, 100, "0xa"), _log(Y, Y, W, 300, "0xb", 4),
		_log("0x" + "7".repeat(40), Y, W, 400, "0xc")]
	var r := TowerEtch.reactions(logs, {W: Y})
	eq((r[W] as Array).map(func(c): return c["tx"]), ["0xb", "0xa"], "newest first; the mint and a stranger's log are not reactions")


func test_deciding_a_tower() -> void:
	var cands := [{"block": 300, "tx": "0xb"}, {"block": 200, "tx": "0xa"}]
	eq(TowerEtch.decide(cands, {"0xb": Q2, "0xa": Q}, Q, 50), {"block": 200}, "the newest Su here")
	eq(TowerEtch.decide(cands, {"0xb": Q2, "0xa": ""}, Q, 50), {"since": 50}, "all read, none here: since the window's start")
	eq(TowerEtch.decide(cands, {"0xb": Q2}, Q, 50), {"since": 300}, "read only the newest: none here since it")
	eq(TowerEtch.decide(cands, {"0xb": "?"}, Q, 50), {}, "a reaction we can't decode: unknown, nothing etched")
	eq(TowerEtch.decide(cands, {}, Q, 50), {}, "nothing read: unknown")
	eq(TowerEtch.decide([], {}, Q, 50), {"since": 50}, "no reaction at all in the window")


func test_the_etched_line() -> void:
	eq(TowerEtch.text_of(2, 28238314), "2 FL  SU 28238314")
	eq(TowerEtch.text_of(5, -1), "5 FL", "unknown or none: the floors only")
	eq(TowerEtch.text_of(0, 28238314), "", "no tower to etch")
	var codes := TowerEtch.codes_of("2 FL")
	eq(codes.size(), TowerEtch.MAX_CHARS)
	eq([codes[0], codes[1], codes[2], codes[3], codes[4]], [91, 0, 113, 56, 0])
	eq(TowerEtch.directory_line({"block": 28238314}), "LAST SU HERE #28,238,314")
	eq(TowerEtch.directory_line({"since": 28191894}), "NO SU HERE SINCE #28,191,894")
	eq(TowerEtch.directory_line({}), "", "unknown: the directory says nothing about Su")
