extends TestCase
## WP 28.1 (LEARNINGS §168): the land rush board from the claims index's rows. Addresses and takes are made up.

const Q := "0x1111111111111111111111111111111111111111"
const Q2 := "0x2222222222222222222222222222222222222222"
const A := "0xaaaa000000000000000000000000000000000001"
const B := "0xbbbb000000000000000000000000000000000002"
const C := "0xcccc000000000000000000000000000000000003"
const S := 28300000  ## the first block of season 283


func _take(w: String, q: String, lat: String, lon: String, block: int, index: int = 0) -> Dictionary:
	return {"tx": "0x%x" % (block * 10 + index), "block": block, "index": index, "wallet": w, "yue": w, "qing": q, "lat": lat, "lon": lon}


func test_the_last_take_holds_the_cell() -> void:
	var rows := [
		_take(A, Q, "0x1", "0x2", S - 10),       # last season: A takes (1,2) at Q
		_take(B, Q, "0x01", "0x2", S + 5),       # this season: B retakes the same cell (keys are normalised)
		_take(A, Q, "0x3", "-0x4", S + 6),       # A takes another
		_take(A, Q2, "0x0", "0x0", S + 7, 1),    # A at Q2
		_take(C, Q2, "-0x0", "0x0", S + 7, 0),   # C took it first in the same block (lower index): A holds it
	]
	var b := LandRush.board(rows, S + 100)
	eq(b["takes"], 5)
	eq(b["cells"], 3, "three cells: (1,2) and (3,-4) at Q, (0,0) at Q2")
	eq(b["players"].map(func(p): return [p["wallet"], p["cells"], p["towns"]]), [[A, 2, 2], [B, 1, 1]], "A holds two cells in two towns, B one; C lost its cell")
	eq(b["towns"].map(func(t): return [t["qing"], t["cells"], t["holders"]]), [[Q, 2, 2], [Q2, 1, 1]], "towns by cells held")
	eq(LandRush.town(b, Q2)["top"], A, "A holds the most at Q2")
	eq(b["season"], {"index": 283, "takes": 4, "first": 2, "takers": 3}, "this season: 4 takes by 3 players; 2 cells first claimed now")


func test_ties_and_standings() -> void:
	var rows := [_take(A, Q, "0x1", "0x0", S + 9), _take(B, Q, "0x2", "0x0", S + 4)]
	var b := LandRush.board(rows, S + 50)
	eq(b["players"][0]["wallet"], B, "equal cells: who has held their newest the longest leads")
	eq(LandRush.standing(b, A.to_upper().replace("0X", "0x")), {"rank": 2, "cells": 1, "towns": 1, "of": 2}, "case-blind")
	eq(LandRush.standing(b, C)["rank"], 0, "holds none")
	check(LandRush.standing_line(LandRush.standing(b, C)).begins_with("you hold no land yet"))
	eq(LandRush.standing_line(LandRush.standing(b, B)), "you hold 1 cell in 1 town · #1 of 2")
	eq(LandRush.player_line(1, b["players"][0], "enteh"), "1. enteh · 1 cell in 1 town")


func test_an_empty_board() -> void:
	var b := LandRush.board([], S + 1)
	eq([b["takes"], b["cells"], b["players"].size(), b["towns"].size()], [0, 0, 0, 0])
	check(LandRush.season_line(b).begins_with("no land taken yet this season"))
	eq(LandRush.standing_line(LandRush.standing(b, A)), "nobody holds land yet: the first take is still open")
	eq(LandRush.town(b, Q), {})
