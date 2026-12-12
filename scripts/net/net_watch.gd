class_name NetWatch
extends RefCounted
## Spectators at the tables (WP 15.5, LEARNINGS §86, docs/SERVER.md §8g). A head-to-head game over the game server
## (InviteBook, NetMatch) can be watched by anyone in its QING, and a signed-in player can stand in the table's "next"
## queue. The rules are ours:
## - "tables": the live games at a QING's tables (pool, Twenty-One), with how many watch and who waits next;
## - "watch": the server sends the watcher the game's record (S_MATCH, its whole move log) and from then on every move
##   and every change of its status, exactly as the players get them; the watcher's machine replays them with the same
##   NetMatch, so what a watcher sees is what both players' tables replay. One game at a time; guests may watch;
## - "queue": signed-in players only (an offer is an invite to send, and invites are between wallets). When a game at
##   that table ends (over, disputed or abandoned), the first in line who is not one of its players is offered the
##   seat: a note with one button that sends an ordinary invite to the winner (both players after a push, a dispute or
##   an abandoned game). Taking the offer removes them from the line; the others move up and are told their place.
## Nothing here is a chain fact or a payment: watching sends nothing, the queue is a courtesy, wagers stay as they are.
## The open seat (WP 27.3, LEARNINGS §166, SERVER.md §8o): the same line at a table with NO live game is "waiting for a
## partner". When a second player joins it, the server pairs the first two (`pair_free`) with an ordinary invite from the
## first to the second (no stake; accepting stays the second's), and both leave the line. Everyone in the QING (any of its
## rooms) hears its open seats (`open_rows`: who waits where, by the server-verified wallet; names shown are the chain's).
## A waiter who goes offline (past the grace) or into another QING leaves every line there.
##   S_WATCH also: open?: {room, rows: [{game, w, n, age_s}]}, paired?: {room, game, with: {w, n}, invite, role: from|to}
##
##   C_WATCH (client → server) [65] json {op: tables|watch|unwatch|queue|unqueue, room?, match?, game?}
##   S_WATCH (server → client) [123] json {tables?: {room, rows: [{id, game, names, watchers, moves, next}]},
##                                         watching?: id | "", queue?: {room, game, names, you},
##                                         offer?: {room, game, door, against: [{w, n}], match}, error?}
##
## Pure: the server keeps one book (an instance); the client and the tests share the codes and `clean_*`.

const C_WATCH := 65
const S_WATCH := 123
## Listed in S_WELCOME "features".
const FEATURES := ["watch", "open_seat"]  ## open_seat: a line at a free table pairs (WP 27.3)
const SIZES := {C_WATCH: 256}
const OPS := ["tables", "watch", "unwatch", "queue", "unqueue"]

const MAX_WATCHERS := 24   ## watchers of one game (beyond that the room is full: say so)
const MAX_QUEUE := 8       ## players waiting at one table
const NAMES_SHOWN := 4     ## names of the queue sent with a table row

var watchers := {}  ## match id → {peer id: true}
var watching := {}  ## peer id → match id
var queues := {}    ## "room|game" → [{w, n, at}]


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() <= int(SIZES[int(msg[0])])


static func msg(op: String, args: Dictionary = {}) -> PackedByteArray:
	var b := args.duplicate()
	b["op"] = op
	return NetProto.json_msg(C_WATCH, b)


static func key(room: String, game: String) -> String:
	return room.to_lower() + "|" + game


## A C_WATCH body, cleaned: {op, room, match, game}; {} when it is not one.
static func clean_request(b: Dictionary) -> Dictionary:
	var op := NetProto.str_of(b.get("op", ""))
	if not OPS.has(op):
		return {}
	var out := {"op": op}
	match op:
		"tables", "queue", "unqueue":
			var room := NetProto.clean_wallet(NetProto.str_of(b.get("room", "")))
			if room == "":
				return {}
			out["room"] = room
			if op != "tables":
				var game := NetProto.str_of(b.get("game", ""))
				if not InviteBook.GAMES.has(game):
					return {}
				out["game"] = game
		"watch":
			var id := NetProto.str_of(b.get("match", "")).left(16)
			if id == "":
				return {}
			out["match"] = id
	return out


# --- Watching ----------------------------------------------------------------------------------------------------------

## `peer` watches `match_id` (leaving whatever it watched). False when that game has MAX_WATCHERS already.
func watch(peer: int, match_id: String) -> bool:
	if String(watching.get(peer, "")) == match_id:
		return true
	if (watchers.get(match_id, {}) as Dictionary).size() >= MAX_WATCHERS:
		return false
	unwatch(peer)
	if not watchers.has(match_id):
		watchers[match_id] = {}
	watchers[match_id][peer] = true
	watching[peer] = match_id
	return true


## Stops watching; returns the game it watched ("" for none).
func unwatch(peer: int) -> String:
	var id := String(watching.get(peer, ""))
	if id == "":
		return ""
	watching.erase(peer)
	var w: Dictionary = watchers.get(id, {})
	w.erase(peer)
	if w.is_empty():
		watchers.erase(id)
	return id


func watchers_of(match_id: String) -> Array:
	return (watchers.get(match_id, {}) as Dictionary).keys()


## A game the server forgot: nobody watches it any more.
func forget_match(match_id: String) -> void:
	for peer in watchers_of(match_id):
		watching.erase(peer)
	watchers.erase(match_id)


# --- The next queue ----------------------------------------------------------------------------------------------------

## `w` waits at `room`'s `game` table. {ok, pos (1-based)} or {ok: false, error}.
func join(room: String, game: String, w: String, n: String, now: float) -> Dictionary:
	w = NetProto.clean_wallet(w)
	if w == "":
		return {"ok": false, "error": "Sign in to wait for the table."}
	if not InviteBook.GAMES.has(game):
		return {"ok": false, "error": "No such table."}
	var k := key(room, game)
	var q: Array = queues.get(k, [])
	var at := position(room, game, w)
	if at > 0:
		return {"ok": true, "pos": at}
	if q.size() >= MAX_QUEUE:
		return {"ok": false, "error": "%d are waiting at that table already." % MAX_QUEUE}
	q.append({"w": w, "n": NetProto.clean_text(n, NetProto.NAME_MAX_CHARS), "at": now})
	queues[k] = q
	return {"ok": true, "pos": q.size()}


## Out of the line; true when `w` was in it.
func leave(room: String, game: String, w: String) -> bool:
	var k := key(room, game)
	var q: Array = queues.get(k, [])
	for i in q.size():
		if q[i]["w"] == w:
			q.remove_at(i)
			if q.is_empty():
				queues.erase(k)
			return true
	return false


## Out of every line (went offline); returns the keys of the lines that changed.
func leave_all(w: String) -> Array:
	var out: Array = []
	for k in queues.keys():
		var parts := String(k).split("|")
		if leave(parts[0], parts[1], w):
			out.append(k)
	return out


## 1-based place of `w` at that table, 0 when not waiting.
func position(room: String, game: String, w: String) -> int:
	var q: Array = queues.get(key(room, game), [])
	for i in q.size():
		if q[i]["w"] == w:
			return i + 1
	return 0


func queue_of(room: String, game: String) -> Array:
	return queues.get(key(room, game), [])


## A game at the table ended: the first in line who did not play it gets the seat. Returns the offer
## {to, room, game, door, against: [{w, n}], match} and removes them from the line; {} when nobody waits.
## `winner` is NetMatch's index: 0 or 1 a winner, 2 a push, -1 none (disputed, abandoned).
func offer(mr: Dictionary, winner: int) -> Dictionary:
	var room := String(mr.get("room", ""))
	var game := String(mr.get("game", ""))
	var players: Array = mr.get("players", [])
	var names: Array = mr.get("names", ["", ""])
	var q: Array = queues.get(key(room, game), [])
	for i in q.size():
		var e: Dictionary = q[i]
		if players.has(e["w"]):
			continue  # one of the two who just played: they keep their place for the next game
		q.remove_at(i)
		if q.is_empty():
			queues.erase(key(room, game))
		var against: Array = []
		for j in players.size():
			if winner in [0, 1] and j != winner:
				continue
			against.append({"w": players[j], "n": String(names[j]) if j < names.size() else ""})
		return {"to": e["w"], "room": room, "game": game, "door": String(mr.get("door", "arcade")), "against": against,
			"match": String(mr.get("id", ""))}
	return {}


## The S_WATCH body telling `w` its place in a line.
func queue_notice(room: String, game: String, w: String) -> Dictionary:
	var names: Array = []
	for e in queue_of(room, game):
		names.append(e["n"])
	return {"queue": {"room": room, "game": game, "names": names, "you": position(room, game, w)}}


## The live games at `room`'s tables, oldest first (server: from its match records).
func tables(matches: Dictionary, room: String) -> Dictionary:
	room = room.to_lower()
	var rows: Array = []
	for mr in matches.values():
		if String(mr.get("room", "")) != room or String(mr.get("status", "")) != "live":
			continue
		var nx: Array = []
		for e in queue_of(room, String(mr["game"])):
			if nx.size() < NAMES_SHOWN:
				nx.append(e["n"])
		rows.append({"id": mr["id"], "game": mr["game"], "names": mr.get("names", ["", ""]), "players": mr.get("players", []),
			"created": mr.get("created", 0), "moves": (mr.get("log", []) as Array).size(),
			"watchers": watchers_of(String(mr["id"])).size(), "next": nx, "waiting": queue_of(room, String(mr["game"])).size()})
	rows.sort_custom(func(a, b): return float(a["created"]) < float(b["created"]))
	return {"tables": {"room": room, "rows": rows}}


# --- The open seat (WP 27.3) ------------------------------------------------------------------------------------------

## True when `room`'s `game` table has no live game (from the server's match records).
static func table_free(matches: Dictionary, room: String, game: String) -> bool:
	room = room.to_lower()
	for mr in matches.values():
		if String(mr.get("room", "")) == room and String(mr.get("game", "")) == game and String(mr.get("status", "")) == "live":
			return false
	return true


## The first two in line at a free table, taken out of it: {first: {w, n}, second: {w, n}}; {} when fewer than two wait.
func pair_free(room: String, game: String) -> Dictionary:
	var k := key(room, game)
	var q: Array = queues.get(k, [])
	if q.size() < 2:
		return {}
	var a: Dictionary = q.pop_front()
	var b: Dictionary = q.pop_front()
	if q.is_empty():
		queues.erase(k)
	return {"first": {"w": a["w"], "n": a["n"]}, "second": {"w": b["w"], "n": b["n"]}}


## Who waits for a partner in `room` (lines at tables with no live game), first in each line first.
func open_rows(matches: Dictionary, room: String, now: float) -> Array:
	room = room.to_lower()
	var rows: Array = []
	for k in queues.keys():
		var r := String(k).get_slice("|", 0)
		var game := String(k).get_slice("|", 1)
		if r != room or not table_free(matches, r, game):
			continue
		for e in queues[k]:
			rows.append({"game": game, "w": e["w"], "n": e["n"], "age_s": maxi(0, int(now - float(e["at"])))})
	return rows


## Out of every line in a QING other than `room` (a waiter who went elsewhere); the keys that changed.
func leave_other_rooms(w: String, room: String) -> Array:
	var out: Array = []
	for k in queues.keys():
		var r := String(k).get_slice("|", 0)
		if r != room.to_lower() and leave(r, String(k).get_slice("|", 1), w):
			out.append(k)
	return out


## Pure: an open seat's words ("Ann waits for a partner at pool · 2 min"); `shown` = the chain's name for the wallet.
static func open_words(row: Dictionary, shown: String) -> String:
	var age := int(row.get("age_s", 0))
	return "%s waits for a partner at %s · %s" % [shown, game_words(String(row.get("game", ""))),
		"just now" if age < 60 else ("%d min" % (age / 60) if age < 3600 else "%d h" % (age / 3600))]


## Pure: a game's name in a line ("pool", "the engine house"…).
static func game_words(game: String) -> String:
	return {"pool": "pool", "cards": "Twenty-One", "bars": "the Bars Duel", "ssang": "Ssang", "dust": "the Dust Arena",
		"engine2": "the engine house", "moniac2": "the MONIAC", "dance2": "the Court's dance floor"}.get(game, game)


## Pure: what `/wait <word>` names: an InviteBook game, or "".
static func game_of_word(word: String) -> String:
	word = word.strip_edges().to_lower()
	var aliases := {"pool": "pool", "8ball": "pool", "cards": "cards", "21": "cards", "twenty-one": "cards", "bars": "bars",
		"deck": "bars", "ssang": "ssang", "dust": "dust", "arena": "dust", "engine": "engine2", "engine2": "engine2",
		"moniac": "moniac2", "moniac2": "moniac2", "dance": "dance2", "dance2": "dance2", "court": "dance2"}
	var g := String(aliases.get(word, ""))
	return g if InviteBook.GAMES.has(g) else ""


# --- The client's side -------------------------------------------------------------------------------------------------

## A received S_WATCH body, cleaned. Keys present only when they were valid.
static func clean(b: Dictionary) -> Dictionary:
	var out := {}
	var t = b.get("tables")
	if t is Dictionary:
		var room := NetProto.clean_wallet(NetProto.str_of(t.get("room", "")))
		var rows: Array = []
		if room != "" and t.get("rows") is Array:
			for r in t["rows"]:
				if not (r is Dictionary) or not InviteBook.GAMES.has(NetProto.str_of(r.get("game", ""))):
					continue
				var id := NetProto.str_of(r.get("id", "")).left(16)
				var nm: Array = []
				var pl: Array = []
				for j in 2:
					nm.append(NetProto.clean_text(NetProto.str_of(_at(r.get("names"), j)), NetProto.NAME_MAX_CHARS))
					pl.append(NetProto.clean_wallet(NetProto.str_of(_at(r.get("players"), j))))
				var nx: Array = []
				if r.get("next") is Array:
					for n in r["next"]:
						if nx.size() < NAMES_SHOWN:
							nx.append(NetProto.clean_text(NetProto.str_of(n), NetProto.NAME_MAX_CHARS))
				if id == "" or pl.has(""):
					continue
				rows.append({"id": id, "game": NetProto.str_of(r["game"]), "names": nm, "players": pl,
					"moves": maxi(0, NetProto.int_of(r.get("moves", 0))), "watchers": maxi(0, NetProto.int_of(r.get("watchers", 0))),
					"next": nx, "waiting": maxi(0, NetProto.int_of(r.get("waiting", 0)))})
			out["tables"] = {"room": room, "rows": rows}
	if b.has("watching"):
		out["watching"] = NetProto.str_of(b.get("watching", "")).left(16)
	var q = b.get("queue")
	if q is Dictionary and InviteBook.GAMES.has(NetProto.str_of(q.get("game", ""))):
		var room := NetProto.clean_wallet(NetProto.str_of(q.get("room", "")))
		var names: Array = []
		if q.get("names") is Array:
			for n in q["names"]:
				if names.size() < MAX_QUEUE:
					names.append(NetProto.clean_text(NetProto.str_of(n), NetProto.NAME_MAX_CHARS))
		if room != "":
			out["queue"] = {"room": room, "game": NetProto.str_of(q["game"]), "names": names,
				"you": clampi(NetProto.int_of(q.get("you", 0)), 0, MAX_QUEUE)}
	var o = b.get("offer")
	if o is Dictionary and InviteBook.GAMES.has(NetProto.str_of(o.get("game", ""))):
		var room := NetProto.clean_wallet(NetProto.str_of(o.get("room", "")))
		var against: Array = []
		if o.get("against") is Array:
			for a in o["against"]:
				if a is Dictionary and against.size() < 2:
					var w := NetProto.clean_wallet(NetProto.str_of(a.get("w", "")))
					if w != "":
						against.append({"w": w, "n": NetProto.clean_text(NetProto.str_of(a.get("n", "")), NetProto.NAME_MAX_CHARS)})
		if room != "" and not against.is_empty():
			var game := NetProto.str_of(o["game"])
			out["offer"] = {"room": room, "game": game, "door": String(InviteBook.GAMES[game]["door"]), "against": against,
				"match": NetProto.str_of(o.get("match", "")).left(16)}
	var op = b.get("open")
	if op is Dictionary:
		var room := NetProto.clean_wallet(NetProto.str_of(op.get("room", "")))
		var rows: Array = []
		if room != "" and op.get("rows") is Array:
			for r in (op["rows"] as Array).slice(0, 64):
				if not (r is Dictionary) or not InviteBook.GAMES.has(NetProto.str_of(r.get("game", ""))):
					continue
				var w := NetProto.clean_wallet(NetProto.str_of(r.get("w", "")))
				if w != "":
					rows.append({"game": NetProto.str_of(r["game"]), "w": w,
						"n": NetProto.clean_text(NetProto.str_of(r.get("n", "")), NetProto.NAME_MAX_CHARS),
						"age_s": maxi(0, NetProto.int_of(r.get("age_s", 0)))})
		if room != "":
			out["open"] = {"room": room, "rows": rows}
	var pd = b.get("paired")
	if pd is Dictionary and InviteBook.GAMES.has(NetProto.str_of(pd.get("game", ""))):
		var room := NetProto.clean_wallet(NetProto.str_of(pd.get("room", "")))
		var wv = pd.get("with")
		var w := NetProto.clean_wallet(NetProto.str_of(wv.get("w", ""))) if wv is Dictionary else ""
		var role := NetProto.str_of(pd.get("role", ""))
		if room != "" and w != "" and role in ["from", "to"]:
			out["paired"] = {"room": room, "game": NetProto.str_of(pd["game"]), "with": {"w": w,
				"n": NetProto.clean_text(NetProto.str_of(wv.get("n", "")), NetProto.NAME_MAX_CHARS)},
				"invite": NetProto.str_of(pd.get("invite", "")).left(16), "role": role}
	if b.has("error"):
		out["error"] = NetProto.clean_text(NetProto.str_of(b.get("error", "")), 160)
	return out


static func _at(a, i: int):
	return a[i] if a is Array and i < (a as Array).size() else ""


## Pure: the table prompt's words for a watchable game ("" for none). `shown` = the two players as the game names
## them (the chain's names, Invites.name_of), never the names the server passes on (each player's own claim).
static func watch_words(row: Dictionary, shown: Array) -> String:
	if row.is_empty():
		return ""
	var s := "watch #%s · %s vs %s" % [row["id"], shown[0], shown[1]]
	if String(row.get("game", "")) == "bars":
		s = "watch the Bars Duel #%s · %s vs %s" % [row["id"], shown[0], shown[1]]  # at the card table (WP 18.2)
	if int(row.get("watchers", 0)) > 0:
		s += " · %d watching" % int(row["watchers"])
	if int(row.get("waiting", 0)) > 0:
		s += " · %d next" % int(row["waiting"])
	return s


## Pure: an ordinal place in line ("1st", "2nd", …), "" when not waiting.
static func place_text(pos: int) -> String:
	if pos <= 0:
		return ""
	var suf := "th"
	if pos % 100 < 11 or pos % 100 > 13:
		suf = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][pos % 10]
	return "%d%s" % [pos, suf]
