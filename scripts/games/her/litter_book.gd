class_name LitterBook
extends RefCounted
## The children you bred at her breeder (WP 25.2): on THIS computer, per wallet ("" = not connected), in
## `user://litter.cfg`, newest first, at most KEEP. Her page bound a child to Room 10 on a Z-Machine contract that only
## ran on her own computer; keeping it here is ours. Each child keeps its two parents (text, block, tx, log index), the
## seed, the winner and the child's text, so it can be bred again from the same lines. Tool runs never write it.

const PATH := "user://litter.cfg"
const KEEP := 40


static func load_for(wallet: String) -> Array:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return []
	var v = c.get_value("litter", _key(wallet), [])
	return v if v is Array else []


## Keeps a child (a breed already kept with the same parents, seed and winner is not kept twice). True when kept.
static func keep(wallet: String, entry: Dictionary) -> bool:
	if Levels.tool_run():
		return false
	var c := ConfigFile.new()
	c.load(PATH)
	var all: Array = c.get_value("litter", _key(wallet), [])
	for e in all:
		if id_of(e) == id_of(entry):
			return false
	var e2 := entry.duplicate(true)
	e2["at"] = int(Time.get_unix_time_from_system())
	all.push_front(e2)
	if all.size() > KEEP:
		all.resize(KEEP)
	c.set_value("litter", _key(wallet), all)
	c.save(PATH)
	return true


## A breed's identity: both parents' lines, the seed and the winner.
static func id_of(e: Dictionary) -> String:
	var a: Dictionary = e.get("a", {})
	var b: Dictionary = e.get("b", {})
	return "%s:%d|%s:%d|%d|%s" % [String(a.get("tx", "")), int(a.get("log_index", 0)), String(b.get("tx", "")),
		int(b.get("log_index", 0)), int(e.get("seed", 0)), String(e.get("winner", ""))]


## An entry for a child: the parents (DnaBreeder.parent_of), the seed and the winner ("" = her Breed's even mix).
static func entry(a: Dictionary, b: Dictionary, seed: int, winner: String, text: String) -> Dictionary:
	return {"a": a, "b": b, "seed": seed, "winner": winner, "text": text}


static func _key(wallet: String) -> String:
	return wallet.to_lower() if wallet != "" else "guest"
