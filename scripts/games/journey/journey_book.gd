class_name JourneyBook
extends RefCounted
## Your journeys, kept on this machine (user://journeys.cfg; WP 13.3, LEARNINGS §73): the one under way per wallet and the
## last finished ones. Only receipts and cards go in (Journey); nothing here reads the chain.

const FILE := "user://journeys.cfg"
const KEEP := 12

static var path := FILE  ## tests point it elsewhere


static func _sec(wallet: String) -> String:
	return wallet.to_lower() if wallet != "" else "guest"


## The journey under way for `wallet`, or {}.
static func current(wallet: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return {}
	var j = cfg.get_value(_sec(wallet), "current", {})
	return j if j is Dictionary else {}


static func save_current(wallet: String, j: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	if j.is_empty():
		if cfg.has_section_key(_sec(wallet), "current"):
			cfg.erase_section_key(_sec(wallet), "current")
	else:
		cfg.set_value(_sec(wallet), "current", j)
	cfg.save(path)


## Finished journeys, newest first.
static func past(wallet: String) -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return []
	var a = cfg.get_value(_sec(wallet), "past", [])
	return a if a is Array else []


## Files the current journey under past (finished or abandoned) and clears it.
static func finish(wallet: String, abandoned: bool = false) -> Dictionary:
	var j := current(wallet)
	if j.is_empty():
		return {}
	j["abandoned"] = abandoned
	var cfg := ConfigFile.new()
	cfg.load(path)
	var p: Array = past(wallet)
	if not (abandoned and (j.get("stamps", []) as Array).is_empty()):
		p.push_front(j)
	while p.size() > KEEP:
		p.pop_back()
	cfg.set_value(_sec(wallet), "past", p)
	if cfg.has_section_key(_sec(wallet), "current"):
		cfg.erase_section_key(_sec(wallet), "current")
	cfg.save(path)
	return j


## A Su confirmed at `qing` (CoreActions, from Wallet.send's result): stamps the next stop of the wallet's journey when it
## is that stop. Returns {stamped: bool, why, journey, index}.
static func on_su(wallet: String, qing: String, res: Dictionary) -> Dictionary:
	var j := current(wallet)
	if j.is_empty():
		return {"stamped": false, "why": "no journey", "journey": {}}
	var rec: Dictionary = res.get("receipt", {}) if res.get("receipt") is Dictionary else {}
	var r := Journey.stamp(j, qing, String(res.get("hash", "")), int(res.get("block", -1)), String(rec.get("blockHash", "")))
	if not r["ok"]:
		return {"stamped": false, "why": r["why"], "journey": j}
	save_current(wallet, r["journey"])
	return {"stamped": true, "why": "", "journey": r["journey"], "index": Journey.next_index(r["journey"]) - 1}


## Practice: arrived at `qing` (the head block read on arrival). Stamps the next stop of a practice journey when it is that
## stop. Returns {stamped: bool, why, journey, index}.
static func on_arrive(wallet: String, qing: String, block: int, block_hash: String) -> Dictionary:
	var j := current(wallet)
	if not Journey.is_practice(j):
		return {"stamped": false, "why": "no practice journey", "journey": j}
	var r := Journey.arrive(j, qing, block, block_hash)
	if not r["ok"]:
		return {"stamped": false, "why": r["why"], "journey": j}
	save_current(wallet, r["journey"])
	return {"stamped": true, "why": "", "journey": r["journey"], "index": Journey.next_index(r["journey"]) - 1}


## A Beat confirmed at `qing` in `block`: the end of the trail when it is the last stop's, after its stamp.
static func on_beat(wallet: String, qing: String, block: int) -> Dictionary:
	var j := Journey.beat(current(wallet), qing, block)
	if j.is_empty():
		return {}
	save_current(wallet, j)
	return j
