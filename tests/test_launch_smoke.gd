extends TestCase
## Phase 14.4 (LEARNINGS §81): the launch-day smoke's verdicts. The revert data is built as the contract would encode it.

const LAT := "-0x5f3e2a"
const LON := "0x1c00ff"


func _oor(a, b, yeo: int) -> Dictionary:
	var data := "0x0efe67cb" + BigInt.signed_to_word(a) + BigInt.signed_to_word(b) + BigInt.to_word(BigInt.from_int(yeo))
	return Abi.decode_revert(data)


func test_order_from_out_of_range() -> void:
	eq(LaunchSmoke.order(_oor(LAT, LON, 3), LAT, LON)["answer"], "registry", "the contract names (lat_word, lon_word)")
	eq(LaunchSmoke.order(_oor(LON, LAT, 3), LAT, LON)["answer"], "swapped", "the contract names (lon_word, lat_word)")
	eq(LaunchSmoke.order(_oor("0x1", "0x2", 3), LAT, LON)["answer"], "", "neither")
	eq(LaunchSmoke.order({"name": "Panic", "message": "Panic 0x12"}, LAT, LON)["answer"], "", "Beat panicked first")
	eq(LaunchSmoke.centre_args("registry", LAT, LON), [LAT, LON], "registry order")
	eq(LaunchSmoke.centre_args("", LAT, LON), [LON, LAT], "unconfirmed: the order code_call has always used")
	check(LaunchSmoke.same_signed("-0x0", "0x0"), "minus zero is zero")
	check(not LaunchSmoke.same_signed("-0x5", "0x5"), "signs differ")


func test_push() -> void:
	eq(LaunchSmoke.push({"ok": false, "why": "Panic"})["answer"], "", "Code did not run")
	eq(LaunchSmoke.push({"ok": true, "bun": "0x0"})["answer"], "", "nothing taken")
	var r := {"ok": true, "bun": "0x42", "buzz": "0x3", "tail0": "0x3", "vitus_before": "0x0", "vitus_after": "0xe", "deimos": "0x3"}
	eq(LaunchSmoke.push(r)["answer"], "as-read", "Bun > 0 and Buzz = Tail(QING, 0)")
	r["tail0"] = "0x0"
	eq(LaunchSmoke.push(r)["answer"], "differs", "Tail does not see the credit")


func test_mark() -> void:
	eq(LaunchSmoke.mark([], [0])["answer"], "", "no series")
	eq(LaunchSmoke.mark([9, 4, 2], [0, 5, 10, 15])["answer"], "none", "a lower roll still struck")
	eq(LaunchSmoke.mark([9, 4, 2], [0, 5, 5, 5])["answer"], "high-water", "a lower roll after a strike minted nothing")
	eq(LaunchSmoke.mark([1, 4, 9], [0, 5, 10, 15])["answer"], "", "every roll rose: not settled")
	eq(LaunchSmoke.mark([9, 4, 2], [0, 0, 0, 0])["answer"], "", "nothing minted")


func test_noop() -> void:
	eq(LaunchSmoke.noop(true, {})["answer"], "silent", "WORLD guards Beat")
	eq(LaunchSmoke.noop(false, {"name": "Panic", "message": "Panic 0x12"})["answer"], "reverts", "Beat panics first")
	eq(LaunchSmoke.noop(false, {"name": "OutOfRange", "message": "x"})["answer"], "", "something else")


func test_balance_slot() -> void:
	# keccak256(abi.encode(address, 1)) by ethers (entropy-ai-pulse lib/vendor), 2026-12-08.
	eq(LaunchSmoke.balance_slot("0x18f621662d6a1f23700ea32d146b32195dc33111"),
		"0x73a2f2b6779d24ab29a3a49b7d8b96a43e5d241cd97917958c3de722960516cd", "mapping slot 1")
