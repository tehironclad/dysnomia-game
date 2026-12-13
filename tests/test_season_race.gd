extends TestCase
## WP 21.4, the season's race: the towns' Motivation (Hypobar gained since the season's first block), the board, the
## ended season's winner, your share. The totals are the ones measured on 2026-12-09 over the 57 known players
## (docs/DESIGN_SEASONS_2026-12-09.md §1): season 282 from block 28,200,000, read at 28,265,430; season 281 from 28,100,000.

const RAT := "0x1111111111111111111111111111111111111111"
const ZUR := "0x2222222222222222222222222222222222222222"
const SUN := "0x3333333333333333333333333333333333333333"
const ILL := "0x4444444444444444444444444444444444444444"
const HONEY := "0x5555555555555555555555555555555555555555"
const BROKEN := "0x6666666666666666666666666666666666666666"


func _b(n: String) -> PackedInt64Array:
	return BigInt.from_decimal(n)


func _towns() -> Array:
	return [{"address": HONEY, "name": "HoneyPot QING"}, {"address": RAT, "name": "RatKing QING"},
		{"address": ZUR, "name": "Zürich QING"}, {"address": SUN, "name": "TehSunFlowrScioety QING"},
		{"address": ILL, "name": "Illinois Coin QING"}, {"address": BROKEN, "name": "Broken QING"}]


func _this_season() -> Array:
	var before := {RAT: _b("1140933587"), ZUR: _b("287153555"), SUN: _b("154086257"), ILL: _b("2704"), HONEY: _b("444789"),
		BROKEN: _b("5")}
	var after := {RAT: _b("1145311757"), ZUR: _b("287559800"), SUN: _b("154137491"), ILL: _b("2756"), HONEY: _b("444789"),
		BROKEN: null}
	return SeasonRace.rows(_towns(), before, after)


func test_the_standings_are_motivation_gained() -> void:
	var r := _this_season()
	eq(String(r[0]["name"]), "RatKing QING")
	eq(BigInt.to_decimal(r[0]["gained"]), "4378170")
	eq(int(r[0]["rank"]), 1)
	eq(String(r[1]["name"]), "Zürich QING")
	eq(String(r[2]["name"]), "TehSunFlowrScioety QING")
	eq(String(r[3]["name"]), "Illinois Coin QING")
	eq(int(r[3]["rank"]), 4)
	eq(SeasonRace.line(r[0]), "#1 RatKing QING +4,378,170")
	eq(SeasonRace.line(r[3]), "#4 Illinois Coin QING +52")


func test_no_gain_has_no_rank_and_unread_is_a_dash() -> void:
	var r := _this_season()
	var h := SeasonRace.of_town(r, HONEY)
	eq(int(h["rank"]), 0)
	eq(SeasonRace.line(h), "— HoneyPot QING +0")
	var x := SeasonRace.of_town(r, BROKEN)
	eq(x["gained"], null, "a failed read is never a 0")
	eq(SeasonRace.line(x), "· Broken QING —")
	eq(String(r[-1]["address"]), BROKEN, "unread rows come last")


func test_the_board_shows_the_top_and_here() -> void:
	var b := SeasonRace.board(_this_season(), HONEY, 3)
	eq(b.size(), 4)
	eq(String(b[0]), "#1 RatKing QING +4,378,170")
	eq(String(b[3]), "HERE — HoneyPot QING +0")
	var b2 := SeasonRace.board(_this_season(), RAT, 3)
	eq(b2.size(), 3, "a town already on the board is not repeated")
	var none := SeasonRace.board(SeasonRace.rows(_towns(), {HONEY: _b("7")}, {HONEY: _b("7")}), HONEY)
	eq(String(none[0]), "no town read has gained yet this season (5 unread: —)", "five towns unread: never a plain no-gain")


func test_the_last_seasons_winner() -> void:
	# Season 281 (28,100,000 → 28,200,000): TehSun +307,404, Zürich +135,415.
	var last := SeasonRace.rows(_towns(), {SUN: _b("153778853"), ZUR: _b("287018140"), RAT: _b("1140933587")},
		{SUN: _b("154086257"), ZUR: _b("287153555"), RAT: _b("1140933587")})
	var w := SeasonRace.winner(last)
	eq(String(w["name"]), "TehSunFlowrScioety QING")
	eq(BigInt.to_decimal(w["gained"]), "307404")
	check(SeasonRace.winner(SeasonRace.rows(_towns(), {RAT: _b("1")}, {RAT: _b("1")})).is_empty(), "no gain, no winner")


func test_your_share() -> void:
	# You gave 63,372 (one Su at HoneyPot's Ω) of a town's 406,245.
	var pm := SeasonRace.share(_b("100"), _b("63472"), _b("406245"))
	eq(pm, 155)
	eq(SeasonRace.share_text(pm), "15.5%")
	eq(SeasonRace.share(null, _b("1"), _b("2")), -1)
	eq(SeasonRace.share(_b("1"), _b("1"), PackedInt64Array()), -1, "a town that gained nothing has no shares")
	eq(SeasonRace.share_text(-1), "—")


func test_the_title_counts_down() -> void:
	var t := SeasonRace.title(28265430, "Quiet Lattice")
	check(t.begins_with("THE SEASON · season 282 · Quiet Lattice · ≈ "), t)
	check(t.ends_with(" days left"), t)
	# 34,570 blocks left at ~10 s: about 4.0 days.
	check(t.find("≈ 4.0 days") >= 0, t)


func test_the_neighbours_and_long_names() -> void:
	var r := _this_season()
	var n := SeasonRace.neighbours(r, {"w": ILL, "n": ZUR, "s": "0x7777777777777777777777777777777777777777", "e": HONEY})
	eq(n, ["N #2 Zürich QING +406,245", "S —", "W #4 Illinois Coin QING +52", "E +0"],
		"in compass order; a town the race didn't read is —; the ones that gained nothing share a line")
	eq(SeasonRace.line(r[2], 12), "#3 TehSunFlowr… +51,234")
	eq(SeasonRace.short_name("Zürich QING", 20), "Zürich QING")


func test_the_cards_season_row() -> void:
	var r := {"ok": true, "head": 28265430, "start": 28200000, "now": _this_season()}
	var f := HudV2.season_fact(r, RAT)
	check(f.has_value(), "read")
	check(String(f.value).begins_with("#1 · +4,378,170 · ≈ 4.0 days left"), String(f.value))
	eq(f.block, 28265430)
	check(String(HudV2.season_fact(r, HONEY).value).begins_with("+0 here · ≈ "), "a town that gained nothing has no rank")
	check(not HudV2.season_fact(r, BROKEN).has_value(), "an unread town is —, never +0")
	check(not HudV2.season_fact({"ok": false, "error": "x"}, RAT).has_value())


## A failed read is never "no town has gained": "—" when none was read, a floor when some were not.
func test_unread_towns_are_never_no_gain() -> void:
	var towns := [{"address": "0x01", "name": "A"}, {"address": "0x02", "name": "B"}]
	var none_read := SeasonRace.rows(towns, {}, {})
	eq(SeasonRace.none_line(none_read), "— (no town could be read at the season's blocks)")
	eq(SeasonRace.board(none_read, "0x01")[0], "— (no town could be read at the season's blocks)")
	var half := SeasonRace.rows(towns, {"0x01": BigInt.from_int(5)}, {"0x01": BigInt.from_int(5)})
	eq(SeasonRace.none_line(half, "last season"), "no town read has gained last season (1 unread: —)")
	var all_read := SeasonRace.rows(towns, {"0x01": BigInt.from_int(5), "0x02": BigInt.from_int(7)},
		{"0x01": BigInt.from_int(5), "0x02": BigInt.from_int(7)})
	eq(SeasonRace.none_line(all_read), "no town has gained yet this season")
