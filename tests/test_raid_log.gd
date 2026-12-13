extends TestCase
## WP 29.6 (LEARNINGS §178): struck raids from Faa transactions and their H2O mints. Addresses and amounts are made up.

const WAR := "0xdcbd03ed473f296551e4249c861ef3b44a90775f"
const H2O := "0x243b6f61d319c715f82f39e27ea7aff5a7a2b13d"
const Q := "0x2b78b345880807ac9be28c1309ab55d6fa8796de"
const ME := "0x18f621662d6a1f23700ea32d146b32195dc33111"


func _input(q: String, pos: int) -> String:
	return Contracts.SELECTORS["Faa(address,uint256)"] + "0".repeat(24) + q.trim_prefix("0x") + "%064x" % pos


func _mint(token: String, to: String, wei_hex: String) -> Dictionary:
	return {"address": token, "topics": [Contracts.TOPIC_TRANSFER, WorldClaims.ZERO_TOPIC, "0x" + "0".repeat(24) + to.trim_prefix("0x")], "data": wei_hex}


func test_a_struck_raid_is_kept() -> void:
	var tx := {"to": WAR, "from": ME, "input": _input(Q, 1), "hash": "0xabc"}
	var rc := {"status": "0x1", "transactionHash": "0xabc", "blockNumber": "0x1afc1e7", "transactionIndex": "0x2",
		"logs": [_mint(H2O, ME, "0x063f5f5b1b0d9800")]}
	var r := RaidLog.raid_row(tx, rc, WAR, H2O)
	eq([r["qing"], r["pos"], r["wallet"], r["block"], r["index"]], [Q, 1, ME, 0x1afc1e7, 2000], "index = the tx's position × 1,000")
	eq(r["h2o"], "0x63f5f5b1b0d9800")
	eq(RaidLog.decode_faa(_input(Q, 7)), {"qing": Q, "pos": 7})


func test_not_a_struck_raid() -> void:
	var tx := {"to": WAR, "from": ME, "input": _input(Q, 1), "hash": "0xabc"}
	eq(RaidLog.raid_row(tx, {"status": "0x1", "logs": []}, WAR, H2O), {}, "dry: no H2O minted")
	eq(RaidLog.raid_row(tx, {"status": "0x0", "logs": [_mint(H2O, ME, "0x1")]}, WAR, H2O), {}, "reverted")
	eq(RaidLog.raid_row({"to": null, "from": ME, "input": "0x60", "hash": "0x1"}, {"status": "0x1", "logs": [_mint(H2O, WAR, "0x1")]}, WAR, H2O), {},
		"eWAR's creation (to null) mints H2O to itself: never a raid")
	eq(RaidLog.raid_row({"to": WAR, "from": ME, "input": "0x12345678", "hash": "0x1"}, {"status": "0x1", "logs": [_mint(H2O, ME, "0x1")]}, WAR, H2O), {}, "not Faa")
	eq(RaidLog.raid_row(tx, {"status": "0x1", "logs": [_mint(Contracts.SELECTORS["Faa(address,uint256)"].rpad(42, "0"), ME, "0x5")]}, WAR, H2O), {}, "another token's mint")


func test_since_and_words() -> void:
	var rows := [{"block": 10, "index": 0, "wallet": ME, "qing": Q, "pos": 1, "h2o": "0x6f05b59d3b20000"},
		{"block": 12, "index": 1, "wallet": "0xbbbb", "qing": Q, "pos": 2, "h2o": "0xde0b6b3a7640000"}]
	eq(RaidLog.since(rows, {})["raids"], [], "the first look: nothing is news")
	eq(RaidLog.since(rows, {})["cursor"], {"block": 12, "index": 1})
	eq(RaidLog.since(rows, {"block": 10, "index": 0})["raids"].size(), 1)
	eq(RaidLog.line(rows[0], Callable(), func(_q): return "Zürich QING", ME), "You struck the ladder at Zürich QING (place 1): 0.5 H2O (mint, block 10)")
	eq(WorldLattice.geyser_words("enteh", 1, "0.45"), "STRUCK · PLACE 1\nENTEH +0.45 H2O")
	var ctx := {"me": ME, "name": func(w, _c): return "bear", "place": func(_q): return "Zürich QING"}
	eq(NetEvents.format({"k": "raid", "w": "0xbbbb", "room": Q, "block": 12, "pos": 2, "amount": "1"}, ctx),
		"bear struck the ladder at Zürich QING (place 2): 1 H2O ✓ (mint, block 12)")


func test_a_batch_of_raids_and_takes() -> void:
	var calls: Array = []
	for pos in [1, 2, 3]:
		calls.append({"target": WAR, "allow_failure": false, "data": _input(Q, pos)})
	var tx := {"to": Contracts.MULTICALL3, "from": ME, "input": Multicall.encode(calls), "hash": "0xb1"}
	var rc := {"status": "0x1", "transactionHash": "0xb1", "blockNumber": "0x10", "transactionIndex": "0x3",
		"logs": [_mint(H2O, ME, "0x1"), _mint(H2O, ME, "0x2"), _mint(H2O, ME, "0x3")]}
	var rs := RaidLog.raid_rows(tx, rc, WAR, H2O)
	eq(rs.map(func(r): return [r["pos"], r["h2o"], r["index"]]), [[1, "0x1", 3000], [2, "0x2", 3001], [3, "0x3", 3002]], "each Faa with its mint, in order")
	rc["logs"] = [_mint(H2O, ME, "0x1"), _mint(H2O, ME, "0x2")]
	eq(RaidLog.raid_rows(tx, rc, WAR, H2O), [], "one ran dry: which one is unknown, so none is proven")
	# a batch of Codes: the takes index pairs them the same way
	const WORLD := "0xa2f32e5f58c7e5f1a6f66ed043712da0c9dfaa9e"
	const VITUS := "0x35514bed24eaa3c3b1dc4efdf481bd12aa6e296d"
	var codes: Array = []
	for lat in ["0x1", "0x2"]:
		codes.append({"target": WORLD, "allow_failure": false, "data": Abi.encode_call("Code(int256,int256,address)", [lat, "-0x5", Q])})
	codes.append({"target": WAR, "allow_failure": false, "data": _input(Q, 1)})  # another contract's call in the batch: not a Code
	var ctx := {"to": Contracts.MULTICALL3, "from": ME, "input": Multicall.encode(codes), "hash": "0xc1"}
	var crc := {"status": "0x1", "transactionHash": "0xc1", "blockNumber": "0x20", "transactionIndex": "0x0",
		"logs": [_mint(VITUS, ME, "0x9"), _mint(H2O, ME, "0x1"), _mint(VITUS, ME, "0x9")]}
	var ts := WorldClaims.take_rows(ctx, crc, WORLD, VITUS)
	eq(ts.map(func(r): return [r["lat"], r["lon"], r["index"], r["yue"]]), [["0x1", "-0x5", 0, ME], ["0x2", "-0x5", 1, ME]])
	eq(WorldClaims.take_rows({"to": "0x1234567890123456789012345678901234567890", "from": ME, "input": Multicall.encode(codes)}, crc, WORLD, VITUS), [],
		"a batch through another contract is not read")


func test_raid_records() -> void:
	var rows := [{"block": 10, "index": 0, "wallet": ME, "qing": Q, "pos": 1, "h2o": "0x1"},
		{"block": 12, "index": 1000, "wallet": "0xbbbb", "qing": Q, "pos": 1, "h2o": "0x1"},
		{"block": 13, "index": 0, "wallet": ME, "qing": Q, "pos": 2, "h2o": "0x1"}]
	eq(String(RaidLog.holder(rows, Q.to_upper().replace("0X", "0x"), 1)["wallet"]), "0xbbbb", "the latest strike holds the mark")
	eq(RaidLog.holder(rows, Q, 3), {}, "no strike seen there")
	eq(RaidLog.verdict(BigInt.from_int(15), BigInt.from_int(14)), "strike")
	eq(RaidLog.verdict(BigInt.from_int(14), BigInt.from_int(14)), "dry", "a strike needs the roll ABOVE the mark")
	eq(RaidLog.verdict(null, BigInt.from_int(1)), "", "unread: no verdict")
	eq(RaidLog.record_line(1, BigInt.from_int(14), BigInt.from_int(14), "enteh", 28294723, 28296900),
		"PLACE 1 · mark 14 (enteh, block 28,294,723) · your roll at block 28,296,900: 14 → dry: it must be above the mark")
	check(RaidLog.record_line(2, BigInt.from_int(3), BigInt.from_int(0), "", 0, 1).contains("mark 0 · your roll"), "an unset mark names nobody")
	eq(Contracts.SELECTORS["Taan(address,uint256)"], "0xb86bf4fd")
