class_name PairRecords
extends RefCounted
## Records for two, each season (WP 27.2, LEARNINGS §165, docs/SERVER.md §8n): the best result two players made TOGETHER
## at a game for two (the engine house, the MONIAC deck, the Court's dance floor), per game and variant (the engine, the
## EDO-22 step; the MONIAC 0), per season, live pairs and pairs with a ghost kept apart. Kept by the game server, and only
## from results its own replay reached (GhostBook.replay: an agreed run for two, or a run handed in with a ghost); the
## season is the server's own read of the chain head (Season.index). The server's word, said so; nothing on chain, nothing
## awarded. Ours: the boards, the seasons' cut. Pure: the server keeps it, the clients clean its answers, the tests.
##
## A board's id: "pair:<game>.<v>:<season>" (Leaderboards.clean_board's alphabet), asked with C_LB_TOP; its answer
## {season, game, v, live: rows, ghost: rows}, each row {rank, a, b, score, stars, at, ghost_of: -1 | 0 | 1}: a plays role
## 0, b role 1; in the ghost table `ghost_of` names the role a ghost played. One row a pair (the two wallets, either order):
## its best. A pair is two different wallets.

const KINDS := ["live", "ghost"]
const TOP := 10
const KEEP_SEASONS := 6

var seasons := {}   ## "282" → {"engine2.6": {"live": [row], "ghost": [row]}}
var path := ""
var dirty := false


func _init(p_path: String = "") -> void:
	path = p_path
	if path != "" and FileAccess.file_exists(path):
		from_json(FileAccess.get_file_as_string(path))


static func board_id(game: String, v: int, season: int) -> String:
	return "pair:%s.%d:%d" % [game, v, season]


## "pair:engine2.6:282" → {game, v, season}; {} when it is not one.
static func parse_board(id: String) -> Dictionary:
	var parts := id.split(":")
	if parts.size() != 3 or parts[0] != "pair" or not parts[2].is_valid_int():
		return {}
	var gv := parts[1].split(".")
	if gv.size() != 2 or not gv[1].is_valid_int() or not GhostBook.GAMES.has(gv[0]):
		return {}
	var v := int(gv[1])
	var season := int(parts[2])
	if not GhostBook.variant_ok(gv[0], v) or season < 0 or season >= 100000:
		return {}
	return {"game": gv[0], "v": v, "season": season}


static func pair_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func _before(x: Dictionary, y: Dictionary) -> bool:
	return int(x["score"]) > int(y["score"]) or (int(x["score"]) == int(y["score"]) and int(x["at"]) < int(y["at"]))


## A result for the season's board. row: {a, b, score, stars, at, ghost_of?, ref?}. {rank (1… in the top; 0 = not),
## first (it is the new #1), best (the pair's best so far this season, before this one; -1 = none)}.
func add(season: int, game: String, v: int, kind: String, row: Dictionary) -> Dictionary:
	var a := NetProto.clean_wallet(String(row.get("a", "")))
	var b := NetProto.clean_wallet(String(row.get("b", "")))
	if season < 0 or not GhostBook.GAMES.has(game) or not GhostBook.variant_ok(game, v) or not KINDS.has(kind) \
			or a == "" or b == "" or a == b:
		return {"rank": 0, "first": false, "best": -1}
	var r := {"a": a, "b": b, "score": maxi(0, int(row.get("score", 0))), "stars": clampi(int(row.get("stars", 0)), 0, 3),
		"at": maxi(0, int(row.get("at", 0))), "ghost_of": clampi(int(row.get("ghost_of", -1)), -1, 1) if kind == "ghost" else -1,
		"ref": String(row.get("ref", "")).left(16)}
	var sd: Dictionary = seasons.get(str(season), {})
	var gk := "%s.%d" % [game, v]
	var gd: Dictionary = sd.get(gk, {"live": [], "ghost": []})
	var rows: Array = gd[kind]
	var was_first: Dictionary = rows[0] if not rows.is_empty() else {}
	var key := pair_key(a, b)
	var best := -1
	for i in rows.size():
		if pair_key(rows[i]["a"], rows[i]["b"]) == key:
			best = int(rows[i]["score"])
			if int(r["score"]) <= best:
				return {"rank": 0, "first": false, "best": best}  # not better than the pair's own: the board is as it was
			rows.remove_at(i)
			break
	rows.append(r)
	rows.sort_custom(_before)
	rows = rows.slice(0, TOP)
	gd[kind] = rows
	sd[gk] = gd
	seasons[str(season)] = sd
	dirty = true
	_trim()
	var rank := 0
	for i in rows.size():
		if pair_key(rows[i]["a"], rows[i]["b"]) == key:
			rank = i + 1
	return {"rank": rank, "first": rank == 1 and (was_first.is_empty() or pair_key(was_first["a"], was_first["b"]) != key
		or int(was_first["score"]) < int(r["score"])), "best": best}


func _trim() -> void:
	var ks: Array = seasons.keys().map(func(k): return int(k))
	ks.sort()
	while ks.size() > KEEP_SEASONS:
		seasons.erase(str(ks.pop_front()))


## The board's answer for C_LB_TOP.
func board(season: int, game: String, v: int, n: int = TOP) -> Dictionary:
	var gd: Dictionary = seasons.get(str(season), {}).get("%s.%d" % [game, v], {})
	var out := {"season": season, "game": game, "v": v}
	for kind in KINDS:
		var rows: Array = gd.get(kind, [])
		var wire: Array = []
		for i in mini(rows.size(), clampi(n, 1, TOP)):
			var r: Dictionary = rows[i]
			wire.append({"rank": i + 1, "a": r["a"], "b": r["b"], "score": r["score"], "stars": r["stars"], "at": r["at"],
				"ghost_of": r["ghost_of"]})
		out[kind] = wire
	return out


func to_json() -> String:
	return JSON.stringify({"v": 1, "seasons": seasons})


func from_json(s: String) -> void:
	var j = JSON.parse_string(s)
	if not (j is Dictionary) or not (j.get("seasons") is Dictionary):
		return
	for sk in j["seasons"]:
		if not String(sk).is_valid_int() or not (j["seasons"][sk] is Dictionary):
			continue
		for gk in j["seasons"][sk]:
			var gv := String(gk).split(".")
			var gd = j["seasons"][sk][gk]
			if gv.size() != 2 or not gv[1].is_valid_int() or not (gd is Dictionary):
				continue
			for kind in KINDS:
				if gd.get(kind) is Array:
					for r in gd[kind]:
						if r is Dictionary:
							add(int(sk), gv[0], int(gv[1]), kind, r)
	dirty = false


func save() -> void:
	if path == "" or not dirty:
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(to_json())
	f.close()
	DirAccess.rename_absolute(tmp, path)
	dirty = false


# ── the client's side ────────────────────────────────────────────────────────

## A server's answer, cleaned (the server is somebody's laptop): {season, game, v, live, ghost}; {} when it is not one.
static func clean_answer(b: Dictionary) -> Dictionary:
	var game := NetProto.str_of(b.get("game", ""))
	var v := NetProto.int_of(b.get("v", -1), -1)
	var season := NetProto.int_of(b.get("season", -1), -1)
	if not GhostBook.GAMES.has(game) or not GhostBook.variant_ok(game, v) or season < 0:
		return {}
	var out := {"season": season, "game": game, "v": v}
	for kind in KINDS:
		var rows: Array = []
		if b.get(kind) is Array:
			for r in (b[kind] as Array).slice(0, TOP):
				if not (r is Dictionary):
					continue
				var a := NetProto.clean_wallet(NetProto.str_of(r.get("a", "")))
				var bb := NetProto.clean_wallet(NetProto.str_of(r.get("b", "")))
				if a == "" or bb == "":
					continue
				rows.append({"rank": rows.size() + 1, "a": a, "b": bb, "score": maxi(0, NetProto.int_of(r.get("score", 0))),
					"stars": clampi(NetProto.int_of(r.get("stars", 0)), 0, 3), "at": maxi(0, NetProto.int_of(r.get("at", 0))),
					"ghost_of": clampi(NetProto.int_of(r.get("ghost_of", -1)), -1, 1) if kind == "ghost" else -1})
		out[kind] = rows
	return out


## Pure: a row in words: "Ann & Bea · 7,852 mJ ★★★" (names: a Callable(wallet) → the chain's name; a ghost's half says so).
static func row_words(game: String, r: Dictionary, name: Callable) -> String:
	var na := String(name.call(String(r["a"])))
	var nb := String(name.call(String(r["b"])))
	if int(r.get("ghost_of", -1)) == 0:
		na += "'s ghost"
	elif int(r.get("ghost_of", -1)) == 1:
		nb += "'s ghost"
	var st := int(r.get("stars", 0))
	return "%d. %s & %s · %s %s" % [int(r.get("rank", 0)), na, nb, GhostBook.score_words(game, int(r["score"])),
		"★".repeat(st) + "☆".repeat(3 - st)]


## Pure: where a pair stands on an answer's table ("" = not on it): "#2 of 4".
static func standing(ans: Dictionary, kind: String, a: String, b: String) -> String:
	var rows: Array = ans.get(kind, [])
	for r in rows:
		if pair_key(String(r["a"]), String(r["b"])) == pair_key(a, b):
			return "#%d of %d" % [int(r["rank"]), rows.size()]
	return ""
