extends TestCase
## The Ledger Quarter: Cardinal Scheuchzer's lamps and threats (Scheuchzer), the book (Ledger.on_stage), split tally
## sticks (TallyStick), the tally wall's rows from Transfer logs (TallyBook), the Post Office's book text. No network.

const QING := "0x1111111111111111111111111111111111111111"
const PAYER := "0x2222222222222222222222222222222222222222"


func test_her_guardians_and_threats() -> void:
	eq(Scheuchzer.GUARDIANS.size(), 4)
	var ar := []
	for g in Scheuchzer.GUARDIANS:
		ar.append(int(g["arousal"]))
	eq(ar, [300, 200, 100, 0], "her order 0..3, arousal falling to calm")
	eq(Scheuchzer.CALM, {"valence": 1000, "arousal": 0, "dominance": 1000})
	eq(Scheuchzer.THREATS.size(), 5)
	eq(int(Scheuchzer.THREATS["perkins"]["arousal"]), 950)
	eq(String(Scheuchzer.THREATS["morey"]["shift"]), "Equalized")
	for k in Scheuchzer.THREATS:
		check(Scheuchzer.MEANING.has(k), "every threat has its plain words: %s" % k)


func test_threat_of_a_failure() -> void:
	eq(Scheuchzer.threat_of("simulate", true), "perkins", "the chain said it would fail")
	eq(Scheuchzer.threat_of("simulate", false), "gurney", "no answer to the simulation")
	eq(Scheuchzer.threat_of("precondition"), "gurney")
	eq(Scheuchzer.threat_of("link"), "gurney")
	eq(Scheuchzer.threat_of("sign"), "morey", "the wallet said no")
	eq(Scheuchzer.threat_of("verify"), "armstrong", "the mined tx is not the one asked for")
	eq(Scheuchzer.threat_of("receipt"), "bain")


func test_lamps_and_mood() -> void:
	eq(Scheuchzer.lamps_of({}), 0)
	eq(Scheuchzer.lamps_of({"stages": ["simulate"]}), 0, "simulating: none lit yet")
	eq(Scheuchzer.lamps_of({"stages": ["simulate", "sign"]}), 1, "asked to sign only after the simulation passed")
	eq(Scheuchzer.lamps_of({"stages": ["simulate", "sign", "pending"], "hash": "0xab"}), 2)
	eq(Scheuchzer.lamps_of({"stages": [], "hash": "0xab", "ok": true}), 3)
	eq(Scheuchzer.lamps_of({"hash": "0xab", "ok": true, "reread": true}), 4)
	eq(Scheuchzer.mood({"hash": "0xab", "ok": true, "reread": true}), Scheuchzer.CALM, "calm when all four are lit")
	eq(int(Scheuchzer.mood({"stages": ["sign"]})["arousal"]), 300)
	eq(int(Scheuchzer.mood({"threat": "armstrong"})["arousal"]), 850)
	check(Scheuchzer.line_of({}).begins_with("Calm"), "no write in hand")
	check(Scheuchzer.line_of({"threat": "morey"}).begins_with("Morey Implosion (Equalized)"), Scheuchzer.line_of({"threat": "morey"}))
	check(Scheuchzer.line_of({"ok": true, "hash": "0x1", "reread": true, "block": 28230000}).contains("block 28230000"), "the calm line names its block")
	check(Scheuchzer.line_of({"stages": ["sign"]}).begins_with("SIMULATED"), Scheuchzer.line_of({"stages": ["sign"]}))


func test_the_book_follows_the_stages() -> void:
	var book: Node = load("res://scripts/ledger/ledger.gd").new()
	var r: Dictionary = book.on_stage("Arcade play", "simulate", {})
	eq(Scheuchzer.lamps_of(r), 0)
	book.on_stage("Arcade play", "sign", {"simulated": "0x"})
	book.on_stage("Arcade play", "pending", {"hash": "0xabc"})
	r = book.on_stage("Arcade play", "confirmed", {"ok": true, "hash": "0xabc", "block": 28230001})
	eq(Scheuchzer.lamps_of(r), 3, "receipt verified; the re-read is the fourth")
	eq(int(r["block"]), 28230001)
	check(bool(r["closed"]), "the write is closed at its receipt")
	# The same label again is a new write, not more stages of the last one.
	var r2: Dictionary = book.on_stage("Arcade play", "simulate", {})
	check(r2["id"] != r["id"], "a new record")
	r2 = book.on_stage("Arcade play", "failed", {"stage": "simulate", "message": "reverted", "revert": {"message": "x"}})
	eq(String(r2["threat"]), "perkins")
	check(bool(r2["done"]), "a failure ends the write")
	eq(book.records.size(), 2)
	eq(book.verified().size(), 1, "only the confirmed one is verified")
	eq(book.last()["id"], r2["id"])
	book.free()


func test_tally_notches() -> void:
	# 12.34 Ⓐ = 1 thumb (10), 2 fingers (1), 3 barleycorns (0.1), 4 cuts (0.01).
	var n := TallyStick.notches("12340000000000000000")
	eq(n["notches"], [["thumb", 1], ["finger", 2], ["barleycorn", 3], ["cut", 4]])
	eq(int(n["count"]), 10)
	eq(String(n["rest_wei"]), "0")
	var one := TallyStick.notches("1000000000000000000")
	eq(one["notches"], [["finger", 1]], "1 Ⓐ: one finger")
	var dust := TallyStick.notches("5")
	eq(int(dust["count"]), 0)
	eq(String(dust["rest_wei"]), "5", "under a cut: said, not notched")
	var big := TallyStick.notches("1000000000000000000000000")  # 1,000,000 Ⓐ
	eq(int(big["count"]), TallyStick.MAX_NOTCHES, "her 63 at most")
	check(bool(big["capped"]), "capped")
	var lay := TallyStick.layout(n)
	eq(lay.size(), 10)
	check(float(lay[0][1]) > 0.0 and float(lay[9][1]) < 1.0 and float(lay[0][1]) < float(lay[9][1]), "along the stick, in order")
	eq(TallyStick.STOCK_FRAC, 42.0 / 63.0, "her 42 : 21")
	check(TallyStick.label("1000000000000000000", 28230000, "0x" + "ab".repeat(32)).begins_with("1 Ⓐ · block 28,230,000 · 0xabab…"),
		TallyStick.label("1000000000000000000", 28230000, "0x" + "ab".repeat(32)))


func _log(tx: String, block: int, idx: int, from: String, to: String, wei_hex: String, addr := Contracts.AFFECTION) -> Dictionary:
	return {"address": addr, "transactionHash": tx, "blockNumber": "0x%x" % block, "logIndex": "0x%x" % idx,
		"topics": [Contracts.TOPIC_TRANSFER, "0x" + from.substr(2).lpad(64, "0"), "0x" + to.substr(2).lpad(64, "0")], "data": wei_hex}


func test_tally_rows_from_logs() -> void:
	var one := "0x0de0b6b3a7640000"  # 1e18
	var logs := [
		_log("0xa1", 100, 0, PAYER, QING, one),
		_log("0xa2", 105, 3, PAYER, QING, "0x1bc16d674ec80000"),  # 2e18
		_log("0xa2", 105, 3, PAYER, QING, "0x1bc16d674ec80000"),  # the same log twice (overlapping windows)
		_log("0xa3", 106, 0, PAYER, "0x3333333333333333333333333333333333333333", one),  # to another QING
		_log("0xa4", 107, 0, PAYER, QING, one, "0x9999999999999999999999999999999999999999"),  # another token
	]
	var rows := TallyBook.rows_from_logs(logs, QING)
	eq(rows.size(), 2)
	eq(String(rows[0]["tx"]), "0xa2", "newest first")
	eq(String(rows[0]["amount_wei"]), "2000000000000000000")
	eq(String(rows[0]["from"]), PAYER)
	eq(int(rows[1]["block"]), 100)
	eq(TallyBook.topics(QING)[1], null, "any payer")


func test_book_text() -> void:
	var lp: Script = load("res://scripts/places/ledger_place.gd")
	check(String(lp.book_text([], "")).contains("No wallet connected"), "no wallet")
	check(String(lp.book_text([], PAYER)).contains("No writes yet"), "empty book")
	var t := String(lp.book_text([{"label": "Arcade play", "hash": "0x" + "cd".repeat(32), "ok": true, "reread": true, "block": 28230001},
		{"label": "Post", "threat": "morey"}], PAYER))
	check(t.contains("●●●● ") and t.contains("block 28,230,001"), t)
	check(t.find("Morey Implosion") < t.find("Arcade play"), "newest first")
	var p: Dictionary = lp.preview_record("2")
	eq(Scheuchzer.lamps_of(p), 2)
	check(bool(p["preview"]), "a preview says so")
	eq(String(lp.preview_record("bain")["threat"]), "bain")


func test_the_post_office_door_and_its_ground() -> void:
	var tv2: Script = load("res://scripts/world/territory_v2.gd")
	var mono := Vector3(-26, 0, 18)
	var d: Vector2 = tv2.ledger_door()
	eq(tv2.zone_at(Vector3(d.x, 0, d.y), mono), "ledger", "Use at its door")
	eq(tv2.zone_at(Vector3(0, 0, 16), mono), "", "the arrival spot is free")
	eq(tv2.zone_at(Vector3(9, 0, 0), mono), "su", "the Cone pylon is still Su")
	# Its footprint (the block behind the door, facing the Core) stays clear of every skyline tower slot (BarColumns'
	# arc behind the Room, either ring, the widest tower with its podium) and of the arcade's block.
	var u := LedgerFront.AT.normalized()
	var perp := Vector2(-u.y, u.x)
	var tower_half := BarColumns.podium_for(8.5) * 0.5  # the widest tower BarColumns stands (the leader of a few)
	for k in 29:
		var a := deg_to_rad(lerpf(BarColumns.ARC_FROM, BarColumns.ARC_TO, float(k) / 28.0))
		for r in BarColumns.RINGS:
			var t := Vector2(cos(a), sin(a)) * float(r) - LedgerFront.AT
			var along := t.dot(u)  # 0 at the door, 7 at the back wall
			var across := absf(t.dot(perp))
			var dx := maxf(0.0, maxf(-along, along - 7.0))
			var dy := maxf(0.0, across - 5.0)
			check(Vector2(dx, dy).length() > tower_half + 1.0, "a tower at %.0f° r %.0f clears the Post Office" % [rad_to_deg(a), r])
	check(LedgerFront.AT.distance_to(ArcadeFront.AT) > 15.0, "apart from the arcade")
	check(TerritoryLayout.CORE_LANDMARKS.has(LedgerFront.AT) and FairSite.KEEP_CLEAR.has(LedgerFront.AT), "in the keep-out lists")
