class_name WorldClaims
extends RefCounted
## WORLD's takes, indexed from the chain alone (WP 6.3, LEARNINGS §114). WORLD records no claim event, so a take is found
## by what it leaves: VITUS's mint (Transfer from 0x0 to the taker: their YUE for Maria's WORLD as published, their wallet
## for the launch kit's copies, WP 14.7; a row's "yue" field holds whoever received it) in a Code transaction. The index scans VITUS's
## mint logs (one eth_getLogs topic filter, chunked), reads each new transaction once (eth_getTransactionByHash, never
## batched) and keeps it when it is a call to WORLD with Code's calldata and its receipt holds that mint. From these:
## the last take per cell (who coded it last, by block and position in the block), and the king of the hill: who made
## the last take on the most cells of a QING. Cells hold a value, not an owner: "last take" is all the chain says.
## The site's /api/world-claims stays an accelerator for WorldCells; this needs no site.
##
## FROM_BLOCK is proven, not guessed: at block 28,260,624 (2026-12-09) the deployer's nonce was still 712 and World watch
## found no WORLD, so no VITUS mint can be older. OPEN (§81): a take with Dione 0 may mint nothing and is then missed.

const FROM_BLOCK := 28260624
const MAX_TX_READS := 120  ## new transactions read per refresh; the rest wait for the next (the index says partial)
const ZERO_TOPIC := "0x0000000000000000000000000000000000000000000000000000000000000000"

static var _rows := {}  ## tx hash → [rows] (its proven takes; [] = read, not a take)
static var _scanned_to := FROM_BLOCK - 1
static var _pending: Array = []  ## mint logs found, transactions not read yet (oldest first)
static var _key := ""  ## world|vitus the cache belongs to
static var _busy := false  ## one refresh at a time (the land rush and the land watch both ask; WP 29.1)


## Pure: Code's calldata → {lat, lon, qing} (signed hex, lower-case address); {} when it is not Code.
static func decode_code(input: String) -> Dictionary:
	var d := input.to_lower()
	if not d.begins_with(Contracts.SELECTORS["Code(int256,int256,address)"]) or d.length() < 10 + 64 * 3:
		return {}
	return {"lat": BigInt.word_to_signed_hex(d.substr(10, 64)), "lon": BigInt.word_to_signed_hex(d.substr(74, 64)),
		"qing": "0x" + d.substr(138 + 24, 40)}


## Pure: a proven take from a transaction and its receipt; {} when it is not one. A row: {tx, block, index, wallet, yue,
## qing, lat, lon} (lat/lon = Code's two arguments as sent, signed hex).
## A JSON-RPC field as text: "" when it is absent OR null (a contract creation's "to" is null; String(null) is an error).
static func _f(d: Dictionary, k: String, fallback: String = "") -> String:
	var v = d.get(k, null)
	return fallback if v == null else String(v)


## A creation transaction (to null) is never a take: eWORLD's constructor mints 1 eVITUS to itself, so the index's first
## mint log is its own deploy (2026-12-13, block 28,293,607). The first proven take of a transaction, or {} (`take_rows`).
static func take_row(tx: Dictionary, receipt: Dictionary, world: String, vitus: String) -> Dictionary:
	var rs := take_rows(tx, receipt, world, vitus)
	return rs[0] if not rs.is_empty() else {}


## Pure (WP 29.6, LEARNINGS §178): every proven take in a transaction. A direct Code: one row when its receipt holds a VITUS
## mint. A Multicall3 aggregate3 batch of Codes (players batch them: 22 of the first 26 takes, block 28,294,640–643): the
## i-th Code to WORLD pairs with the i-th VITUS mint, but only when every Code minted (as many mints as Codes): a batch where
## some Codes took nothing cannot say which did, so it proves none. A row's index = the tx's position × 1,000 + its call's
## place in the batch (ordering only).
static func take_rows(tx: Dictionary, receipt: Dictionary, world: String, vitus: String) -> Array:
	if _f(receipt, "status") != "0x1":
		return []
	var calls := calls_to(tx, world, Contracts.SELECTORS["Code(int256,int256,address)"])
	if calls.is_empty():
		return []
	var ms := mints(receipt, vitus)
	var direct := _f(tx, "to").to_lower() == world.to_lower()
	if ms.is_empty() or (not direct and ms.size() != calls.size()):
		return []
	var out: Array = []
	var txi := _f(receipt, "transactionIndex", "0x0").hex_to_int()
	var blk := _f(receipt, "blockNumber", "0x0").hex_to_int()
	for k in (1 if direct else calls.size()):
		var c := decode_code(String(calls[k]))
		if c.is_empty():
			return []
		out.append({"tx": _f(receipt, "transactionHash", _f(tx, "hash")).to_lower(), "block": blk, "index": txi * 1000 + k,
			"wallet": _f(tx, "from").to_lower(), "yue": String(ms[k]["to"]), "qing": String(c["qing"]), "lat": String(c["lat"]), "lon": String(c["lon"])})
	return out


## Pure: the calldata of every call to `target` with `selector` in a transaction: the transaction itself when it is to
## `target`, else the calls inside a Multicall3 aggregate3 batch (Multicall.decode_calls: canonical encoding only), in order.
static func calls_to(tx: Dictionary, target: String, selector: String) -> Array:
	var to := _f(tx, "to").to_lower()
	var input := _f(tx, "input").to_lower()
	if to == target.to_lower():
		return [input] if input.begins_with(selector) else []
	if to != Contracts.MULTICALL3.to_lower():
		return []
	var out: Array = []
	for c in Multicall.decode_calls(input):
		if String(c["target"]) == target.to_lower() and String(c["data"]).begins_with(selector):
			out.append(String(c["data"]))
	return out


## Pure: a token's mints (Transfer from 0x0) in a receipt, in log order: [{to, wei (hex)}].
static func mints(receipt: Dictionary, token: String) -> Array:
	var out: Array = []
	for l in receipt.get("logs", []):
		var t: Array = l.get("topics", [])
		if String(l.get("address", "")).to_lower() != token.to_lower() or t.size() != 3:
			continue
		if String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER or String(t[1]).to_lower() != ZERO_TOPIC:
			continue
		out.append({"to": "0x" + String(t[2]).right(40).to_lower(), "wei": String(l.get("data", "0x0"))})
	return out


## Pure: a cell's key from Code's two arguments (signed hex, normalised: no leading zeros, "0x0" for zero).
static func cell_key(lat: String, lon: String) -> String:
	return "%s|%s" % [_norm(lat), _norm(lon)]


static func _norm(h: String) -> String:
	var neg := h.begins_with("-")
	var m := BigInt.from_hex(h.trim_prefix("-"))
	if BigInt.is_zero(m):
		return "0x0"
	return ("-0x" if neg else "0x") + BigInt.to_hex(m)


static func _newer(a: Dictionary, b: Dictionary) -> bool:
	return int(a["block"]) > int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) > int(b["index"]))


## Pure: the last take per cell of one QING. {cell_key: row}.
static func latest(rows: Array, qing: String) -> Dictionary:
	var out := {}
	var q := qing.to_lower()
	for r in rows:
		if String(r.get("qing", "")) != q:
			continue
		var k := cell_key(String(r["lat"]), String(r["lon"]))
		if not out.has(k) or _newer(r, out[k]):
			out[k] = r
	return out


## Pure: the king of the hill from `latest`: wallets by cells where theirs is the last take, most first; a tie goes to
## who has held their newest of those longest (the lower block). [{wallet, yue, cells, since}].
static func hill(last: Dictionary) -> Array:
	var by := {}
	for k in last:
		var r: Dictionary = last[k]
		var w := String(r["wallet"])
		if not by.has(w):
			by[w] = {"wallet": w, "yue": String(r["yue"]), "cells": 0, "since": -1}
		by[w]["cells"] += 1
		by[w]["since"] = maxi(int(by[w]["since"]), int(r["block"]))
	var out: Array = by.values()
	out.sort_custom(func(a, b): return int(a["cells"]) > int(b["cells"]) or (int(a["cells"]) == int(b["cells"])
		and (int(a["since"]) < int(b["since"]) or (int(a["since"]) == int(b["since"]) and String(a["wallet"]) < String(b["wallet"])))))
	return out


## Pure: the hill in words ("0x18f6…3111 holds the last take on 3 cells here (since block N)"); "" when nobody.
static func hill_line(h: Array, name_of: Callable = Callable()) -> String:
	if h.is_empty():
		return ""
	var top: Dictionary = h[0]
	var nm := String(name_of.call(String(top["wallet"]))) if name_of.is_valid() else ""
	if nm == "":
		nm = NetProto.short_wallet(String(top["wallet"]))
	return "KING OF THE HILL · %s · the last take on %d cell%s here (since block %d)%s" % [nm, int(top["cells"]),
		"" if int(top["cells"]) == 1 else "s", int(top["since"]), (" · %d taker%s" % [h.size(), "" if h.size() == 1 else "s"]) if h.size() > 1 else ""]


## Every proven take so far (all QINGs), oldest first.
static func rows() -> Array:
	var out: Array = []
	for t in _rows:
		out.append_array(_rows[t])
	out.sort_custom(func(a, b): return _newer(b, a))
	return out


## Brings the index up to the head: VITUS's mint logs since the last scan, then up to MAX_TX_READS new transactions.
## {ok, head, scanned_to, partial, takes, why}. Before launch (no world/vitus): nothing runs.
static func refresh(world: String, vitus: String, from_block: int = FROM_BLOCK) -> Dictionary:
	while _busy:
		await Engine.get_main_loop().process_frame
	_busy = true
	var r: Dictionary = await _refresh(world, vitus, from_block)
	_busy = false
	return r


static func _refresh(world: String, vitus: String, from_block: int) -> Dictionary:
	if world == "" or vitus == "":
		return {"ok": false, "why": "WORLD is not deployed"}
	var k := world.to_lower() + "|" + vitus.to_lower()
	if k != _key:
		_key = k
		_rows = {}
		_pending = []
		_scanned_to = maxi(FROM_BLOCK, from_block) - 1  # WP 14.7: a pinned Entropy World starts at its own creation block
		var kept := IndexCache.load_for("world_claims", k)  # WP 30.4: what an earlier launch read
		if not kept.is_empty() and int(kept["scanned_to"]) >= _scanned_to:
			_rows = kept["rows"]
			_pending = kept["pending"]
			_scanned_to = int(kept["scanned_to"])
	var was_to := _scanned_to
	var was_n := _rows.size()
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "why": "chain head unavailable"}
	if head > _scanned_to:
		var r: Dictionary = await Chain.logs.scan(vitus, [Contracts.TOPIC_TRANSFER, ZERO_TOPIC], _scanned_to + 1, head)
		for l in r.get("logs", []):
			var h := String(l.get("transactionHash", "")).to_lower()
			if h != "" and not _rows.has(h) and not _pending.has(h):
				_pending.append(h)
		_scanned_to = int(r.get("scanned_to", _scanned_to))
		if not r.get("ok", false):
			return {"ok": false, "head": head, "scanned_to": _scanned_to, "why": "the mint logs did not read past block %d" % _scanned_to}
	var reads := 0
	while not _pending.is_empty() and reads < MAX_TX_READS:
		var h := String(_pending[0])
		var t: Dictionary = await Chain.rpc.request("eth_getTransactionByHash", [h])
		var rc: Dictionary = await Chain.rpc.get_receipt(h)
		reads += 1
		if not t.get("ok", false) or not rc.get("ok", false) or not (t.get("result") is Dictionary) or not (rc.get("result") is Dictionary):
			break  # read again next time, in order
		_pending.pop_front()
		_rows[h] = take_rows(t["result"], rc["result"], world, vitus)
	if _scanned_to != was_to or _rows.size() != was_n:
		IndexCache.save("world_claims", _key, _scanned_to, _rows, _pending)
	return {"ok": true, "head": head, "scanned_to": _scanned_to, "partial": not _pending.is_empty(), "takes": rows().size(), "why": ""}
