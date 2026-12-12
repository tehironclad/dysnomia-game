class_name NetGhost
extends RefCounted
## Ghost partners over the game server (WP 27.1, LEARNINGS §164, docs/SERVER.md §8m): asking for the halves kept at a
## place, fetching one, and handing in a run played with it. The rules and the keeping are GhostBook's. Its own message
## numbers. Pure: the server, the client, the tests.
##
##   C_GHOST_LIST (client → server) [85]  json {game, v}                  the halves kept for this game and variant
##   C_GHOST_GET  (client → server) [86]  json {id}                       one half, with its keys
##   C_GHOST_RUN  (client → server) [87]  json {id, keys, final: [4]}     my half of a run with ghost `id`, and its end
##   S_GHOST_LIST (server → client) [126] json {game, v, rows: [ghost without keys]}
##   S_GHOST      (server → client) [127] json {ghost} | {id, error}
##   S_GHOST_RUN  (server → client) [128] json {id, ok, final, why, kept, rank, ghost: row}
##
## Anyone connected may list and fetch; only a signed-in player's run is replayed and kept (its name is the chain's for the
## server-verified wallet). A run's end is the server's replay, never the machine's word: equal ends = ok.

const C_GHOST_LIST := 85
const C_GHOST_GET := 86
const C_GHOST_RUN := 87
const S_GHOST_LIST := 126
const S_GHOST := 127
const S_GHOST_RUN := 128
const FEATURES := ["ghost", "pairs"]  ## pairs: records for two (WP 27.2, PairRecords over C_LB_TOP)
const SIZES := {C_GHOST_LIST: 96, C_GHOST_GET: 64, C_GHOST_RUN: GhostBook.KEYS_MAX + 240}
const SENDER_RATE := 1.0    ## asks a second (a run handed in costs a replay: see RUN_RATE)…
const SENDER_BURST := 4.0
const RUN_RATE := 1.0 / 20.0  ## …a run handed in every 20 s at most (each is at least a minute of play)
const RUN_BURST := 2.0


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() >= 2 and msg.size() <= int(SIZES[int(msg[0])])


static func list_msg(game: String, v: int) -> PackedByteArray:
	return NetProto.json_msg(C_GHOST_LIST, {"game": game, "v": v})


static func get_msg(id: String) -> PackedByteArray:
	return NetProto.json_msg(C_GHOST_GET, {"id": id})


static func run_msg(id: String, keys: String, final: Array) -> PackedByteArray:
	return NetProto.json_msg(C_GHOST_RUN, {"id": id, "keys": keys, "final": final})


## The server's read of C_GHOST_LIST: {game, v} or {}.
static func parse_list(b: Dictionary) -> Dictionary:
	var game := NetProto.str_of(b.get("game", ""))
	var v := NetProto.int_of(b.get("v", -1), -1)
	if not GhostBook.GAMES.has(game) or not GhostBook.variant_ok(game, v):
		return {}
	return {"game": game, "v": v}


## The server's read of C_GHOST_RUN: {id, keys (decoded), final} or {}.
static func parse_run(b: Dictionary) -> Dictionary:
	var id := NetProto.str_of(b.get("id", "")).left(16)
	var keys := GhostBook.decode(NetProto.str_of(b.get("keys", "")))
	var f = b.get("final", [])
	if id == "" or keys.is_empty() or not (f is Array) or (f as Array).size() != 4:
		return {}
	var final: Array = []
	for x in f:
		if not (x is int or x is float) or absf(float(x)) > 99999999.0:
			return {}
		final.append(int(x))
	return {"id": id, "keys": keys, "final": final}


## The client's read of S_GHOST_LIST: {game, v, rows} ({} if not one).
static func clean_list(b: Dictionary) -> Dictionary:
	var l := parse_list(b)
	if l.is_empty():
		return {}
	var rows: Array = []
	if b.get("rows") is Array:
		for r in (b["rows"] as Array).slice(0, 20):
			var c := GhostBook.clean_ghost(r)
			if not c.is_empty() and c["game"] == l["game"] and c["v"] == l["v"]:
				c.erase("keys")
				rows.append(c)
	l["rows"] = rows
	return l


## The client's read of S_GHOST: {ghost} with its keys, or {id, error}.
static func clean_got(b: Dictionary) -> Dictionary:
	var g := GhostBook.clean_ghost(b.get("ghost"))
	if not g.is_empty() and g.has("keys"):
		return {"ghost": g}
	return {"id": NetProto.str_of(b.get("id", "")).left(16), "error": NetProto.clean_text(NetProto.str_of(b.get("error", "not found")), 120)}


## The client's read of S_GHOST_RUN.
static func clean_result(b: Dictionary) -> Dictionary:
	var f: Array = []
	if b.get("final") is Array:
		for x in (b["final"] as Array).slice(0, 4):
			f.append(NetProto.int_of(x))
	var g := GhostBook.clean_ghost(b.get("ghost"))
	return {"id": NetProto.str_of(b.get("id", "")).left(16), "ok": b.get("ok") == true, "final": f,
		"why": NetProto.clean_text(NetProto.str_of(b.get("why", "")), 160), "kept": NetProto.str_of(b.get("kept", "")).left(16),
		"rank": clampi(NetProto.int_of(b.get("rank", 0)), 0, 99), "ghost": g,
		"season": NetProto.int_of(b.get("season", -1), -1), "season_rank": clampi(NetProto.int_of(b.get("season_rank", 0)), 0, 99),
		"board": Leaderboards.clean_board(NetProto.str_of(b.get("board", "")))}  # WP 27.2: the run's place on the season's board


## Pure: a kept half as an offer at its place, in plain words ("stoke with Ann's driving · 5,200 mJ ★★ · 3 h ago").
static func offer_words(g: Dictionary, name: String, now_ms: int) -> String:
	var game := String(g.get("game", ""))
	var role := int(g.get("role", 0))
	var verbs: Array = GhostBook.VERBS.get(game, ["play", "play"])
	var stars := int(g.get("stars", 0))
	var verb := String(verbs[1 - role])
	return "%s with %s's ghost · %s %s · %s" % [verb.left(1).to_upper() + verb.substr(1), name,
		GhostBook.score_words(game, int(g.get("score", 0))), "★".repeat(stars) + "☆".repeat(3 - stars),
		GhostBook.age_words(int(g.get("at", 0)), now_ms)]
