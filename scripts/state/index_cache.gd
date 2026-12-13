class_name IndexCache
extends RefCounted
## WP 30.4 (LEARNINGS §182): a chain index kept on disk between launches (user://cache/index/<name>.json), so a fresh game
## reads only what is new instead of every take again (279 takes at block 28,300,143: three passes of 120 transactions, two
## RPC calls each). Only what the index itself read from the chain is kept: {version, key (the contracts it belongs to),
## scanned_to, rows: {tx: [rows]}, pending: [tx]}. A file for other contracts or another version is ignored, never merged.
## It is a cache: losing it costs reads, never a fact.

const DIR := "user://cache/index"
const VERSION := 1
const INT_FIELDS := ["block", "index", "pos"]


static func path_of(name: String) -> String:
	return "%s/%s.json" % [DIR, name]


static func save(name: String, key: String, scanned_to: int, rows: Dictionary, pending: Array) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path_of(name), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": VERSION, "key": key, "scanned_to": scanned_to, "rows": rows, "pending": pending}))


## → {scanned_to, rows, pending} for this key, or {} (no file, another key or version, unreadable).
static func load_for(name: String, key: String) -> Dictionary:
	if not FileAccess.file_exists(path_of(name)):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path_of(name)))
	return from_json(d, key)


## Pure: a parsed file → {scanned_to, rows, pending}, or {} when it is not this key's. JSON numbers come back as floats:
## the integer fields are made ints again.
static func from_json(d, key: String) -> Dictionary:
	if not (d is Dictionary) or int(d.get("version", -1)) != VERSION or String(d.get("key", "")) != key:
		return {}
	if not (d.get("rows") is Dictionary) or not (d.get("pending") is Array):
		return {}
	var rows := {}
	for tx in d["rows"]:
		var list: Array = []
		for r in (d["rows"][tx] if d["rows"][tx] is Array else []):
			if not (r is Dictionary):
				continue
			var row: Dictionary = r.duplicate()
			for k in INT_FIELDS:
				if row.has(k):
					row[k] = int(row[k])
			list.append(row)
		rows[String(tx)] = list
	return {"scanned_to": int(d.get("scanned_to", -1)), "rows": rows, "pending": (d["pending"] as Array).map(func(x): return String(x))}
