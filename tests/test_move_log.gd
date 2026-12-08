extends TestCase
## WP 13.13 (LEARNINGS §80): the later moves read per wallet. Receipt shapes as measured on the chain 2026-12-07
## (a CHOA.Chat: the QING mints its token to itself, its LogEvent, CHOA's 0-value Transfer to the poster's YUE;
## a META.Beat: status 1 and no logs). Addresses here are made up.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const YUE := "0x3333333333333333333333333333333333333333"
const W := "0x4444444444444444444444444444444444444444"
const OTHER := "0x5555555555555555555555555555555555555555"


func _t(addr: String) -> String:
	return MoveLog.pad(addr)


func _chat_receipt(yue: String, room: String, status: String = "0x1") -> Dictionary:
	return {"status": status, "transactionHash": "0xabc", "blockNumber": "0x64", "logs": [
		{"address": room, "topics": [Contracts.TOPIC_TRANSFER, _t("0x0000000000000000000000000000000000000000"), _t(room)], "data": "0x0"},
		{"address": room, "topics": [Contracts.TOPIC_ROOM_CHAT], "data": "0x"},
		{"address": Contracts.CHOA, "topics": [Contracts.TOPIC_TRANSFER, _t(Contracts.CHOA), _t(yue)], "data": "0x0"},
	]}


func test_room_line_needs_both_logs() -> void:
	var qings := {Q: true}
	var r := MoveLog.room_in(_chat_receipt(YUE, Q), YUE, qings)
	eq([r.get("qing"), r.get("block"), r.get("tx")], [Q, 100, "0xabc"], "a chat in a known room, paid to your YUE")
	eq(MoveLog.room_in(_chat_receipt(OTHER, Q), YUE, qings), {}, "paid to another YUE")
	eq(MoveLog.room_in(_chat_receipt(YUE, Q2), YUE, qings), {}, "a LogEvent copy from an unknown emitter")
	eq(MoveLog.room_in(_chat_receipt(YUE, Q, "0x0"), YUE, qings), {}, "reverted")
	var bot := _chat_receipt(YUE, Q)
	bot["logs"] = [bot["logs"][2]]
	eq(MoveLog.room_in(bot, YUE, qings), {}, "CHOA's Transfer alone (bots make those) is not a room line")


func _transfer(token: String, to: String, wei: String, block: int, tx: String) -> Dictionary:
	return {"address": token, "topics": [Contracts.TOPIC_TRANSFER, _t(W), _t(to)],
		"data": "0x" + BigInt.to_hex(BigInt.from_decimal(wei)), "blockNumber": "0x%x" % block, "transactionHash": tx}


func test_fuel_is_fornax_to_a_qing() -> void:
	var qings := {Q: true, Q2: true}
	var logs := [
		_transfer(Contracts.FORNAX, OTHER, "5000", 10, "0xswap"),
		_transfer(Contracts.FORNAX, Q2, "7", 30, "0xlater"),
		_transfer(Contracts.FORNAX, Q, "7", 20, "0xfirst"),
		_transfer(Contracts.FORNAX, Q, "0", 5, "0xzero"),
	]
	var f := MoveLog.transfer_to_qing(logs, Contracts.FORNAX, qings)
	eq([f["tx"], f["qing"], f["block"]], ["0xfirst", Q, 20], "the oldest Fornax sent to a QING; swaps and 0 do not count")
	eq(MoveLog.transfer_to_qing(logs.slice(0, 1), Contracts.FORNAX, qings), {}, "only a swap: none")


func test_fair_needs_a_midway_ticket() -> void:
	var qings := {Q: true}
	var ticket := TicketCode.encode(3, 1, 1)  # one play of the third stall
	var drink := TicketCode.encode(TicketCode.GENERAL, 1, 2)
	var logs := [_transfer(Contracts.AFFECTION, Q, drink, 10, "0xdrink"), _transfer(Contracts.AFFECTION, Q, ticket, 12, "0xticket")]
	var f := MoveLog.transfer_to_qing(logs, Contracts.AFFECTION, qings, true)
	eq([f["tx"], f["item"]], ["0xticket", 3], "a coded midway ticket, not a drink")
	eq(MoveLog.transfer_to_qing(logs.slice(0, 1), Contracts.AFFECTION, qings, true), {}, "plain Ⓐ: no fair round")


func test_beat_check() -> void:
	var tx := {"from": W, "to": Contracts.META, "input": MoveLog.BEAT_SELECTOR + "00".repeat(32)}
	var rc := {"status": "0x1", "logs": []}
	eq(MoveLog.beat_ok(tx, rc, W)["ok"], true, "a Beat: no logs, status 1")
	eq(MoveLog.beat_ok(tx, rc, OTHER)["why"], "sent by another wallet")
	var su := tx.duplicate()
	su["to"] = Contracts.CHEON
	eq(MoveLog.beat_ok(su, rc, W)["why"], "not a call to META")
	var other := tx.duplicate()
	other["input"] = "0x12345678"
	eq(MoveLog.beat_ok(other, rc, W)["why"], "a call to META, but not Beat")
	eq(MoveLog.beat_ok(tx, {"status": "0x0"}, W)["why"], "it reverted (status 0)")
	eq(MoveLog.beat_ok({}, {}, W)["ok"], false)


func test_facts_and_cache() -> void:
	MoveLog.path = "user://test_move_log.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MoveLog.path))
	var m := MoveLog.of_cache(W)
	eq(m.facts(), {"room": null, "fuel": null, "fair": null, "beat": null, "journey": null, "basilica": null, "do": null},
		"nothing read: every one —")
	m.room = {}
	m.fuel = {"tx": "0x1", "block": 5, "qing": Q}
	eq([m.facts()["room"], m.facts()["fuel"]], [false, true], "read and none is no; found is yes")
	MoveLog.add_beat(W, "0xBEEF", 77)
	eq(MoveLog.of_cache(W).beat, {"tx": "0xbeef", "block": 77}, "a verified Beat is kept")
	MoveLog.add_beat(W, "0xother", 99)
	eq(int(MoveLog.of_cache(W).beat["block"]), 77, "the first proof stays")
	eq(MoveLog.of_cache(OTHER).beat, null, "per wallet")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MoveLog.path))
	MoveLog.path = MoveLog.FILE


func test_journey_counts_only_a_real_finished_one() -> void:
	var stops := [Q, Q2, OTHER]
	var stamps := [{"block": 1}, {"block": 2}, {"block": 3}]
	var done := {"stops": stops, "stamps": stamps}
	var practice := {"stops": stops, "stamps": stamps, "practice": true}
	var half := {"stops": stops, "stamps": stamps.slice(0, 2)}
	var dropped := {"stops": stops, "stamps": stamps, "abandoned": true}
	eq(MoveLog.journey_in([practice, half, dropped]), null, "practice, unfinished and abandoned do not count")
	eq(MoveLog.journey_in([{}, done]), {"block": 3, "stops": 3})


func test_note() -> void:
	eq(MoveLog.note({"qing": Q, "block": 1234567}, {Q: "Sunny"}), "Sunny · block 1,234,567")
	eq(MoveLog.note({}), "")
	eq(MoveLog.note(null), "")


## Basilica and DO (LEARNINGS §103): a mint (Transfer from 0x0) to your LAU; DO's QING from the Take's calldata.
func test_basilica_and_do_mints() -> void:
	var lau := YUE
	var z := "0x0000000000000000000000000000000000000000"
	var logs := [
		{"address": Contracts.BASILICA, "topics": [Contracts.TOPIC_TRANSFER, _t(W), _t(lau)], "transactionHash": "0x01", "blockNumber": "0x10"},
		{"address": Contracts.BASILICA, "topics": [Contracts.TOPIC_TRANSFER, _t(z), _t(OTHER)], "transactionHash": "0x02", "blockNumber": "0x11"},
		{"address": Contracts.DO, "topics": [Contracts.TOPIC_TRANSFER, _t(z), _t(lau)], "transactionHash": "0x03", "blockNumber": "0x12"},
		{"address": Contracts.BASILICA, "topics": [Contracts.TOPIC_TRANSFER, _t(z), _t(lau)], "transactionHash": "0x05", "blockNumber": "0x30"},
		{"address": Contracts.BASILICA, "topics": [Contracts.TOPIC_TRANSFER, _t(z), _t(lau)], "transactionHash": "0x04", "blockNumber": "0x20"},
	]
	eq(MoveLog.first_mint(logs, Contracts.BASILICA, lau), {"tx": "0x04", "block": 32}, "the oldest mint to your LAU, not a transfer")
	eq(MoveLog.first_mint(logs, Contracts.DO, lau.to_upper().replace("0X", "0x")), {"tx": "0x03", "block": 18})
	eq(MoveLog.first_mint(logs, Contracts.DO, OTHER), {})
	eq(MoveLog.take_qing(Abi.encode_call("Take(address)", [Q])), Q)
	eq(MoveLog.take_qing("0x34c73884"), "", "Mint() names no QING")
	eq(MoveLog.take_qing(""), "")
	var m := MoveLog.new()
	m.basilica = {}
	m.do_take = {"tx": "0x03", "block": 18, "qing": Q}
	eq([m.facts()["basilica"], m.facts()["do"]], [false, true])
