class_name SsangLadder
extends RefCounted
## The Ssang ladder (WP 23.5, LEARNINGS §147, docs/SERVER.md §8k): each season's ratings for Ssang for two played over the
## game server. Pure; the game server keeps one (its file `<data>/ssang_ladder.json`) and answers C_LB_TOP "ssang:<season>".
##
## Ours (her poem has one catch and no ladder):
##   The season: a match's season is Season.index of the first block at or after the match opened (the deal block's rule,
##     NetMatch.anchor_of). Each machine reads that block and posts the move `season` [index, block mod 100,000]; the
##     match counts only when both posted the same. A machine that could not read it posts nothing: the match counts on no
##     season ("—", never a guess).
##   What counts: a match both machines agreed on (C_RESULT) that ended by the points (both `final` moves equal, no drift)
##     or by a concession. No result, a dispute or an abandoned game counts for nobody.
##   The rating: everyone starts a season at START; a match moves both by the same amount the other way (Elo, K = K_FACTOR):
##     beating a stronger player is worth more than beating a weaker one; a draw moves the lower rating up.
##   Ranked: MIN_MATCHES matches in the season. The season's champion = the first ranked row once it has ended.
##   Farming: only a pair's first PAIR_MAX matches in a season move ratings (later ones still count as played).
## Nothing here is on chain, paid or awarded.

const START := 1000
const K_FACTOR := 32
const MIN_MATCHES := 3
const PAIR_MAX := 5
const KEEP_SEASONS := 12
const TOP := 10
const BLOCK_MOD := 100000

var seasons := {}  ## "season index" → {players: {wallet: {r, w, d, l, n, last}}, pairs: {"a|b": count}}
var path := ""
var dirty := false


func _init(p_path: String = "") -> void:
	path = p_path
	if path != "" and FileAccess.file_exists(path):
		from_json(FileAccess.get_file_as_string(path))


## What a finished match record means for the ladder: {ok, season, winner (0 | 1 | 2 = a draw), why}. `rec` is the
## server's record {game, players, log, result: {winner, agreed}}.
static func outcome(rec: Dictionary) -> Dictionary:
	if String(rec.get("game", "")) != "ssang":
		return {"ok": false, "why": "not Ssang"}
	var res: Dictionary = rec.get("result", {}) if rec.get("result") is Dictionary else {}
	if not bool(res.get("agreed", false)):
		return {"ok": false, "why": "the two machines did not agree"}
	var seasons_by := [null, null]
	var finals := [null, null]
	var conceded := -1
	for e in rec.get("log", []):
		if not (e is Dictionary):
			continue
		var by := int(e.get("by", -1))
		if by != 0 and by != 1:
			continue
		var a: Array = e.get("a", []) if e.get("a") is Array else []
		match String(e.get("op", "")):
			"season":
				if seasons_by[by] == null and a.size() == 2:
					seasons_by[by] = [int(a[0]), int(a[1])]
			"final":
				if finals[by] == null and a.size() == 4:
					finals[by] = [int(a[0]), int(a[1]), int(a[2]), int(a[3])]
			"concede":
				if conceded < 0 and (finals[0] == null or finals[1] == null):
					conceded = by
	if seasons_by[0] == null or seasons_by[1] == null:
		return {"ok": false, "why": "the season was not read on both machines"}
	if seasons_by[0] != seasons_by[1] or int(seasons_by[0][0]) < 0:
		return {"ok": false, "why": "the two machines read different seasons"}
	var season := int(seasons_by[0][0])
	var winner := -1
	if conceded >= 0:
		winner = 1 - conceded
	elif finals[0] != null and finals[1] != null and finals[0] == finals[1] and int(finals[0][3]) >= 0:
		var p0 := int(finals[0][0])
		var p1 := int(finals[0][1])
		winner = 2 if p0 == p1 else (0 if p0 > p1 else 1)
	else:
		return {"ok": false, "why": "no result"}
	if int(res.get("winner", -1)) != winner:
		return {"ok": false, "why": "the agreed result is not the log's"}
	return {"ok": true, "season": season, "winner": winner, "why": ""}


## The rating change for `ra` against `rb` scoring `s` (1, 0.5, 0). The other moves by its negative.
static func delta(ra: int, rb: int, s: float) -> int:
	var e := 1.0 / (1.0 + pow(10.0, float(rb - ra) / 400.0))
	return int(round(K_FACTOR * (s - e)))


static func pair_key(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


func _season(s: int) -> Dictionary:
	var k := str(s)
	if not seasons.has(k):
		seasons[k] = {"players": {}, "pairs": {}}
		_trim()
	return seasons[k]


func _player(sd: Dictionary, w: String, name: String) -> Dictionary:
	var pl: Dictionary = sd["players"]
	if not pl.has(w):
		pl[w] = {"r": START, "w": 0, "d": 0, "l": 0, "n": "", "last": 0}
	if name != "":
		pl[w]["n"] = name
	return pl[w]


## Adds a finished match (players' wallets and names, winner 0 | 1 | 2, the server's ms). Returns {counted, rated, d}:
## d = player 0's rating change (player 1's is −d).
func add(season: int, wallets: Array, names: Array, winner: int, t_ms: int) -> Dictionary:
	var w0 := String(wallets[0]).to_lower()
	var w1 := String(wallets[1]).to_lower()
	if season < 0 or w0 == "" or w1 == "" or w0 == w1 or winner < 0 or winner > 2:
		return {"counted": false, "rated": false, "d": 0}
	var sd := _season(season)
	var a := _player(sd, w0, String(names[0]) if names.size() > 0 else "")
	var b := _player(sd, w1, String(names[1]) if names.size() > 1 else "")
	var pk := pair_key(w0, w1)
	var n := int(sd["pairs"].get(pk, 0)) + 1
	sd["pairs"][pk] = n
	var rated := n <= PAIR_MAX
	var d := 0
	if rated:
		d = delta(int(a["r"]), int(b["r"]), 1.0 if winner == 0 else (0.5 if winner == 2 else 0.0))
		a["r"] = int(a["r"]) + d
		b["r"] = int(b["r"]) - d
	match winner:
		0:
			a["w"] = int(a["w"]) + 1
			b["l"] = int(b["l"]) + 1
		1:
			b["w"] = int(b["w"]) + 1
			a["l"] = int(a["l"]) + 1
		2:
			a["d"] = int(a["d"]) + 1
			b["d"] = int(b["d"]) + 1
	a["last"] = t_ms
	b["last"] = t_ms
	dirty = true
	return {"counted": true, "rated": rated, "d": d}


static func matches_of(p: Dictionary) -> int:
	return int(p["w"]) + int(p["d"]) + int(p["l"])


## Ranked first: rating, then wins, then the earlier last match, then the wallet.
static func _before(x: Dictionary, y: Dictionary) -> bool:
	if int(x["r"]) != int(y["r"]):
		return int(x["r"]) > int(y["r"])
	if int(x["w"]) != int(y["w"]):
		return int(x["w"]) > int(y["w"])
	if int(x["last"]) != int(y["last"]):
		return int(x["last"]) < int(y["last"])
	return String(x["wallet"]) < String(y["wallet"])


## Every row of a season (ranked rows first, numbered; unranked rows after, rank 0).
func table(season: int) -> Array:
	var sd: Dictionary = seasons.get(str(season), {})
	if sd.is_empty():
		return []
	var ranked: Array = []
	var unranked: Array = []
	for w in sd["players"]:
		var p: Dictionary = sd["players"][w]
		var row := {"wallet": String(w), "name": String(p["n"]), "rating": int(p["r"]), "r": int(p["r"]), "w": int(p["w"]),
			"d": int(p["d"]), "l": int(p["l"]), "last": int(p["last"]), "matches": matches_of(p), "rank": 0}
		(ranked if matches_of(p) >= MIN_MATCHES else unranked).append(row)
	ranked.sort_custom(_before)
	unranked.sort_custom(_before)
	for i in ranked.size():
		ranked[i]["rank"] = i + 1
	return ranked + unranked


## The board's answer: {season, rows (≤ n, ranked first), you (your row, or {}), players, ranked, min}.
func board(season: int, n: int = TOP, wallet: String = "") -> Dictionary:
	var all := table(season)
	var you := {}
	for r in all:
		if String(r["wallet"]) == wallet.to_lower() and wallet != "":
			you = r
	var ranked := all.filter(func(r): return int(r["rank"]) > 0).size()
	var rows := all.slice(0, clampi(n, 1, 100)).map(func(r): return _wire(r))
	return {"season": season, "rows": rows, "you": _wire(you) if not you.is_empty() else {}, "players": all.size(),
		"ranked": ranked, "min": MIN_MATCHES}


static func _wire(r: Dictionary) -> Dictionary:
	return {"rank": r["rank"], "wallet": r["wallet"], "name": r["name"], "rating": r["rating"], "w": r["w"], "d": r["d"],
		"l": r["l"], "matches": r["matches"]}


## A season's champion: its first ranked row ({} when nobody is ranked). Only an ENDED season has one (the caller knows the head).
func champion(season: int) -> Dictionary:
	var all := table(season)
	return _wire(all[0]) if not all.is_empty() and int(all[0]["rank"]) == 1 else {}


func _trim() -> void:
	var ks: Array = seasons.keys().map(func(k): return int(k))
	ks.sort()
	while ks.size() > KEEP_SEASONS:
		seasons.erase(str(ks.pop_front()))


func to_json() -> String:
	return JSON.stringify({"v": 1, "seasons": seasons})


func from_json(s: String) -> void:
	var j = JSON.parse_string(s)
	if not (j is Dictionary) or not (j.get("seasons") is Dictionary):
		return
	for k in j["seasons"]:
		var sd = j["seasons"][k]
		if not (sd is Dictionary) or not String(k).is_valid_int():
			continue
		var players := {}
		if sd.get("players") is Dictionary:
			for w in sd["players"]:
				var p = sd["players"][w]
				if p is Dictionary and NetProto.clean_wallet(String(w)) != "":
					players[String(w)] = {"r": int(p.get("r", START)), "w": int(p.get("w", 0)), "d": int(p.get("d", 0)),
						"l": int(p.get("l", 0)), "n": NetProto.clean_text(String(p.get("n", "")), NetProto.NAME_MAX_CHARS), "last": int(p.get("last", 0))}
		var pairs := {}
		if sd.get("pairs") is Dictionary:
			for pk in sd["pairs"]:
				pairs[String(pk)] = int(sd["pairs"][pk])
		seasons[String(k)] = {"players": players, "pairs": pairs}
	_trim()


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


## The `season` move's arguments for the block a match's season was read at.
static func season_args(block: int) -> Array:
	return [Season.index(block), block % BLOCK_MOD]


## "ssang:282" → 282; -1 when the board is not a Ssang ladder.
static func season_of_board(board: String) -> int:
	if not board.begins_with("ssang:"):
		return -1
	var s := board.substr(6)
	return int(s) if s.is_valid_int() and int(s) >= 0 and int(s) < 100000 else -1


## The board's text line for a row: "1. name · 1,032 · 4–1–0".
static func row_line(r: Dictionary, name: String) -> String:
	var rank := ("%d." % int(r["rank"])) if int(r["rank"]) > 0 else "—"
	return "%s %s · %d · %d–%d–%d" % [rank, name, int(r["rating"]), int(r["w"]), int(r["d"]), int(r["l"])]


## Client side: a server's ladder answer, cleaned (the server is somebody's laptop): rows with wallets as 0x…40 hex,
## whole numbers, short names. {} rows when it is not one.
static func clean_row(r) -> Dictionary:
	if not (r is Dictionary):
		return {}
	var w := NetProto.clean_wallet(NetProto.str_of(r.get("wallet", "")))
	if w == "":
		return {}
	return {"rank": maxi(0, NetProto.int_of(r.get("rank", 0))), "wallet": w,
		"name": NetProto.clean_text(NetProto.str_of(r.get("name", "")), NetProto.NAME_MAX_CHARS),
		"rating": clampi(NetProto.int_of(r.get("rating", START)), 0, 9999), "w": maxi(0, NetProto.int_of(r.get("w", 0))),
		"d": maxi(0, NetProto.int_of(r.get("d", 0))), "l": maxi(0, NetProto.int_of(r.get("l", 0))),
		"matches": maxi(0, NetProto.int_of(r.get("matches", 0)))}


static func clean_answer(b: Dictionary) -> Dictionary:
	var rows: Array = []
	if b.get("rows") is Array:
		for r in (b["rows"] as Array).slice(0, 100):
			var c := clean_row(r)
			if not c.is_empty():
				rows.append(c)
	return {"rows": rows, "you": clean_row(b.get("you")), "players": maxi(0, NetProto.int_of(b.get("players", 0))),
		"ranked": maxi(0, NetProto.int_of(b.get("ranked", 0))), "min": maxi(1, NetProto.int_of(b.get("min", MIN_MATCHES)))}
