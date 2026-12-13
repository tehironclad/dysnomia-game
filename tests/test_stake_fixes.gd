extends TestCase
## WP 28.6 (LEARNINGS §173): the war table's stake fixes, one click away: which buttons, the Eris check before a QING's token
## goes onto the LAU, and the holdings panel's one extra token (wallet ⇄ LAU only). Values made up.

const W := "0x18f621662d6a1f23700ea32d146b32195dc33111"
const L := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"
const Y := "0x424d379cfee2b79b9d66bf9f94cc51ae0165554b"
const Q := "0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b"


func _n(i: int) -> PackedInt64Array:
	return BigInt.from_int(i)


func _player() -> PlayerState:
	var ps := PlayerState.new()
	ps.wallet = W
	ps.lau = L
	ps.yue = Y
	ps.ok = true
	return ps


func _cells(v: int) -> Dictionary:
	var out := {}
	for di in range(-1, 2):
		for dj in range(-1, 2):
			out[WorldCells.key(di, dj)] = _n(v)
	return out


func test_which_buttons() -> void:
	var ids := func(s): return WorldStake.actions(s).map(func(a): return a["id"])
	eq(ids.call(WorldStake.summary(_cells(0), _n(1), _n(1), _n(10), true)), ["qing_token", "fomal"], "a roll of 1: the token, then the ceiling")
	eq(ids.call(WorldStake.summary(_cells(0), _n(1), _n(0), _n(0), true)), ["fomal"], "a roll of 0: Fomalhaute")
	eq(ids.call(WorldStake.summary(_cells(0), _n(1), _n(5), _n(10), true)), ["fomal"], "a real roll: a higher ceiling")
	eq(ids.call(WorldStake.summary(_cells(0), _n(1), _n(1), _n(10), false)), ["wagon"], "Beat fails: the wagon")
	eq(ids.call(WorldStake.summary(_cells(0), _n(1), null, _n(10), true)), [], "an unread roll: nothing offered")


func test_the_eris_check() -> void:
	var no_eris := WorldStake.token_check(_n(5), _n(10), _n(1), _n(0), "qX")
	check(not no_eris["ok"] and String(no_eris["note"]).contains("would be 0"), "QI 0: the token would turn the roll to 0, so no")
	var ok := WorldStake.token_check(_n(50), _n(10), _n(0), _n(0), "qX")
	check(ok["ok"], "QI 5: a real roll")
	eq(BigInt.to_int(ok["qi"]), 5)
	check(String(ok["note"]).contains("You hold none in your wallet"), "and says to get some first")
	check(String(WorldStake.token_check(_n(50), _n(10), _n(0), _n(3), "qX")["note"]).contains("already hold some there"))
	check(not WorldStake.token_check(null, _n(10), _n(1), _n(0), "qX")["ok"], "an unread Eris suggests nothing")
	check(not WorldStake.token_check(_n(5), _n(0), _n(1), _n(0), "qX")["ok"], "a zero Entropy suggests nothing")


func test_the_extra_token_moves_wallet_and_lau_only() -> void:
	var ps := _player()
	var amt := BigInt.from_decimal("1000000000000000000")
	var p := HoldingsMoves.plan_token(Q.to_upper().replace("0X", "0x"), "qX", "wallet", "lau", amt, ps)
	check(p["ok"], "wallet → LAU")
	eq([p["to"], p["sig"], p["args"][0], p["log_to"]], [Q, "transfer(address,uint256)", L, L], "the token's transfer to the LAU")
	var back := HoldingsMoves.plan_token(Q, "qX", "lau", "wallet", amt, ps)
	eq([back["to"], back["sig"], back["args"][0]], [L, "Withdraw(address,uint256)", Q], "LAU.Withdraw(token, amount)")
	check(not HoldingsMoves.plan_token(Q, "qX", "wallet", "yue", amt, ps)["ok"], "never to the one-way YUE")
	check(not HoldingsMoves.plan_token("nope", "qX", "wallet", "lau", amt, ps)["ok"], "not an address")
	check(String(HoldingsMoves.plan("fornax", "wallet", "lau", amt, ps)["label"]).contains("Fornax"), "the five still read their names")


func test_the_panel_takes_the_extra_token() -> void:
	var panel := HoldingsPanel.new()
	panel.set_extra(Q, "qX", _n(7), null, 28_294_400)
	panel.preset(HoldingsPanel.EXTRA, 0, "1")
	eq(panel.selection(), {"token": HoldingsPanel.EXTRA, "dir": 0, "amount": "1"}, "preset to the token handed in")
	panel.set_extra(Q, "qY", _n(7), _n(1), 28_294_401)
	var names := []
	for i in panel._token.item_count:
		if String(panel._token.get_item_metadata(i)) == HoldingsPanel.EXTRA:
			names.append(panel._token.get_item_text(i))
	eq(names, ["qY"], "handed in twice: one entry, renamed")
	panel.free()
