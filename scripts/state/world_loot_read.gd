class_name WorldLootRead
extends RefCounted
## The loot's reads (WP 28.3; WorldLoot is the pure half): a wallet's eVITUS and eH2O (the WORLD's VITUS and WAR's H2O,
## from World watch) in one Multicall3 call at one block, plus its land from the land rush's last board. Cached per wallet
## CACHE_S. Before WORLD is live: {} (nothing to show). A failed call is null ("—"), never 0.

const CACHE_S := 90.0

static var _cache := {}  ## wallet → {at, facts}
static var _reading := {}


## Pure-ish: the facts WorldLoot reads, from what is cached (no read): {vitus, h2o, cells, towns, land_here (for `qing`),
## block}; {} when nothing is cached for the wallet.
static func cached(wallet: String, qing: String = "") -> Dictionary:
	var w := wallet.to_lower()
	if w == "" or not _cache.has(w):
		return {}
	var f: Dictionary = (_cache[w]["facts"] as Dictionary).duplicate()
	f["land_here"] = -1
	var lr: Dictionary = LandRushRead.cached()
	if bool(lr.get("ok", false)) and qing != "":
		var cells_here := 0
		var last := WorldClaims.latest(WorldClaims.rows(), qing)
		for k in last:
			if String(last[k]["wallet"]) == w:
				cells_here += 1
		f["land_here"] = cells_here
	return f


## Read (or return the cached) facts for a wallet: {vitus, h2o, cells, towns, block}.
static func read(wallet: String) -> Dictionary:
	var w := wallet.to_lower()
	if w == "":
		return {}
	var now := Time.get_ticks_msec() / 1000.0
	if _cache.has(w) and now - float(_cache[w]["at"]) < CACHE_S:
		return _cache[w]["facts"]
	if _reading.get(w, false):
		while _reading.get(w, false):
			await Engine.get_main_loop().process_frame
		return _cache.get(w, {}).get("facts", {})
	_reading[w] = true
	var f := await _read(w)
	_reading[w] = false
	if not f.is_empty():
		_cache[w] = {"at": now, "facts": f}
	return f


static func _read(w: String) -> Dictionary:
	var world_node = Engine.get_main_loop().root.get_node_or_null("/root/World")
	if world_node == null or not world_node.is_live():
		return {}
	var vitus := String(world_node.point("WORLD", "vitus"))
	var h2o := String(world_node.point("WAR", "h2o"))
	var f := {"vitus": null, "h2o": null, "cells": -1, "towns": -1, "keeps": -1, "crowns": -1, "block": -1}
	var calls: Array = []
	var keys: Array = []
	for pair in [["vitus", vitus], ["h2o", h2o]]:
		if pair[1] != "":
			calls.append(Multicall.make_call(pair[1], "balanceOf(address)", [w]))
			keys.append(pair[0])
	if not calls.is_empty():
		var chain = Engine.get_main_loop().root.get_node_or_null("/root/Chain")
		var head: int = await chain.refresh_head() if chain != null else -1
		if head >= 0:
			var res: Array = await chain.multicall.run(calls, "", head)
			f["block"] = head
			for i in keys.size():
				var v = Multicall.value(res[i], ["uint256"]) if i < res.size() and res[i] is Dictionary else null
				f[keys[i]] = v[0] if v != null else null
	var kr: Dictionary = await KeepRead.read()  # WP 28.4: keeps this wallet spawned
	f["keeps"] = KeepBook.of_spawner(kr["keeps"], w).size() if bool(kr.get("ok", false)) else -1
	var lr: Dictionary = await LandRushRead.read()
	if bool(lr.get("ok", false)):
		var st := LandRush.standing(lr["board"], w)
		f["cells"] = int(st["cells"])
		f["towns"] = int(st["towns"])
		f["crowns"] = LandRush.crowns_of(lr.get("crowns", []), w)  # WP 30.2
	return f
