extends TestCase
## WP 6.3 (LEARNINGS §114): the launch kit's pure parts: the gate, the exact calls, what a receipt proves, the purse, the
## chain's own claims index and the king of the hill. Addresses and receipts are made up (WORLD is not deployed).

const WORLD := "0xabababababababababababababababababababab"
const WAR := "0xbcbcbcbcbcbcbcbcbcbcbcbcbcbcbcbcbcbcbcbc"
const VITUS := "0xcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"
const H2O := "0xdededededededededededededededededededede"
const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const YUE := "0x3333333333333333333333333333333333333333"
const YUE2 := "0x4444444444444444444444444444444444444444"
const W1 := "0x5555555555555555555555555555555555555555"
const W2 := "0x6666666666666666666666666666666666666666"
const READ := {"block": 28300000, "order": "swapped", "push": "pushed", "mark": "high-water", "noop": "returns"}


func test_the_gate_stays_shut_until_live_and_read() -> void:
	var g := WorldMoves.gate(false, "", READ)
	check(not g["ok"] and String(g["why"]).contains("not deployed"), "not deployed")
	g = WorldMoves.gate(true, WORLD, {"block": -1, "order": "", "push": "", "mark": "", "noop": ""})
	check(not g["ok"] and String(g["why"]).contains("smoke"), "live, but the smoke not read (a LAUNCH with no block)")
	g = WorldMoves.gate(true, WORLD, {"block": 28300000, "order": "", "push": "", "mark": "", "noop": ""})
	check(not g["ok"] and String(g["why"]).contains("order"), "a block but no order")
	g = WorldMoves.gate(true, WORLD, {"block": 28300000, "order": "both", "push": "", "mark": "", "noop": ""})
	check(not g["ok"], "an order the smoke cannot answer")
	check(WorldMoves.gate(true, WORLD, READ)["ok"], "live and read")
	# Since 2026-12-13 the shipped LAUNCH is the smoke's read of the deployed Entropy World (LEARNINGS §167): it opens the gate.
	eq(int(WorldRules.LAUNCH["block"]), 28293644, "the shipped LAUNCH: the smoke's run against Entropy World")
	eq(WorldRules.LAUNCH["order"], "swapped", "Code takes (lon, lat)")
	check(WorldMoves.gate(true, WORLD, WorldRules.LAUNCH)["ok"], "the shipped LAUNCH opens the gate once WORLD is live")
	var r := WorldMoves.raid_gate(true, WORLD, "", H2O, READ)
	check(not r["ok"] and String(r["why"]).contains("WAR"), "no WAR")
	r = WorldMoves.raid_gate(true, WORLD, WAR, "", READ)
	check(not r["ok"] and String(r["why"]).contains("H2O"), "no H2O")
	check(WorldMoves.raid_gate(true, WORLD, WAR, H2O, READ)["ok"], "a raid may go")
	check(not WorldMoves.raid_gate(true, WORLD, WAR, H2O, {"block": -1, "order": "", "push": "", "mark": "", "noop": ""})["ok"], "a raid waits for the smoke too")


func test_the_exact_calls() -> void:
	var c := ["-0x10", "0x20"]
	var t := WorldMoves.code_tx(WORLD.to_upper().replace("0X", "0x"), c, 2, -1, Q)
	eq(t["to"], WORLD, "to WORLD, lower-case")
	eq(t["args"], ["-0xe", "0x1f", Q], "the cell's arguments")
	check(String(t["data"]).begins_with(Contracts.SELECTORS["Code(int256,int256,address)"]), "Code's selector")
	eq(String(t["data"]).length(), 10 + 64 * 3, "three words")
	eq(String(t["data"]).substr(10, 64), BigInt.signed_to_word("-0xe").to_lower(), "a negative int256 in two's complement")
	eq(t["text"], "WORLD.Code(-14, 31, %s)" % Q, "in words")
	var dec := WorldClaims.decode_code(String(t["data"]))
	eq(dec, {"lat": "-0xe", "lon": "0x1f", "qing": Q}, "the index reads back what the table sends")
	var f := WorldMoves.faa_tx(WAR, Q, 3)
	check(String(f["data"]).begins_with(Contracts.SELECTORS["Faa(address,uint256)"]), "Faa's selector")
	eq(String(f["data"]).right(64), "0".repeat(63) + "3", "the place")
	eq(WorldClaims.decode_code(String(f["data"])), {}, "a raid is not a take")


func test_the_raid_aims_at_a_creator() -> void:
	var lad := [BigInt.from_int(0), BigInt.from_int(7), BigInt.from_int(0), BigInt.from_int(9)]
	eq(WorldMoves.next_target(lad, 0), 1, "the first creator")
	eq(WorldMoves.next_target(lad, 2), 3, "the next one")
	eq(WorldMoves.next_target(lad, 4), 1, "round the ladder")
	eq(WorldMoves.next_target([BigInt.from_int(0)], 0), -1, "no creator: nothing to raid")
	eq(WorldMoves.next_target([], 0), -1, "an unread ladder")


static func _mint(token: String, to: String, wei: int) -> Dictionary:
	return {"address": token, "topics": [Contracts.TOPIC_TRANSFER, WorldMoves.ZERO_TOPIC, MoveLog.pad(to)], "data": "0x%x" % wei}


func test_what_a_receipt_proves() -> void:
	var r := {"status": "0x1", "to": WORLD, "blockNumber": "0x64", "transactionHash": "0xabc", "logs": [_mint(VITUS, YUE, 5)]}
	var v := WorldMoves.take_verdict(r, WORLD, VITUS, [YUE])
	eq(v["result"], "taken", "VITUS to your YUE")
	eq(BigInt.to_decimal(v["vitus"]), "5", "how much")
	eq(int(v["block"]), 100, "at its block")
	check(not WorldMoves.take_verdict(r, WORLD, VITUS, [YUE2])["ok"], "a mint to another YUE is not yours")
	r["logs"] = []
	eq(WorldMoves.take_verdict(r, WORLD, VITUS, [YUE])["result"], "no take", "no mint: no take (Su and Beat still ran)")
	r["to"] = WAR
	check(not WorldMoves.take_verdict(r, WORLD, VITUS, [YUE])["ok"], "not a call to WORLD")
	r["to"] = WORLD
	r["status"] = "0x0"
	check(not WorldMoves.take_verdict(r, WORLD, VITUS, [YUE])["ok"], "reverted")
	var rr := {"status": "0x1", "to": WAR, "blockNumber": "0x65", "logs": [_mint(H2O, YUE, 2), _mint(H2O, YUE, 3), _mint(H2O, YUE2, 50)]}
	var rv := WorldMoves.raid_verdict(rr, WAR, H2O, [YUE])
	eq(rv["result"], "struck", "H2O to your YUE")
	eq(BigInt.to_decimal(rv["h2o"]), "5", "only yours, summed")
	# WP 14.7: the launch kit's copies mint to the WALLET
	var rw := {"status": "0x1", "to": WORLD, "blockNumber": "0x66", "logs": [_mint(VITUS, W1, 4)]}
	var vw := WorldMoves.take_verdict(rw, WORLD, VITUS, WorldFlavour.mint_targets(WorldFlavour.ENTROPY, W1, YUE))
	eq([vw["result"], vw["to"], BigInt.to_decimal(vw["vitus"])], ["taken", W1, "4"], "Entropy World: VITUS to your wallet")
	check(not WorldMoves.take_verdict(rw, WORLD, VITUS, WorldFlavour.mint_targets(WorldFlavour.ENTROPY, W2, YUE))["ok"], "another wallet's")
	eq(WorldMoves.take_verdict(rw, WORLD, VITUS, WorldFlavour.mint_targets(WorldFlavour.OFFICIAL, W1, YUE))["result"], "taken",
		"Maria's WORLD with the kit's fix: the wallet counts too")
	var rh := {"status": "0x1", "to": WAR, "blockNumber": "0x67", "logs": [_mint(H2O, W1, 2), _mint(H2O, YUE, 3)]}
	eq(BigInt.to_decimal(WorldMoves.raid_verdict(rh, WAR, H2O, WorldFlavour.mint_targets(WorldFlavour.OFFICIAL, W1, YUE))["h2o"]), "5", "wallet + YUE")
	eq(BigInt.to_decimal(WorldMoves.raid_verdict(rh, WAR, H2O, WorldFlavour.mint_targets(WorldFlavour.ENTROPY, W1, YUE))["h2o"]), "2", "Entropy: the wallet's only")
	rr["logs"] = [_mint(VITUS, YUE, 9)]
	eq(WorldMoves.raid_verdict(rr, WAR, H2O, [YUE])["result"], "dry", "another token's mint is not water")


func test_the_purse_keeps_unread_apart() -> void:
	var calls := WorldMoves.purse_calls(VITUS, H2O, WAR, [YUE])
	eq(calls.map(func(c): return c[0]), ["vitus", "h2o", "co2"], "three reads")
	eq(WorldMoves.purse_calls("", "", WAR, [YUE]).size(), 1, "before VITUS/H2O are known: CO2 only")
	eq(WorldMoves.purse_calls(VITUS, H2O, "", []).size(), 0, "a guest without WAR: nothing")
	var word := func(n: int) -> Dictionary: return {"ok": true, "data": "0x" + "%064x" % n}
	var p := WorldMoves.purse_take(calls, [word.call(7), {"ok": false, "data": "0x"}, word.call(0)], 42)
	eq(BigInt.to_decimal(p["vitus"]), "7", "VITUS read")
	check(not p.has("h2o"), "a failed read stays absent (—), never 0")
	eq(BigInt.to_decimal(p["co2"]), "0", "a real zero")
	eq(int(p["block"]), 42, "its block")
	# WP 14.7: two holders (Maria's WORLD: wallet and YUE) are added together; one unread leaves the token unread
	var c2 := WorldMoves.purse_calls(VITUS, H2O, WAR, [W1, YUE])
	eq(c2.map(func(c): return c[0]), ["vitus", "vitus", "h2o", "h2o", "co2"], "each token at each holder")
	var p2 := WorldMoves.purse_take(c2, [word.call(7), word.call(5), word.call(1), {"ok": false, "data": "0x"}, word.call(0)], 43)
	eq(BigInt.to_decimal(p2["vitus"]), "12", "wallet + YUE")
	check(not p2.has("h2o"), "half read is unread")


static func _take(from: String, yue: String, lat: String, lon: String, q: String, block: int, index: int, h: String) -> Array:
	var data := Abi.encode_call("Code(int256,int256,address)", [lat, lon, q])
	var tx := {"hash": h, "from": from, "to": WORLD, "input": data}
	var rc := {"status": "0x1", "to": WORLD, "blockNumber": "0x%x" % block, "transactionIndex": "0x%x" % index, "transactionHash": h,
		"logs": [_mint(VITUS, yue, 1)]}
	return [tx, rc]


func test_the_index_keeps_proven_takes_only() -> void:
	var p := _take(W1, YUE, "0x10", "-0x20", Q, 100, 0, "0xa1")
	var row := WorldClaims.take_row(p[0], p[1], WORLD, VITUS)
	eq(row, {"tx": "0xa1", "block": 100, "index": 0, "wallet": W1, "yue": YUE, "qing": Q, "lat": "0x10", "lon": "-0x20"}, "a take")
	var bad: Dictionary = p[1].duplicate(true)
	bad["logs"] = []
	eq(WorldClaims.take_row(p[0], bad, WORLD, VITUS), {}, "no VITUS mint: no take")
	var other: Dictionary = p[0].duplicate()
	other["to"] = WAR
	eq(WorldClaims.take_row(other, p[1], WORLD, VITUS), {}, "not to WORLD")
	var faa: Dictionary = p[0].duplicate()
	faa["input"] = WorldMoves.faa_tx(WORLD, Q, 0)["data"]
	eq(WorldClaims.take_row(faa, p[1], WORLD, VITUS), {}, "not Code")
	# WORLD's own deploy: a creation (to null, as the node sends it) whose receipt carries eVITUS's first mint
	var deploy: Dictionary = p[0].duplicate()
	deploy["to"] = null
	deploy["input"] = "0x6080"
	var drc: Dictionary = p[1].duplicate(true)
	drc["contractAddress"] = WORLD
	eq(WorldClaims.take_row(deploy, drc, WORLD, VITUS), {}, "a contract creation (to null) is no take, and no error")
	eq(WorldClaims.cell_key("0x010", "-0x0"), WorldClaims.cell_key("0x10", "0x0"), "keys are normalised")


func test_the_last_take_and_the_hill() -> void:
	var rows: Array = []
	for t in [_take(W1, YUE, "0x1", "0x1", Q, 100, 0, "0xa1"), _take(W2, YUE2, "0x1", "0x1", Q, 101, 0, "0xa2"),
			_take(W1, YUE, "0x2", "0x1", Q, 101, 3, "0xa3"), _take(W1, YUE, "0x3", "0x1", Q, 102, 0, "0xa4"),
			_take(W2, YUE2, "0x2", "0x1", Q, 101, 1, "0xa5"), _take(W2, YUE2, "0x9", "0x9", Q2, 99, 0, "0xa6")]:
		rows.append(WorldClaims.take_row(t[0], t[1], WORLD, VITUS))
	var last := WorldClaims.latest(rows, Q)
	eq(last.size(), 3, "three cells of this QING (the other QING's take apart)")
	eq(String(last[WorldClaims.cell_key("0x1", "0x1")]["wallet"]), W2, "a later block wins the cell")
	eq(String(last[WorldClaims.cell_key("0x2", "0x1")]["wallet"]), W1, "the same block: the later position in it wins")
	var h := WorldClaims.hill(last)
	eq(h.map(func(x): return [x["wallet"], x["cells"]]), [[W1, 2], [W2, 1]], "most cells first")
	var line := WorldClaims.hill_line(h)
	check(line.contains("KING OF THE HILL") and line.contains("2 cells") and line.contains("since block 102") and line.contains("2 takers"), line)
	eq(WorldClaims.hill_line([]), "", "nobody: nothing said")
	# A tie: the one whose newest take is older has held it longest.
	var tie := WorldClaims.hill({"a": {"wallet": W1, "yue": YUE, "block": 50}, "b": {"wallet": W2, "yue": YUE2, "block": 40}})
	eq(tie[0]["wallet"], W2, "a tie goes to who has held longest")
	check(WorldClaims.FROM_BLOCK >= 28260624, "the scan starts where the chain proved there was no WORLD")
