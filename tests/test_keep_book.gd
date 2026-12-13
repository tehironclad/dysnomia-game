extends TestCase
## WP 28.4 (LEARNINGS §171): the keeps from eGWAT's NewQing logs, as the first one was emitted at block 28,294,138.

const GWAT := "0xb3af83afc4dd9cb0ea20e0a3d36950d42b6c032e"
const KEEP := "0x9b41a4087abedd55b77e255978b99c2cfd7e7053"
const ILLINOIS := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const ME := "0x18f621662d6a1f23700ea32d146b32195dc33111"


func _word(hex_no0x: String) -> String:
	return hex_no0x.lpad(64, "0")


func _log(emitter: String, keep: String, parent: String, waat: int, block: int, index: int = 0, topic: String = Contracts.TOPIC_NEW_QING) -> Dictionary:
	return {"address": emitter, "topics": [topic], "data": "0x" + _word(keep.substr(2)) + _word(parent.substr(2)) + _word("%x" % waat),
		"blockNumber": "0x%x" % block, "transactionHash": "0x" + "ab".repeat(32), "logIndex": "0x%x" % index}


func test_keeps_come_from_the_verified_gwat_only() -> void:
	var logs := [
		_log(GWAT, KEEP, ILLINOIS, 14, 28294138, 3),
		_log("0x" + "12".repeat(20), "0x" + "34".repeat(20), ILLINOIS, 15, 28294139),  # another emitter: not a keep
		_log(GWAT, "0x" + "56".repeat(20), ILLINOIS, 16, 28294140, 0, Contracts.TOPIC_TRANSFER),  # another event
		_log(GWAT.to_upper().replace("0X", "0x"), "0x" + "78".repeat(20), "0x" + "9a".repeat(20), 17, 28294100),
	]
	var ks := KeepBook.from_logs(logs, GWAT)
	eq(ks.map(func(k): return [k["address"], k["waat"], k["block"]]), [["0x" + "78".repeat(20), "17", 28294100], [KEEP, "14", 28294138]],
		"eGWAT's NewQing only, oldest first, case-blind")
	eq(ks[1]["parent"], ILLINOIS)
	eq(KeepBook.of_parent(ks, ILLINOIS.to_upper().replace("0X", "0x")).size(), 1)


func test_a_keep_is_believed_when_its_reads_agree() -> void:
	var k: Dictionary = KeepBook.from_logs([_log(GWAT, KEEP, ILLINOIS, 14, 28294138)], GWAT)[0]
	var reads := {"name": "enteh's Illinois Coin GWAT", "symbol": "骨ILLINOIS", "gwat": true, "asset": ILLINOIS.to_upper().replace("0X", "0x")}
	check(KeepBook.believed(k, reads), "GWAT() true, Asset() = the parent the log names")
	reads["gwat"] = null
	check(not KeepBook.believed(k, reads), "an unread GWAT() is not believed")
	reads["gwat"] = true
	reads["asset"] = "0x" + "11".repeat(20)
	check(not KeepBook.believed(k, reads), "another asset is not this keep")
	k["name"] = "enteh's Illinois Coin GWAT"
	k["symbol"] = "骨ILLINOIS"
	k["spawner"] = ME
	eq(KeepBook.of_spawner([k], ME.to_upper().replace("0X", "0x")).size(), 1)
	eq(KeepBook.records([k]), [{"address": KEEP, "name": "enteh's Illinois Coin GWAT", "symbol": "骨ILLINOIS", "gwat": true}])
	eq(KeepBook.line(k, "Illinois Coin QING"), "enteh's Illinois Coin GWAT · 骨ILLINOIS · keep of Illinois Coin QING · block 28,294,138")
	eq(WorldLattice.keeps(KeepBook.records([k]), "Illinois Coin", "ILLINOIS").size(), 1, "the lattice's own rule takes it")
