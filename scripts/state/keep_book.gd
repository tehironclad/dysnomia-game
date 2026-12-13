class_name KeepBook
extends RefCounted
## The keeps (WP 28.4, LEARNINGS §171): QINGs spawned by a raid's roll through GWAT.Gwat, read from the chain. Pure;
## KeepRead does the reads.
##
## Maria's MAP never hears of them (the launch kit's eGWAT deploys them itself), so the game's registry (MAP's NewQing
## logs) misses them. eGWAT emits the same event, NewQing(Qing, Integrative, Waat), so a keep is found the same way, from
## the pinned and verified eGWAT only (World watch: reviewed code, wired to its eWAR). A keep is believed when its own
## reads agree with the log: GWAT() true and Asset() = the parent the log names. Its spawner is the transaction's sender
## (eGWAT makes tx.origin its owner). Its place on the moon is its own: HECKE.Compliment(its Waat), as every QING's.
## First keep: "enteh's Illinois Coin GWAT" (骨ILLINOIS), block 28,294,138, Waat 14, parent Illinois Coin QING.


## Pure: the keeps a list of logs names, from `gwat` only, oldest first. [{address, parent, waat (decimal), block, tx, index}].
static func from_logs(logs: Array, gwat: String) -> Array:
	var out: Array = []
	var g := gwat.to_lower()
	for l in logs:
		if not (l is Dictionary) or String(l.get("address", "")).to_lower() != g:
			continue
		var t: Array = l.get("topics", [])
		if t.is_empty() or String(t[0]).to_lower() != Contracts.TOPIC_NEW_QING:
			continue
		var data := Abi.strip0x(String(l.get("data", "")))  # NewQing(Qing, Integrative, Waat), nothing indexed (as MAP's)
		if data.length() < 192:
			continue
		var v: Array = Abi.decode(["address", "address", "uint256"], data)
		out.append({"address": String(v[0]).to_lower(), "parent": String(v[1]).to_lower(), "waat": BigInt.to_decimal(BigInt.from_hex(String(v[2]))),
			"block": String(l.get("blockNumber", "0x0")).hex_to_int(), "tx": String(l.get("transactionHash", "")).to_lower(),
			"index": String(l.get("logIndex", "0x0")).hex_to_int()})
	out.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) < int(b["index"])))
	return out


## Pure: is a keep believed? Its reads ({name, symbol, gwat: bool or null, asset}) agree with its log.
static func believed(k: Dictionary, reads: Dictionary) -> bool:
	return reads.get("gwat") == true and String(reads.get("asset", "")).to_lower() == String(k["parent"]) and String(reads.get("name", "")) != ""


## Pure: the keeps of one parent QING.
static func of_parent(keeps: Array, qing: String) -> Array:
	var q := qing.to_lower()
	return keeps.filter(func(k): return String(k["parent"]) == q)


## Pure: the keeps a wallet spawned.
static func of_spawner(keeps: Array, wallet: String) -> Array:
	var w := wallet.to_lower()
	return keeps.filter(func(k): return String(k.get("spawner", "")) == w)


## Pure: registry-like records for WorldLattice.keeps ({address, name, symbol, gwat}).
static func records(keeps: Array) -> Array:
	return keeps.map(func(k): return {"address": k["address"], "name": k.get("name", ""), "symbol": k.get("symbol", ""), "gwat": true})


## Pure: a keep in words ("enteh's Illinois Coin GWAT · 骨ILLINOIS · keep of Illinois Coin QING · block 28,294,138").
static func line(k: Dictionary, parent_name: String) -> String:
	return "%s · %s · keep of %s · block %s" % [String(k.get("name", "—")), String(k.get("symbol", "—")), parent_name,
		TokenFormat.group(str(int(k["block"])))]


## What works at a keep (simulated on chain 2026-12-13 at enteh's Illinois Coin GWAT, from its spawner's wallet): a direct
## CHEON.Su (so a stoke) reverts; WORLD.Code and WAR.Faa run (a Code's own Su goes through: 3 takes there at block
## 28,294,640). So a keep is WORLD land: taken and raided from the war table; its bars grow only through a Code.
const SU_REVERTS := "This is a keep (a QING that eGWAT made, not MAP): a Su sent straight from your wallet reverts here, so nothing is offered. WORLD's Code and WAR's raid do run here (a Code's own Su goes through): take land at a keep from the war table at the plinth; its bars grow that way."


## Pure (WP 30.1): a Code simulated at a keep, as the war table's words. sim: {ok, revert (a message), block} or {} (not yet
## run); an rpc or transport failure is "—", never "reverts". → {state: run|reverts|unread, line}.
static func code_sim_words(sim: Dictionary, di: int, dj: int) -> Dictionary:
	var at := LandWatch.offset_text(di, dj)
	if sim.is_empty() or (not bool(sim.get("ok", false)) and String(sim.get("kind", "")) != "revert"):
		return {"state": "unread", "line": "A Code at cell %s, simulated from your wallet: — (not read yet)" % at}
	if bool(sim["ok"]):
		return {"state": "run", "line": "A Code at cell %s, simulated from your wallet at block %s: it runs. The roll is drawn inside the Code; its receipt (a VITUS mint) says whether it took the cell." % [at, TokenFormat.group(str(int(sim.get("block", 0))))]}
	return {"state": "reverts", "line": "A Code at cell %s, simulated from your wallet: it reverts (%s)." % [at, String(sim.get("revert", "no reason given"))]}


## Pure (WP 30.1): the arrival line at a keep. parent, spawner: names ("" unknown).
static func visit_line(rec: Dictionary, parent: String, spawner: String) -> String:
	return "KEEP · %s · spawned%s from %s at block %s · WORLD land: Code and raids run here, a plain Su reverts · /go back" % [String(rec.get("name", "")),
		(" by " + spawner) if spawner != "" else "", parent if parent != "" else "its town", TokenFormat.group(str(int(rec.get("block", 0)))) ]


## Pure (WP 30.1, LEARNINGS §179): a believed keep as a registry-shaped record, so a keep can be visited as a place (Warp, the
## town scene). words: [lon_word, lat_word] from HECKE.Compliment(Waat) (hex, with or without 0x); fields: {entropy,
## cover_charge, bouncer_divisor} as decimal strings ("" unread). keep: true marks it: a direct CHEON.Su(keep) reverts (a keep
## is not a QING MAP made), while WORLD's Code and WAR's raid run there (SU_REVERTS).
static func registry_record(k: Dictionary, words: Array, fields: Dictionary) -> Dictionary:
	var r := {"address": String(k["address"]).to_lower(), "asset": String(k["parent"]), "waat": String(k["waat"]), "block": int(k["block"]),
		"name": String(k.get("name", "")), "symbol": String(k.get("symbol", "")), "entropy": String(fields.get("entropy", "")),
		"gwat": true, "cover_charge": String(fields.get("cover_charge", "")), "bouncer_divisor": String(fields.get("bouncer_divisor", "")),
		"creator": String(k.get("spawner", "")), "keep": true, "keep_of": String(k["parent"]), "tx_hash": String(k.get("tx", ""))}
	if words.size() == 2 and String(words[0]) != "" and String(words[1]) != "":
		r["lon_word"] = Abi.strip0x(String(words[0])).lpad(64, "0")
		r["lat_word"] = Abi.strip0x(String(words[1])).lpad(64, "0")
		var ll := Coords.project(r["lon_word"], r["lat_word"])
		r["lat"] = ll[0]
		r["lon"] = ll[1]
	return r
