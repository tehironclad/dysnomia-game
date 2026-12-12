extends TestCase
## WP 20.13: your LAU's QING from MAP.New(lau) as an eth_call (LauQing, pure). The revert is the one the chain gave for a
## real player (wallet 0xcf3e…afec, LAU 0x9847…d7b9 → Illinois Coin QING 0xc0e7…e023, read at block 28,262,970).

const LAU := "0x9847d57fc3ae7b964aa2d3a50f816bba85cbd7b9"
const QING := "0xc0e7db8219d27fc77a30689017fa0f557b05e023"
const REVERT := "0xc0136ba10000000000000000000000009847d57fc3ae7b964aa2d3a50f816bba85cbd7b9000000000000000000000000c0e7db8219d27fc77a30689017fa0f557b05e023"


func _revert(data: String) -> Dictionary:
	return {"ok": false, "kind": "revert", "revert": Abi.decode_revert(data), "error": {"message": "execution reverted", "data": data}}


func test_the_revert_names_the_qing() -> void:
	var l := LauQing.lookup(LAU, _revert(REVERT), 28262970)
	eq(l["state"], "has")
	eq(l["qing"], QING)
	eq(l["block"], 28262970)
	check(LauQing.card_line(l, "Illinois Coin QING").begins_with("QING   your LAU's: Illinois Coin QING (MAP, block 28262970)"))
	check(LauQing.card_line(l).contains("0xc0e7"), "no name: the short address")
	var p := LauQing.found_plan(l, LAU)
	check(not p["ok"], "a second New is never offered")


func test_a_clean_call_means_none_yet() -> void:
	var l := LauQing.lookup(LAU, {"ok": true, "result": "0x" + "0".repeat(64)}, 7)
	eq(l["state"], "none")
	check(LauQing.card_line(l).contains("none yet"))
	var p := LauQing.found_plan(l, LAU)
	check(p["ok"])
	eq(p["to"], Contracts.MAP)
	var data := Abi.encode_call(String(p["sig"]), p["args"])
	check(data.begins_with("0xddb59200"), data)
	check(data.ends_with(LAU.substr(2)), "the LAU is the argument")
	eq(Wallet.call_refusal(data), "", "the wallet lets MAP.New through")
	check(not LauQing.found_plan(l, "0x" + "1".repeat(40))["ok"], "another LAU than the one looked up: no plan")


func test_never_a_guess() -> void:
	var t := LauQing.lookup(LAU, {"ok": false, "kind": "transport", "error": {"message": "http 503"}}, -1)
	eq(t["state"], "unread")
	eq(LauQing.card_line(t), "QING   — (http 503)")
	check(not LauQing.found_plan(t, LAU)["ok"])
	var u := LauQing.lookup(LAU, _revert("0xdeadbeef"), 5)
	eq(u["state"], "unread", "an unknown revert is not 'none'")
	var other := LauQing.lookup(LAU, _revert(REVERT.replace("9847d57f", "11111111")), 5)
	eq(other["state"], "unread", "QingAlreadyExists for another token is no answer about this LAU")
	var f := LauQing.lookup(LAU, _revert("0x1e7c09c7" + "0".repeat(24) + LAU.substr(2)), 5)
	eq(f["state"], "blocked")
	check(String(f["why"]).begins_with("ForbiddenToken"), f["why"])
	check(LauQing.card_line(f).begins_with("QING   MAP makes none"))
	eq(LauQing.lookup("", {"ok": true}, 5)["state"], "unread", "no LAU, no lookup")


func test_the_receipt_proves_the_founding() -> void:
	var data := "0x" + "0".repeat(24) + QING.substr(2) + "0".repeat(24) + LAU.substr(2) + "%064x" % 476733977057179
	var receipt := {"blockNumber": "0x1af4f3a", "logs": [
		{"address": Contracts.CHO, "topics": [Contracts.TOPIC_NEW_QING], "data": data, "blockNumber": "0x1af4f3a"},
		{"address": Contracts.MAP, "topics": [Contracts.TOPIC_NEW_QING], "data": data, "blockNumber": "0x1af4f3a"}]}
	var v := LauQing.verify_found(receipt, LAU)
	check(v["ok"], v["message"])
	eq(v["qing"], QING)
	eq(v["waat"], "476733977057179")
	eq(v["block"], 0x1af4f3a)
	check(not LauQing.verify_found(receipt, "0x" + "2".repeat(40))["ok"], "another token's NewQing proves nothing")
	check(not LauQing.verify_found({"logs": [receipt["logs"][0]]}, LAU)["ok"], "only MAP's own log counts")


func test_the_errors_have_their_words() -> void:
	check(Abi.decode_revert(REVERT)["message"].contains("MAP makes one per token"))
	eq(Abi.decode_revert("0xeac9c52c" + "0".repeat(128))["name"], "DerivativeQing")
	eq(Abi.decode_revert("0xd80c0864" + "0".repeat(192))["name"], "OwnableInvalidOwner")
