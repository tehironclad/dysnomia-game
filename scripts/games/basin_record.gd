class_name BasinRecord
extends RefCounted
## Her basins' items kept (WP 12.8): clearing a basin's mark (BasinGame.mark) on a PAID run keeps her inventory item
## #225 + basin for that wallet, with the run's ticket (its tx and block: the chain move that paid for it). Kept on
## this machine (user://basins.cfg), like ArcadeScores; a record of your own runs, not a chain fact. Practice and
## demo runs keep nothing.

const PATH := "user://basins.cfg"


## Keeps basin `b` for `wallet` if `score` clears `mark` and the run had a ticket. Returns true when newly kept or bettered.
static func keep(wallet: String, b: int, score: int, mark: int, tx: String, block: int) -> bool:
	if wallet == "" or tx == "" or score < mark:
		return false
	var c := ConfigFile.new()
	c.load(PATH)
	var sec := wallet.to_lower()
	var key := "basin_%d" % b
	var old: Dictionary = c.get_value(sec, key, {})
	if not old.is_empty() and int(old.get("score", 0)) >= score:
		return false
	c.set_value(sec, key, {"item": 225 + b, "score": score, "tx": tx, "block": block})
	c.save(PATH)
	return true


## {basin: {item, score, tx, block}} kept for `wallet`.
static func kept(wallet: String) -> Dictionary:
	var c := ConfigFile.new()
	if c.load(PATH) != OK or wallet == "":
		return {}
	var out := {}
	var sec := wallet.to_lower()
	if not c.has_section(sec):
		return out
	for k in c.get_section_keys(sec):
		if String(k).begins_with("basin_"):
			out[int(String(k).substr(6))] = c.get_value(sec, k)
	return out
