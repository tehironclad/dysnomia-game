extends TestCase
## WP 30.5 (LEARNINGS §183): Claim ×N, empty cells only, in one Multicall3 batch. Addresses made up.

const WORLD := "0xa2f32e5f58c7e5f1a6f66ed043712da0c9dfaa9e"
const VITUS := "0x35514bed24eaa3c3b1dc4efdf481bd12aa6e296d"
const Q := "0x2b78b345880807ac9be28c1309ab55d6fa8796de"
const ME := "0x18f621662d6a1f23700ea32d146b32195dc33111"
const CENTRE := ["0x1000", "-0x2000"]


func _cells(half: int, held: Dictionary = {}) -> Dictionary:
	var out := {}
	for di in range(-half, half + 1):
		for dj in range(-half, half + 1):
			var k := WorldCells.key(di, dj)
			out[k] = BigInt.from_int(int(held.get(k, 0)))
	return out


func test_the_plan_takes_the_nearest_empty_cells() -> void:
	var cells := _cells(3, {"0,0": 66, "1,0": 5})
	var mine := {"0,1": true}
	var p := ClaimBatch.plan(cells, 1, mine, 12)
	eq(p.size(), 6, "9 in reach, less 2 held and 1 yours")
	eq(p[0], Vector2i(-1, 0), "nearest the centre first (|di|+|dj| = 1)")
	check(not p.has(Vector2i(0, 0)) and not p.has(Vector2i(1, 0)), "held cells are contested one Code at a time")
	check(not p.has(Vector2i(0, 1)), "never your own")
	eq(ClaimBatch.plan(cells, 1, mine, 12, Vector2i(1, 1))[0], Vector2i(1, 1), "the picked cell first when it qualifies")
	eq(ClaimBatch.plan(cells, 3, {}, 40).size(), ClaimBatch.MAX, "at most MAX")
	var gap := cells.duplicate()
	gap.erase("-1,0")
	gap["0,-1"] = null
	check(not ClaimBatch.plan(gap, 1, {}, 12).has(Vector2i(-1, 0)) and not ClaimBatch.plan(gap, 1, {}, 12).has(Vector2i(0, -1)), "unread is never empty")
	eq(ClaimBatch.plan(cells, -1, {}, 12), [], "no reach: nothing")


func test_the_batch_and_its_checks() -> void:
	var t := ClaimBatch.tx(WORLD, CENTRE, [Vector2i(-1, 0), Vector2i(0, 2)], Q)
	eq(ClaimBatch.verify(t["to"], t["data"], WORLD, CENTRE, Q, 2), "", "exactly the claim")
	check(Wallet.call_refusal(t["data"]) == "", "the wallet's batch rules pass")
	var calls := Multicall.decode_calls(t["data"])
	eq(WorldCells.offset_of(CENTRE, String(WorldClaims.decode_code(calls[1]["data"])["lat"]), String(WorldClaims.decode_code(calls[1]["data"])["lon"])), {"di": 0, "dj": 2})
	check(ClaimBatch.verify(t["to"], t["data"], WORLD, CENTRE, Q, 3).contains("not 3"))
	check(ClaimBatch.verify(t["to"], t["data"], WORLD, CENTRE, "0x" + "1".repeat(40)).contains("another QING"))
	check(ClaimBatch.verify(t["to"], t["data"], "0x" + "2".repeat(40), CENTRE, Q).contains("not WORLD"))
	check(ClaimBatch.verify(WORLD, t["data"], WORLD, CENTRE, Q).contains("Multicall3"))
	var twice := ClaimBatch.tx(WORLD, CENTRE, [Vector2i(1, 1), Vector2i(1, 1)], Q)
	check(ClaimBatch.verify(twice["to"], twice["data"], WORLD, CENTRE, Q).contains("twice"))
	var far := ClaimBatch.tx(WORLD, CENTRE, [Vector2i(WorldRules.BOARD_HALF + 1, 0)], Q)
	check(ClaimBatch.verify(far["to"], far["data"], WORLD, CENTRE, Q).contains("off this QING's board"))
	var loose := Multicall.encode([{"target": WORLD, "allow_failure": true, "data": String(WorldMoves.code_tx(WORLD, CENTRE, 0, 1, Q)["data"])}])
	check(ClaimBatch.verify(Contracts.MULTICALL3, loose, WORLD, CENTRE, Q).contains("allowFailure"))
	eq(ClaimBatch.tx(WORLD, CENTRE, [], Q), {})


func _mint(to: String) -> Dictionary:
	return {"address": VITUS, "topics": [Contracts.TOPIC_TRANSFER, WorldClaims.ZERO_TOPIC, "0x" + "0".repeat(24) + to.trim_prefix("0x")], "data": "0x9"}


func test_what_the_receipt_proves() -> void:
	var t := ClaimBatch.tx(WORLD, CENTRE, [Vector2i(-1, 0), Vector2i(0, 2)], Q)
	var mined := {"to": t["to"], "from": ME, "input": t["data"], "hash": "0xc"}
	var rc := {"status": "0x1", "transactionHash": "0xc", "blockNumber": "0x10", "transactionIndex": "0x0", "logs": [_mint(ME), _mint(ME)]}
	eq(ClaimBatch.verdict(mined, rc, WORLD, VITUS, 2)["taken"], 2)
	rc["logs"] = []
	check(String(ClaimBatch.verdict(mined, rc, WORLD, VITUS, 2)["words"]).begins_with("NO TAKE"))
	rc["logs"] = [_mint(ME)]
	eq(ClaimBatch.verdict(mined, rc, WORLD, VITUS, 2)["taken"], -1, "a part take is not attributed")
	rc["status"] = "0x0"
	eq(ClaimBatch.verdict(mined, rc, WORLD, VITUS, 2)["taken"], 0)
	check(ClaimBatch.offer_line(12).contains("26.4M gas"))
