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
	eq(l.size(), 6)
	eq(String(l[0]), FourOrders.HEAD)
	eq(String(l[1]), " I    Guardian      your LAU Everest92: the effort source")
	eq(String(l[2]), " II   Skill         Σ Epibar 10,548,503 in 2 QINGs (block 28265699)")
	eq(String(l[3]), " III  Motivation    Σ Hypobar 570,348: it raises towns")
	eq(String(l[4]), " IV   Regimes       not deployed (GWAT, WORLD)")
	eq(String(l[5]), FourOrders.INDENT + "a Charge would roll below 1.5 Fomalhaute (your LAU, block 28265699)")
	eq(String(l[5]).find("a Charge"), String(l[4]).find("not deployed"), "the second line sits under the order's words")


func test_unread_is_a_dash_and_none_is_said_plainly() -> void:
	var u := FourOrders.lines({"lau_read": false, "bars": {}, "bars_block": -1})
	eq(String(u[1]).ends_with("—"), true, "an unread LAU is no 'none'")
	eq(String(u[2]).ends_with("Σ Epibar —"), true)
	eq(String(u[3]).ends_with("Σ Hypobar —"), true, "unread bars are never 0")
	eq(String(u[5]).ends_with("Fomalhaute on your LAU —"), true)
	var none := FourOrders.lines({"lau_read": true, "lau": "", "bars": {}, "bars_block": 28265699})
	eq(String(none[1]).ends_with("none yet: the beginning forges your LAU"), true)
	eq(String(none[2]).ends_with("Σ Epibar 0: no bars yet (a Su gives both)"), true)
	eq(String(none[5]).ends_with("no LAU to hold Fomalhaute: a Charge needs one"), true)
	var fz := FourOrders.lines({"lau_read": true, "lau": "0x1111111111111111111111111111111111111111", "bars": {},
		"bars_block": 5, "fomal": PackedInt64Array(), "fomal_read": true, "block": 5})
	eq(String(fz[5]).ends_with("0 Fomalhaute on your LAU: a Charge would be 0 (block 5)"), true)
	var fu := FourOrders.lines({"lau_read": true, "lau": "0x1111111111111111111111111111111111111111", "bars": {},
		"bars_block": 5, "fomal": PackedInt64Array(), "fomal_read": false, "block": 5})
	eq(String(fu[5]).ends_with("Fomalhaute on your LAU — (a Charge rolls below it)"), true, "a failed read is no 0")
