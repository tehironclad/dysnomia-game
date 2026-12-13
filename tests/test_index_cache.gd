extends TestCase
## WP 30.4 (LEARNINGS §182): the claims and raid indexes kept on disk between launches.


func test_only_this_key_and_version() -> void:
	var good := {"version": 1, "key": "w|v", "scanned_to": 28300143.0, "pending": ["0xb"],
		"rows": {"0xa": [{"tx": "0xa", "block": 28294095.0, "index": 2000.0, "wallet": "0x18f6", "qing": "0xq", "lat": "0x1", "lon": "0x0"}], "0xc": []}}
	var got := IndexCache.from_json(good, "w|v")
	eq(got["scanned_to"], 28300143)
	eq(typeof(got["rows"]["0xa"][0]["block"]), TYPE_INT, "JSON's floats are ints again")
	eq(got["rows"]["0xa"][0]["index"], 2000)
	eq(got["rows"]["0xc"], [], "a transaction read and found no take stays read")
	eq(got["pending"], ["0xb"])
	eq(IndexCache.from_json(good, "other|key"), {}, "another WORLD's file is ignored, never merged")
	var old := good.duplicate()
	old["version"] = 0
	eq(IndexCache.from_json(old, "w|v"), {}, "another version is ignored")
	eq(IndexCache.from_json("junk", "w|v"), {})
	eq(IndexCache.from_json({"version": 1, "key": "w|v", "rows": [], "pending": []}, "w|v"), {}, "a malformed file is ignored")


func test_round_trip_on_disk() -> void:
	var rows := {"0xa": [{"tx": "0xa", "block": 7, "index": 3001, "pos": 2, "wallet": "0x1", "qing": "0xq", "h2o": "0x5"}]}
	IndexCache.save("test_index_cache", "k", 99, rows, ["0xp"])
	var got := IndexCache.load_for("test_index_cache", "k")
	eq(got["rows"], rows)
	eq([got["scanned_to"], got["pending"]], [99, ["0xp"]])
	DirAccess.remove_absolute(IndexCache.path_of("test_index_cache"))
