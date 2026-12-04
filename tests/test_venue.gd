extends TestCase
## The venue moves' pure rules (VenueActions) and their selectors.


func test_fuel_amount_lifts_omega_exactly() -> void:
	var e := BigInt.from_decimal("393752164582214")
	var fq := BigInt.from_decimal("10000000000000000000")  # 10 Fornax in wei
	var k1 := VenueActions.fuel_amount(fq, e, 1)
	var after := BigInt.add(fq, k1)
	eq(BigInt.to_decimal(VenueActions.omega_of(after, e)), BigInt.to_decimal(BigInt.add(VenueActions.omega_of(fq, e), BigInt.from_int(1))), "+1 Ω")
	check(BigInt.cmp(k1, e) <= 0, "never more than one Entropy for +1")
	var k5 := VenueActions.fuel_amount(fq, e, 5)
	eq(BigInt.to_decimal(VenueActions.omega_of(BigInt.add(fq, k5), e)), BigInt.to_decimal(BigInt.add(VenueActions.omega_of(fq, e), BigInt.from_int(5))), "+5 Ω")
	eq(VenueActions.fuel_amount(fq, PackedInt64Array(), 1), PackedInt64Array(), "no entropy: nothing")
	eq(VenueActions.omega_of(fq, PackedInt64Array()), PackedInt64Array())


func test_cover_wei_and_addresses() -> void:
	eq(VenueActions.cover_wei("3", 18), "3000000000000000000")
	eq(VenueActions.cover_wei("0", 18), "0")
	eq(VenueActions.cover_wei("12", 0), "12")
	eq(VenueActions.cover_wei("-1", 18), "")
	eq(VenueActions.cover_wei("1.5", 18), "")
	eq(VenueActions.cover_wei("", 18), "")
	check(VenueActions.is_address("0xd127839b83cbf537c29b7d268c135f745a0da2e8"))
	check(not VenueActions.is_address("RatKing") and not VenueActions.is_address("0x12"))


func test_venue_selectors_are_known() -> void:
	for sig in ["bouncer(address)", "setCoverCharge(uint256)", "setGuestlist(address)", "setStaff(address,bool)", "NoCROWS()"]:
		check(Contracts.SELECTORS.has(sig), "%s listed" % sig)
	eq(Contracts.selector("setCoverCharge(uint256)"), "0x7dfe96f3")
	eq(Contracts.selector("bouncer(address)"), "0x37d74ffe")
	check(Contracts.ERRORS.has("0xb6c14f53"), "BouncerUnauthorized decodes")
	eq(Prices.TIP, 1)
