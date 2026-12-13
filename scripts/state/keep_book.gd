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
