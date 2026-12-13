class_name ClaimBatch
extends RefCounted
## Claim ×N (WP 30.5, LEARNINGS §183): up to MAX empty WORLD cells in one signature. Pure.
##
## The transaction is Multicall3.aggregate3 of WORLD.Code(lat, lon, QING) for N different cells of one QING's board, each
## with allowFailure false and nothing else in it (the same envelope as Stoke, WP 21.2; a Code through Multicall3 credits
## tx.origin, as a Su does: the owner's real batches of 9 at block 28,294,640–641 each minted 9 VITUS to the wallet).
##
## EMPTY cells only (value 0, read at the board's block): a Code takes a cell when this block's roll ≥ its value, and the
## roll changes every block, so a held cell that the simulation's block would take may not fall in the block that mines
## it; a batch where some Codes took nothing cannot say which did (WorldClaims proves none of it). Any roll ≥ 1 takes an
## empty cell, so a batch of empty cells is taken whole or (roll 0, rare) not at all, and its receipt proves every take.
## Held cells are contested one Code at a time, where the roll is shown against the cell.
##
## Gas (measured): one Code alone ≈ 2.67M; in a batch ≈ 2.2M each (9 Codes = 19.9M and 20.3M). The block holds 45M, so
## MAX = 12 (≈ 27M) leaves room for the block's other transactions.

const MAX := 12
const GAS_EACH := 2200000


## Pure: the cells a claim would take, best first: empty cells (read, value 0) within `reach` (cells each way, at most the
## board's half), none of yours, the picked cell first if it qualifies, then nearest the centre (|di| + |dj|), then by di,
## dj. cells: "di,dj" → BigInt value (absent = unread: never claimed); mine: "di,dj" → true for cells you hold. → [Vector2i].
static func plan(cells: Dictionary, reach: int, mine: Dictionary, n: int, picked: Vector2i = Vector2i.ZERO) -> Array:
	var r := mini(reach, WorldRules.BOARD_HALF)
	var out: Array = []
	if r < 0 or n <= 0:
		return out
	for di in range(-r, r + 1):
		for dj in range(-r, r + 1):
			var k := WorldCells.key(di, dj)
			if not cells.has(k) or mine.has(k) or cells[k] == null or not BigInt.is_zero(BigInt.coerce(cells[k])):
				continue
			out.append(Vector2i(di, dj))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if (a == picked) != (b == picked):
			return a == picked
		var da := absi(a.x) + absi(a.y)
		var db := absi(b.x) + absi(b.y)
		if da != db:
			return da < db
		return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out.slice(0, mini(n, MAX))


## Pure: the transaction for these cells at `qing` ({to, data, n, cells}); centre = Code's centre arguments
## (LaunchSmoke.centre_args for the launch's order). At most MAX cells; an empty list gives {}.
static func tx(world: String, centre: Array, cells: Array, qing: String) -> Dictionary:
	var use := cells.slice(0, MAX)
	if use.is_empty() or world == "":
		return {}
	var calls: Array = []
	for c in use:
		calls.append({"target": world.to_lower(), "allow_failure": false, "data": String(WorldMoves.code_tx(world, centre, c.x, c.y, qing)["data"]).to_lower()})
	return {"to": Contracts.MULTICALL3.to_lower(), "data": Multicall.encode(calls).to_lower(), "n": use.size(), "cells": use}


## Pure: "" when (to, data) is exactly a claim of distinct board cells at `qing` on `world` (n ≥ 0: that many); else why
## not, in words. Run before the wallet sees it, and again right before it is sent.
static func verify(to: String, data: String, world: String, centre: Array, qing: String, n: int = -1) -> String:
	if to.to_lower() != Contracts.MULTICALL3.to_lower():
		return "it does not go to Multicall3"
	var calls := Multicall.decode_calls(data)
	if calls.is_empty():
		return "it is not one canonical Multicall3 batch"
	if calls.size() > MAX:
		return "it holds %d calls, more than %d" % [calls.size(), MAX]
	if n >= 0 and calls.size() != n:
		return "it holds %d Codes, not %d" % [calls.size(), n]
	var seen := {}
	for c in calls:
		if String(c["target"]) != world.to_lower():
			return "a call in it goes to %s, not WORLD" % String(c["target"])
		if bool(c["allow_failure"]):
			return "a call in it may fail alone (allowFailure true)"
		var d := WorldClaims.decode_code(String(c["data"]))
		if d.is_empty():
			return "a call in it is not WORLD.Code"
		if String(d["qing"]) != qing.to_lower():
			return "a call in it Codes another QING"
		var off := WorldCells.offset_of(centre, String(d["lat"]), String(d["lon"]))
		if off.is_empty():
			return "a call in it Codes a cell off this QING's board"
		var k := WorldCells.key(int(off["di"]), int(off["dj"]))
		if seen.has(k):
			return "a cell in it is Coded twice"
		seen[k] = true
	return ""


## Pure: the claim's words for the war table ("Claim ×12: the 12 nearest empty cells in your reach, one signature, ≈ 26.4M gas").
static func offer_line(n: int) -> String:
	if n <= 0:
		return "Claim ×N: no empty cell in your reach on this board"
	return "Claim ×%d: the %d nearest empty cell%s in your reach, in one signature (≈ %sM gas; each one proven by its VITUS mint)" % [n, n,
		"" if n == 1 else "s", String.num(float(n * GAS_EACH) / 1.0e6, 1)]


## Pure: what the receipt proves: the takes (WorldClaims.take_rows: the i-th Code with the i-th mint, only when every Code
## minted). → {taken, asked, words}.
static func verdict(tx_in: Dictionary, receipt: Dictionary, world: String, vitus: String, asked: int) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {"taken": 0, "asked": asked, "words": "the claim reverted: nothing was taken"}
	var rows := WorldClaims.take_rows(tx_in, receipt, world, vitus)
	if rows.size() == asked:
		return {"taken": asked, "asked": asked, "words": "TAKEN: %d cell%s, each proven by its VITUS mint" % [asked, "" if asked == 1 else "s"]}
	if rows.is_empty() and WorldClaims.mints(receipt, vitus).is_empty():
		return {"taken": 0, "asked": asked, "words": "NO TAKE: no VITUS minted (this block's roll was 0); Su and Beat still ran"}
	return {"taken": -1, "asked": asked, "words": "mined, but its mints do not match its %d Codes one to one: the board's read says what was taken" % asked}
