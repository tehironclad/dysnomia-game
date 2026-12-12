class_name BearTournament
extends RefCounted
## Her tournament (WP 17.3, LEARNINGS §104): her bear arena (her `teddy_bear_tournament_3d.html`: "TOURNAMENT BRACKET ·
## STAGE A", fighters two at a time, "Initiate Arena Match", "Next Tournament Stage", her ARENA LOG). Pure.
##
## Hers: the arena, the bracket, the bears, her five Court bears (AuncientCourt.BEARS, her twinning dashboard's LAU_BEARS:
## Judge Bear, Witness A, Witness B, Juror 1, Juror 2). Her page's own arena core (/api/arena/…) is a local server: not
## live, not used.
## Ours, and real: up to eight bears enter a bracket in one QING. A player present (here on the game server, or you)
## enters with their card HERE: their YUE.Bar(this QING) (Hypobar, Epibar) read at one block (TerritoryState's board), the
## Bars Duel's card (BarDeck). Her five Court bears fill the empty seats as the house, each playing one of Dysnomia's
## cards (BarDeck.of_snapshot, strongest first: the Judge the strongest). The draw block's hash seeds the bracket and picks
## each bout's stat (RAVEN = Hypobar floors, EAGLE = Epibar floors); the higher floors win, then the exact bars, then the
## other stat; only bars exactly equal in both go to the block hash. One room line carries it (`line`), and anyone can
## replay it (`parse` + `replay`) from the chain: the draw block's hash and each player's bars at that block.
## Nothing is paid, minted or claimed: a bracket is a game played with numbers the chain already holds.

const MARK := "🧸"
const VERSION := 1
const SIZE := 8
const BYE := "bye"
const HOUSE_IDS := ["h0", "h1", "h2", "h3", "h4"]  ## her Court bears, in her BEARS order
const HOW := {"floors": "higher floors", "bars": "the same floors: the exact bars", "other": "level on that stat: the other stat",
	"hash": "every bar equal: the block hash", "bye": "a bye"}


## Her five Court bears as the house: bear i (her order) plays Dysnomia's i-th strongest card. [] when the house deck is
## empty (unread): the house never plays a card it doesn't hold.
static func house_bears(house_deck: Array) -> Array:
	var out: Array = []
	for i in mini(HOUSE_IDS.size(), house_deck.size()):
		var b: Dictionary = AuncientCourt.BEARS[i]
		out.append({"id": HOUSE_IDS[i], "kind": "house", "name": _title(String(b["role"])), "lau": String(b["lau"]),
			"color": String(b["color"]), "card": house_deck[i]})
	return out


## A line's code in words, without a read: the house's codes are her Court's bears ("her Court's Judge Bear"), a
## player's the first 8 hex of the wallet ("0x1a2b3c4d…").
static func who(code: String) -> String:
	var i := HOUSE_IDS.find(code)
	if i >= 0:
		return "the Court's %s" % _title(String(AuncientCourt.BEARS[i]["role"]))
	return "0x%s…" % code


## Players present who hold a card HERE: `present` wallets, `board` TerritoryState rows {wallet, hypobar, epibar} read at
## `block`. {bears: [...], out: [{wallet, why}]}: a wallet with no bars here is out ("one Su here deals you a card").
static func player_bears(present: Array, board: Array, block: int, qing: String, qing_name: String, names: Dictionary = {}) -> Dictionary:
	var rows := {}
	for r in board:
		rows[String(r.get("wallet", "")).to_lower()] = r
	var bears: Array = []
	var out: Array = []
	var seen := {}
	for w0 in present:
		var w := String(w0).to_lower()
		if w == "" or seen.has(w):
			continue
		seen[w] = true
		if block < 0:
			out.append({"wallet": w, "why": "the bars here are not read yet: —"})
			continue
		if bears.any(func(x): return _code(String(x["id"])) == _code(w)):
			out.append({"wallet": w, "why": "shares its first 8 hex with a bear already in: one enters"})
			continue
		if not rows.has(w):
			out.append({"wallet": w, "why": "no bars here: one Su here deals a card"})
			continue
		var r: Dictionary = rows[w]
		var c := BarDeck.card(qing, qing_name, BigInt.coerce(r["hypobar"]), BigInt.coerce(r["epibar"]), block, w)
		bears.append({"id": w, "kind": "player", "name": String(names.get(w, short(w))), "card": c})
	return {"bears": bears, "out": out}


## The field: players first (the first SIZE in the order given), then her house bears to fill the seats left.
static func entrants(players: Array, house: Array) -> Array:
	var out: Array = players.slice(0, SIZE)
	for h in house:
		if out.size() >= SIZE:
			break
		out.append(h)
	return out


## The bracket from `field` (entrants) at the draw block. {ok, why, size, block, hash, seeds, rounds, champion}.
## rounds[r] = [{round, match, a, b, stat, how, winner, fa, fb}], a/b = entrant ids ("bye" for none).
static func draw(field: Array, block: int, block_hash: String) -> Dictionary:
	var h := block_hash.to_lower()
	if field.size() < 2:
		return {"ok": false, "why": "a bracket needs two bears"}
	if not (h.begins_with("0x") and h.length() == 66):
		return {"ok": false, "why": "the draw block's hash: —"}
	var by_id := {}
	for e in field:
		by_id[String(e["id"])] = e
	var seeds: Array = field.map(func(e): return String(e["id"]))
	# Seeded by the codes the room line carries (a wallet's first 8 hex, h0…h4), so a replay seeds the same.
	seeds.sort_custom(func(x, y): return _hex("seed:%s:%s" % [h, _code(x)]) < _hex("seed:%s:%s" % [h, _code(y)]))
	var size := SIZE if seeds.size() > 4 else (4 if seeds.size() > 2 else 2)
	var byes := size - seeds.size()
	var slots: Array = []
	var k := 0
	for p in size / 2:
		if p < byes:
			slots.append([seeds[k], BYE])
			k += 1
		else:
			slots.append([seeds[k], seeds[k + 1]])
			k += 2
	var rounds: Array = []
	var cur := slots
	var r := 0
	while true:
		var ms: Array = []
		for m in cur.size():
			ms.append(bout(by_id, String(cur[m][0]), String(cur[m][1]), r, m, h))
		rounds.append(ms)
		if ms.size() == 1:
			break
		var nxt: Array = []
		for m in range(0, ms.size(), 2):
			nxt.append([ms[m]["winner"], ms[m + 1]["winner"]])
		cur = nxt
		r += 1
	return {"ok": true, "why": "", "size": size, "block": block, "hash": h, "seeds": seeds, "rounds": rounds,
		"champion": String(rounds[-1][0]["winner"])}


## One bout: the stat is the block hash's (RAVEN or EAGLE); the higher floors win, then the exact bars (BarDeck.compare),
## then the other stat; only bars exactly equal in both go to the hash.
static func bout(by_id: Dictionary, a: String, b: String, r: int, m: int, h: String) -> Dictionary:
	var out := {"round": r, "match": m, "a": a, "b": b, "stat": -1, "how": "bye", "winner": a, "fa": -1, "fb": -1}
	if b == BYE or a == BYE:
		out["winner"] = a if b == BYE else b
		return out
	var d := _sha("bout:%s:%d:%d" % [h, r, m])
	var stat := int(d[0]) & 1
	var ca: Dictionary = by_id[a]["card"]
	var cb: Dictionary = by_id[b]["card"]
	out["stat"] = stat
	out["fa"] = int(ca["floors"][stat])
	out["fb"] = int(cb["floors"][stat])
	var c := BarDeck.compare(ca, cb, stat)
	out["how"] = "floors" if out["fa"] != out["fb"] else "bars"
	if c == 0:
		c = BarDeck.compare(ca, cb, 1 - stat)
		out["how"] = "other"
	if c == 0:
		c = 1 if (int(d[1]) & 1) == 0 else -1
		out["how"] = "hash"
	out["winner"] = a if c > 0 else b
	return out


## A bout in plain words for the arena log: "Judge Bear (RAVEN 9) beats 0x18f6…3111 (RAVEN 7): higher floors".
static func bout_text(bt: Dictionary, by_id: Dictionary) -> String:
	if String(bt["how"]) == "bye":
		return "%s goes through on a bye" % _name(by_id, String(bt["winner"]))
	var st := String(BarDeck.STATS[int(bt["stat"])])
	var w := String(bt["winner"])
	var l := String(bt["b"]) if w == String(bt["a"]) else String(bt["a"])
	var fw := int(bt["fa"]) if w == String(bt["a"]) else int(bt["fb"])
	var fl := int(bt["fb"]) if w == String(bt["a"]) else int(bt["fa"])
	return "%s (%s %d) beats %s (%s %d): %s" % [_name(by_id, w), st, fw, _name(by_id, l), st, fl, HOW[String(bt["how"])]]


static func round_name(r: int, rounds: int) -> String:
	var left := rounds - r
	return "FINAL" if left == 1 else ("SEMI-FINALS" if left == 2 else ("QUARTER-FINALS" if left == 3 else "ROUND %d" % (r + 1)))


# --- The room line -------------------------------------------------------------------------------------------------------

## 🧸 bears v1 <draw block, base 36> h@<house snapshot block, base 36> <id>,<id>,… > <champion>: a player's id is the first
## 8 hex of the wallet, the house's h0…h4 (her Court, her order). The seeding is recomputed from the hash; never posted.
static func line(t: Dictionary, field: Array, house_block: int) -> String:
	if not bool(t.get("ok", false)):
		return ""
	var ids: Array = field.map(func(e): return _code(String(e["id"])))
	return "%s bears v%d %s h@%s %s > %s" % [MARK, VERSION, _b36(int(t["block"])), _b36(maxi(house_block, 0)), ",".join(ids),
		_code(String(t["champion"]))]


static var _re: RegEx = null


## A room line back into {block, house_block, ids: [code], champion: code}, or {}.
static func parse(text: String) -> Dictionary:
	if _re == null:
		_re = RegEx.create_from_string("^🧸 bears v1 ([0-9a-z]{1,8}) h@([0-9a-z]{1,8}) ([0-9a-fh,]+) > ([0-9a-fh]+)\\s*$")
	var m := _re.search(text.strip_edges())
	if m == null:
		return {}
	var ids: Array = []
	for c in m.get_string(3).split(","):
		var s := String(c)
		if not (HOUSE_IDS.has(s) or (s.length() == 8 and s.is_valid_hex_number())) or ids.has(s):
			return {}
		ids.append(s)
	var champ := m.get_string(4)
	if ids.size() < 2 or ids.size() > SIZE or not ids.has(champ):
		return {}
	var b := _from_b36(m.get_string(1))
	var hb := _from_b36(m.get_string(2))
	if b <= 0 or hb < 0:
		return {}
	return {"block": b, "house_block": hb, "ids": ids, "champion": champ}


## Replays a parsed line: `cards` {code: BarDeck card} as read at its block (players' bars there; the house from the
## snapshot whose block the line names). {ok, why, t, champion_ok}: why says which read is missing.
static func replay(parsed: Dictionary, block_hash: String, cards: Dictionary) -> Dictionary:
	if parsed.is_empty():
		return {"ok": false, "why": "not a bracket line", "t": {}, "champion_ok": false}
	var field: Array = []
	for c in parsed["ids"]:
		if not cards.has(c):
			return {"ok": false, "why": "%s's card at block %d: —" % [c, int(parsed["block"])], "t": {}, "champion_ok": false}
		field.append({"id": c, "card": cards[c]})
	var t := draw(field, int(parsed["block"]), block_hash)
	if not bool(t["ok"]):
		return {"ok": false, "why": String(t["why"]), "t": t, "champion_ok": false}
	var ok := String(t["champion"]) == String(parsed["champion"])
	return {"ok": true, "why": "" if ok else "the line names %s; the replay crowns %s" % [parsed["champion"], t["champion"]],
		"t": t, "champion_ok": ok}


## The code a line carries for an entrant id: h0…h4 as they are, a wallet's first 8 hex, and a code (a replay's ids)
## as it is, so the original draw and its replay seed alike.
static func _code(id: String) -> String:
	if HOUSE_IDS.has(id) or (id.length() == 8 and id.is_valid_hex_number()):
		return id.to_lower()
	return id.substr(2, 8).to_lower()


static func short(w: String) -> String:
	return "%s…%s" % [w.left(6), w.right(4)] if w.length() > 12 else w


static func _name(by_id: Dictionary, id: String) -> String:
	return String(by_id[id].get("name", short(id))) if by_id.has(id) else short(id)


static func _title(role: String) -> String:
	var out: Array = []
	for w in role.split(" "):
		out.append(String(w).capitalize() if not String(w).is_valid_int() else String(w))
	return " ".join(out)


static func _sha(s: String) -> PackedByteArray:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(s.to_utf8_buffer())
	return hc.finish()


static func _hex(s: String) -> String:
	return _sha(s).hex_encode()


const _B36 := "0123456789abcdefghijklmnopqrstuvwxyz"


static func _b36(n: int) -> String:
	if n <= 0:
		return "0"
	var s := ""
	while n > 0:
		s = _B36[n % 36] + s
		n /= 36
	return s


static func _from_b36(s: String) -> int:
	if s == "" or s.length() > 8:
		return -1
	var n := 0
	for c in s:
		var i := _B36.find(c)
		if i < 0:
			return -1
		n = n * 36 + i
	return n
