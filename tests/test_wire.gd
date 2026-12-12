extends TestCase
## The Wire (WP 20.2, LEARNINGS §119): every QING's talk from one log read. Fixtures are real room lines read 2026-12-09
## (QING 0x1e68…fcc1, speaker "Everest92"), and the same event emitted by a contract that is no QING.

const Q := "0x1e68e084e68bffecd48c48c06f934c957afafcc1"
const D1 := "0x00000000000000000000000000000000000000000000000000000000000000800000000000000000000000000000000000000000000000000000c84b7317a57900000000000000000000000000000000000000000000000000011008f6d1480100000000000000000000000000000000000000000000000000000000000000c000000000000000000000000000000000000000000000000000000000000000094576657265737439320000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002654696d6520746f204578706c6f7265202d20367468206f6620446563656d62657220323032360000000000000000000000000000000000000000000000000000"
const D2 := "0x00000000000000000000000000000000000000000000000000000000000000800000000000000000000000000000000000000000000000000000c84b7317a57900000000000000000000000000000000000000000000000000011008f6d1480100000000000000000000000000000000000000000000000000000000000000c0000000000000000000000000000000000000000000000000000000000000000945766572657374393200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000007452037352e365400000000000000000000000000000000000000000000000000"


func _log(addr: String, block: int, idx: int, data: String) -> Dictionary:
	return {"address": addr, "blockNumber": "0x%x" % block, "logIndex": "0x%x" % idx, "transactionHash": "0x%064x" % (block * 100 + idx),
		"topics": [Contracts.TOPIC_ROOM_CHAT], "data": data}


func _lines() -> Array:
	var out: Array = []
	for l in [_log(Q, 28243036, 43, D1), _log(Q, 28245353, 229, D2), _log("0x" + "ab".repeat(20), 28245400, 1, D1)]:
		out.append(ChatLog.parse_room(l))
	return out


func test_parse_the_real_lines() -> void:
	var ls := _lines()
	eq(ls[0]["name"], "Everest92")
	eq(ls[0]["text"], "Time to Explore - 6th of December 2026")
	eq(ls[1]["text"], "E 75.6T")
	eq(ls[0]["qing"], Q)


func test_only_registry_qings_count() -> void:
	var d := Wire.digest(_lines(), {Q: "Everest92 QING"})
	eq(d["lines"], 2)
	eq(d["ignored"], 1, "the same event from a contract that is no QING")
	eq(d["rows"].size(), 1)
	var r: Dictionary = d["rows"][0]
	eq(r["qing"], Q)
	eq(r["lines"], 2)
	eq(r["speakers"], 1, "one speaker: the same name and Aura")
	eq(r["last_block"], 28245353)
	eq(r["last_text"], "E 75.6T")
	eq(r["first_block"], 28243036)
	eq(Wire.short_line(r, 28245353 + 360 * 3), "Everest92 · 2 lines · 1 speaker · ≈ 3 h ago")
	check(Wire.tip(r).contains("block 28245353"))


func test_newest_first() -> void:
	var a := {"qing": "0x01", "block": 10, "log_index": 0, "name": "a", "aura": "1", "text": "x", "tx": ""}
	var b := {"qing": "0x02", "block": 20, "log_index": 0, "name": "b", "aura": "2", "text": "y", "tx": ""}
	var d := Wire.digest([a, b], {"0x01": "A QING", "0x02": "B QING"})
	eq(d["rows"][0]["qing"], "0x02")
	eq(d["rows"][1]["qing"], "0x01")


func test_never_quiet_on_a_failed_read() -> void:
	eq(Wire.header({"ok": false, "error": "x"}), "TALKING NOW · —")
	check(Wire.header_tip({"ok": false, "error": "http 503"}).contains("unknown"))
	eq(Wire.header({"ok": true, "rows": [], "block": 9, "from": 1}), "TALKING NOW · no room line in ≈ 7 days")
	eq(Wire.ago(-1, 5), "—")
	eq(Wire.ago(100, 105), "≈ now")
	eq(Wire.ago(0, 8640 * 3), "≈ 3 d ago")


func test_lively_pick_takes_the_talk_when_no_server() -> void:
	var all := [{"address": "0x01", "name": "A QING"}, {"address": "0x02", "name": "B QING"}]
	var talk := [{"qing": "0x02", "name": "B QING", "last_block": 50, "lines": 3}]
	var p := LivelyPick.pick([], all, [], 0, talk)
	eq(p["address"], "0x02")
	check(bool(p.get("talk", false)))
	check(String(p["why"]).contains("room line"), p["why"])
	var busy := LivelyPick.pick([{"room": "0x01", "players": 2}], all, [], 0, talk)
	eq(busy["address"], "0x01", "players online come first")


func test_the_backup_nodes_refusal_in_words() -> void:
	var m := WireRead.refusal("Please specify an address in your request or, to remove restrictions, order a dedicated full node here", "https://pulsechain-rpc.publicnode.com")
	eq(m, "the node in use (pulsechain-rpc.publicnode.com) refuses a read of every room at once")
	eq(WireRead.refusal("http 503", "https://rpc.pulsechain.com"), "http 503")
