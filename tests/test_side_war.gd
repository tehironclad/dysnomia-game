extends TestCase
## WP 32.1 (LEARNINGS §186): the land as a war of sides; houses WP 33.1 (§187). Addresses and takes made up.

const R1 := "0xaaaa00000000000000000000000000000000000a"
const R2 := "0xaaab00000000000000000000000000000000000c"
const E1 := "0xbbbb00000000000000000000000000000000000b"
const EV := "0xcccc00000000000000000000000000000000000d"
const UN := "0xdddd00000000000000000000000000000000000e"
const Q1 := "0x1111000000000000000000000000000000000001"
const Q2 := "0x2222000000000000000000000000000000000002"


func _take(w: String, q: String, lat: int, lon: int, block: int, index: int = 0) -> Dictionary:
	return {"tx": "0x%x" % (block * 100 + index), "block": block, "index": index, "wallet": w, "yue": "", "qing": q,
		"lat": "0x%x" % lat, "lon": "0x%x" % lon}


func _side(hypo: int, epi: int) -> Dictionary:
	return Moiety.of_bars({"q": [BigInt.from_int(hypo), BigInt.from_int(epi)]}, 100)


func _sides() -> Dictionary:
	return {R1: _side(9, 2), R2: _side(5, 1), E1: _side(1, 7), EV: _side(3, 3)}


func test_every_held_cell_counts_for_its_holders_side() -> void:
	var rows := [_take(R1, Q1, 1, 1, 10), _take(R1, Q1, 1, 2, 11), _take(E1, Q1, 1, 3, 12),
		_take(E1, Q2, 5, 5, 13), _take(E1, Q2, 5, 6, 14), _take(E1, Q2, 5, 7, 15), _take(EV, Q2, 5, 8, 16)]
	var t := SideWar.tally(rows, _sides(), {Q1: WorldClaims.cell_key("0x1", "0x1")})
	eq(int(t["raven"]["cells"]), 2)
	eq(int(t["eagle"]["cells"]), 4)
	eq(int(t["even"]["cells"]), 1, "level bars stand on neither side")
	eq(int(t["raven"]["seats"]), 1, "Q1's centre is Raven's")
	eq(String(t["towns"][Q1]["side"]), "raven")
	eq(String(t["towns"][Q2]["side"]), "eagle")
	eq(String(t["leader"]), "eagle")
	eq(int(t["margin"]), 2)
	eq(String(t["call"]), "lead")
	eq(int(t["by_wallet"][E1]), 4)


func test_the_last_take_holds_the_cell() -> void:
	var rows := [_take(R1, Q1, 1, 1, 10), _take(E1, Q1, 1, 1, 20), _take(R2, Q1, 1, 1, 20, 3)]
	var t := SideWar.tally(rows, _sides())
	eq(int(t["cells"]), 1)
	eq(int(t["raven"]["cells"]), 1, "the later position in the same block holds it")
	eq(int(t["eagle"]["cells"]), 0)


func test_unread_holders_are_never_guessed() -> void:
	var rows := [_take(R1, Q1, 1, 1, 10), _take(UN, Q1, 1, 2, 11), _take(UN, Q1, 1, 3, 12)]
	var t := SideWar.tally(rows, _sides())
	eq(int(t["unread"]["cells"]), 2)
	eq(String(t["call"]), "close", "two unread cells could change who leads by one")
	eq(String(t["towns"][Q1]["side"]), "", "a town is not called while its unread cells could change it")
	check(SideWar.headline(t).contains("too close to call"))
	check(SideWar.headline(t).contains("2 not read yet"))
	eq(SideWar.side_of({}, R1), "unread")
	eq(SideWar.side_of({R1: null}, R1), "unread")
	eq(SideWar.side_of(_sides(), EV), "even")


func test_swinging_a_town() -> void:
	var tw := {"count": {"raven": 2, "eagle": 7}, "even": 0, "unread": 0, "cells": 9}
	tw["side"] = SideWar.town_side(tw)
	eq(tw["side"], "eagle")
	eq(SideWar.to_swing(tw, "raven"), {"retake": 3, "empty": 6}, "3 retakes: 5 > 4; or 6 empty cells: 8 > 7")
	eq(SideWar.to_swing(tw, "eagle"), {"retake": 0, "empty": 0})
	var level := {"count": {"raven": 3, "eagle": 3}, "unread": 0}
	eq(SideWar.to_swing(level, "raven"), {"retake": 1, "empty": 1})
	eq(SideWar.town_side({"count": {"h:owls": 4, "raven": 4, "eagle": 1}, "unread": 0}), "", "level at the top: contested")
	eq(SideWar.town_side({"count": {"h:owls": 5, "raven": 4}, "unread": 0}), "h:owls")
	eq(SideWar.town_side({"count": {"h:owls": 5, "raven": 4}, "unread": 1}), "", "one unread cell could level it")


func test_words() -> void:
	var rows := [_take(R1, Q1, 1, 1, 10), _take(E1, Q1, 1, 2, 11), _take(E1, Q1, 1, 3, 12)]
	var t := SideWar.tally(rows, _sides())
	eq(SideWar.town_line(t["towns"][Q1], "Zürich QING"), "◆ Eagle holds Zürich QING: ◆ 2 · ■ 1")
	eq(SideWar.headline({"cells": 0}), "no land held yet: the first claim starts the war")
	eq(SideWar.you_line(t, null), "your side: — (your bars are not read yet)")
	eq(SideWar.you_line(t, ""), "you stand on no side: your Hypobar and Epibar are level, and you chose none")
	check(SideWar.you_line(t, "raven").begins_with("you fight for ■ Raven"))
	eq(SideWar.goal_note(t, "raven", Q1), "for ■ Raven · ◆ Eagle holds this town 1–2 · Raven trails Eagle by 1")
	eq(SideWar.goal_note(t, "eagle", Q1), "for ◆ Eagle · Eagle leads by 1")
	eq(SideWar.goal_note(t, "", Q1), "", "even or unread: no note")
	check(SideWar.how_sides_work("").contains("Fornax on your LAU"))


func test_houses_are_sides() -> void:
	SideWar.names = {"h:owls": "Night Owls"}
	var sides := _sides()
	sides[R2] = {"side": "h:owls"}
	sides[EV] = {"side": "h:owls"}
	var rows := [_take(R1, Q1, 1, 1, 10), _take(R2, Q1, 1, 2, 11), _take(R2, Q1, 1, 3, 12), _take(EV, Q1, 1, 4, 13), _take(E1, Q2, 2, 2, 14)]
	var t := SideWar.tally(rows, sides)
	eq(int(t["sides"]["h:owls"]["cells"]), 3)
	eq(int(t["sides"]["h:owls"]["holders"]), 2)
	eq(String(t["towns"][Q1]["side"]), "h:owls")
	eq(t["order"][0], "h:owls", "most cells first")
	eq(String(t["leader"]), "h:owls")
	eq(int(t["margin"]), 2, "3 against the runner-up's 1")
	eq(SideWar.label("h:owls"), "● Night Owls")
	check(SideWar.call_line(t).begins_with("Night Owls leads by 2"))
	check(SideWar.headline(t).contains("● Night Owls 3 cells · 1 town"))
	check(SideWar.color_of("h:owls").is_equal_approx(Houses.color_of_key("owls")))
	eq(WorldLattice.standard_sides({"cells": 4, "count": {"h:owls": 2, "raven": 2}, "side": ""}), ["h:owls", "raven", "h:owls", "raven"])
	eq(WorldLattice.standard_word("h:owls", {"count": {"h:owls": 3, "raven": 1}}), "NIGHT OWLS\n3–1")
	SideWar.names = {}


func test_a_closed_seasons_crown_uses_the_sides_at_its_close() -> void:
	var s := 280
	var end := (s + 1) * Season.SEASON_BLOCKS
	var rows := [_take(R1, Q1, 1, 1, end - 50), _take(E1, Q1, 1, 2, end - 40), _take(E1, Q1, 1, 3, end - 30),
		_take(R1, Q1, 2, 1, end + 10), _take(R1, Q1, 2, 2, end + 20)]
	eq(SideWar.holders_at(rows, s).size(), 2, "only who held land before the close")
	var c := SideWar.crown(rows, s, _sides())
	eq(String(c["side"]), "eagle", "takes after the close do not count")
	eq(int(c["counts"]["raven"]), 1)
	eq(int(c["counts"]["eagle"]), 2)
	eq(int(c["block"]), end - 1)
	eq(SideWar.crown_line(c), "♛ season 280 · ◆ Eagle (◆ 2 · ■ 1)")
	var unread := SideWar.crown(rows, s, {R1: _sides()[R1]})
	eq(String(unread["side"]), "", "an unread holder who could change it: no crown")
	check(SideWar.crown_line(unread).begins_with("season 280: no side crowned"))
	eq(SideWar.crown([], s, {}), {})


func test_the_cache_round_trip() -> void:
	var sides := {R1: _side(9, 2), EV: _side(3, 3)}
	var crowns := {280: {"season": 280, "side": "eagle", "counts": {"raven": 1, "eagle": 2}, "unread": 0, "block": 28099999}}
	var d = JSON.parse_string(JSON.stringify(SideRead.to_json("0xworld", sides, crowns)))
	var back := SideRead.from_json(d, "0xworld")
	eq(String(back["sides"][R1]["side"]), "raven")
	eq(BigInt.to_decimal(back["sides"][R1]["hypo"]), "9")
	eq(String(back["sides"][EV]["side"]), "")
	eq(int(back["crowns"][280]["counts"]["eagle"]), 2)
	eq(int(back["crowns"][280]["block"]), 28099999)
	eq(SideRead.from_json(d, "0xother"), {}, "another WORLD's file is ignored")
	eq(SideRead.from_json({"version": 99}, "0xworld"), {})


func test_tiles_and_standards_wear_the_sides() -> void:
	var cells := {"0,0": BigInt.from_int(5), "1,0": BigInt.from_int(3), "0,1": BigInt.from_int(0)}
	var caps := {"0,0": {"wallet": R1}, "1,0": {"wallet": UN}}
	var tiles := LandTiles.tiles(cells, caps, [], null, {R1: "raven"})
	var by := {}
	for t in tiles:
		by[WorldCells.key(int(t["di"]), int(t["dj"]))] = t
	eq(String(by["0,0"]["side"]), "raven")
	check((by["0,0"]["color"] as Color).is_equal_approx(LandTiles.SIDE["raven"].lerp(LandTiles.hue_of(R1), LandTiles.OWN_HUE)))
	eq(String(by["1,0"]["side"]), "", "a holder whose side is unread keeps their own hue")
	check((by["1,0"]["color"] as Color).is_equal_approx(LandTiles.hue_of(UN)))
	eq(WorldLattice.standard_sides({}), [])
	eq(WorldLattice.standard_sides({"cells": 4, "count": {"raven": 4}, "side": "raven"}), ["raven", "raven", "raven", "raven"])
	eq(WorldLattice.standard_sides({"cells": 4, "count": {"raven": 2, "eagle": 2}, "side": ""}), ["eagle", "raven", "eagle", "raven"])
	eq(WorldLattice.standard_sides({"cells": 2, "count": {}, "unread": 2, "side": ""}), [], "nothing read: no standards")
	eq(WorldLattice.standard_word("eagle", {"count": {"eagle": 167}}), "EAGLE\n167–0")
	check(WorldLattice.pillar_colour(E1, {E1: "eagle"}).is_equal_approx(LandTiles.SIDE["eagle"]), "a pillar wears its holder's side")
	check(WorldLattice.pillar_colour(UN, {E1: "eagle"}).is_equal_approx(WorldLattice.GOLD), "unread: gold, never a guess")
	check(WorldLattice.pillar_colour("", {}).is_equal_approx(WorldLattice.GOLD))


func test_a_neighbours_beam_stands_on_its_tipped_heart() -> void:
	# WP 35.1: the neighbour's land is tipped up 20° about the shared border: its Heart is half a territory past the hinge
	var half := JuliaHeightfield.SIZE_M * 0.5
	var n := BorderRing.neighbour_heart("n")
	near(n.y, half * sin(BorderRing.LIFT), 0.001, "raised by half × sin(lift)")
	near(n.z, -(half + half * cos(BorderRing.LIFT)), 0.001, "north is −Z")
	near(n.x, 0.0, 0.001)
	var e := BorderRing.neighbour_heart("e")
	check(e.x > half and absf(e.z) < 0.001, "east is +X, past the border")
	var beam := WorldLattice.war_beam(Color.RED, 100.0, 2.0)
	eq((beam.mesh as CylinderMesh).height, 100.0)
	beam.free()


func test_the_war_replays_take_by_take() -> void:
	# WP 36.1: the takes in order; each moves a cell to its taker; the towns as the globe draws them, in today's sides
	var Q := "0xb0ba7d36000000000000000000000000000006c1"
	var a := {"block": 10, "index": 2000, "wallet": E1, "qing": Q, "lat": "0x1", "lon": "-0x2"}
	var b := {"block": 10, "index": 1000, "wallet": R1, "qing": Q, "lat": "0x1", "lon": "-0x2"}
	var c := {"block": 9, "index": 0, "wallet": R1, "qing": Q, "lat": "0x3", "lon": "0x0"}
	var rs := WarReplay.ordered([a, b, c])
	eq(rs.map(func(r): return [int(r["block"]), int(r["index"])]), [[9, 0], [10, 1000], [10, 2000]], "oldest first")
	var cell := {}
	var town := {}
	eq(WarReplay.apply(cell, town, rs[0]), "", "an empty cell")
	eq(WarReplay.apply(cell, town, rs[1]), "")
	eq(WarReplay.apply(cell, town, rs[2]), R1, "a retake names the holder before")
	eq(town[Q], {R1: 1, E1: 1}, "the retaken cell moved")
	var sides := {E1: {"side": "eagle"}, R1: {"side": "raven"}}
	var t := WarReplay.towns_now(town, sides)
	eq(t.size(), 1)
	eq(int(t[0]["cells"]), 2)
	check((t[0]["color"] as Color).is_equal_approx(Color(0.93, 0.94, 0.97)), "level: white")
	WarReplay.apply(cell, town, {"block": 11, "index": 0, "wallet": E1, "qing": Q, "lat": "0x5", "lon": "0x5"})
	check((WarReplay.towns_now(town, sides)[0]["color"] as Color).is_equal_approx(LandTiles.SIDE["eagle"]), "Eagle leads")
	var ln := WarReplay.line(rs[2], R1, "eagle", "Zürich")
	check(ln.begins_with("block 10 · ◆ ") and ln.ends_with("took a cell from %s at Zürich" % NetProto.short_wallet(R1)), ln)
