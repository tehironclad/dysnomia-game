extends TestCase
## WP 21.5, fuel the town: what fuel buys in Su, the owner's right on the same line, the stuck list. The numbers are
## HoneyPot QING and Qingston as read on 2026-12-09 at block 28,265,767 (Fornax.balanceOf(QING), the registry's Entropy).

const HONEY_E := "16080655927884"
const HONEY_FQ := "1019069360000000000"
const QSTON_E := "254462331688392"


func _b(n: String) -> PackedInt64Array:
	return BigInt.from_decimal(n)


func _honey() -> Dictionary:
	return TownRise.of(_b("444789"), VenueActions.omega_of(_b(HONEY_FQ), _b(HONEY_E)))


func test_a_small_lift_buys_no_su_at_honeypot() -> void:
	var r := _honey()
	eq(int(r["su"]), 9)
	eq(FuelOffer.lift_line(r, 1), "+1 Ω: still 9 Su")
	eq(FuelOffer.lift_line(r, 5), "+5 Ω: still 9 Su")


func test_the_offers_are_in_su() -> void:
	var r := _honey()
	var o := FuelOffer.offers(r, _b(HONEY_FQ), _b(HONEY_E))
	eq(o.size(), 2)
	eq(int(o[0]["su"]), 8)
	eq(BigInt.to_decimal(o[0]["extra"]), "6030", "⌈555,211 ÷ 8⌉ = 69,402 − 63,372")
	eq(BigInt.to_decimal(o[0]["fornax"]), "96960322707005368", "6,030 × E − (Fornax mod E)")
	eq(int(o[1]["su"]), 1)
	eq(BigInt.to_decimal(o[1]["extra"]), "491839")
	eq(BigInt.to_decimal(o[1]["fornax"]), "7909087698376403524")
	var l := FuelOffer.line(o[0], r)
	check(l.begins_with("8 Su to a Town (one Su fewer): +6,030 Ω · 0.0969"), l)
	check(l.ends_with("its owners can withdraw it"), "the owner's right is on the same line")
	check(FuelOffer.button(o[0]).begins_with("Fuel: 8 Su (0.0969"), FuelOffer.button(o[0]))
	# The amount is exact: Ω lands on 69,402, and one Fornax wei less would not.
	var after := BigInt.add(_b(HONEY_FQ), o[0]["fornax"])
	eq(BigInt.to_decimal(VenueActions.omega_of(after, _b(HONEY_E))), "69402")
	eq(BigInt.to_decimal(VenueActions.omega_of(BigInt.sub(after, BigInt.from_int(1)), _b(HONEY_E))), "69401")


func test_a_stuck_town_is_offered_one_stoke() -> void:
	# Qingston: 53,167,639 Hypobar (a Town), the QING holds no Fornax: Ω 0.
	var r := TownRise.of(_b("53167639"), PackedInt64Array())
	eq(String(r["state"]), "no_fuel")
	var o := FuelOffer.offers(r, PackedInt64Array(), _b(QSTON_E))
	eq(int(o[0]["su"]), Stoke.MAX)
	eq(String(o[0]["why"]), "one stoke")
	eq(BigInt.to_decimal(o[0]["extra"]), "1873295")
	eq(BigInt.to_decimal(o[0]["fornax"]), "476683013640206291640")
	eq(FuelOffer.lift_line(r, 1), "+1 Ω: 46,832,361 Su to a City (a Su adds nothing now)")


func test_no_offer_when_one_su_raises_it_or_unread() -> void:
	# 1 Su away: nothing to buy.
	var r := TownRise.of(_b("990000"), _b("20000"))
	eq(int(r["su"]), 1)
	eq(FuelOffer.offers(r, _b("0"), _b("5")).size(), 0)
	eq(FuelOffer.offers(TownRise.of(null, null), _b("0"), _b("5")).size(), 0)
	eq(FuelOffer.offers(_honey(), _b(HONEY_FQ), PackedInt64Array()).size(), 0, "no Entropy read, no offer")
	eq(FuelOffer.lift_line(TownRise.of(null, null), 1), "+1 Ω: —")


func test_two_su_away_has_one_offer() -> void:
	var r := TownRise.of(_b("990000"), _b("6000"))
	eq(int(r["su"]), 2)
	var o := FuelOffer.offers(r, _b("0"), _b("7"))
	eq(o.size(), 1, "one Su fewer is one Su")
	eq(int(o[0]["su"]), 1)


func test_the_stuck_list() -> void:
	var towns := [{"address": "0xA", "name": "Qingston", "total": _b("53167639")},
		{"address": "0xb", "name": "Shell City", "total": _b("12204087")},
		{"address": "0xc", "name": "HoneyPot QING", "total": _b("444789")},
		{"address": "0xd", "name": "Unread", "total": _b("5")},
		{"address": "0xe", "name": "Empty", "total": _b("0")}]
	var s := FuelOffer.stuck(towns, {"0xa": PackedInt64Array(), "0xb": PackedInt64Array(), "0xc": _b("63372"), "0xe": PackedInt64Array()})
	eq(s.size(), 2, "Ω read zero with bars; an unread Ω is never called stuck, and no bars is no town")
	eq(String(s[0]["name"]), "Qingston", "closest to rising first (46.8M to go vs 87.8M)")
	eq(FuelOffer.stuck_line(s[0]), "Qingston · a Town · needs fuel to rise to a City")
