class_name NetMatch
extends RefCounted
## A head-to-head game played over the game server (docs/SERVER.md §8b), replayed
## the same way on both players' machines. The server only orders and stamps the
## moves (seq, who, op, integer args, its clock in ms); every machine replays that
## log through the same deterministic rules TableBook uses for room lines:
##   pool   a shot is [dx, dy, power] into EightBall/PoolSim (integer physics);
##   cards  Duel21, each card from a block hash. The block is the first one whose
##          timestamp is at least CARD_MARGIN_S after the server stamped the move
##          that asks for it (the deal: the move that started the game; a hit:
##          the hit). Nobody, the server included, can know that hash when the move
##          is made; both machines read the same block from the chain (BlockClock).
##   bars   the Bars Duel across the table (BarsMatch, WP 17.4): the deal block's hash
##          and both players' decks read AT that block (BarsRead: needs_decks →
##          give_decks); a pick is [stat] and draws the other card from its block.
##   dust   the Dust Arena on the Void's floor (WP 26.2): player 0 names the parents ("parents" [block mod 100,000, log
##          index] × 2: two Void board lines), and the first block ≥ 2 s after that move decides who plays cyan (its hash's
##          last digit's parity: unknowable when the lines are named); both machines play DnaArena in lockstep (keys over
##          NetSsang); each posts "final" [winning player 0/1, 2 draw, steps, input digest, parents digest]. Equal finals decide.
##   ssang  her Turtle and Zorse in lockstep (WP 23.4): the keys go between the machines (NetSsang), not into the log;
##          each machine posts "final" [points 0, points 1, steps, input digest] when its game ends. Both finals equal:
##          the points decide (equal = a push); different, or a digest of −1 (the machines drifted apart): no result.
## Pure (no autoloads: the bot and the server's tests use it too): block hashes are passed in. `m` has the shape of a TableBook match, so
## the tables (PoolSeat, CardSeat, GamesPlace) draw it like any other game, plus
## {net: true, names, seated, stake_state, stake_ok, end_t, moves}.
##
## Stakes are honour-bound and confirmed by both: while a stake is proposed the
## match is "confirm"; stake_ok from both → "playing" with the stake; stake_no from
## either → "playing" without one. Game moves before that are ignored.

const CARD_MARGIN_S := 2
const IDLE_CLAIM_MS := 600000  # 10 min without a move: the waiting player may claim the game

var rec := {}        # the server's record: {id, game, players, names, stake, room, door, created, log, …}
var m := {}          # the TableBook-shaped match
var applied := 0     # log entries replayed so far
var deal_anchor := -1  # cards: the unix second whose first block deals; -1 = no deal pending
var deck_wait := -1    # bars: the deal block whose decks are not read yet; -1 = none pending
var _deal_hash := ""
var _last_move_t := 0


func _init(record: Dictionary = {}) -> void:
	rec = record
	var players: Array = record.get("players", ["", ""]) if record.get("players") is Array and record["players"].size() == 2 else ["", ""]
	var names: Array = record.get("names", ["", ""]) if record.get("names") is Array and record["names"].size() == 2 else ["", ""]
	# The record comes from the game server: wallets and names are shape-checked, and a
	# stake that is not a valid amount of Ⓐ (InviteBook's rule) is no stake at all.
	players = [NetProto.clean_wallet(String(players[0])), NetProto.clean_wallet(String(players[1]))]
	names = [NetProto.clean_text(String(names[0]), NetProto.NAME_MAX_CHARS), NetProto.clean_text(String(names[1]), NetProto.NAME_MAX_CHARS)]
	var stake := InviteBook.clean_stake(NetProto.str_of(record.get("stake", "")))
	if stake == "!":
		stake = ""
	m = {"id": NetProto.str_of(record.get("id", "")), "kind": NetProto.str_of(record.get("game", "")), "net": true,
		"challenger": String(players[0]), "invite": String(players[1]), "stake": stake_wei(stake), "stake_text": stake,
		"players": [String(players[0]), String(players[1])], "names": [String(names[0]), String(names[1])],
		"status": "confirm" if stake != "" else "playing", "game": null, "winner": "", "loser": "", "push": false,
		"created_block": -1, "last_block": -1, "end_block": -1, "deal_block": -1, "events": [], "paid": null,
		"seated": [false, false], "stake_ok": [false, false], "stake_state": "proposed" if stake != "" else "none",
		"end_t": -1, "moves": 0, "room": NetProto.str_of(record.get("room", "")), "door": NetProto.str_of(record.get("door", "arcade"))}
	_last_move_t = NetProto.int_of(record.get("created", 0))
	if not InviteBook.stakes_ok(String(m["kind"])) and stake != "":  # a score-only game: a stake in the record is none
		m["stake"] = BigInt.zero()
		m["stake_text"] = ""
		m["status"] = "playing"
		m["stake_state"] = "none"
	match String(m["kind"]):
		"pool":
			m["game"] = EightBall.new()
		"bars":
			m["game"] = BarsMatch.new()
		"ssang":
			m["game"] = null  # played on each machine (SsangNetRun); the log holds its finals
			m["finals"] = [[], []]
			m["seasons"] = [[], []]
			m["season"] = -1  # the ladder's season (WP 23.5): both machines read the same block, or -1
		"engine2", "moniac2", "dance2":
			m["game"] = null  # played on each machine (EngineNetRun); the log holds the finals
			m["finals"] = [[], []]
			m["variants"] = [-1, -1]  # WP 27.1: each machine's engine / EDO step (GhostBook): the server's replay needs it
		"dust":
			m["game"] = null  # played on each machine (DustNetRun); the log holds the parents and the finals
			m["finals"] = [[], []]
			m["parents"] = []  # [a block mod 100,000, a log index, b block mod 100,000, b log index], from player 0
			m["cyan"] = -1     # the player who plays cyan (parent A): the parents' block hash decides, never the namer
		_:
			m["game"] = Duel21.new()
	if m["status"] == "playing":
		_begin(_last_move_t)


# --- helpers (TableBook's, without its chain reads) ------------------------------

## "5" / "0.25" Ⓐ → wei (18 decimals). "" → 0.
static func stake_wei(s: String) -> PackedInt64Array:
	if s == "":
		return BigInt.zero()
	var parts := s.split(".")
	var digits := (parts[0] + (parts[1] if parts.size() > 1 else "").left(18).rpad(18, "0")).lstrip("0")
	return BigInt.from_decimal(digits if digits != "" else "0")


static func fmt(wei: PackedInt64Array) -> String:
	return "%s Ⓐ" % TokenFormat.wei_to_tokens(wei)


static func short(wallet: String) -> String:
	return wallet.left(6) + "…" + wallet.right(4) if wallet.length() == 42 else wallet


## Whose move it is (0/1), or -1 when nobody's.
static func turn_of(match_dict: Dictionary) -> int:
	if match_dict.get("status") != "playing" or match_dict.get("game") == null:
		return -1
	return int(match_dict["game"].turn)


static func describe_shot(r: Dictionary) -> String:
	var bits: Array = []
	var pot: Array = r["pocketed"].filter(func(b): return b != 0)
	if not pot.is_empty():
		bits.append("potted " + ", ".join(pot.map(func(b): return str(b))))
	if r["scratch"]:
		bits.append("scratch")
	elif r["foul"]:
		bits.append("foul")
	if r.has("assigned"):
		bits.append("takes " + String(r["assigned"]))
	return "shot: " + ("; ".join(bits) if not bits.is_empty() else "nothing down")


func id() -> String:
	return String(m["id"])


func log_entries() -> Array:
	return rec.get("log", [])


## The server's ms stamp of the last move that counted (or of the start): the idle clock for a claim.
func last_move_t() -> int:
	return _last_move_t


## True when `who` may claim the game now (`now_ms` on the server's clock, roughly ours).
func claimable_by(who: int, now_ms: int) -> bool:
	return m["status"] == "playing" and turn_of(m) >= 0 and turn_of(m) != who and now_ms - _last_move_t >= IDLE_CLAIM_MS


func over() -> bool:
	return m["status"] == "over"


## The player index of `wallet` (-1 if not playing).
func index_of(wallet: String) -> int:
	return (m["players"] as Array).find(wallet.to_lower()) if wallet != "" else -1


func name_of(i: int) -> String:
	var n := String(m["names"][i])
	return n if n != "" else short(String(m["players"][i]))


static func anchor_of(t_ms: int) -> int:
	return int(ceil(t_ms / 1000.0)) + CARD_MARGIN_S


func _begin(t_ms: int) -> void:
	m["status"] = "playing"
	_last_move_t = t_ms
	if m["kind"] == "cards" or m["kind"] == "bars":
		deal_anchor = anchor_of(t_ms)
		m["events"].append("the deal: the first block at or after %s" % _clock(deal_anchor))
	else:
		m["events"].append("the break: %s" % name_of(0))


static func _clock(unix_s: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix_s, true) + " UTC"


## Cards: the replay waits for this block (the deal) before any more moves. -1 = nothing pending.
func needs_block() -> int:
	return deal_anchor


## The deal's block: {hash, number}. Returns false if the hash is unusable.
func deal(block: Dictionary) -> bool:
	if deal_anchor < 0:
		return false
	var h := NetProto.str_of(block.get("hash", ""))
	if not (h.begins_with("0x") and h.length() == 66):
		return false
	deal_anchor = -1
	m["deal_block"] = NetProto.int_of(block.get("number", -1))
	m["created_block"] = m["deal_block"]
	m["last_block"] = m["deal_block"]
	if m["kind"] == "bars":
		if int(m["deal_block"]) <= 0:
			return false
		_deal_hash = h
		deck_wait = int(m["deal_block"])
		m["events"].append("the decks: both players' bars at block %d" % m["deal_block"])
		return true
	(m["game"] as Duel21).deal(h)
	m["events"].append("dealt from block %d" % m["deal_block"])
	return true


## Bars: the block both decks are read at, while they are not given yet; -1 = nothing pending.
func needs_decks() -> int:
	return deck_wait


## Bars: both decks (BarDeck cards) as read at needs_decks()'s block. A player without bars there: no contest.
func give_decks(deck0: Array, deck1: Array) -> bool:
	if deck_wait < 0:
		return false
	var g: BarsMatch = m["game"]
	g.deal(_deal_hash, deck_wait, deck0, deck1)
	deck_wait = -1
	m["events"].append("%s: %d card%s · %s: %d card%s" % [name_of(0), deck0.size(), "" if deck0.size() == 1 else "s",
		name_of(1), deck1.size(), "" if deck1.size() == 1 else "s"])
	if g.over():  # no contest: nobody owes a stake on a game that could not be played
		m["status"] = "over"
		m["push"] = true
		m["end_t"] = _last_move_t
		m["stake_state"] = "dropped" if m["stake_state"] != "none" else "none"
		m["stake"] = BigInt.zero()
		m["events"].append(g.why.replace("player 1", name_of(0)).replace("player 2", name_of(1)))
	return true


## The unix second whose first block draws a card for log entry `e`, or -1 if it draws none.
func hash_anchor(e: Dictionary) -> int:
	if m["kind"] == "dust":  # WP 26.2: the parents' block decides who plays cyan (unknowable when they are named)
		if NetProto.str_of(e.get("op", "")) != "parents" or NetProto.int_of(e.get("by", -1)) != 0 or not (m["parents"] as Array).is_empty():
			return -1
		return anchor_of(NetProto.int_of(e.get("t", 0)))
	if m["kind"] == "bars":
		var b: BarsMatch = m["game"]
		var by := NetProto.int_of(e.get("by", -1))
		if m["status"] != "playing" or NetProto.str_of(e.get("op", "")) != "pick" or not b.dealt or b.over() or by != b.turn:
			return -1
		return anchor_of(NetProto.int_of(e.get("t", 0)))
	if m["kind"] != "cards" or m["status"] != "playing" or NetProto.str_of(e.get("op", "")) != "hit":
		return -1
	var d: Duel21 = m["game"]
	var who := NetProto.int_of(e.get("by", -1))
	if d.over() or not d.dealt or who != d.turn:
		return -1
	return anchor_of(NetProto.int_of(e.get("t", 0)))


## Replays one log entry ({seq, by, op, a, t}). `block` ({hash, number}) when
## hash_anchor(e) asked for one. Returns {ok, why?}; a refused move changes nothing.
func apply(e: Dictionary, block: Dictionary = {}) -> Dictionary:
	applied += 1
	m["moves"] = applied
	var who := NetProto.int_of(e.get("by", -1))
	var op := NetProto.str_of(e.get("op", ""))
	var a: Array = e.get("a", []) if e.get("a") is Array else []
	var t := NetProto.int_of(e.get("t", 0))
	if who != 0 and who != 1:
		return {"ok": false, "why": "not a player"}
	if deal_anchor >= 0:
		return {"ok": false, "why": "the deal is not read yet"}  # the caller deals first
	if deck_wait >= 0:
		return {"ok": false, "why": "the decks are not read yet"}  # the caller gives them first
	match op:
		"sit":
			m["seated"][who] = true
			return {"ok": true}
		"stake_ok", "stake_no":
			if m["status"] != "confirm":
				return {"ok": false, "why": "no stake to confirm"}
			if op == "stake_no":
				m["stake"] = BigInt.zero()
				m["stake_state"] = "dropped"
				m["events"].append("%s played without the stake" % name_of(who))
				_begin(t)
				return {"ok": true}
			m["stake_ok"][who] = true
			if m["stake_ok"][0] and m["stake_ok"][1]:
				m["stake_state"] = "agreed"
				m["events"].append("stake agreed: %s (honour-bound)" % fmt(m["stake"]))
				_begin(t)
			return {"ok": true}
		"concede":
			if m["status"] == "over":
				return {"ok": false, "why": "the game is over"}
			if m["status"] == "confirm":  # a stake nobody agreed to is owed by nobody
				m["stake"] = BigInt.zero()
				m["stake_state"] = "dropped"
			_finish(1 - who, t, "%s conceded" % name_of(who))
			return {"ok": true}
		"claim":
			if m["status"] != "playing" or turn_of(m) == who or t - _last_move_t < IDLE_CLAIM_MS:
				return {"ok": false, "why": "not claimable"}
			_finish(who, t, "claimed after %d s without a move" % ((t - _last_move_t) / 1000))
			return {"ok": true}
	if m["status"] != "playing":
		return {"ok": false, "why": "not playing"}
	if m["kind"] == "pool" and op == "shot" and a.size() == 3:
		var g: EightBall = m["game"]
		var before := g.sim.snapshot()
		var dx := clampi(int(a[0]), -100000, 100000)
		var dy := clampi(int(a[1]), -100000, 100000)
		var pw := clampi(int(a[2]), 1, 1000)
		var r := g.shot(who, dx, dy, pw)
		if not r["ok"]:
			return {"ok": false, "why": r["why"]}
		_last_move_t = t
		m["last_shot"] = {"player": who, "dx": dx, "dy": dy, "power": pw, "block": -1, "before": before,
			"tx": "net:%s:%d" % [m["id"], NetProto.int_of(e.get("seq", applied))]}
		m["events"].append(describe_shot(r))  # as TableBook words it: the tables call it out
		if g.over():
			_finish(g.winner, t, NetProto.str_of(r.get("result", "")))
		return {"ok": true}
	if m["kind"] == "bars" and op == "pick" and a.size() == 1:
		var g: BarsMatch = m["game"]
		var h := NetProto.str_of(block.get("hash", ""))
		if hash_anchor(e) < 0 or not (h.begins_with("0x") and h.length() == 66):
			return {"ok": false, "why": "no card block"}
		var bn := NetProto.int_of(block.get("number", -1))
		var r := g.pick(who, int(a[0]), h, bn)
		if not r["ok"]:
			return {"ok": false, "why": r.get("why", "")}
		_last_move_t = t
		m["last_block"] = bn
		m["events"].append(BarsMatch.round_text(g.history[-1], [name_of(0), name_of(1)]) + " (block %d)" % bn)
		if g.over():
			if g.winner == 2:
				m["status"] = "over"
				m["push"] = true
				m["end_t"] = t
				m["events"].append("push: " + g.why)
			else:
				_finish(g.winner, t, g.why)
		return {"ok": true}
	if m["kind"] == "ssang" and op == "season" and a.size() == 2:
		if not (m["seasons"][who] as Array).is_empty():
			return {"ok": false, "why": "season already given"}
		m["seasons"][who] = [int(a[0]), int(a[1])]
		var s0: Array = m["seasons"][0]
		var s1: Array = m["seasons"][1]
		if not s0.is_empty() and not s1.is_empty():
			if s0 == s1 and int(s0[0]) >= 0:
				m["season"] = int(s0[0])
				m["events"].append("season %d (block …%05d)" % [int(s0[0]), int(s0[1])])
			else:
				m["events"].append("the two machines read different seasons: this match counts on no ladder")
		return {"ok": true}
	if m["kind"] in ["engine2", "moniac2", "dance2"] and op == "variant" and a.size() == 1:
		if int(m["variants"][who]) >= 0:
			return {"ok": false, "why": "variant already given"}
		m["variants"][who] = maxi(0, int(a[0]))  # WP 27.1: kept for the server's ghosts; nothing changes in the run
		return {"ok": true}
	if m["kind"] in ["engine2", "moniac2", "dance2"] and op == "final" and a.size() == 4:
		if not (m["finals"][who] as Array).is_empty():
			return {"ok": false, "why": "final already given"}
		m["finals"][who] = [int(a[0]), int(a[1]), int(a[2]), int(a[3])]
		_last_move_t = t
		var e0: Array = m["finals"][0]
		var e1: Array = m["finals"][1]
		if e0.is_empty() or e1.is_empty():
			m["events"].append("%s's engine stopped" % name_of(who))
			return {"ok": true}
		m["status"] = "over"
		m["push"] = true  # the two win or lose together: no winner between them
		m["end_t"] = t
		if e0 != e1 or int(e0[2]) < 0:
			m["no_result"] = true
			m["events"].append("the two machines' runs ended differently: no result")
		elif m["kind"] == "dance2":  # WP 26.5: one song, one score
			m["dance_points"] = int(e0[0])
			m["events"].append("together they danced %s points %s" % [TokenFormat.group(str(int(e0[0]))), "★".repeat(int(e0[3])) + "☆".repeat(3 - int(e0[3]))])
		elif m["kind"] == "moniac2":  # WP 26.4: the score is the seconds held × 100
			m["moniac_score"] = int(e0[0])
			m["events"].append("together they held the balance %d s of 120 %s" % [int(e0[0]) / 100, "★".repeat(int(e0[3])) + "☆".repeat(3 - int(e0[3]))])
		else:
			m["engine_mj"] = int(e0[0])
			m["events"].append("together they delivered %s mJ %s" % [TokenFormat.group(str(int(e0[0]))), "★".repeat(int(e0[3])) + "☆".repeat(3 - int(e0[3]))])
		return {"ok": true}
	if m["kind"] == "dust" and op == "parents" and a.size() == 4:
		if who != 0:
			return {"ok": false, "why": "player 0 names the parents"}
		if not (m["parents"] as Array).is_empty():
			return {"ok": false, "why": "parents already named"}
		var hh := NetProto.str_of(block.get("hash", ""))
		if hash_anchor(e) < 0 or not (hh.begins_with("0x") and hh.length() == 66):
			return {"ok": false, "why": "no block for the sides"}
		m["parents"] = [int(a[0]), int(a[1]), int(a[2]), int(a[3])]
		m["cyan"] = ("0123456789abcdef".find(hh.right(1).to_lower())) % 2
		m["sides_block"] = NetProto.int_of(block.get("number", -1))
		_last_move_t = t
		m["events"].append("%s named the parents; block %d's hash: %s plays cyan" % [name_of(who), int(m["sides_block"]), name_of(int(m["cyan"]))])
		return {"ok": true}
	if m["kind"] == "dust" and op == "final" and a.size() == 4:
		if not (m["finals"][who] as Array).is_empty():
			return {"ok": false, "why": "final already given"}
		m["finals"][who] = [int(a[0]), int(a[1]), int(a[2]), int(a[3])]
		_last_move_t = t
		var g0: Array = m["finals"][0]
		var g1: Array = m["finals"][1]
		if g0.is_empty() or g1.is_empty():
			m["events"].append("%s's battle ended" % name_of(who))
			return {"ok": true}
		if g0 != g1 or int(g0[2]) < 0:
			m["status"] = "over"
			m["push"] = true
			m["end_t"] = t
			m["no_result"] = true
			m["events"].append("the two machines' battles ended differently: no result")
			return {"ok": true}
		if int(g0[0]) == 2:
			m["status"] = "over"
			m["push"] = true
			m["end_t"] = t
			m["events"].append("a draw at the bell")
		else:
			_finish(int(g0[0]), t, "%s survived" % ("cyan" if int(g0[0]) == int(m.get("cyan", 0)) else "magenta"))
		return {"ok": true}
	if m["kind"] == "ssang" and op == "final" and a.size() == 4:
		if not (m["finals"][who] as Array).is_empty():
			return {"ok": false, "why": "final already given"}
		m["finals"][who] = [int(a[0]), int(a[1]), int(a[2]), int(a[3])]
		_last_move_t = t
		var f0: Array = m["finals"][0]
		var f1: Array = m["finals"][1]
		if f0.is_empty() or f1.is_empty():
			m["events"].append("%s's game ended" % name_of(who))
			return {"ok": true}
		if f0 != f1 or int(f0[3]) < 0:
			m["status"] = "over"
			m["push"] = true
			m["end_t"] = t
			m["no_result"] = true
			m["events"].append("the two machines' games drifted apart (step %d): no result" % int(f0[2]) if f0 == f1
				else "the two machines' games ended differently: no result")
			return {"ok": true}
		m["ssang_pts"] = [int(f0[0]), int(f0[1])]
		if int(f0[0]) == int(f0[1]):
			m["status"] = "over"
			m["push"] = true
			m["end_t"] = t
			m["events"].append("a draw: %d each" % int(f0[0]))
		else:
			var w := 0 if int(f0[0]) > int(f0[1]) else 1
			_finish(w, t, "%d to %d" % [int(f0[w]), int(f0[1 - w])])
		return {"ok": true}
	if m["kind"] == "cards" and (op == "hit" or op == "stand"):
		var d: Duel21 = m["game"]
		var r: Dictionary
		if op == "hit":
			var h := NetProto.str_of(block.get("hash", ""))
			if hash_anchor(e) < 0 or not (h.begins_with("0x") and h.length() == 66):
				return {"ok": false, "why": "no card block"}
			r = d.hit(who, h)
			if r["ok"]:
				m["last_block"] = NetProto.int_of(block.get("number", -1))
		else:
			r = d.stand(who)
		if not r["ok"]:
			return {"ok": false, "why": r.get("why", "")}
		_last_move_t = t
		m["events"].append("%s %s%s" % [name_of(who), op, (" → %s%s (block %d)" % [Duel21.card_name(r["card"]), " bust" if r["bust"] else "", m["last_block"]]) if r.has("card") else ""])
		if d.over():
			if d.winner == 2:
				m["status"] = "over"
				m["push"] = true
				m["end_t"] = t
				m["events"].append("push: %d each" % Duel21.total(d.hands[0]))
			else:
				_finish(d.winner, t, "%d vs %d" % [Duel21.total(d.hands[0]), Duel21.total(d.hands[1])])
		return {"ok": true}
	return {"ok": false, "why": "unknown move"}


func _finish(winner_index: int, t: int, why: String) -> void:
	m["status"] = "over"
	m["winner"] = m["players"][winner_index]
	m["loser"] = m["players"][1 - winner_index]
	m["end_t"] = t
	if why != "":
		m["events"].append(why)
	m["events"].append("%s won" % name_of(winner_index))


## Who won: 0 / 1, 2 for a push, -1 while not over.
func winner_index() -> int:
	if not over():
		return -1
	if m["push"]:
		return 2
	return int(m["players"].find(m["winner"]))


## A fingerprint of the replayed outcome. Both machines send theirs to the server
## (C_RESULT); equal fingerprints mean both tables agree on every ball and card.
func digest() -> String:
	var state := ""
	if m["kind"] == "pool":
		state = str(Array((m["game"] as EightBall).sim.snapshot()))
	elif m["kind"] == "bars":
		state = str((m["game"] as BarsMatch).state())
	elif m["kind"] in ["ssang", "dust", "engine2", "moniac2", "dance2"]:
		state = str(m["finals"])
	else:
		state = str((m["game"] as Duel21).hands)
	return ("%s|%s|%d|%s" % [m["id"], m["status"], winner_index(), state]).sha256_text().left(32)


## Pure replay of a whole log with a hash source: `hash_for.call(unix_s)` → {hash, number}, and for bars a deck
## source: `decks_for.call(block)` → [deck0, deck1]. For tests and tools; the game replays as moves arrive (Invites).
static func replay(record: Dictionary, hash_for: Callable, decks_for: Callable = Callable()) -> NetMatch:
	var nm := NetMatch.new(record)
	for e in record.get("log", []):
		if nm.needs_block() >= 0:
			nm.deal(hash_for.call(nm.needs_block()))
		if nm.needs_decks() >= 0 and decks_for.is_valid():
			var d: Array = decks_for.call(nm.needs_decks())
			nm.give_decks(d[0], d[1])
		var a := nm.hash_anchor(e)
		nm.apply(e, hash_for.call(a) if a >= 0 else {})
	if nm.needs_block() >= 0:
		nm.deal(hash_for.call(nm.needs_block()))
	if nm.needs_decks() >= 0 and decks_for.is_valid():
		var d2: Array = decks_for.call(nm.needs_decks())
		nm.give_decks(d2[0], d2[1])
	return nm
