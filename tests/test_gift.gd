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
