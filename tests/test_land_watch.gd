extends TestCase
## WP 29.1–29.3 (LEARNINGS §174–176): land changing hands, from the claims index's rows. Addresses and takes are made up.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const ME := "0xaaaa000000000000000000000000000000000001"
const B := "0xbbbb000000000000000000000000000000000002"
const C := "0xcccc000000000000000000000000000000000003"


func _take(w: String, q: String, lat: String, lon: String, block: int, index: int = 0) -> Dictionary:
	return {"tx": "0x%x" % (block * 10 + index), "block": block, "index": index, "wallet": w, "yue": w, "qing": q, "lat": lat, "lon": lon}


func _kinds(got: Dictionary) -> Array:
	return got["events"].map(func(e): return e["kind"])


func test_the_first_look_is_no_news() -> void:
	var rows := [_take(B, Q, "0x1", "0x2", 100), _take(ME, Q, "0x1", "0x2", 101)]
	var got := LandWatch.events(rows, {}, ME)
	eq(got["events"], [], "never looked: nothing is news")
	eq(got["cursor"], {"block": 101, "index": 0}, "the cursor moves to the newest take")
	eq(LandWatch.events([], {}, ME)["cursor"], {}, "no takes: no cursor")
	eq(LandWatch.events([], {"block": 5, "index": 0}, ME)["cursor"], {"block": 5, "index": 0}, "no takes: the cursor stays")


func test_every_kind_for_the_watching_wallet() -> void:
	var rows := [
		_take(ME, Q, "0x1", "0x0", 100),           # mine (before the cursor)
		_take(B, Q, "0x01", "0x0", 110),           # lost: B takes my cell (keys normalised)
		_take(ME, Q, "0x1", "0x0", 111),           # won: I take it back from B
		_take(ME, Q, "0x1", "0x0", 112),           # again: I bank more on my own
		_take(C, Q2, "0x0", "0x0", 113, 0),        # first: C claims a new cell
		_take(B, Q2, "-0x0", "0x0", 113, 1),       # retake: B takes C's (same block, later index)
		_take(ME, Q2, "0x5", "0x5", 114),          # mine: a first claim of mine
	]
	var got := LandWatch.events(rows, {"block": 100, "index": 0}, ME.to_upper().replace("0X", "0x"))
	eq(_kinds(got), ["lost", "won", "again", "first", "retake", "mine"], "each take's kind, oldest first, case-blind")
	eq(got["events"][0]["prev"], ME, "the holder before the loss")
	eq(got["events"][4]["prev"], C, "the same block's earlier take held it")
	eq(got["cursor"], {"block": 114, "index": 0})
	eq(LandWatch.losses(got["events"]).size(), 1)
	eq(LandWatch.events(rows, {"block": 113, "index": 0}, ME)["events"].size(), 2, "after (113, 0): the later index and 114")
	eq(_kinds(LandWatch.events(rows, {"block": 100, "index": 0}, "")), ["retake", "retake", "retake", "first", "retake", "first"],
		"no wallet: only first claims and retakes")


func test_a_long_absence_keeps_the_newest() -> void:
	var rows: Array = []
	for i in 40:
		rows.append(_take(B, Q, "0x%x" % i, "0x0", 200 + i))
	var got := LandWatch.events(rows, {"block": 199, "index": 0}, ME)
	eq(got["events"].size(), LandWatch.MAX_EVENTS)
	eq(got["more"], 40 - LandWatch.MAX_EVENTS)
	eq(int(got["events"][-1]["row"]["block"]), 239, "the newest kept")


func test_held_and_holder() -> void:
	var rows := [_take(ME, Q, "0x1", "0x0", 100), _take(B, Q, "0x1", "0x0", 101), _take(ME, Q, "0x2", "0x0", 102)]
	eq(LandWatch.held(rows, ME), [Q + "|0x2|0x0"], "the retaken cell is no longer mine")
	eq(String(LandWatch.holder_of(rows, Q, "0x01", "0x0")["wallet"]), B)
	eq(LandWatch.holder_of(rows, Q2, "0x1", "0x0"), {}, "another QING's cell")


func test_words() -> void:
	var rows := [_take(ME, Q, "0x1", "0x0", 28294095), _take(B, Q, "0x1", "0x0", 28294200)]
	var ev: Dictionary = LandWatch.events(rows, {"block": 1, "index": 0}, ME)["events"][1]
	var name_of := func(w: String) -> String: return "bear" if w == B else ""
	var town_of := func(_q: String) -> String: return "Zürich QING"
	eq(LandWatch.line(ev, name_of, town_of, "(+1, 0)"), "bear took your cell (+1, 0) at Zürich QING (VITUS mint, block 28,294,200)")
	eq(LandWatch.offset_text(1, -2), "(+1, −2)")
	eq(LandWatch.offset_text(0, 0), "(0, 0)")
	eq(WorldLattice.flare_words("lost", 1, -2, "bear"), "(+1, −2)\nTAKEN FROM YOU")
	eq(WorldLattice.flare_words("retake", 0, 3, "bear"), "(0, +3)\nBEAR TOOK IT")
	eq(WorldLattice.flare_words("again", 0, 0, ""), "(0, 0)\nYOU BANKED MORE")


func test_the_alert_and_its_button() -> void:
	var note := {"kind": "land", "text": "bear took your cell", "place": "Zürich QING", "go": {"to": "war", "qing": Q, "lat": "0x1", "lon": "0x0"}}
	var b := NoteAction.of(note, {"here": ""})
	eq(b["label"], "Win it back at Zürich QING")
	eq(b["go"], {"to": "war", "qing": Q, "lat": "0x1", "lon": "0x0"}, "the war table at that QING, the cell carried")
	eq(NoteAction.of(note, {"here": Q})["label"], "Win it back", "already there")
	eq(AlertGate.title_of("land"), "LAND LOST")
	check(AlertGate.text_of({"kind": "land", "count": 3, "text": "x"}).begins_with("3 of your WORLD cells taken"))
	var prefs := AlertPrefs.new("user://test_alerts_land.cfg")
	check(prefs.on("land") and prefs.kinds.has("land") and AlertPrefs.LABELS.has("land"), "a switch in Notifications")


func test_the_feed_line() -> void:
	var ctx := {"me": ME, "name": func(w, _c): return "bear" if w == B else ("You" if w == ME else "cat"), "place": func(_q): return "Zürich QING"}
	eq(NetEvents.format({"k": "land", "w": B, "w2": ME, "room": Q, "block": 28294200, "kind": "lost", "cell": "(+1, 0)"}, ctx),
		"bear took your WORLD cell (+1, 0) at Zürich QING ✓ (VITUS mint, block 28,294,200)")
	eq(NetEvents.format({"k": "land", "w": C, "room": Q, "block": 7, "kind": "first", "cell": ""}, ctx),
		"cat claimed a WORLD cell at Zürich QING, the first to hold it ✓ (VITUS mint, block 7)")
	check(NetEvents.LOCAL_KINDS.has("land"))


func test_standing_on_a_cell() -> void:
	var l := WorldLattice.new()
	var c := WorldCells.new()
	c.ok = true
	c.cells = {WorldCells.key(1, -2): BigInt.from_decimal("66"), WorldCells.key(0, 1): BigInt.from_decimal("0")}
	c.captures = {WorldCells.key(1, -2): {"wallet": B, "block": 9, "tx": "0x1"}}
	l.cells = c
	var on := l.cell_near(WorldLattice.cell_pos(1, -2) + Vector3(0.4, 0, -0.3))
	eq([on.get("di"), on.get("dj")], [1, -2], "on the pillar's cell")
	eq(l.cell_near(WorldLattice.cell_pos(1, -2) + Vector3(1.4, 0, 0)), {}, "too far from its foot")
	eq(l.cell_near(WorldLattice.cell_pos(0, 1)), {}, "a cell read 0 stands nothing")
	eq(l.cell_near(WorldLattice.cell_pos(3, 3)), {}, "an unread cell offers nothing")
	eq(WorldLattice.cell_words(on, "bear"), "WORLD cell (+1, −2) · held by bear · 66 banked · the war table: contest it")
	check(WorldLattice.cell_words(on, "you").begins_with("your WORLD cell (+1, −2)"))
	l.free()


func test_seats() -> void:
	var rows := [_take(ME, Q, "0x5", "0x7", 100), _take(B, Q, "0x9", "0x9", 101), _take(ME, Q2, "0x0", "0x0", 102), _take(B, Q2, "0x0", "-0x0", 103)]
	var centres := {Q: WorldClaims.cell_key("0x05", "0x7"), Q2: WorldClaims.cell_key("0x0", "0x0")}
	var b := LandRush.board(rows, 200, centres)
	var by := {}
	for p in b["players"]:
		by[p["wallet"]] = p["seats"]
	eq(by, {ME: 1, B: 1}, "ME holds Q's seat; B took Q2's from ME")
	eq(LandRush.town(b, Q)["seat"], ME)
	eq(LandRush.town(b, Q2)["seat"], B)
	eq(LandRush.board(rows, 200)["players"][0]["seats"], 0, "no centres: no seats counted")
	check(LandRush.player_line(1, {"cells": 2, "towns": 2, "seats": 1}, "enteh").ends_with("· ♛ 1 seat"))
	eq(LandRush.centre_key("", "x"), "", "unread words: no centre")


func test_seat_words() -> void:
	eq(WorldLattice.seat_words("Zürich QING", {}, "", ""), "SEAT OF ZÜRICH QING\nempty: the first Code here takes it")
	eq(WorldLattice.seat_words("Zürich QING", {"block": 28294095}, "enteh", "66"), "SEAT OF ZÜRICH QING\nheld by enteh · since block 28,294,095\n66 banked")
	check(WorldLattice.seat_words("Zürich QING", {"block": 1}, "you", "").contains("YOURS"))


func test_the_seat_on_the_now_line() -> void:
	var zero := BigInt.from_int(0)
	var v66 := BigInt.from_int(66)
	check(WorldStake.seat_goal(zero, "", "one", BigInt.from_int(1), "Zürich QING")["text"] == "◆ Take the seat of Zürich QING: it is empty")
	eq(WorldStake.seat_goal(v66, "enteh", "one", BigInt.from_int(1), "Z"), {}, "a roll of 1 cannot beat 66")
	eq(WorldStake.seat_goal(v66, "enteh", "roll", BigInt.from_int(500), "Z")["text"], "◆ Take the seat of Z from enteh: this block's roll beats it")
	eq(WorldStake.seat_goal(v66, "enteh", "roll", BigInt.from_int(65), "Z"), {}, "this block's roll is below it")
	eq(WorldStake.seat_goal(v66, "you", "roll", BigInt.from_int(500), "Z"), {}, "yours already")
	eq(WorldStake.seat_goal(null, "", "roll", BigInt.from_int(500), "Z"), {}, "unread: no goal")
	eq(WorldStake.seat_goal(zero, "", "none", BigInt.from_int(0), "Z"), {}, "no roll: no goal")


func test_the_land_crown() -> void:
	const S0 := 28200000  # season 282
	var rows := [_take(B, Q, "0x1", "0x0", S0 + 10), _take(B, Q, "0x2", "0x0", S0 + 11), _take(ME, Q2, "0x0", "0x0", S0 + 50),
		_take(ME, Q, "0x1", "0x0", S0 + 100000 + 5),  # season 283: ME retakes one of B's
		_take(ME, Q, "0x3", "0x0", S0 + 100000 + 6)]
	eq(LandRush.crowns(rows, S0 + 99999), [], "season 282 has not closed yet")
	var cs := LandRush.crowns(rows, S0 + 200000 + 1)
	eq(cs.map(func(c): return [c["season"], c["wallet"], c["cells"], c["towns"]]), [[282, B, 2, 1], [283, ME, 3, 2]],
		"each closed season: the most land held at its last block (land from earlier seasons still counts while held)")
	eq(LandRush.crowns_of(cs, ME.to_upper().replace("0X", "0x")), 1)
	eq(LandRush.crown_line(cs[0], "bear"), "♛ season 282 · bear · 2 cells in 1 town")
	eq(LandRush.closing_line(28296800), "season 282 closes in 3,200 blocks (block 28,300,000): who holds the most land then wears its land crown")
	eq(WorldLoot.ranks({"crowns": 1}).filter(func(r): return r["id"] == "crowned")[0]["earned"], true)
	eq(WorldLoot.ranks({}).filter(func(r): return r["id"] == "crowned")[0]["earned"], null, "unread: —, never false")
	var ctx := {"me": ME, "name": func(w, _c): return "bear", "place": func(_q): return "Q"}
	eq(NetEvents.format({"k": "land_crown", "w": B, "season": 282, "cells": 26, "towns": 16, "block": 28300000}, ctx),
		"♛ bear wears season 282's land crown: 26 cells in 16 towns when it closed at block 28,300,000")
