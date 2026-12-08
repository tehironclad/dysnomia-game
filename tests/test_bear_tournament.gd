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
	# the same bracket, bout by bout: the replay seeds from the codes exactly as the draw did
	var codes_of := func(xs: Array) -> Array: return xs.map(func(x): return BearTournament._code(String(x)))
	eq(codes_of.call(rp["t"]["seeds"]), codes_of.call(t["seeds"]), "the same seeding")
	for r in t["rounds"].size():
		for m in t["rounds"][r].size():
			eq(BearTournament._code(String(rp["t"]["rounds"][r][m]["winner"])), BearTournament._code(String(t["rounds"][r][m]["winner"])),
				"round %d bout %d" % [r, m])
	eq(BearTournament._code("18f62166"), "18f62166", "a code stays a code")
	eq(BearTournament._code("0x18F621662d6a1f23700ea32d146b32195dc33111"), "18f62166")
	# TournamentRead.match_codes: a code to a wallet this machine knows, never a guess
	var mc := TournamentRead.match_codes(["18f62166", "h0"], ["0x18f621662d6a1f23700ea32d146b32195dc33111", "0xabc"])
	eq(String(mc["why"]), "")
	eq(String(mc["wallets"]["18f62166"]), "0x18f621662d6a1f23700ea32d146b32195dc33111")
	check(String(TournamentRead.match_codes(["deadbeef"], [])["why"]).contains("—"), "unknown here: —")
	var twin := TournamentRead.match_codes(["18f62166"], ["0x18f621660000000000000000000000000000000a", "0x18f621660000000000000000000000000000000b"])
	check(String(twin["why"]).contains("two wallets"), "a shared code is never guessed")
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


func test_the_arena_draws_its_boards() -> void:
	var arena: GDScript = load("res://scripts/places/arena_place.gd")
	var ps: Array = []
	for i in 2:
		ps.append({"id": _w(i), "kind": "player", "name": "Player %d" % i, "card": _card(str(10 ** (i + 3)), str(9 * (i + 1)))})
	var field := BearTournament.entrants(ps, BearTournament.house_bears(_house_deck()))
	var t := BearTournament.draw(field, 28_000_000, H2)
	var r := {"ok": true, "t": t, "field": field, "out": [{"wallet": _w(7), "why": "no bars here"}], "house_block": 27_000_000, "block": 28_000_000}
	var cols: Dictionary = arena.board_columns(r)
	check(String(cols["head"]).contains("28,000,000"), "the board names its block")
	eq(cols["rounds"].size(), 4, "eight bears: quarter-finals, semi-finals, final, then the champion's column")
	check(String(cols["rounds"][0]).begins_with("QUARTER-FINALS"))
	check(String(cols["rounds"][2]).begins_with("FINAL"))
	check(String(cols["rounds"][3]).begins_with("CHAMPION"))
	check(String(cols["rounds"][0]).contains("▶"), "each bout marks its winner")
	var none: Dictionary = arena.board_columns({})
	check(String(none["rounds"][0]).contains("Not drawn yet"), "nothing drawn: no bracket shown")
	check(String(arena.board_columns({"ok": false, "why": "the chain's head: —"})["rounds"][0]).contains("—"), "a failed read says why")
	# the stage desk's words
	check(TournamentPanel.bears_text(r, [], {}).contains("out: no bars here"))
	check(TournamentPanel.bears_text({}, [_w(1)], {"block": -1, "bears": []}).contains("bars here: —"), "unread before the draw")
	check(TournamentPanel.bracket_text(r).contains("CHAMPION"))
	eq(TournamentPanel.line_of(r), BearTournament.line(t, field, 27_000_000))
	eq(TournamentPanel.line_of({}), "")
	# the room's posted brackets, as replayed here
	var ln := {"text": BearTournament.line(t, field, 27_000_000), "block": 28_000_005}
	var posted: String = arena.posted_board([{"line": ln, "state": "ok", "rp": {"champion_ok": true}},
		{"line": ln, "state": "failed", "rp": {"why": "who is 10000000…? —"}}, {"line": ln, "state": "reading", "rp": {}}])
	check(posted.contains("✓") and posted.contains("— block") and posted.contains("replaying"))
	check(TournamentPanel.posted_text([]).contains("no bracket posted"))
	check(String(arena.posted_board([])).contains("No bracket posted"))
