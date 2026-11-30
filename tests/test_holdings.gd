extends TestCase
## "Where to keep it" (HoldingsMoves, pure) and the venue command parser.

const W := "0x18f621662d6a1f23700ea32d146b32195dc33111"
const L := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const Y := "0x424d379cfee2b79b9d66bf9f94cc51ae0165554b"


func _player(with_lau := true, with_yue := true) -> PlayerState:
	var ps := PlayerState.new()
	ps.wallet = W
	ps.lau = L if with_lau else ""
	ps.yue = Y if with_yue else ""
	ps.ok = true
	ps.block = 28_200_000
	for k in PlayerState.TOKENS:
		ps.holdings[k] = {"wallet": PackedInt64Array(), "lau": PackedInt64Array(), "yue": PackedInt64Array()}
	ps.holdings["fornax"]["wallet"] = BigInt.from_decimal("5000000000000000000")  # 5 on the wallet
	ps.holdings["fomalhaute"]["lau"] = BigInt.from_decimal("1000000000000000000")
	ps.holdings["tethys"]["yue"] = BigInt.from_decimal("2000000000000000000")
	return ps


func test_amount_wei() -> void:
	var bal := BigInt.from_decimal("5000000000000000000")
	eq(BigInt.to_decimal(HoldingsMoves.amount_wei("1", 18, bal)), "1000000000000000000")
	eq(BigInt.to_decimal(HoldingsMoves.amount_wei("1.5", 18, bal)), "1500000000000000000")
	eq(BigInt.to_decimal(HoldingsMoves.amount_wei(".25", 18, bal)), "250000000000000000")
	eq(BigInt.to_decimal(HoldingsMoves.amount_wei("all", 18, bal)), "5000000000000000000")
	eq(HoldingsMoves.amount_wei("6", 18, bal), PackedInt64Array(), "more than the balance")
	eq(HoldingsMoves.amount_wei("0", 18, bal), PackedInt64Array())
	eq(HoldingsMoves.amount_wei("-1", 18, bal), PackedInt64Array())
	eq(HoldingsMoves.amount_wei("1.2.3", 18, bal), PackedInt64Array())
	eq(HoldingsMoves.amount_wei("x", 18, bal), PackedInt64Array())
	eq(HoldingsMoves.amount_wei("1.0000000000000000001", 18, bal), PackedInt64Array(), "19 decimals")
	eq(BigInt.to_decimal(HoldingsMoves.amount_wei("all", 18, PackedInt64Array())), "0", "all of nothing")


func test_plan_each_direction() -> void:
	var ps := _player()
	var one := BigInt.from_decimal("1000000000000000000")
	var a := HoldingsMoves.plan("fornax", "wallet", "lau", one, ps)
	check(a["ok"])
	eq(a["to"], Contracts.FORNAX)
	eq(a["sig"], "transfer(address,uint256)")
	eq(a["args"][0], L)
	eq(a["log_from"], W)
	eq(a["log_to"], L)
	check(not a["one_way"])
	var b := HoldingsMoves.plan("fomalhaute", "lau", "wallet", one, ps)
	check(b["ok"])
	eq(b["to"], L, "the LAU withdraws")
	eq(b["sig"], "Withdraw(address,uint256)")
	eq(b["args"][0], Contracts.FOMALHAUTE)
	eq(b["log_from"], L)
	var c := HoldingsMoves.plan("tethys", "wallet", "yue", one, ps)
	check(c["ok"] and c["one_way"], "a YUE is one way")
	eq(c["args"][0], Y)
	check(not HoldingsMoves.plan("tethys", "yue", "wallet", one, ps)["ok"], "nothing comes back from a YUE")
	check(not HoldingsMoves.plan("crows", "wallet", "lau", one, ps)["ok"], "CROWS shown, not moved")
	check(not HoldingsMoves.plan("fornax", "wallet", "lau", PackedInt64Array(), ps)["ok"], "no amount")
	check(not HoldingsMoves.plan("fornax", "wallet", "lau", one, _player(false))["ok"], "no LAU")
	check(not HoldingsMoves.plan("fornax", "wallet", "yue", one, _player(true, false))["ok"], "no YUE")
	check(not HoldingsMoves.plan("fornax", "wallet", "lau", one, null)["ok"])
	for d in HoldingsMoves.DIRECTIONS:
		check(HoldingsMoves.direction_label(d).contains("×"))
	check(Contracts.SELECTORS.has("Withdraw(address,uint256)") and Contracts.SELECTORS.has("transfer(address,uint256)"))
	eq(HoldingsMoves.address_of("affection"), Contracts.AFFECTION)
	eq(HoldingsMoves.address_of("nope"), "")


func test_verify_transfer() -> void:
	var one := BigInt.from_decimal("1000000000000000000")
	var lg := {"address": Contracts.FORNAX, "topics": [Contracts.TOPIC_TRANSFER, "0x000000000000000000000000" + W.substr(2), "0x000000000000000000000000" + L.substr(2)],
		"data": "0x0de0b6b3a7640000"}
	var r := HoldingsMoves.verify_transfer({"logs": [lg]}, Contracts.FORNAX, W, L, one)
	check(r["ok"], String(r.get("message", "")))
	check(not HoldingsMoves.verify_transfer({"logs": [lg]}, Contracts.FOMALHAUTE, W, L, one)["ok"], "another token's log")
	check(not HoldingsMoves.verify_transfer({"logs": [lg]}, Contracts.FORNAX, W, Y, one)["ok"], "another payee")
	check(not HoldingsMoves.verify_transfer({"logs": [lg]}, Contracts.FORNAX, W, L, BigInt.mul_small(one, 2))["ok"], "too little")
	check(not HoldingsMoves.verify_transfer({"logs": []}, Contracts.FORNAX, W, L, one)["ok"])


func test_advice_and_rows() -> void:
	var ps := _player()
	var adv := HoldingsMoves.advice(ps)
	check("\n".join(adv).contains("Fornax sits on your wallet"), "Fornax should be on the LAU: %s" % "\n".join(adv))
	check("\n".join(adv).contains("Tethys on your YUE"), "the YUE counts ×40 and sells")
	check("\n".join(adv).contains("one way"))
	ps.holdings["qzu"]["lau"] = BigInt.from_decimal("40000000000000")  # 4e13 > 3e13
	check("\n".join(HoldingsMoves.advice(ps)).contains("shrinks your range"))
	check("\n".join(HoldingsMoves.advice(_player(false))).contains("No LAU"))
	eq(HoldingsMoves.advice(null).size(), 0)
	var rows := HoldingsMoves.rows(ps)
	eq(rows.size(), HoldingsMoves.MOVABLE.size() + 1)
	eq(rows[0]["key"], "fomalhaute")
	var byk := {}
	for r in rows:
		byk[r["key"]] = r
	eq(byk["fornax"]["wallet"], "5")
	eq(byk["fornax"]["lau"], "0")
	eq(byk["fornax"]["yuan"], "5")
	eq(byk["tethys"]["yuan"], "80", "×40 on the YUE")
	eq(byk["fomalhaute"]["yuan"], "10", "×10 on the LAU")
	var unread := _player()
	unread.ok = false
	eq(HoldingsMoves.rows(unread)[0]["wallet"], "—", "a failed read is —, never 0")
	var no_lau := _player(false)
	no_lau.holdings["fornax"].erase("lau")
	eq(HoldingsMoves.rows(no_lau)[1]["lau"], "—", "no LAU to hold it")


func test_venue_command() -> void:
	eq(VenueActions.venue_command("12", 18), {"kind": "cover", "arg": "12000000000000000000"})
	eq(VenueActions.venue_command("0", 18)["arg"], "0")
	eq(VenueActions.venue_command(L, 18), {"kind": "guest", "arg": L})
	eq(VenueActions.venue_command("  staff %s " % L.to_upper().replace("0X", "0x"), 18), {"kind": "staff", "arg": L})
	eq(VenueActions.venue_command("unstaff %s" % L, 18)["kind"], "unstaff")
	eq(VenueActions.venue_command("remove %s" % L, 18)["kind"], "remove")
	eq(VenueActions.venue_command("divisor 32", 18), {"kind": "divisor", "arg": "32"})
	for bad in ["", "1.5", "-1", "staff", "staff 0x12", "divisor 0", "divisor 65536", "divisor x", "fly 0x12", "12 13 14"]:
		var c := VenueActions.venue_command(bad, 18)
		eq(c["kind"], "", "rejects %s" % bad)
		check(String(c["error"]) != "")
	for sig in ["removeGuest(address)", "setStaff(address,bool)", "setBouncerDivisor(uint16)", "BouncerDivisor()", "Admitted(address)"]:
		check(Contracts.SELECTORS.has(sig), "%s listed" % sig)
