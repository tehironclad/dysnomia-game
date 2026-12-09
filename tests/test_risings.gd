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
