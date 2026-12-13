extends TestCase
## Who spoke, what you hold, names you keep (WP 20.15, LEARNINGS §121). Fixtures read live 2026-12-09 at block 28,263,384:
## the room line "E 277.7T" by Everest92 at QING 0x0a2f…2634, its Soul's wallet through CHO.GetAddressBySoul, that
## wallet's LAU, a Soul no player has (12345: SoulNotEntered), and LAU.Alias(Fornax) from its owner (AliasNotFound).

const BLOCK := 28263384
const QING := "0x0a2f46d1d07ea169acea81bdc6d73ed0f5812634"
const LINE := {"address": QING, "blockNumber": "0x1af16d0", "logIndex": "0xe",
	"transactionHash": "0x20dca7bf8fba50b0d97b444b20752bec6fecdeae06425c018966afb93f9a0bfe",
	"topics": ["0xb916a3aaef1d0f80cd78f5fca0067f557f3db4a63748929d2e5e8d0014549374"],
	"data": "0x00000000000000000000000000000000000000000000000000000000000000800000000000000000000000000000000000000000000000000000c84b7317a57900000000000000000000000000000000000000000000000000011008f6d1480100000000000000000000000000000000000000000000000000000000000000c000000000000000000000000000000000000000000000000000000000000000094576657265737439320000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000845203237372e3754000000000000000000000000000000000000000000000000"}
const SOUL := "220226379031929"
const AURA := "299105663404033"
const WALLET := "0x1f97b6e05e6a3ea09c114df4b11cabd7eba56436"
const LAU := "0xdbb032e7895ca4a81bc4422e0b5a2cc4c056f509"
const ADDR_RET := "0x0000000000000000000000001f97b6e05e6a3ea09c114df4b11cabd7eba56436"
const LAU_RET := "0x000000000000000000000000dbb032e7895ca4a81bc4422e0b5a2cc4c056f509"
const NOT_ENTERED := "0xbba4853d0000000000000000000000000000000000000000000000000000000000003039"
const ALIAS_NOT_FOUND := "0x5f2c73e5000000000000000000000000f6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7"
const STRANGER := "0x0be6bab5000000000000000000000000000000000000000000000000000000000000dead000000000000000000000000000000000000000000000000000000000000dead000000000000000000000000dbb032e7895ca4a81bc4422e0b5a2cc4c056f509"


func _line() -> Dictionary:
	return ChatLog.parse_room(LINE)


func test_the_line_carries_a_soul_not_a_wallet() -> void:
	var l := _line()
	eq(l["name"], "Everest92")
	eq(l["text"], "E 277.7T")
	eq(l["soul"], SOUL)
	eq(l["aura"], AURA)
	check(not l.has("wallet"), "a room line names no wallet")


func test_soul_to_wallet_checked_by_its_aura() -> void:
	eq(SoulBook.aura_of(WALLET), AURA, "Aura = wallet mod MotzkinPrime")
	var e := SoulBook.entry_of(SOUL, AURA, {"ok": true, "data": ADDR_RET}, {"ok": true, "data": LAU_RET}, BLOCK)
	eq(e["state"], "known")
	eq(e["wallet"], WALLET)
	eq(e["lau"], LAU)
	eq(e["aura_ok"], true)
	eq(e["block"], BLOCK)
	var bad := SoulBook.entry_of(SOUL, "1", {"ok": true, "data": ADDR_RET}, {}, BLOCK)
	eq(bad["aura_ok"], false, "a line whose Aura is not its wallet's says so")
	eq(bad["lau"], null, "the LAU not asked is unread, not none")


func test_no_player_and_unread_differ() -> void:
	var none := SoulBook.entry_of("12345", "", {"ok": false, "data": NOT_ENTERED}, {}, BLOCK)
	eq(none["state"], "none", "SoulNotEntered: no player has it")
	var failed := SoulBook.entry_of(SOUL, AURA, {"ok": false, "data": "", "chunk_error": {"ok": false}}, {}, BLOCK)
	eq(failed["state"], "unread", "a failed read is not 'no player'")
	var other := SoulBook.entry_of(SOUL, AURA, {"ok": false, "data": "0x08c379a0"}, {}, BLOCK)
	eq(other["state"], "unread", "another revert is no answer")
	var no_lau := SoulBook.entry_of(SOUL, AURA, {"ok": true, "data": ADDR_RET}, {"ok": true, "data": "0x" + "0".repeat(64)}, BLOCK)
	eq(no_lau["lau"], "", "a zero LAU is none now")


func test_the_card() -> void:
	SoulBook.forget_all()
	var l := _line()
	var c0 := SoulBook.card(l, {})
	check(c0.contains("Soul %s" % SOUL) and c0.contains("WALLET    —"), c0)
	var e := SoulBook.entry_of(SOUL, AURA, {"ok": true, "data": ADDR_RET}, {"ok": true, "data": LAU_RET}, BLOCK)
	var here := {"qing": QING, "block": BLOCK, "board": [{"wallet": "0x" + "1".repeat(40)}, {"wallet": WALLET}]}
	var c := SoulBook.card(l, e, here)
	check(c.contains("Everest92"), c)
	check(c.contains(WALLET) and c.contains("block %d" % BLOCK), c)
	check(c.contains("Aura ✓"), c)
	check(c.contains(LAU), c)
	check(c.contains(PlayerSpecimen.title(PlayerSpecimen.for_wallet(WALLET))), "the organism its avatar wears")
	check(c.contains("#2 of 2 here"), c)
	check(SoulBook.card(l, e, {"qing": "0x" + "2".repeat(40), "block": BLOCK, "board": []}).contains("TOWER     —"), "another QING's board is not this room's")
	check(SoulBook.card(l, e, {"qing": QING, "block": BLOCK, "board": []}).contains("none here"), "a read board without it")
	var none := SoulBook.entry_of(SOUL, AURA, {"ok": false, "data": NOT_ENTERED}, {}, BLOCK)
	check(SoulBook.card(l, none).contains("no player has this Soul") and SoulBook.card(l, none).contains("SoulNotEntered"))


func test_short_line_from_the_cache() -> void:
	SoulBook.forget_all()
	var l := _line()
	eq(SoulBook.short_line(l), "", "nothing before it is read")
	SoulBook.remember(SoulBook.entry_of(SOUL, AURA, {"ok": true, "data": ADDR_RET}, {}, BLOCK))
	var s := SoulBook.short_line(l)
	check(s.contains("0x1f97") and s.contains("block %d" % BLOCK) and s.contains("✓"), s)


func test_the_selector_is_the_view() -> void:
	eq(Abi.encode_call(SoulBook.SIG, [SOUL]).substr(0, 10), "0x60844f9d")
	check(not Contracts.SELECTORS.has("GetUserBySoul(uint64)"), "GetUserBySoul rewrites Entropy: never used as a read")


# --- Her contracts' tokens in the pack ---------------------------------------------------------------------

func _ps() -> PlayerState:
	var ps := PlayerState.new()
	ps.ok = true
	ps.block = BLOCK
	ps.wallet = WALLET
	# The wallet's real balances (whole tokens) at the survey; YANG, META, RING at 0; QI unread.
	var held := {"VOID": "3483", "YI": "841", "CHAN": "1970", "CHEON": "2401"}
	for sy in PlayerState.SYSTEM:
		var s := String(sy[0])
		ps.system[s] = BigInt.mul(BigInt.from_decimal(held.get(s, "0")), BigInt.from_decimal(PlayerState.ONE))
		ps.system_read[s] = s != "QI"
	return ps


func test_her_tokens_are_her_contracts() -> void:
	eq(PlayerState.SYSTEM.size(), 21)
	var seen := {}
	for sy in PlayerState.SYSTEM:
		var a := String(sy[1])
		eq(a, a.to_lower())
		eq(a.length(), 42)
		check(not seen.has(a), "each once: %s" % a)
		seen[a] = true
		check(not a in PlayerState.TOKENS.values(), "not one of the pack's moved tokens: %s" % sy[0])


func test_pack_lists_them_at_the_same_block() -> void:
	var ps := _ps()
	var rows := Pack.system(ps)
	eq(rows.size(), 21)
	eq(rows[0]["sym"], "VOID")
	eq(rows[0]["wallet"], "3,483")
	eq(rows[0]["block"], BLOCK)
	check(rows[0]["held"])
	var qi: Dictionary = rows.filter(func(r): return r["sym"] == "QI")[0]
	eq(qi["wallet"], "—", "unread is —, never 0")
	var line := Pack.system_line(ps)
	check(line.begins_with("VOID\u00a03,483 · YI\u00a0841 · CHAN\u00a01,970 · CHEON\u00a02,401"), line)
	check(line.contains("16 at 0") and line.contains("1 unread (—)"), line)
	eq(Pack.system_line(null), "—")


func test_x_names_her_token() -> void:
	eq(Pack.system_key("void"), "VOID")
	eq(Pack.system_key("Dysnomia Chao"), "CHOA")
	eq(Pack.system_key("fornax"), "", "the pack's own tokens stay the pack's")
	var x := Pack.examine("void", _ps(), [])
	check(x.contains("3,483") and x.contains("block %d" % BLOCK) and x.contains("not moved"), x)
	eq(Pack.resolve("void"), "", "never a key a move could take")
	eq(TownObjects.resolve("chan"), "", "> x chan reaches the pack in a territory")
	eq(TownObjects.resolve("void"), "monolith", "a town thing of the same word wins first (LEARNINGS §121)")


# --- Names you keep on your LAU --------------------------------------------------------------------------

func test_alias_limits_are_the_chains() -> void:
	eq(LauAlias.problem("y".repeat(32)), "")
	check(LauAlias.problem("y".repeat(33)) != "", "33 bytes reverted when simulated")
	eq(LauAlias.problem("火"), "")
	check(LauAlias.problem("é".repeat(17)) != "", "bytes, not characters")
	check(LauAlias.problem("  ") != "")
	check(LauAlias.problem("a\nb") != "")


func test_alias_reads() -> void:
	var none := LauAlias.parse_read({"ok": false, "kind": "revert", "revert": Abi.decode_revert(ALIAS_NOT_FOUND)}, BLOCK)
	eq(none["state"], "none")
	var stranger := LauAlias.parse_read({"ok": false, "kind": "revert", "revert": Abi.decode_revert(STRANGER)}, BLOCK)
	eq(stranger["state"], "unread", "a stranger learns nothing, and it is not 'none'")
	var set := LauAlias.parse_read({"ok": true, "result": "0x" + Abi.encode(["string"], ["Fornax fuel"])}, BLOCK)
	eq(set["state"], "set")
	eq(set["alias"], "Fornax fuel")


func test_alias_write_and_its_proof() -> void:
	var fx := Contracts.FORNAX
	check(not LauAlias.write_plan("", fx, "fuel")["ok"], "no LAU, nothing sent")
	check(not LauAlias.write_plan(LAU, fx, "fuel", {"state": "set", "alias": "fuel", "block": BLOCK})["ok"], "already kept")
	var p := LauAlias.write_plan(LAU, fx, " Fornax fuel ")
	check(p["ok"])
	eq(p["to"], LAU)
	eq(p["args"], [fx, "Fornax fuel"])
	eq(Abi.encode_call(String(p["sig"]), p["args"]).substr(0, 10), "0x00b660ef")
	var rec := {"status": "0x1", "from": WALLET, "to": LAU}
	var back := {"state": "set", "alias": "Fornax fuel", "block": BLOCK}
	check(LauAlias.verify(rec, WALLET, LAU, back, "Fornax fuel")["ok"])
	check(not LauAlias.verify(rec, WALLET, LAU, {"state": "none"}, "Fornax fuel")["ok"], "it must read back")
	check(not LauAlias.verify(rec, WALLET, LAU, {"state": "set", "alias": "other"}, "Fornax fuel")["ok"])
	check(not LauAlias.verify({"status": "0x0", "from": WALLET, "to": LAU}, WALLET, LAU, back, "Fornax fuel")["ok"])
	check(not LauAlias.verify({"status": "0x1", "from": WALLET, "to": QING}, WALLET, LAU, back, "Fornax fuel")["ok"])


func test_the_lau_name_comes_first() -> void:
	eq(LauAlias.label("", "", "Fornax"), "Fornax")
	check(LauAlias.label("", "fx", "Fornax").contains("this machine"))
	var l := LauAlias.label("fuel", "fx", "Fornax")
	check(l.begins_with("“fuel” (your name, kept on your LAU)") and l.ends_with("Fornax"), l)
	eq(TurnStrip.verb_of(LauAlias.WRITE_LABEL)["verb"], "Alias")
	eq(TurnStrip.verb_of(Journal.WRITE_LABEL)["verb"], "Log")
	eq(TurnStrip.verb_of(LauQing.LABEL)["verb"], "New")
