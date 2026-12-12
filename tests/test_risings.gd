extends TestCase
## A town's risings (WP 21.3): the block each tier was reached (halving a block range on a total that never falls) and
## whose Su did it (the block's own transactions); kept for good once found, never guessed.

const Q := "0x400b55bd0859954d673aba0f5e350d78d8a885ac"  # HoneyPot
const A := "0xb15cdd0084e492ebe16a1858e8c578c3c369cd99"
const B := "0x2222222222222222222222222222222222222222"
const PATH := "user://test_risings.cfg"


func _b(s: String) -> PackedInt64Array:
	return BigInt.from_decimal(s)


func test_halving_finds_the_first_block_past_the_line() -> void:
	# A total that never falls, crossing 10,000 at block 26,913,426 (HoneyPot, read 2026-12-09).
	var total := func(b: int) -> int: return 64557 if b >= 26913426 else 1185
	var lo := Risings.LOW_BLOCK
	var hi := 28265430
	var reads := 0
	while true:
		var m := Risings.mid(lo, hi)
		if m < 0:
			break
		reads += 1
		if int(total.call(m)) >= 10000:
			hi = m
		else:
			lo = m
	eq(hi, 26913426)
	check(reads <= 25, "about 25 reads from the start (%d)" % reads)
	eq(Risings.mid(5, 6), -1)


func test_missing_and_thresholds() -> void:
	eq(Risings.missing(_b("444789"), {}), [1, 2], "a Settlement has reached Outpost and Settlement")
	eq(Risings.missing(_b("444789"), {1: {}}), [2])
	eq(Risings.missing(PackedInt64Array(), {}), [], "Wild has reached nothing")
	eq(Risings.missing(null, {}), [], "unread: nothing to look for")
	eq(BigInt.to_decimal(Risings.threshold(1)), "1")
	eq(BigInt.to_decimal(Risings.threshold(2)), "10000")
	eq(BigInt.to_decimal(Risings.threshold(5)), "1000000000")


func test_the_block_names_the_su() -> void:
	var su := Stoke.su_data(Q)
	var stoke := Stoke.tx(Q, 3)
	var txs := [
		{"hash": "0x01", "from": B, "to": Contracts.CHOA, "input": "0x12345678"},
		{"hash": "0x02", "from": A, "to": Contracts.CHEON, "input": su},
		{"hash": "0x03", "from": B, "to": stoke["to"], "input": stoke["data"]},
		{"hash": "0x04", "from": "0x" + "9".repeat(40), "to": Contracts.CHEON, "input": su},  # not a known player
	]
	var known := {A: true, B: true}
	var sus := Risings.su_in(txs, Q, known)
	eq(sus.map(func(s): return s["hash"]), ["0x02", "0x03"])
	eq(int(sus[1]["n"]), 3, "a stoke counts its Su")
	var r := Risings.record(2, 26913426, sus)
	eq(r["by"], A)
	eq(r["tx"], "0x02")
	eq(int(r["others"]), 1)
	var name_of := func(w: String) -> String: return "Ann" if w == A else w.left(6)
	eq(Risings.line(r, name_of), "SETTLEMENT · block 26,913,426 · by Ann (+1 in the same block)")
	var none := Risings.record(1, 100, [])
	eq(Risings.line(none, name_of), "OUTPOST · block 100 · raiser —", "no known player's Su: no name")


func test_the_moment_says_who() -> void:
	var r := Risings.record(3, 28300000, [{"hash": "0x05", "from": A, "n": 9}])
	var name_of := func(w: String) -> String: return "Ann"
	eq(Risings.moment("HoneyPot QING", r, A, name_of), ["HONEYPOT QING ROSE TO A TOWN", "block 28,300,000 · by you"])
	eq(Risings.moment("HoneyPot QING", r, B, name_of)[1], "block 28,300,000 · by Ann")


func test_the_book_keeps_a_rising() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	eq(Risings.load_book(Q, PATH), {})
	Risings.keep(Q, Risings.record(2, 26913426, [{"hash": "0x02", "from": A, "n": 1}]), PATH)
	var book := Risings.load_book(Q.to_upper().replace("0X", "0x"), PATH)
	eq(book.keys(), [2])
	eq(int(book[2]["block"]), 26913426)
	eq(book[2]["by"], A)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## The shipped risings (tools/update_risings.gd): checked record by record; a tool's own book never starts from them.
func test_the_shipped_risings_are_checked() -> void:
	var good := {"tier": 2, "block": 26913426, "by": "0xb15c0000000000000000000000000000009cd99a",
		"tx": "0x" + "e6b0".repeat(16), "others": 0}
	var text := JSON.stringify({"block": 28265430, "towns": {
		"0x400b55bd0859954d673aba0f5e350d78d8a885ac": {"2": good,
			"1": {"tier": 1, "block": 16000000, "by": "", "tx": "", "others": 0},  # before LOW_BLOCK: dropped
			"3": {"tier": 4, "block": 27000000, "by": "", "tx": "", "others": 0}},  # key ≠ tier: dropped
		"0xnot-an-address": {"1": good}}})
	var sh := Risings.parse_shipped(text)
	eq(sh.keys(), ["0x400b55bd0859954d673aba0f5e350d78d8a885ac"])
	var b: Dictionary = sh["0x400b55bd0859954d673aba0f5e350d78d8a885ac"]
	eq(b.keys(), [2])
	eq(int(b[2]["block"]), 26913426)
	eq(Risings.valid({"tier": 2, "block": 26913426, "by": "0xzz", "tx": "", "others": 0}), false, "a raiser is an address")
	eq(Risings.valid({"tier": 9, "block": 26913426, "by": "", "tx": "", "others": 0}), false, "no tier past Capital")
	eq(Risings.parse_shipped(""), {}, "no file: the town reads its own")
	eq(Risings.parse_shipped("[1,2]"), {})
	# A tool's throwaway book (any path but the player's) never starts from the shipped file.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	eq(Risings.load_book("0x400b55bd0859954d673aba0f5e350d78d8a885ac", PATH), {})


## The Room's wall signs fit their lines: a two-tier plaque is a short board, a full season board stops at its size.
func test_wall_signs_fit_their_lines() -> void:
	eq(TerritoryCore.sign_height(3), 0.09 + 3 * TerritoryCore.SIGN_LINE + 0.12)
	eq(TerritoryCore.sign_height(1), 0.5, "never a sliver")
	eq(TerritoryCore.sign_height(40), TerritoryCore.SIGN_SIZE.y)


## A block with a contract creation (its "to" is null) still names the Su in it.
func test_a_contract_creation_in_the_block_is_no_error() -> void:
	var su := Abi.encode_call(Moves.SU, [Q])
	var txs := [{"hash": "0x01", "from": B, "to": null, "input": "0x6080"},
		{"hash": "0x02", "from": A, "to": Contracts.CHEON, "input": su}]
	var got := Risings.su_in(txs, Q, {A: true})
	eq(got.size(), 1)
	eq(got[0]["from"], A)


## A Su made through a player's own contract (2026-12-09: RatKing's City and Capital by 0x530c…'s batcher, 20 Su a
## call): the tx names the QING in its calldata and its receipt holds the sender's YUE reactions, one a Su.
func test_a_su_through_a_contract_names_its_raiser() -> void:
	var yue := "0x3333333333333333333333333333333333333333"
	var batcher := "0x3f5b4e0e8430ce5aceeee0a84a95a1df387e7b38"
	var input := "0x93c5dc5a" + Q.substr(2).lpad(64, "0") + "14".lpad(64, "0")
	var txs := [{"hash": "0xaa", "from": B, "to": batcher, "input": input},  # not a known player
		{"hash": "0xbb", "from": A, "to": batcher, "input": "0x1234"},  # doesn't name the QING
		{"hash": "0xcc", "from": A, "to": batcher, "input": input}]
	var known := {A: yue}
	eq(Risings.su_in(txs, Q, known), [], "no direct Su")
	var c := Risings.relayed_candidates(txs, Q, known, [])
	eq(c, [{"hash": "0xcc", "from": A}])
	var pad := func(a: String) -> String: return "0x" + a.substr(2).lpad(64, "0")
	var react := {"address": yue, "topics": [Stoke.TRANSFER, pad.call(yue), pad.call(A)], "data": "0x01"}
	var receipt := {"status": "0x1", "logs": [react, react, react]}
	var s := Risings.relayed(c[0], receipt, yue)
	eq(s, {"hash": "0xcc", "from": A, "n": 3})
	eq(Risings.record(4, 26189644, [s])["by"], A)
	eq(Risings.relayed(c[0], {"status": "0x0", "logs": [react]}, yue), {}, "a failed tx made no Su")
	eq(Risings.relayed(c[0], {"status": "0x1", "logs": []}, yue), {}, "no reaction, no Su")
