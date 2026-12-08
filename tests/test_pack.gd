extends TestCase
## Your pack (WP 17.1): Pack (chain items from one read, local finds labelled "this computer") and PackParser (her typed
## verbs; a move only presets "Where to keep it").

const W := "0x18f621662d6a1f23700ea32d146b32195dc33111"
const L := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func _player(with_yue := false) -> PlayerState:
	var ps := PlayerState.new()
	ps.wallet = W
	ps.lau = L
	ps.yue = "0x424d379cfee2b79b9d66bf9f94cc51ae0165554b" if with_yue else ""
	ps.ok = true
	ps.block = 28_250_000
	for k in PlayerState.TOKENS:
		ps.holdings[k] = {"wallet": PackedInt64Array(), "lau": PackedInt64Array()}
		ps.holdings_read[k] = {"wallet": true, "lau": true}
	ps.holdings["fornax"]["wallet"] = BigInt.from_decimal("5000000000000000000")
	ps.holdings["fomalhaute"]["lau"] = BigInt.from_decimal("1500000000000000000")
	return ps


func test_parse_inventory_and_examine() -> void:
	for t in ["i", "/i", "> i", ">inventory", "/pack", "bag", "  /INV  "]:
		eq(PackParser.parse(t), {"verb": "inventory"}, t)
	eq(PackParser.parse("x fornax"), {"verb": "examine", "item": "fornax"})
	eq(PackParser.parse("> examine the qZů"), {"verb": "examine", "item": "qzů"}, "fillers dropped, case folded")
	eq(String(PackParser.parse("/x")["verb"]), "", "examine what?")
	check(String(PackParser.parse("/x")["why"]).contains("Examine what"))
	eq(PackParser.parse("hello there"), {}, "not a pack line")
	eq(PackParser.parse("/go void"), {}, "a room's verb is left to RoomVerbs")
	eq(PackParser.parse(""), {})


func test_parse_moves() -> void:
	eq(PackParser.parse("put 5 fornax in lau"), {"verb": "move", "item": "fornax", "amount": "5", "dir": 0})
	eq(PackParser.parse("> PUT ALL Fornax into my LAU"), {"verb": "move", "item": "fornax", "amount": "all", "dir": 0})
	eq(PackParser.parse("/take 1.5 fomalhaute from lau"), {"verb": "move", "item": "fomalhaute", "amount": "1.5", "dir": 1})
	eq(PackParser.parse("take everything fomalhaute out of the lau"), {"verb": "move", "item": "fomalhaute", "amount": "all", "dir": 1})
	eq(PackParser.parse("put .25 tethys in wallet"), {"verb": "move", "item": "tethys", "amount": ".25", "dir": 1}, "in wallet = out of the LAU")
	eq(PackParser.parse("drop 2 fornax in yue"), {"verb": "move", "item": "fornax", "amount": "2", "dir": 2})
	eq(PackParser.parse("put fornax in yue"), {"verb": "move", "item": "fornax", "amount": "", "dir": 2}, "no amount: the panel asks")
	eq(PackParser.parse("take receptacle from lau"), {"verb": "move", "item": "receptacle", "amount": "", "dir": 1}, "her line's shape")


func test_parse_refusals() -> void:
	for t in ["take fornax from yue", "take fornax", "take fornax in lau", "drop fornax in lau", "put fornax", "put 5 in lau",
			"take 5 fornax from wallet", "put -3 fornax in lau"]:
		var p := PackParser.parse(t)
		eq(String(p.get("verb", "x")), "", t)
		check(String(p.get("why", "")) != "", t + " says why")
	check(String(PackParser.parse("take fornax from yue")["why"]).contains("gives nothing back"))
	check(String(PackParser.parse("put -3 fornax in lau")["why"]).contains("above zero"))


func test_chain_rows_unread_and_held() -> void:
	var rows := Pack.chain(_player())
	eq(rows.size(), HoldingsMoves.MOVABLE.size() + Pack.SHOWN_ONLY.size(), "the five movable + CROWS, WITHOUT, Basilica, DO")
	var by := {}
	for r in rows:
		by[r["key"]] = r
	check(by["fornax"]["held"])
	eq(by["fornax"]["wallet"], TokenFormat.wei_to_tokens(BigInt.from_decimal("5000000000000000000")))
	eq(by["fornax"]["yue"], "—", "no YUE: unread, never 0")
	eq(by["fornax"]["block"], 28_250_000)
	check(by["fomalhaute"]["held"])
	check(not by["tethys"]["held"], "zero everywhere read")
	check(by["tethys"]["wallet"] != "—", "a read zero is shown as read")
	check(not by["crows"]["movable"])
	var bad := _player()
	bad.ok = false
	for r in Pack.chain(bad):
		eq(r["wallet"], "—")
		eq(r["block"], -1)
	eq(Pack.chain(null), [])


func test_local_finds_are_labelled() -> void:
	var e: Dictionary = SpecimenBook.catalogue()[0]
	var finds := {"basins": {3: {"item": 228, "score": 9, "tx": "0xabc", "block": 28_100_000}},
		"book": {e.id: {"at": "0x1", "where": "x", "block": 28_200_000}, "meteorite:0x1:5:0": {"block": 1}},
		"prizes": {"0xq": [{"kind": "moon"}, {"kind": "moon"}, {"kind": "trophy"}]}}
	var items := Pack.local(finds)
	for it in items:
		eq(it["where"], Pack.THIS_COMPUTER, String(it["key"]))
	var keys := items.map(func(i): return i["key"])
	check("basin_3" in keys and "book_meteorites" in keys and "prize_moon" in keys and "prize_trophy" in keys)
	check(("book_" + String(e.page)) in keys)
	var basin: Dictionary = items[keys.find("basin_3")]
	check(String(basin["name"]).contains("#228") and String(basin["name"]).contains("INTENTION"))
	eq(basin["block"], 28_100_000)
	var moon: Dictionary = items[keys.find("prize_moon")]
	check(String(moon["name"]).contains("×2"))
	eq(Pack.local({}), [])


func test_resolve_and_examine() -> void:
	eq(Pack.resolve("Fornax"), "fornax")
	eq(Pack.resolve("qzů"), "qzu")
	eq(Pack.resolve("foma"), "fomalhaute")
	eq(Pack.resolve("forn"), "fornax", "a unique prefix")
	eq(Pack.resolve("fo"), "", "too short to guess")
	eq(Pack.resolve("receptacle"), "")
	var local := Pack.local({"prizes": {"0xq": [{"kind": "moon"}]}})
	eq(Pack.resolve("plush", local), "prize_moon")
	var ps := _player()
	var line := Pack.examine("fornax", ps, local)
	check(line.contains("block 28250000") and line.contains("YUE —"), line)
	check(Pack.examine("plush moon", ps, local).contains("not a chain fact"))
	check(Pack.examine("crows", ps, []).contains("not moved"))
	check(Pack.examine("receptacle", ps, local).begins_with("No “receptacle”"))
	check(Pack.examine("fornax", null, []).contains("—"), "unread")
	check(Pack.contents_line(ps, local).contains("Fornax") and Pack.contents_line(ps, local).contains("this computer"))


func test_panel_preset_takes_the_words() -> void:
	var hp := HoldingsPanel.new()
	hp.preset("fornax", 2, "1.5", "From your words")
	eq(hp.selection(), {"token": "fornax", "dir": 2, "amount": "1.5"})
	hp.preset("tethys", 1)
	eq(hp.selection(), {"token": "tethys", "dir": 1, "amount": ""}, "her places' preset leaves no amount")
	hp.free()


func test_pack_key_waits_for_the_first_hour() -> void:
	check(FirstHour.HIDDEN.has("pack"))
	check(InputMap.has_action("pack"))
