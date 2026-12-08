extends TestCase
## Basilica and DO (LEARNINGS §103): LauMints (what a read says, the calls, the receipt's proof), the pack's two rows,
## and the selectors the game sends.

const W := "0x18f621662d6a1f23700ea32d146b32195dc33111"
const L := "0xcce83cff8b531eaddcf11ab414c59dc046d1aac7"
const Q := "0xa43f71ac277022a547c56706fbbc5d93f88c3467"


func _player(minted: int, lau := L) -> PlayerState:
	var ps := PlayerState.new()
	ps.wallet = W
	ps.lau = lau
	ps.ok = true
	ps.block = 28_258_141
	ps.basilica_minted = minted
	for k in PlayerState.TOKENS:
		ps.holdings[k] = {"wallet": PackedInt64Array(), "lau": PackedInt64Array()}
		ps.holdings_read[k] = {"wallet": true, "lau": true}
	return ps


func test_addresses_and_selectors() -> void:
	eq(Contracts.BASILICA, "0xae488a2b6fe8fe922019c1442c60f9dec0282894")
	eq(Contracts.BASILICA_MINTER, "0x456c4e7890c0400c642bff528a8f75a0608dc953")
	eq(Contracts.DO, "0x98dbd5e4f78e53884c77573407727c3779ca3bad")
	eq(Abi.encode_call("Mint()"), "0x34c73884", "Mint() is its selector alone")
	eq(Abi.encode_call("Take(address)", [Q]), "0x8f26e8d5000000000000000000000000" + Q.substr(2))
	eq(Abi.encode_call("Minters(address)", [L]).left(10), "0x991f0459")
	eq(String(PlayerState.TOKENS["basilica"]), Contracts.BASILICA)
	eq(String(PlayerState.TOKENS["do"]), Contracts.DO)
	check(Wallet.call_summary(Contracts.DO, Abi.encode_call("Take(address)", [Q])).begins_with("DO.Take(address)"), "named on the wallet page")


func test_basilica_states() -> void:
	eq(String(LauMints.basilica(null)["state"]), "unread")
	var bad := _player(-1)
	bad.ok = false
	eq(String(LauMints.basilica(bad)["state"]), "unread", "a failed read is not 'not yet'")
	eq(String(LauMints.basilica(_player(-1))["state"]), "unread", "Minters unread: —")
	eq(String(LauMints.basilica(_player(0, ""))["state"]), "no_lau")
	var done := LauMints.basilica(_player(1))
	eq(String(done["state"]), "minted")
	check(not bool(done["can"]))
	check(String(done["line"]).contains("28258141"), "the block is named: " + String(done["line"]))
	var open := LauMints.basilica(_player(0))
	eq(String(open["state"]), "open")
	check(bool(open["can"]))
	check(LauMints.card_line(_player(1)).contains("minted"))
	check(LauMints.card_line(_player(-1)).ends_with("—"))


func test_basilica_plan_only_when_open() -> void:
	for m in [-1, 1]:
		var p := LauMints.basilica_plan(_player(m))
		check(not bool(p["ok"]), "no call when %d" % m)
		check(String(p["error"]) != "")
	check(not bool(LauMints.basilica_plan(_player(0, ""))["ok"]), "no LAU, no call")
	var p := LauMints.basilica_plan(_player(0))
	check(bool(p["ok"]))
	eq(String(p["to"]), Contracts.BASILICA)
	eq(String(p["sig"]), "Mint()")
	eq(p["args"], [])
	eq(String(p["lau"]), L)


func test_do_candidates_are_qings_over_your_laus() -> void:
	var terr := [
		{"address": Q.to_upper().replace("0X", "0x"), "asset": L.to_upper().replace("0X", "0x"), "name": "enter teh QING"},
		{"address": "0x9fde2c9e2039c21461825d2504291e7a659a445a", "asset": "0xf9032ff45b4cb4e329ff53789f1b8372b3801ed4", "name": "winner QING"},
		{"address": "0xd127839b83cbf537c29b7d268c135f745a0da2e8", "asset": "0x81a6923ca480fada78cb15254c8d8cc382d2fbc0", "name": "Illinois Coin QING"},
		{"address": "0x0000000000000000000000000000000000000001", "name": "no asset"},
	]
	var rows := LauMints.do_candidates(terr, [L, "0xF9032FF45B4CB4E329FF53789F1B8372B3801ED4"])
	eq(rows.size(), 2, "only QINGs whose Asset() is one of your LAUs (any you own, not only the current one)")
	eq(String(rows[0]["name"]), "enter teh QING", "sorted by name")
	eq(String(rows[0]["qing"]), Q, "lower-cased")
	eq(String(rows[0]["asset"]), L)
	eq(LauMints.do_candidates(terr, []), [], "no LAUs, nothing")


func test_do_states_and_plan() -> void:
	eq(String(LauMints.do_for("enter teh QING", -1, 1, true)["state"]), "unread")
	eq(String(LauMints.do_for("enter teh QING", 1, 1, true)["state"]), "taken")
	eq(String(LauMints.do_for("enter teh QING", 0, 1, false)["state"]), "no_lau")
	var o := LauMints.do_for("", 0, 28_258_141, true)
	eq(String(o["state"]), "open")
	check(String(o["line"]).contains("this QING"))
	check(not bool(LauMints.do_plan(Q, -1, L)["ok"]), "unread: nothing sent on a guess")
	check(not bool(LauMints.do_plan(Q, 1, L)["ok"]), "taken already")
	check(not bool(LauMints.do_plan(Q, 0, "")["ok"]), "no LAU")
	check(not bool(LauMints.do_plan("enter teh QING", 0, L)["ok"]), "a name is not an address")
	var p := LauMints.do_plan(Q.to_upper().replace("0X", "0x"), 0, L)
	check(bool(p["ok"]))
	eq(String(p["to"]), Contracts.DO)
	eq(String(p["sig"]), "Take(address)")
	eq(p["args"], [Q])


func _receipt(token: String, from: String, to: String, wei: String) -> Dictionary:
	return {"logs": [{"address": token, "topics": [Contracts.TOPIC_TRANSFER, "0x" + from.substr(2).lpad(64, "0"), "0x" + to.substr(2).lpad(64, "0")],
		"data": "0x" + Abi.strip0x(BigInt.to_hex(BigInt.from_decimal(wei))).lpad(64, "0")}]}


func test_verify_reads_the_mint_log() -> void:
	var ok := LauMints.verify(_receipt(Contracts.BASILICA, LauMints.ZERO, L, LauMints.ONE), Contracts.BASILICA, L)
	check(bool(ok["ok"]), str(ok))
	check(not bool(LauMints.verify(_receipt(Contracts.DO, LauMints.ZERO, L, LauMints.ONE), Contracts.BASILICA, L)["ok"]), "another token's log")
	check(not bool(LauMints.verify(_receipt(Contracts.BASILICA, W, L, LauMints.ONE), Contracts.BASILICA, L)["ok"]), "a transfer, not a mint")
	check(not bool(LauMints.verify(_receipt(Contracts.BASILICA, LauMints.ZERO, W, LauMints.ONE), Contracts.BASILICA, L)["ok"]), "to the wallet, not the LAU")
	check(not bool(LauMints.verify(_receipt(Contracts.BASILICA, LauMints.ZERO, L, "1"), Contracts.BASILICA, L)["ok"]), "less than one token")
	check(not bool(LauMints.verify({}, Contracts.BASILICA, L)["ok"]), "no logs")


func test_pack_rows() -> void:
	var ps := _player(1)
	ps.holdings["basilica"]["lau"] = BigInt.from_decimal("36757414613413005000")
	var rows := Pack.chain(ps)
	var by := {}
	for r in rows:
		by[String(r["key"])] = r
	check(by.has("basilica") and by.has("do"), "both in the pack")
	check(bool(by["basilica"]["held"]))
	check(not bool(by["basilica"]["movable"]), "shown, not moved by the panel")
	eq(String(by["do"]["yue"]), "—", "no YUE read: —")
	eq(Pack.resolve("βασιλικη"), "basilica")
	eq(Pack.resolve("搞"), "do")
	eq(Pack.resolve("basil"), "basilica")
	eq(LauMintsPanel.hold_line(null, "do"), "wallet — · LAU — · YUE —")
	check(LauMintsPanel.hold_line(ps, "basilica").contains("36.7574"), LauMintsPanel.hold_line(ps, "basilica"))
