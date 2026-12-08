extends TestCase
## A gift for a friend (WP 15.12, Gift; docs/SECURITY_AUDIT.md "Gifts"): exact amounts only, two tokens only, a LAU
## read from the chain as the only payee, and an announcement that proves nothing but what its receipt says.

const ME := "0x1111111111111111111111111111111111111111"
const FRIEND := "0x2222222222222222222222222222222222222222"
const FRIEND_LAU := "0x3333333333333333333333333333333333333333"
const MY_LAU := "0x4444444444444444444444444444444444444444"
const TX := "0xabababababababababababababababababababababababababababababababab"


func _wei(dec: String) -> PackedInt64Array:
	return BigInt.from_decimal(dec)


func test_the_amount_is_exact() -> void:
	var p := Gift.parse("25")
	eq(p.get("token"), "affection", "Ⓐ by default")
	eq(BigInt.to_decimal(p["wei"]), "25000000000000000000")
	p = Gift.parse("2.5 fornax")
	eq(p.get("token"), "fornax")
	eq(BigInt.to_decimal(p["wei"]), "2500000000000000000")
	eq(BigInt.to_decimal(Gift.parse("0.000000000000000001 Ⓐ")["wei"]), "1", "one wei, no float on the way")
	eq(BigInt.to_decimal(Gift.parse("1000")["wei"]), "1000000000000000000000", "the most in one gift")
	for bad in ["", "0", "-5", "+5", "1e3", "0x10", "1.2.3", "all", "1001", "1000.000000000000000001", "5 qzu", "5 crows",
			"5 a b", "1.0000000000000000001", "five"]:
		check(Gift.parse(bad).has("why"), "refused: \"%s\"" % bad)


func test_only_a_chain_lau_of_another_player() -> void:
	var wei := _wei("25000000000000000000")
	var plan := Gift.plan("affection", wei, ME, FRIEND, FRIEND_LAU, MY_LAU)
	check(plan["ok"])
	eq(plan["to"], Contracts.AFFECTION, "the token is a constant")
	eq(plan["args"], [FRIEND_LAU, "25000000000000000000"], "transfer(LAU, exact wei)")
	eq(Abi.encode_call(String(plan["sig"]), plan["args"]).left(10), "0xa9059cbb", "an ERC-20 transfer: no approve, nothing else")
	eq(Gift.plan("fornax", wei, ME, FRIEND, FRIEND_LAU, MY_LAU)["to"], Contracts.FORNAX)
	check(not Gift.plan("qzu", wei, ME, FRIEND, FRIEND_LAU, MY_LAU)["ok"], "two tokens only")
	check(not Gift.plan("affection", wei, ME, FRIEND, "0x" + "0".repeat(40), MY_LAU)["ok"], "no LAU: no gift")
	check(not Gift.plan("affection", wei, ME, FRIEND, "", MY_LAU)["ok"])
	check(not Gift.plan("affection", wei, ME, ME, MY_LAU, MY_LAU)["ok"], "not to yourself")
	check(not Gift.plan("affection", wei, ME, FRIEND, MY_LAU, MY_LAU)["ok"], "not to your own LAU")
	check(not Gift.plan("affection", wei, "", FRIEND, FRIEND_LAU, MY_LAU)["ok"], "a wallet first")
	check(not Gift.plan("affection", _wei("1000000000000000000001"), ME, FRIEND, FRIEND_LAU, MY_LAU)["ok"], "the cap holds in the plan too")
	check(not Gift.plan("affection", PackedInt64Array(), ME, FRIEND, FRIEND_LAU, MY_LAU)["ok"])


func test_the_line_carries_only_a_hash() -> void:
	eq(Gift.line(TX), "🎁 gift " + TX)
	eq(Gift.parse_line(Gift.line(TX)), TX)
	eq(Gift.parse_line("🎁 gift " + TX + " 1000 Ⓐ to you"), "", "no words after the hash")
	eq(Gift.parse_line("🎁 gift 0x1234"), "")
	eq(Gift.parse_line("🎁 gift 0x" + "zz".repeat(32)), "")
	eq(Gift.parse_line("gave you 1000 Ⓐ"), "")


func _receipt(from: String, token: String, to: String, wei_hex: String, block: int = 1000, status: String = "0x1") -> Dictionary:
	return {"transactionHash": TX, "status": status, "from": from, "blockNumber": "0x%x" % block, "logs": [
		{"address": token, "topics": [Contracts.TOPIC_TRANSFER, "0x" + "0".repeat(24) + from.substr(2), "0x" + "0".repeat(24) + to.substr(2)],
		"data": wei_hex}]}


func test_an_announcement_shows_only_what_its_receipt_proves() -> void:
	var rc := _receipt(FRIEND, Contracts.AFFECTION, MY_LAU, "0x15af1d78b58c40000")  # 25 Ⓐ
	var pr := Gift.proof(rc, TX, FRIEND, 1100)
	check(pr["ok"])
	eq(pr["to"], MY_LAU)
	eq(Gift.amount_text(pr["token"], pr["wei"]), "25 Ⓐ")
	eq(pr["block"], 1000)
	check(not Gift.proof(rc, TX, ME, 1100)["ok"], "someone else's transaction is not the speaker's gift")
	check(not Gift.proof(rc, "0x" + "cd".repeat(32), FRIEND, 1100)["ok"], "the receipt must be the announced one")
	check(not Gift.proof(_receipt(FRIEND, Contracts.AFFECTION, MY_LAU, "0x1", 1000, "0x0"), TX, FRIEND, 1100)["ok"], "a reverted transaction proves nothing")
	check(not Gift.proof(_receipt(FRIEND, "0x" + "ee".repeat(20), MY_LAU, "0x1"), TX, FRIEND, 1100)["ok"], "another token is no gift")
	check(not Gift.proof(_receipt(FRIEND, Contracts.AFFECTION, MY_LAU, "0x0"), TX, FRIEND, 1100)["ok"], "nothing moved")
	check(not Gift.proof(rc, TX, FRIEND, 1000 + Gift.FRESH_BLOCKS + 1)["ok"], "an old gift announced again is not news")
	check(not Gift.proof({}, TX, FRIEND, 1100)["ok"], "no receipt read: nothing shown")


func test_a_recipient_is_named_with_its_address() -> void:
	eq(Gift.recipient_text(MY_LAU, "anything", true), "your LAU")
	eq(Gift.recipient_text(FRIEND_LAU, "enteh", false), "enteh's LAU (%s)" % NetProto.short_wallet(FRIEND_LAU))
	eq(Gift.recipient_text(FRIEND_LAU, "", false), "LAU %s" % NetProto.short_wallet(FRIEND_LAU))
	var ev := {"k": "gift", "w": FRIEND, "to": "your LAU", "amount": "25 Ⓐ", "block": 1000}
	check(NetEvents.LOCAL_KINDS.has("gift"), "a chain fact this machine read")
	eq(NetEvents.format(ev, {"me": ME}), "🎁 %s gave your LAU 25 Ⓐ ✓ (Transfer log, block 1,000)" % NetProto.short_wallet(FRIEND))


func _tlog(token: String, from: String, to: String, data: String, block: int = 1000, tx: String = TX, li: String = "0x0") -> Dictionary:
	return {"address": token, "topics": [Contracts.TOPIC_TRANSFER, "0x" + Abi.strip0x(from).lpad(64, "0"), "0x" + Abi.strip0x(to).lpad(64, "0")],
		"data": data, "blockNumber": "0x%x" % block, "transactionHash": tx, "logIndex": li}


## WP 16.2: what counts as a gift to your LAU in its Transfer logs.
func test_gifts_to_you_are_others_transfers_to_your_lau() -> void:
	var tx2 := "0x" + "cd".repeat(32)
	var logs := [
		_tlog(Contracts.AFFECTION, FRIEND, MY_LAU, "0x15af1d78b58c40000"),                  # 25 Ⓐ from a friend: a gift
		_tlog(Contracts.AFFECTION, FRIEND, MY_LAU, "0x15af1d78b58c40000"),                  # the same log twice: once
		_tlog(Contracts.FORNAX, ME, MY_LAU, "0x1", 1001, tx2),                              # your own wallet → LAU move
		_tlog(Contracts.FORNAX, "0x" + "0".repeat(40), MY_LAU, "0x1", 1002, tx2, "0x1"),     # a mint
		_tlog(Contracts.AFFECTION, FRIEND, FRIEND_LAU, "0x1", 1003, tx2, "0x2"),            # to someone else's LAU
		_tlog("0x" + "ee".repeat(20), FRIEND, MY_LAU, "0x1", 1004, tx2, "0x3"),             # another token
		_tlog(Contracts.FORNAX, FRIEND, MY_LAU, "0x0", 1005, tx2, "0x4"),                   # nothing moved
		_tlog(Contracts.FORNAX, FRIEND, MY_LAU, "0x6f05b59d3b20000", 1006, tx2, "0x5"),     # 0.5 Fornax: a gift
	]
	var g := Gift.incoming(logs, MY_LAU.to_upper().replace("0X", "0x"), ME)
	eq(g.size(), 2, str(g))
	eq(g[0]["from"], FRIEND)
	eq(g[0]["token"], "affection")
	eq(g[0]["wei"], "25000000000000000000")
	eq(g[0]["block"], 1000)
	eq(g[1]["token"], "fornax")
	eq(Gift.amount_text(g[1]["token"], BigInt.from_decimal(g[1]["wei"])), "0.5 Fornax")
	eq(Gift.incoming(logs, "", ME), [], "no LAU: none")
	eq(Gift.topics_to(MY_LAU)[2], "0x" + "0".repeat(24) + Abi.strip0x(MY_LAU))
	check(Gift.topics_to(MY_LAU)[1] == null, "from anyone")


func test_a_giver_is_named_by_the_chain() -> void:
	eq(Gift.giver_text(FRIEND, {"state": "ok", "username": "Lucy"}), "Lucy · 0x2222…2222")
	eq(Gift.giver_text(FRIEND, {"state": "none"}), "0x2222…2222 (no LAU)")
	eq(Gift.giver_text(FRIEND, {}), "0x2222…2222", "unread: the address alone")


func test_only_a_persons_wallet_gives() -> void:
	eq(Gift.is_person_code("0x"), true, "no code: a person's wallet")
	eq(Gift.is_person_code("0xef0100" + "ab".repeat(20)), true, "an EIP-7702 delegation is still a person's key")
	eq(Gift.is_person_code("0x6080604052"), false, "a contract (a distributor paying many LAUs) gives nobody a gift")
	eq(Gift.is_person_code(null), null, "unread")
	var gs := [{"from": FRIEND, "block": 10, "tx": "a"}, {"from": ME, "block": 12, "tx": "b"}, {"from": MY_LAU, "block": 14, "tx": "c"},
		{"from": FRIEND, "block": 16, "tx": "d"}]
	var k := Gift.from_people(gs, {FRIEND: true, ME: false})
	eq(k["held_from"], 14, "an unread sender holds the cursor before its block")
	eq(k["gifts"].map(func(x): return x["tx"]), ["a"], "the contract's dropped; at and after the unread block, wait")
	k = Gift.from_people(gs, {FRIEND: true, ME: false, MY_LAU: true})
	eq(k["held_from"], -1)
	eq(k["gifts"].map(func(x): return x["tx"]), ["a", "c", "d"])
