extends TestCase
## WP 24.1: the drive. Who is raising a town toward its next tier, from each known player's Hypobar here at the block the
## town reached its current tier and now. Unread is "—", never a guess.

const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const C := "0x3333333333333333333333333333333333333333"


func _bi(n: int) -> PackedInt64Array:
	return BigInt.from_int(n)


func test_start_block() -> void:
	var book := {1: {"tier": 1, "block": 25000000}, 2: {"tier": 2, "block": 26913426}}
	eq(TownDrive.start_of(book, 2), 26913426, "a Settlement drives from the block it became one")
	eq(TownDrive.start_of(book, 0), Risings.LOW_BLOCK, "Wild drives from before any contract")
	eq(TownDrive.start_of(book, 3), -1, "a rising not found: unknown, never guessed")
	eq(TownDrive.start_of({}, -1), -1)


func test_the_helpers() -> void:
	# HoneyPot as measured (a Settlement, 9 Su of Ω 63,372 to a Town): 444,789 Hypobar now.
	var rise := TownRise.of(_bi(444789), _bi(63372))
	eq(int(rise["su"]), 9)
	var before := {A: _bi(64557), B: _bi(1185)}
	var now := {A: _bi(254673), B: _bi(1185), C: _bi(189931)}  # B added nothing; C is new here
	var d := TownDrive.of(rise, 26913426, before, now)
	eq(d["state"], "ok")
	eq(d["helpers"], 2, "only those who added count")
	eq(BigInt.to_decimal(d["added"]), "380047", "how far the town came since")
	eq(d["rows"][0]["wallet"], A, "most added first")
	eq(BigInt.to_decimal(d["rows"][0]["added"]), "190116")
	eq(d["rows"][0]["permille"], 500, "A's share of the drive")
	eq(d["rows"][1]["wallet"], C, "a newcomer's whole bar is what they added")
	eq(d["progress"], 439, "(444,789 − 10,000) ÷ (1,000,000 − 10,000)")
	eq(TownDrive.mine(d, C), {"rank": 2, "added": _bi(189931)})
	eq(TownDrive.mine(d, B)["rank"], 0, "not helping this drive")
	eq(TownDrive.sign_line(d), "2 raising it since block 26,913,426")
	eq(TownDrive.now_suffix(d, A), " · you and 1 other")
	eq(TownDrive.now_suffix(d, B), " · 2 raising it")
	var names := func(w): return {A: "ann", B: "bob", C: "cyd"}[w]
	eq(TownDrive.board(d, names, C), ["THE DRIVE TO A TOWN · 43 %", "since block 26,913,426:",
		"1. ann +190,116 (50 %)", "2. you +189,931 (49 %)"])
	eq(TownDrive.board(d, names, C, 1), ["THE DRIVE TO A TOWN · 43 %", "since block 26,913,426:", "1. ann +190,116 (50 %)", "+1 more"],
		"as many as the plaque has room for")
	eq(TownDrive.helpers_line(d, A, names), "with cyd", "the raiser is named by the rising, not twice")
	eq(TownDrive.helpers_line(d, B, names, C), "with ann and you")


func test_nobody_yet_and_unread() -> void:
	var rise := TownRise.of(_bi(64557), _bi(63372))
	var d := TownDrive.of(rise, 26913426, {A: _bi(64557)}, {A: _bi(64557)})
	eq([d["state"], d["helpers"]], ["ok", 0])
	eq(TownDrive.now_suffix(d, A), " · be the first")
	eq(TownDrive.board(d, func(w): return w)[2], "nobody yet: any Su here counts")
	eq(TownDrive.of(rise, 26913426, null, {A: _bi(1)})["state"], "unread", "a failed read at the start: —")
	eq(TownDrive.of(rise, -1, {}, {})["state"], "unread", "no start block: —")
	eq(TownDrive.sign_line(TownDrive.of(rise, -1, {}, {})), "")
	eq(TownDrive.board(TownDrive.of(rise, -1, {}, {}), func(w): return w), [])
	var top := TownRise.of(BigInt.from_decimal("2000000000"), _bi(1))
	eq(TownDrive.of(top, 5, {}, {})["state"], "top", "a Capital has no next tier")
	eq(TownDrive.of(TownRise.of(null, null), 5, {}, {})["state"], "unread")


func test_many_helpers() -> void:
	var rise := TownRise.of(_bi(500000), _bi(1000))
	var now := {}
	for i in 8:
		now["0x%040x" % (i + 1)] = _bi((i + 1) * 1000)
	var d := TownDrive.of(rise, 100, {}, now)
	var lines := TownDrive.board(d, func(w): return w.right(2))
	eq(lines.size(), 2 + TownDrive.TOP + 1, "the top five, then how many more")
	eq(lines[-1], "+3 more")
	eq(TownDrive.share(4), "<1 %", "a small part is still a part")
	eq(TownDrive.share(500), "50 %")
	eq(TownDrive.helpers_line(d, "0x%040x" % 8, func(w): return w.right(2)), "with 07, 06 and 5 more")
