extends TestCase
## Mint tickets (MintTicket, LEARNINGS §115): a play is the player's own AFFECTION.Upsilon(code, false), the code
## naming the item, the plays and the QING; FairBoard and the fair's boards accept it beside the older transfer
## tickets. No network.

const PLAYER := "0x1111111111111111111111111111111111111111"
const OTHER := "0x2222222222222222222222222222222222222222"
const QING := "0xb0ba7d36b7f0505879179ece7401f24eb653c6e1"
const QING2 := "0x5a1e0000000000000000000000000000000000aa"
const TX := "0x9f3c000000000000000000000000000000000000000000000000000000005678"


## A mined mint ticket's receipt as the chain gives it, with its input attached (FairBoard.ticket_receipt).
static func _mint_rc(from: String, qing: String, item: int, plays: int = 1, minted: bool = true, status: String = "0x1") -> Dictionary:
	var logs: Array = []
	if minted:
		logs.append({"address": Contracts.AFFECTION, "topics": [Contracts.TOPIC_TRANSFER, MintTicket.ZERO_TOPIC,
			"0x" + Abi.strip0x(Contracts.AFFECTION).lpad(64, "0")], "data": BigInt.to_word(BigInt.from_decimal(Prices.UNIT_WEI))})
	return {"status": status, "blockNumber": "0x1af3c00", "transactionHash": TX, "from": from, "to": Contracts.AFFECTION,
		"logs": logs, "input": MintTicket.calldata(qing, item, plays)}


func test_the_selector_is_the_chain_s() -> void:
	eq(MintTicket.SELECTOR, String(Contracts.SELECTORS[MintTicket.OP]), "Contracts.SELECTORS")
	var f := FileAccess.open("res://tests/golden/selectors.json", FileAccess.READ)
	var golden: Dictionary = JSON.parse_string(f.get_as_text())
	eq(MintTicket.SELECTOR, String(golden["selectors"][MintTicket.OP]), "the site's keccak (gen.js)")


func test_codes_round_trip() -> void:
	eq(MintTicket.tag_of(QING), 0xb0ba7d36, "the QING's first 32 bits")
	eq(MintTicket.tag_of("nope"), 0, "not an address")
	for spec in [[3, 1], [TicketCode.FAIR_ANY, 10], [TicketCode.ROCKET, 1], [TicketCode.ARCADE, 10], [TicketCode.RIDE, 1], [TicketCode.GENERAL, 1], [99, 99]]:
		var code := MintTicket.encode(QING, spec[0], spec[1])
		check(code > 0, "the top bit stays 0 (a signed int holds it)")
		var d := MintTicket.decode(code)
		check(d["ok"], "decodes")
		eq([d["item"], d["plays"], d["tag"], d["strip"]], [spec[0], spec[1], 0xb0ba7d36, spec[1] > 1])
	check(not MintTicket.decode(1001)["ok"], "a drink's seed is no ticket")
	check(not MintTicket.decode(-1)["ok"], "negative")
	check(not MintTicket.decode((MintTicket.MAGIC << 48) | (0 << 8) | 3)["ok"], "zero plays")
	check(not MintTicket.decode((MintTicket.MAGIC << 48) | (1 << 8) | 120)["ok"], "item ≥ 100")


func test_calldata_parses_back_and_nothing_else_does() -> void:
	var data := MintTicket.calldata(QING, 4, 10)
	check(data.begins_with(MintTicket.SELECTOR), "Upsilon")
	eq(data.length(), 10 + 128, "two words")
	eq(MintTicket.code_in(data), MintTicket.encode(QING, 4, 10))
	eq(data.right(64), "0".repeat(64), "phi false")
	eq(MintTicket.code_in(Abi.encode_call("transfer(address,uint256)", [QING, "1000000000000000003"])), -1, "a transfer is no mint")
	var bad_bool := data.left(74) + "0".repeat(63) + "2"
	eq(MintTicket.code_in(bad_bool), -1, "a bool must be 0 or 1")
	var high := data.left(10) + "1" + data.substr(11)
	eq(MintTicket.code_in(high), -1, "above uint64")
	var top := data.left(10) + "0".repeat(48) + "8" + data.substr(10 + 49, 15) + data.right(64)
	eq(MintTicket.code_in(top), -1, "above 2^63: never ours")
	eq(MintTicket.code_in(data + "00"), -1, "trailing bytes")


func test_a_mint_ticket_proves_itself() -> void:
	var rc := _mint_rc(PLAYER, QING, 3)
	var m := MintTicket.check(rc, PLAYER, QING)
	check(m["ok"], "ok: %s" % m.get("why", ""))
	eq([m["item"], m["plays"], m["block"], m["kind"]], [3, 1, 0x1af3c00, "mint"])
	eq(BigInt.to_decimal(m["minted"]), Prices.UNIT_WEI, "the mint into AFFECTION's reserve, from the receipt")
	check(MintTicket.minted_text(m["minted"]).contains("1 Ⓐ"), "shown")
	var capped := MintTicket.check(_mint_rc(PLAYER, QING, 3, 1, false), PLAYER, QING)
	check(capped["ok"], "a mint is never required (AFFECTION's cap)")
	eq(capped["minted"], null, "and none is claimed")
	check(MintTicket.minted_text(null).contains("no mint"), "said so")
	eq(MintTicket.check(rc, OTHER, QING)["why"], "the ticket was minted by another wallet")
	eq(MintTicket.check(rc, PLAYER, QING2)["why"], "a ticket for another QING")
	eq(MintTicket.check(_mint_rc(PLAYER, QING, 3, 1, true, "0x0"), PLAYER, QING)["why"], "ticket transaction reverted")
	var no_input := rc.duplicate()
	no_input.erase("input")
	eq(MintTicket.check(no_input, PLAYER, QING)["why"], "the ticket's call could not be read: —", "unread is never a guess")
	var elsewhere := rc.duplicate()
	elsewhere["to"] = OTHER
	eq(MintTicket.check(elsewhere, PLAYER, QING)["why"], "the ticket's call did not go to AFFECTION")
	var drink := rc.duplicate()
	drink["input"] = Abi.encode_call(MintTicket.OP, [1001, true])
	eq(MintTicket.check(drink, PLAYER, QING)["why"], "not a ticket call (Upsilon with a ticket code)", "the pub's Upsilon Fizz is no ticket")


func test_both_kinds_through_of() -> void:
	var mint := MintTicket.of(_mint_rc(PLAYER, QING, TicketCode.FAIR_ANY, 10), PLAYER, QING)
	check(mint["ok"] and mint["kind"] == "mint" and mint["d"]["mint"], "a mint strip")
	check(Prices.covers(mint["d"]), "a mint costs the call: nothing to cover")
	var older := {"status": "0x1", "blockNumber": "0x10", "from": PLAYER, "to": Contracts.AFFECTION, "logs": [{"address": Contracts.AFFECTION,
		"topics": [Contracts.TOPIC_TRANSFER, "0x" + Abi.strip0x(PLAYER).lpad(64, "0"), "0x" + Abi.strip0x(QING).lpad(64, "0")],
		"data": BigInt.to_word(BigInt.from_decimal(Prices.ticket_wei(3, 1)))}]}
	var t := MintTicket.of(older, PLAYER, QING)
	check(t["ok"] and t["kind"] == "transfer" and int(t["item"]) == 3, "the older transfer ticket still reads")
	check(Prices.covers(t["d"]), "and covers its older price")
	var with_input := older.duplicate()
	with_input["input"] = Abi.encode_call("transfer(address,uint256)", [QING, Prices.ticket_wei(3, 1)])
	check(MintTicket.of(with_input, PLAYER, QING)["ok"], "a transfer ticket with its input attached reads the same")
	var bare := older.duplicate()
	bare["logs"] = []
	eq(MintTicket.of(bare, PLAYER, QING)["why"], "the ticket's call could not be read: —", "to AFFECTION, no log, no input: unread")


func test_the_boards_take_mint_tickets() -> void:
	var one := _mint_rc(PLAYER, QING, MidwaySim.code("regolith"))
	var a := FairBoard.ticket_check(one, PLAYER, QING, "regolith")
	check(a["ok"] and a["kind"] == "mint", "a single mint ticket at its stall: %s" % a.get("why", ""))
	eq(FairBoard.ticket_check(one, PLAYER, QING, "crystal")["why"], "the ticket was for another stall")
	eq(FairBoard.ticket_check(one, PLAYER, QING, "regolith", 0)["why"], "a single ticket has no play number")
	eq(FairBoard.ticket_check(one, PLAYER, QING2, "regolith")["why"], "a ticket for another QING")
	var strip := _mint_rc(PLAYER, QING, TicketCode.FAIR_ANY, 10)
	check(FairBoard.ticket_check(strip, PLAYER, QING, "crystal", 9)["ok"], "an any-game strip's last play")
	check(not FairBoard.ticket_check(strip, PLAYER, QING, "crystal", 10)["ok"], "no 11th play")
	check(not FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.ARCADE, 10), PLAYER, QING, "crystal", 0)["ok"], "an arcade strip is no fair ticket")
	check(not FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.RIDE), PLAYER, QING, "crystal")["ok"], "a ride is no fair ticket")
	check(FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.GOLF), PLAYER, QING, "golf")["ok"], "golf")
	eq(FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.GOLF), PLAYER, QING, "dark")["why"], "a ticket for the other lane")
	check(FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.ENGINE), PLAYER, QING, "engine")["ok"], "her engine house")
	eq(FairBoard.ticket_check(_mint_rc(PLAYER, QING, TicketCode.ENGINE, 10), PLAYER, QING, "engine")["why"], "not a ticket for her engine house")


func test_this_computer_s_mint_tickets_count() -> void:
	var w := "0x3333333333333333333333333333333333333333"
	var q := QING
	var c := ConfigFile.new()
	c.load(ArcadePay.LEDGER)
	var key := "%s@%s" % [w, q]
	if c.has_section_key("credits", key):
		c.erase_section_key("credits", key)
		c.save(ArcadePay.LEDGER)
	eq(ArcadePay.fair_codes(w, q), [], "none yet")
	eq(ArcadePay.first_fair(w, {q: true}), {}, "none yet")
	ArcadePay.add_credit(w, q, "0xa1", 40, TicketCode.ARCADE, 10)
	ArcadePay.add_credit(w, q, "0xa2", 30, 5, 1)
	ArcadePay.add_credit(w, q, "0xa3", 20, 2, 10)
	ArcadePay.add_credit(w, q, "0xa4", 50, TicketCode.FAIR_ANY, 10)
	eq(ArcadePay.fair_codes(w, q), [2, 5], "single and per-game tickets light their lamps (rule c); any-game plays count once posted")
	var f := ArcadePay.first_fair(w, {q: true})
	eq([f["tx"], f["block"], f["qing"], f["item"]], ["0xa3", 20, q, 2], "the oldest fair ticket: MoveLog's fair round")
	eq(ArcadePay.first_fair(w, {QING2: true}), {}, "only at known QINGs")
	c.load(ArcadePay.LEDGER)
	c.erase_section_key("credits", key)
	c.save(ArcadePay.LEDGER)


func test_prices_say_minted() -> void:
	check(Prices.play_text().contains("mint"), "a play is a mint call")
	check(Prices.mint_note().contains(Prices.text(Prices.MINTED)), "what it mints")
	check(not Prices.menu_line().contains("Ⓐ a play"), "no Ⓐ price on the menu")
	eq(Prices.drink("pi_shot"), 0, "a drink is its call alone")
	eq(Prices.drink("house_round"), Prices.ROUND, "the round for the house stays a payment")
	eq(Prices.drink_wei("pi_shot"), "0")
	eq(TicketCode.item_text(TicketCode.RIDE), "a fair ride")
	for g in ["arcade", "fair_ticket", "rocket"]:
		check(not Array(AccessGates.GOALS[g]["gates"]).has("affection"), "%s needs no Ⓐ" % g)
	check(Array(AccessGates.GOALS["drink"]["gates"]).has("affection"), "the round does")


func test_the_wallet_window_says_what_the_call_is() -> void:
	var s := Wallet.call_summary(Contracts.AFFECTION, MintTicket.calldata(QING, TicketCode.FAIR_ANY, 10))
	check(s.begins_with("AFFECTION.Upsilon(uint64,bool)"), s)
	check(s.contains("10 plays of any fair game") and s.contains("pays nobody"), s)
	check(Wallet.call_summary(Contracts.AFFECTION, MintTicket.calldata(QING, 3)).contains("a ticket: "), "a single ticket")
	check(not Wallet.call_summary(Contracts.AFFECTION, Abi.encode_call(MintTicket.OP, [1001, true])).contains("ticket"), "the pub's Upsilon Fizz is no ticket")


# --- Tickets that are never lost (ArcadePay.ticket_of / qing_of_tag / recover's ledger) --------------

func test_a_tag_names_its_qing() -> void:
	var known := [QING, QING2, "0x00000000000000000000000000000000000000ff"]
	eq(ArcadePay.qing_of_tag(MintTicket.tag_of(QING), known), QING, "the one QING with that tag")
	eq(ArcadePay.qing_of_tag(MintTicket.tag_of(QING2), known), QING2)
	eq(ArcadePay.qing_of_tag(0x12345678, known), "", "no QING known with it")
	eq(ArcadePay.qing_of_tag(0, known), "", "no tag")
	var twin := "0xb0ba7d36000000000000000000000000000000bb"
	eq(ArcadePay.qing_of_tag(MintTicket.tag_of(QING), known + [twin]), "", "two share the tag: unknown, never a guess")
	eq(ArcadePay.qing_of_tag(MintTicket.tag_of(QING), known + [twin], twin), twin, "the QING here decides between them")
	eq(ArcadePay.qing_of_tag(MintTicket.tag_of(QING), [], QING.to_upper().replace("0X", "0x")), QING, "the hint alone, lower-cased")


func test_a_lost_ticket_is_found_from_its_receipt() -> void:
	var known := [QING, QING2]
	var t := ArcadePay.ticket_of(_mint_rc(PLAYER, QING, TicketCode.GENERAL), PLAYER, known)
	check(t["ok"], "a plain play")
	eq([t["qing"], t["item"], t["plays"], t["block"]], [QING, TicketCode.GENERAL, 1, 0x1af3c00])
	t = ArcadePay.ticket_of(_mint_rc(PLAYER, QING2, TicketCode.GOLF), PLAYER, known, QING)
	check(t["ok"], "a golf round for another QING than the one here: its code names its QING")
	eq([t["qing"], t["item"]], [QING2, TicketCode.GOLF])
	t = ArcadePay.ticket_of(_mint_rc(PLAYER, QING, TicketCode.ARCADE, 10), PLAYER.to_upper().replace("0X", "0x"), known)
	check(t["ok"] and int(t["plays"]) == 10, "a strip; the wallet's case does not matter")


func test_what_is_no_ticket_is_ruled_out_or_tried_again() -> void:
	var known := [QING]
	var t := ArcadePay.ticket_of(_mint_rc(OTHER, QING, TicketCode.GENERAL), PLAYER, known)
	check(not t["ok"] and t["final"], "another wallet's ticket: never ours")
	t = ArcadePay.ticket_of(_mint_rc(PLAYER, QING, TicketCode.GENERAL, 1, true, "0x0"), PLAYER, known)
	check(not t["ok"] and t["final"], "reverted")
	var rc := _mint_rc(PLAYER, QING, TicketCode.GENERAL)
	rc["to"] = QING2
	t = ArcadePay.ticket_of(rc, PLAYER, known)
	check(not t["ok"] and t["final"], "a Su, a room line, anything else: not to AFFECTION")
	t = ArcadePay.ticket_of(null, PLAYER, known)
	check(not t["ok"] and not t["final"], "no receipt yet: try again later")
	t = ArcadePay.ticket_of({}, PLAYER, known)
	check(not t["ok"] and not t["final"], "an empty answer: try again")
	rc = _mint_rc(PLAYER, QING, TicketCode.GENERAL)
	rc.erase("input")
	t = ArcadePay.ticket_of(rc, PLAYER, known)
	check(not t["ok"] and not t["final"], "the call could not be read back: try again")
	t = ArcadePay.ticket_of(_mint_rc(PLAYER, "0x7777777700000000000000000000000000000000", TicketCode.GENERAL), PLAYER, known)
	check(not t["ok"] and not t["final"], "a QING the registry has not caught up with: try again")
	rc = _mint_rc(PLAYER, QING, TicketCode.GENERAL)
	rc["input"] = MintTicket.SELECTOR + "0".repeat(128)
	t = ArcadePay.ticket_of(rc, PLAYER, known)
	check(not t["ok"] and t["final"], "Upsilon without a ticket code")


func test_recovered_tickets_are_counted_once() -> void:
	var w := "0x3333333333333333333333333333333333333333"
	var tx := "0x" + "ab".repeat(32)
	check(not ArcadePay.has_ticket(w, tx), "not yet")
	ArcadePay.add_credit(w, QING, tx, 100, TicketCode.GOLF, 1)
	check(ArcadePay.has_ticket(w, tx.to_upper().replace("0X", "0x")), "in the ledger, by hash")
	check(not ArcadePay.has_ticket("0x4444444444444444444444444444444444444444", tx), "another wallet's ledger")
	ArcadePay.add_credit(w, QING, tx, 100, TicketCode.GOLF, 1)
	eq(ArcadePay.credits(w, QING, [TicketCode.GOLF]), 1, "claimed twice, counted once")
	check(not ArcadePay.use_credit(w, QING, [TicketCode.GOLF]).is_empty(), "played")
	ArcadePay.add_credit(w, QING, tx, 100, TicketCode.GOLF, 1)
	eq(ArcadePay.credits(w, QING, [TicketCode.GOLF]), 0, "a played ticket claimed again stays played")
	_forget(w)


func _forget(w: String) -> void:
	var c := ConfigFile.new()
	c.load(ArcadePay.LEDGER)
	if c.has_section_key("credits", "%s@%s" % [w, QING]):
		c.erase_section_key("credits", "%s@%s" % [w, QING])
	c.save(ArcadePay.LEDGER)
