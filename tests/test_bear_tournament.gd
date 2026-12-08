extends TestCase
## Her tournament (WP 17.3): BearTournament seeds a bracket of up to eight bears from the draw block's hash, settles each
## bout by bar cards (the Bars Duel rule; ties to the hash), writes it as one room line and replays it. No network.

const Q := "0x1111111111111111111111111111111111111111"
const H1 := "0xabababababababababababababababababababababababababababababababab"
const H2 := "0xcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd"


static func _w(i: int) -> String:
	return "0x%08x" % (0x10000000 + i) + "00".repeat(16)


static func _card(hypo: String, epi: String, owner := "you") -> Dictionary:
	return BarDeck.card(Q, "Here", BigInt.from_decimal(hypo), BigInt.from_decimal(epi), 100, owner)


static func _house_deck() -> Array:
	var out: Array = []
	for i in 6:
		out.append(_card("1" + "0".repeat(20 - i * 3), "1" + "0".repeat(10 + i), "dysnomia"))
	return out


func test_her_court_is_the_house() -> void:
	var hb := BearTournament.house_bears(_house_deck())
	eq(hb.size(), 5, "her five Court bears, no more")
	eq(String(hb[0]["name"]), "Judge Bear")
	eq(String(hb[1]["name"]), "Witness A")
	eq(String(hb[4]["name"]), "Juror 2")
	eq(String(hb[0]["lau"]), String(AuncientCourt.BEARS[0]["lau"]))
	eq(hb[0]["card"], _house_deck()[0], "the Judge plays Dysnomia's strongest card")
	eq(BearTournament.house_bears([]).size(), 0, "an unread house deck plays no card")
	eq(BearTournament.house_bears(_house_deck().slice(0, 2)).size(), 2)


func test_players_enter_with_their_bars_here() -> void:
	var board := [{"wallet": _w(1), "hypobar": BigInt.from_decimal("5000"), "epibar": BigInt.from_decimal("70")},
		{"wallet": _w(2).to_upper().replace("0X", "0x"), "hypobar": BigInt.from_decimal("9"), "epibar": BigInt.from_decimal("0")}]
	var r := BearTournament.player_bears([_w(1), _w(2), _w(3), _w(1)], board, 1234, Q, "Here", {_w(1): "Ann"})
	eq(r["bears"].size(), 2)
	eq(String(r["bears"][0]["name"]), "Ann")
	eq(int(r["bears"][0]["card"]["block"]), 1234, "the card carries its block")
	eq(r["out"].size(), 1, "the same wallet twice enters once")
	check(String(r["out"][0]["why"]).contains("one Su here"), "no bars here: says how to get a card")
	var unread := BearTournament.player_bears([_w(1)], board, -1, Q, "Here")
	eq(unread["bears"].size(), 0)
	check(String(unread["out"][0]["why"]).contains("—"), "unread is not 'no bars'")


func test_the_field_fills_with_the_house() -> void:
	var hb := BearTournament.house_bears(_house_deck())
	var ps: Array = []
	for i in 3:
		ps.append({"id": _w(i), "kind": "player", "card": _card("100", "10")})
	var f := BearTournament.entrants(ps, hb)
	eq(f.size(), 8)
	eq(String(f[3]["id"]), "h0", "players first, then her Judge")
	ps.clear()
	for i in 10:
		ps.append({"id": _w(i), "kind": "player", "card": _card("100", "10")})
	f = BearTournament.entrants(ps, hb)
	eq(f.size(), 8)
	check(f.all(func(e): return e["kind"] == "player"), "eight players: no house")
	eq(BearTournament.entrants([], hb).size(), 5, "the house alone still plays")


func test_the_draw_is_the_blocks() -> void:
	var field := BearTournament.entrants([], BearTournament.house_bears(_house_deck()))
	var a := BearTournament.draw(field, 500, H1)
	var b := BearTournament.draw(field, 500, H1)
	check(a["ok"])
	eq(a, b, "the same block, the same bracket")
	eq(int(a["size"]), 8)
	eq(a["rounds"].size(), 3, "quarters, semis, final")
	var byes := 0
	for m in a["rounds"][0]:
		if String(m["how"]) == "bye":
			byes += 1
	eq(byes, 3, "five bears in eight seats: three byes")
	check(field.any(func(e): return e["id"] == a["champion"]))
	var c := BearTournament.draw(field, 501, H2)
	check(c["seeds"] != a["seeds"], "another block seeds another way")
	check(not BearTournament.draw(field, 500, "0x12")["ok"], "an unread hash draws nothing")
	check(not BearTournament.draw(field.slice(0, 1), 500, H1)["ok"])
	eq(int(BearTournament.draw(field.slice(0, 3), 500, H1)["size"]), 4)
	eq(int(BearTournament.draw(field.slice(0, 2), 500, H1)["size"]), 2)
	eq(BearTournament.round_name(0, 3), "QUARTER-FINALS")
	eq(BearTournament.round_name(2, 3), "FINAL")


func test_a_bout_by_the_bars_duel_rule() -> void:
	var by := {"a": {"card": _card("1000000", "100")}, "b": {"card": _card("100", "1000000")}}
	var bt := BearTournament.bout(by, "a", "b", 0, 0, H1)
	var stat := int(bt["stat"])
	eq(String(bt["winner"]), "a" if stat == 0 else "b", "the stat the hash picked: the higher floors win")
	eq(String(bt["how"]), "floors")
	# the same floors: the exact bars decide
	by = {"a": {"card": _card("1000001", "5")}, "b": {"card": _card("1000000", "5")}}
	for r in 4:
		var x := BearTournament.bout(by, "a", "b", r, 0, H1)
		if int(x["stat"]) == 0:
			eq(String(x["winner"]), "a")
			eq(String(x["how"]), "bars")
		else:
			eq(String(x["how"]), "other", "EAGLE level: RAVEN's bars decide")
			eq(String(x["winner"]), "a")
	# every bar equal: the hash
	by = {"a": {"card": _card("77", "7")}, "b": {"card": _card("77", "7")}}
	var t := BearTournament.bout(by, "a", "b", 0, 0, H1)
	eq(String(t["how"]), "hash")
	eq(t, BearTournament.bout(by, "a", "b", 0, 0, H1))
	var bye := BearTournament.bout(by, "a", BearTournament.BYE, 0, 0, H1)
	eq(String(bye["winner"]), "a")
	eq(String(bye["how"]), "bye")
	check(BearTournament.bout_text(BearTournament.bout({"a": {"name": "Ann", "card": _card("1000000", "1")}, "b": {"name": "Bo", "card": _card("10", "1000000")}}, "a", "b", 0, 0, H1), {"a": {"name": "Ann"}, "b": {"name": "Bo"}}).contains("beats"))


func test_the_room_line_replays() -> void:
	var ps: Array = []
	for i in 3:
		ps.append({"id": _w(i), "kind": "player", "card": _card(str(10 ** (i + 2)), str(7 * (i + 1)))})
	var field := BearTournament.entrants(ps, BearTournament.house_bears(_house_deck()))
	var t := BearTournament.draw(field, 28_000_000, H1)
	var ln := BearTournament.line(t, field, 27_500_000)
	check(ln.begins_with("🧸 bears v1 "))
	check(ln.length() < 140, "one short room line: %d chars" % ln.length())
	var p := BearTournament.parse(ln)
	eq(int(p["block"]), 28_000_000)
	eq(int(p["house_block"]), 27_500_000)
	eq(p["ids"].size(), 8)
	eq(String(p["ids"][0]), _w(0).substr(2, 8))
	eq(String(p["ids"][3]), "h0")
	var cards := {}
	for e in field:
		cards[BearTournament._code(String(e["id"]))] = e["card"]
	var rp := BearTournament.replay(p, H1, cards)
	check(rp["ok"])
	check(rp["champion_ok"], "anyone's replay crowns the same bear")
	# a line naming another champion does not stand
	var other := ""
	for c in p["ids"]:
		if c != p["champion"]:
			other = c
			break
	var forged := BearTournament.parse(ln.substr(0, ln.rfind(">") + 2) + other)
	var fr := BearTournament.replay(forged, H1, cards)
	check(fr["ok"] and not fr["champion_ok"])
	check(String(fr["why"]).contains("replay crowns"))
	cards.erase("h2")
	check(not BearTournament.replay(p, H1, cards)["ok"], "a card not read: —")
	eq(BearTournament.parse("🧸 bears v1 x h@1 h0,h0 > h0"), {}, "a bear twice")
	eq(BearTournament.parse("🧸 bears v1 x h@1 h0,h1 > h2"), {}, "the champion must be in the field")
	eq(BearTournament.parse("hello"), {})
	eq(BearTournament.line({"ok": false}, [], 0), "")
