extends TestCase
## Su to play (SuTicket): a play's ticket is the player's own CHEON.Su(this QING). The checks a room
## board runs on a Su ticket's transaction and receipt, the room line it posts, and the ledger.
## The transaction and receipt here are test fixtures shaped like a real Su receipt (three logs:
## CHEON's 0 transfer to the YUE, the YUE's mint, then 1 YUE to the wallet), never shown in the game.

const QING := "0x82ba7f0960f2217ed626b13b7edb4324fb0d97cf"
const OTHER_QING := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"
const PLAYER := "0xb900a201a508ac479192be0ce3ec428beb256343"
const OTHER := "0x2222222222222222222222222222222222222222"
const YUE := "0xa966d7d4feb0bec326e40229fa2eb8b952293cd0"
const SU_TX := "0x7b54973d0fe6991b2aa31218efa98b18fac399865d5834a0fd360bdf612a0299"
const TEST_QING := "0x00000000000000000000000000000000057a1b5e"
const ZERO := "0x0000000000000000000000000000000000000000"


func _word(addr: String) -> String:
	return "0x" + Abi.strip0x(addr).to_lower().lpad(64, "0")


func _transfer(token: String, from: String, to: String, wei: String) -> Dictionary:
	return {"address": token, "topics": [Contracts.TOPIC_TRANSFER, _word(from), _word(to)], "data": BigInt.to_word(BigInt.from_decimal(wei))}


func _receipt(wallet: String = PLAYER, block: int = SuTicket.FROM_BLOCK + 10, status: String = "0x1") -> Dictionary:
	return {"status": status, "from": wallet, "to": Contracts.CHEON, "transactionHash": SU_TX, "blockNumber": "0x%x" % block,
		"logs": [_transfer(Contracts.CHEON, Contracts.CHEON, YUE, "0"), _transfer(YUE, ZERO, YUE, SuTicket.ONE_YUE),
			_transfer(YUE, YUE, wallet, SuTicket.ONE_YUE)]}


func _tx(wallet: String = PLAYER, qing: String = QING, to: String = Contracts.CHEON) -> Dictionary:
	return {"hash": SU_TX, "from": wallet, "to": to, "input": SuTicket.calldata(qing)}


func _round(game: String, seed_v: int) -> MidwaySim:
	var s := MidwaySim.new(game, seed_v)
	while not s.done and s.tick < MidwaySim.MAX_TICKS:
		if s.accepts():
			var a = MidwayAuto.choose(s)
			if a is Array:
				s.press(int(a[0]), int(a[1]))
		s.step()
	return s


func test_calldata_is_the_real_su() -> void:
	# The input of a real Su at this QING (block 28,169,494), byte for byte
	eq(SuTicket.calldata(QING), "0x753a0c0900000000000000000000000082ba7f0960f2217ed626b13b7edb4324fb0d97cf")
	eq(SuTicket.calldata(QING.to_upper().replace("0X", "0x")), SuTicket.calldata(QING), "case never matters")


func test_check() -> void:
	var ok := SuTicket.check(_tx(), _receipt(), PLAYER, QING)
	check(ok["ok"], "the player's own Su at this QING: %s" % ok["why"])
	eq(int(ok["block"]), SuTicket.FROM_BLOCK + 10)
	check(not SuTicket.check(_tx(), _receipt(), OTHER, QING)["ok"], "another wallet can't post my Su")
	check(not SuTicket.check(_tx(), _receipt(), PLAYER, OTHER_QING)["ok"], "a Su at another QING is not a ticket here")
	check(not SuTicket.check(_tx(PLAYER, QING, Contracts.AFFECTION), _receipt(), PLAYER, QING)["ok"], "not a call to CHEON")
	check(not SuTicket.check(_tx(), _receipt(PLAYER, SuTicket.FROM_BLOCK + 10, "0x0"), PLAYER, QING)["ok"], "a reverted Su")
	check(not SuTicket.check(_tx(), _receipt(PLAYER, SuTicket.FROM_BLOCK - 1), PLAYER, QING)["ok"], "a Su from before Su tickets")
	check(not SuTicket.check({}, _receipt(), PLAYER, QING)["ok"], "no transaction, no ticket")
	check(not SuTicket.check(_tx(), {}, PLAYER, QING)["ok"], "no receipt, no ticket")
	var no_yue := _receipt()
	no_yue["logs"] = no_yue["logs"].slice(0, 2)
	check(not SuTicket.check(_tx(), no_yue, PLAYER, QING)["ok"], "the receipt must show 1 YUE reaching the signer")
	var other_hash := _tx()
	other_hash["hash"] = "0x" + "ab".repeat(32)
	check(not SuTicket.check(other_hash, _receipt(), PLAYER, QING)["ok"], "the transaction must be the receipt's")
	var extra := _tx()
	extra["input"] = SuTicket.calldata(QING) + "00"
	check(not SuTicket.check(extra, _receipt(), PLAYER, QING)["ok"], "exactly Su(this QING), nothing more")
	check(SuTicket.is_cheon_call(_receipt()), "a direct call to CHEON")
	check(not SuTicket.is_cheon_call({"to": Contracts.AFFECTION}), "a transfer is not")


func test_board_takes_su_rounds() -> void:
	var a := _round("crystal", MidwayGame.seed_from_tx(TicketCode.seed_tx(SU_TX)))
	var line := FairBoard.line_text("crystal", a.score, SU_TX, a.events)
	check(not line.contains("#"), "a Su ticket's line names no play")
	var mk := func(text: String, from: String, block: int, tx: String) -> Dictionary:
		return {"text": text, "from": from, "block": block, "tx": tx, "log_index": 0, "name": "tester"}
	var rows := [
		FairBoard.verify(mk.call(line, PLAYER, SuTicket.FROM_BLOCK + 20, "0xc1"), _receipt(), QING, _tx()),
		FairBoard.verify(mk.call(line, PLAYER, SuTicket.FROM_BLOCK + 21, "0xc2"), _receipt(), QING, _tx()),  # posted twice
		FairBoard.verify(mk.call(line, OTHER, SuTicket.FROM_BLOCK + 22, "0xc3"), _receipt(), QING, _tx()),  # not the signer's Su
		FairBoard.verify(mk.call(line, PLAYER, SuTicket.FROM_BLOCK + 23, "0xc4"), _receipt(), OTHER_QING, _tx()),  # another QING's board
		FairBoard.verify(mk.call(FairBoard.line_text("crystal", a.score, SU_TX, a.events, 0), PLAYER, SuTicket.FROM_BLOCK + 24, "0xc5"),
			_receipt(), QING, _tx()),  # a play number on a one-play Su
		FairBoard.verify(mk.call(line, PLAYER, SuTicket.FROM_BLOCK + 25, "0xc6"), _receipt(), QING, {}),  # tx unread
	]
	check(rows[0]["verified"], "a Su round verifies: %s" % rows[0]["why"])
	check(rows[0]["su"], "the row knows it was a Su")
	check(not rows[2]["verified"] and String(rows[2]["why"]).contains("another wallet"), "someone else's Su: %s" % rows[2]["why"])
	check(not rows[3]["verified"], "a Su here is no ticket at another QING")
	check(not rows[4]["verified"], "a one-play Su has no play number")
	check(not rows[5]["verified"], "without the transaction, no verdict")
	var d := FairBoard.dedupe(rows)
	check(not d[1]["verified"] and String(d[1]["why"]).contains("already posted"), "one Su, one play on the board")
	eq(FairBoard.compile(rows, "crystal")["top"].size(), 1)
	# A Su round counts for the rocket's lamps like any posted round
	eq(FairProgress.posted_codes(FairBoard.dedupe(rows), PLAYER), [MidwaySim.code("crystal")])
	# An AFFECTION ticket is still checked first, unchanged
	check(not FairBoard.verify(mk.call(line, PLAYER, 1, "0xc7"), {"status": "0x1", "to": Contracts.AFFECTION, "logs": []}, QING, _tx())["verified"],
		"a receipt that is neither a ticket nor a Su")


func test_ledger_and_prices() -> void:
	check(TicketCode.SU != TicketCode.ARCADE and TicketCode.SU != TicketCode.FAIR_ANY and TicketCode.SU < TicketCode.ROUND, "SU is its own item")
	check(not TicketCode.is_fair(TicketCode.SU), "a transfer coded 11 is never a fair ticket")
	check(ArcadePay.ARCADE_ITEMS.has(TicketCode.SU), "cabinets take Su plays")
	eq(Prices.SU_PLAYS, 1)
	check(Prices.su_button().contains("Su to play") and Prices.su_button().contains("no Ⓐ"), Prices.su_button())
	check(Prices.su_note().contains("CHEON.Su"), Prices.su_note())
	var w := PLAYER
	var q := TEST_QING
	var c := ConfigFile.new()
	c.load(ArcadePay.LEDGER)
	var key := "%s@%s" % [w, q]
	if c.has_section_key("credits", key):
		c.erase_section_key("credits", key)
		c.save(ArcadePay.LEDGER)
	ArcadePay.add_credit(w, q, SU_TX, SuTicket.FROM_BLOCK + 10, TicketCode.SU, Prices.SU_PLAYS)
	eq(ArcadePay.credits(w, q), 1, "a cabinet sees the Su play")
	eq(ArcadePay.credits(w, q, [3, TicketCode.FAIR_ANY]), 0, "a stall's strips don't include it…")
	eq(ArcadePay.credits(w, q, [3, TicketCode.FAIR_ANY, TicketCode.SU]), 1, "…the stall asks for Su plays too")
	var p := ArcadePay.use_credit(w, q, [TicketCode.SU])
	eq(int(p["item"]), TicketCode.SU)
	eq(int(p["index"]), -1, "one Su, one play: no play number")
	eq(ArcadePay.seed_tx(p), SU_TX, "seeded by the Su's own hash")
	eq(ArcadePay.credits(w, q), 0)
	c = ConfigFile.new()
	c.load(ArcadePay.LEDGER)
	c.erase_section_key("credits", key)
	c.save(ArcadePay.LEDGER)


func test_growth_text() -> void:
	var r := {"block": 28180001, "before": {"ok": true, "hypo": BigInt.from_int(1204), "epi": BigInt.from_int(88)},
		"after": {"ok": true, "hypo": BigInt.from_int(1215), "epi": BigInt.from_int(90)}}
	eq(SuTicket.growth_text(r), "+11 Hypobar here · block 28,180,001")
	r["after"] = {"ok": false}
	check(SuTicket.growth_text(r).contains("—"), "a failed re-read shows —")
