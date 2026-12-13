extends TestCase
## Your journal (WP 20.14, LEARNINGS §120): your SHIO's own LogEvent lines. Fixtures are real logs read 2026-12-09 from the
## SHIO 0x9753…9edb of LAU 0x9847…d7b9 (wallet 0xcf3e…afec): its birth, its username, a withdrawal.

const SHIO := "0x9753a77eba4eacd36e2ee9f1b8ae4803933e9edb"
const SOUL := "91831900924270"
const AURA := "682857673341037"
const LOGS := [
	{"address": SHIO, "blockNumber": "0x18b1d3e", "logIndex": "0x90", "transactionHash": "0x45bf3d2efc4dfd57699ff2dbe889350870085f8c3c321d64222550566e43bf90", "data": "0x000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000000000000000000000000000000000000e416464656420746f2059692e4e75000000000000000000000000000000000000"},
	{"address": SHIO, "blockNumber": "0x1951b25", "logIndex": "0x3c", "transactionHash": "0x8ed7182dc719b2108db83261235fb961c92e4f943964c5cee08f03ecd2eff852", "data": "0x0000000000000000000000000000000000000000000000000000538547d5696e00000000000000000000000000000000000000000000000000026d0e310d386d0000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000000000000000000000000000000000005a5769746864726177204f66203130303030303030303030303030303030303020414646454354494f4ee284a220546f20307863663365353033613439623335326131313033336463646632303931656334326564623361666563000000000000"},
	{"address": SHIO, "blockNumber": "0x18b1e49", "logIndex": "0x4", "transactionHash": "0xceeb69dbb560183b987a07cf7f602afcb4492e94f541226321cad46c784509c4", "data": "0x0000000000000000000000000000000000000000000000000000538547d5696e00000000000000000000000000000000000000000000000000026d0e310d386d0000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000000000000000000000000000000000001b557365726e616d652073657420746f2073e389be7665726569676e0000000000"},
]


func _logs() -> Array:
	var out: Array = []
	for l in LOGS:
		var d: Dictionary = l.duplicate()
		d["topics"] = [Contracts.TOPIC_VOID_CHAT]
		out.append(d)
	return out


func test_her_lines_in_order() -> void:
	var ls := Journal.lines(_logs() + _logs(), SHIO)
	eq(ls.size(), 3, "de-duplicated")
	eq(ls[0]["text"], "Added to Yi.Nu")
	eq(ls[0]["kind"], "born")
	eq(ls[0]["soul"], "0", "her first line carries no Soul yet")
	eq(ls[1]["text"], "Username set to s㉾vereign")
	eq(ls[1]["kind"], "name")
	eq(ls[1]["soul"], SOUL)
	eq(ls[1]["aura"], AURA)
	eq(ls[2]["kind"], "withdraw")
	eq(ls[2]["block"], 0x1951b25)
	eq(Journal.shown(String(ls[2]["text"])), "Withdraw Of 1000000000000000000 AFFECTION™ To 0xcf3e…afec")


func test_other_emitters_and_topics_are_not_yours() -> void:
	var l: Dictionary = _logs()[0]
	eq(Journal.parse(l, "0x" + "1".repeat(40)), {}, "another SHIO's line")
	l["topics"] = [Contracts.TOPIC_ROOM_CHAT]
	eq(Journal.parse(l, SHIO), {}, "another event")


func test_card_line() -> void:
	eq(Journal.card_line({}), "journal  reading your SHIO…")
	eq(Journal.card_line({"ok": false, "error": "x"}), "journal  — (x)")
	var r := {"ok": true, "shio": SHIO, "block": 28263000, "lines": Journal.lines(_logs(), SHIO)}
	check(Journal.card_line(r).begins_with("journal  3 lines · newest: Withdraw Of"), Journal.card_line(r))
	check(Journal.card_line({"ok": true, "shio": SHIO, "block": 5, "lines": []}).contains("no line yet"))


func test_the_write_and_its_proof() -> void:
	check(not Journal.write_plan("", SOUL, AURA, "hi")["ok"])
	check(not Journal.write_plan(SHIO, "", AURA, "hi")["ok"], "Soul unread: nothing sent")
	check(not Journal.write_plan(SHIO, SOUL, AURA, "   ")["ok"])
	check(not Journal.write_plan(SHIO, SOUL, AURA, "x".repeat(Journal.MAX_BYTES + 1))["ok"])
	var p := Journal.write_plan(SHIO, SOUL, AURA, " hello from the game ")
	check(p["ok"])
	eq(p["to"], SHIO)
	var data := Abi.encode_call(String(p["sig"]), p["args"])
	check(data.begins_with("0xdaeee482"), data)
	check(data.contains("68656c6c6f2066726f6d207468652067616d65"), "the trimmed line")
	eq(Wallet.call_refusal(data), "")
	# its receipt: the same event, these words
	var mine := "0x" + "0".repeat(52) + "538547d5696e" + "0".repeat(51) + "26d0e310d386d" + "0".repeat(62) + "60" + "0".repeat(62) + "13" + "68656c6c6f2066726f6d207468652067616d65" + "0".repeat(26)
	var rc := {"logs": [{"address": SHIO, "topics": [Contracts.TOPIC_VOID_CHAT], "data": mine, "blockNumber": "0x10", "logIndex": "0x0", "transactionHash": "0xab"}]}
	check(Journal.verify_write(rc, SHIO, "hello from the game")["ok"])
	check(not Journal.verify_write(rc, SHIO, "something else")["ok"])
	check(not Journal.verify_write(rc, "0x" + "2".repeat(40), "hello from the game")["ok"])
