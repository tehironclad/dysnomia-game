extends TestCase
## WP 21.9, her four orders on your card: Guardian = your LAU, Skill = Σ Epibar, Motivation = Σ Hypobar, Regimes = not
## deployed (a WORLD Charge rolls below the Fomalhaute on your LAU). Unread is "—", never 0.


func _b(n: String) -> PackedInt64Array:
	return BigInt.from_decimal(n)


func test_a_player_with_bars_and_fomalhaute() -> void:
	var f := {"lau_read": true, "lau": "0x1111111111111111111111111111111111111111", "lau_name": "Everest92",
		"bars": {"0xa": [_b("444789"), _b("10000000")], "0xb": [_b("125559"), _b("548503")]}, "bars_block": 28265699,
		"fomal": _b("1500000000000000000"), "fomal_read": true, "block": 28265699}
	var l := FourOrders.lines(f)
	eq(l, [FourOrders.HEAD,
		" I   Guardian: your LAU Everest92:",
		"     the effort source",
		" II  Skill: Σ Epibar 10,548,503",
		"     in 2 QINGs (block 28265699)",
		" III Motivation:",
		"     Σ Hypobar 570,348:",
		"     it raises towns",
		" IV  Regimes: not deployed (GWAT)",
		"     a WORLD Charge rolls below",
		"     your LAU's Fomalhaute: 1.5",
		"     (block 28265699)"])
	for x in l:
		eq(String(x).length() <= FourOrders.WIDTH, true, "no line wraps in the card's column: " + String(x))
		eq(String(x).find(FourOrders.NB), -1, "the no-break spaces are written out")


func test_a_long_word_keeps_its_own_line_and_hangs() -> void:
	eq(FourOrders.hang(" I   Guardian:", "your\u00a0LAU\u00a0Everest92-and-more: x", 34),
		[" I   Guardian:", "     your LAU Everest92-and-more:", "     x"])
	eq(FourOrders.hang("    ", "abcdefghijklmnopqrstuvwxyzabcdefghijklmnop", 34), ["     abcdefghijklmnopqrstuvwxyzabcdefghijklmnop"],
		"an overlong word is never left behind an empty line")


func test_unread_is_a_dash_and_none_is_said_plainly() -> void:
	var u := FourOrders.lines({"lau_read": false, "bars": {}, "bars_block": -1})
	eq(u, [FourOrders.HEAD, " I   Guardian: —", " II  Skill: Σ Epibar —", " III Motivation: Σ Hypobar —",
		" IV  Regimes: not deployed (GWAT)", "     Fomalhaute on your LAU —"], "unread is a dash, never 0 or 'none'")
	var none := FourOrders.lines({"lau_read": true, "lau": "", "bars": {}, "bars_block": 28265699})
	var nt := "\n".join(none)
	eq(nt.contains(" I   Guardian: none yet: the\n     beginning forges your LAU"), true)
	eq(nt.contains(" II  Skill: Σ Epibar 0: no bars\n     yet (a Su gives both)"), true)
	eq(nt.ends_with("no LAU to hold Fomalhaute: a\n     WORLD Charge needs one"), true)
	var fz := FourOrders.lines({"lau_read": true, "lau": "0x1111111111111111111111111111111111111111", "bars": {},
		"bars_block": 5, "fomal": PackedInt64Array(), "fomal_read": true, "block": 5})
	eq("\n".join(fz).ends_with("     your LAU holds no Fomalhaute:\n     a WORLD Charge would be 0\n     (block 5)"), true)
	var fu := FourOrders.lines({"lau_read": true, "lau": "0x1111111111111111111111111111111111111111", "bars": {},
		"bars_block": 5, "fomal": PackedInt64Array(), "fomal_read": false, "block": 5})
	eq("\n".join(fu).ends_with("Fomalhaute on your LAU — (a\n     WORLD Charge rolls below it)"), true, "a failed read is no 0")
