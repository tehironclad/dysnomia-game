extends TestCase
## WP 21.1, the next rising: tier gaps, Su at Ω, "needs fuel", the fuel that brings a rising within N Su, crossings.
## The towns are the ones measured on 2026-12-09 (docs/DESIGN_SEASONS_2026-12-09.md §1).


func _b(n: String) -> PackedInt64Array:
	return BigInt.from_decimal(n)


func test_honeypot_is_nine_su_from_town() -> void:
	# HoneyPot QING at block 28,265,430: 444,789 Hypobar (Settlement), Ω 63,372.
	var r := TownRise.of(_b("444789"), _b("63372"))
	eq(String(r["state"]), "ok")
	eq(Development.tier_name(int(r["tier"])), "Settlement")
	eq(Development.tier_name(int(r["next"])), "Town")
	eq(BigInt.to_decimal(r["gap"]), "555211")
	eq(int(r["su"]), 9, "⌈555,211 ÷ 63,372⌉")
	eq(TownRise.line(r, "HoneyPot"), "HoneyPot rises to a Town in 9 Su")
	check(TownRise.detail(r).begins_with("555,211 Hypobar to go · Ω 63,372 a Su"), TownRise.detail(r))


func test_a_town_with_no_fuel_says_so() -> void:
	# Qingston: 53,167,639 Hypobar (Town), Ω 0.
	var r := TownRise.of(_b("53167639"), PackedInt64Array())
	eq(String(r["state"]), "no_fuel")
	eq(int(r["su"]), -1)
	eq(TownRise.line(r, "Qingston"), "Qingston needs fuel to rise to a City")
	check(TownRise.detail(r).find("its owner can withdraw it") >= 0, "the owner's right to withdraw is said")
	# Fuel of +1 Ω makes it the whole gap in Su.
	eq(TownRise.su_with(r, _b("1")), 46832361)


func test_unread_is_a_dash_never_a_guess() -> void:
	var r := TownRise.of(null, _b("5"))
	eq(String(r["state"]), "unread")
	eq(TownRise.line(r, "X"), "X: next rising —")
	var r2 := TownRise.of(_b("100"), null)
	eq(String(r2["state"]), "unread", "a known gap with an unread Ω is still unread")
	eq(BigInt.to_decimal(r2["gap"]), "9900")
	eq(TownRise.su_with(r2, _b("10")), -1)


func test_a_capital_is_the_top() -> void:
	var r := TownRise.of(_b("1145311757"), _b("875634"))
	eq(String(r["state"]), "top")
	eq(TownRise.line(r, "RatKing"), "RatKing is a Capital: the top")


func test_fuel_for_brings_the_rising_within_n_su() -> void:
	# Illinois Coin: 2,756 Hypobar, Ω 26 → 279 Su to Settlement (10,000).
	var r := TownRise.of(_b("2756"), _b("26"))
	eq(int(r["su"]), 279)
	var extra := TownRise.fuel_for(r, 25)
	eq(BigInt.to_decimal(extra), "264", "⌈7,244 ÷ 25⌉ = 290, less Ω 26")
	eq(TownRise.su_with(r, extra), 25)
	eq(TownRise.su_with(r, BigInt.sub(extra, _b("1"))), 26, "one Ω less is not enough")
	check(TownRise.fuel_for(r, 300).is_empty(), "already within 300 Su: no fuel needed")


func test_a_wild_town_is_one_su_from_outpost() -> void:
	var r := TownRise.of(PackedInt64Array(), _b("49"))
	eq(Development.tier_name(int(r["tier"])), "Wild")
	eq(int(r["su"]), 1)
	eq(TownRise.line(r, "Geoff"), "Geoff rises to an Outpost in 1 Su")


func test_crossed_names_the_tier_risen_to() -> void:
	eq(TownRise.crossed(_b("444789"), _b("1015137")), 3, "Settlement → Town")
	eq(TownRise.crossed(_b("444789"), _b("508161")), -1, "no line crossed")
	eq(TownRise.crossed(null, _b("10")), -1, "unread before: no claim")
	eq(TownRise.crossed(PackedInt64Array(), _b("1")), 1, "Wild → Outpost")


func test_the_sign_and_the_compass() -> void:
	var r := TownRise.of(_b("444789"), _b("63372"))
	eq(TownRise.sign_line(r, 28265538), "555,211 Hypobar to go · Ω 63,372 a Su · block 28,265,538")
	eq(TownRise.compass_mark(r), "▲9")
	eq(TownRise.sign_title(r), "RISES TO A TOWN IN 9 SU")
	eq(TownRise.sign_title(TownRise.of(_b("2756"), _b("0"))), "NEEDS FUEL TO RISE TO A SETTLEMENT")
	eq(TownRise.sign_title(TownRise.of(null, null)), "NEXT RISING —")
	eq(TownRise.gives(r), "At a Town: %s." % Development.TIERS[3]["what"])
	var far := TownRise.of(_b("2756"), _b("1"))
	eq(TownRise.compass_mark(far), "▲", "past 999 Su the mark has no count")
	var dry := TownRise.of(_b("2756"), _b("0"))
	eq(TownRise.compass_mark(dry), "", "no fuel: no mark")
	eq(TownRise.sign_line(dry, -1), "7,244 Hypobar to go · Ω 0: a Su adds nothing")
	var unread := TownRise.of(null, null)
	eq(TownRise.sign_line(unread, 5), "—")
	eq(TownRise.gives(unread), "")
	eq(TownRise.gives(TownRise.of(_b("1145311757"), _b("1"))), "", "the top gives nothing more")


func test_closest_to_rising_and_explore_goes_there() -> void:
	# 2026-12-09: HoneyPot 9 Su to a Town (Ω 63,372); Misteri Tal-Ferħ 7 Su to a Settlement (7,660 Hypobar, Ω 383);
	# Qingston stuck (Ω 0); one unread.
	var towns := [{"address": "0x01", "name": "HoneyPot QING", "total": _b("444789")},
		{"address": "0x02", "name": "Misteri", "total": _b("7660")},
		{"address": "0x03", "name": "Qingston", "total": _b("53167639")},
		{"address": "0x04", "name": "Unread", "total": _b("5")}]
	var c := TownRise.closest(towns, {"0x01": _b("63372"), "0x02": _b("383"), "0x03": PackedInt64Array()})
	eq(c.size(), 2, "only towns a Su raises; a stuck or unread town is not close")
	eq(String(c[0]["name"]), "Misteri")
	eq(int(c[0]["rise"]["su"]), 7, "⌈2,340 ÷ 383⌉")
	var all := [{"address": "0x01", "name": "HoneyPot QING"}, {"address": "0x02", "name": "Misteri"}]
	var p := LivelyPick.pick([], all, [], 0, [{"qing": "0x01", "last_block": 9}], c)
	eq(String(p["address"]), "0x02", "a town close to rising comes before the last talk")
	eq(String(p["why"]), "rises to a Settlement in 7 Su")
	var busy := LivelyPick.pick([{"room": "0x01", "players": 2}], all, [], 0, [], c)
	eq(String(busy["address"]), "0x01", "players online still come first")
