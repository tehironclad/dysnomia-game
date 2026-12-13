class_name NetParty
extends RefCounted
## Parties over the game server: her "3-Kid Coop" (docs/DESIGN_SPINE_2026-12-07.md §3.2, "your bears in the room"; WP 13.10,
## LEARNINGS §76; docs/SERVER.md §8f). Up to three signed-in players who arrive in a QING together share a party: the
## server, which sees every join, forms it, so every member is told the same party. The rules are ours:
## - "together" = into the same QING within WINDOW_S of the party's first arrival (a party of one stays open that long);
## - or a "Join me" accepted (InviteBook.JOIN): arriving in the inviter's QING joins the inviter's party while it has room;
## - a party lives in one QING: walking into its places (the arcade, the hall, …: "qing/place" rooms) keeps it; joining
##   another QING, leaving (C_PARTY_LEAVE: "go alone") or going offline leaves it; one member left = no party.
## Guests have no party (a party is between wallets the server has proved). Names are what the players' games claimed;
## clients show the chain's name for each wallet (LauNames), as everywhere.
## Nothing here is a chain fact: a party is company, never a score or a share of anything.
## The muster (WP 14.5, LEARNINGS §81): a member marks one cell of the war table's 17 × 17 board round the party's QING
## (an offset from its centre, |di|, |dj| ≤ MARK_HALF) as the party's target; the server keeps one mark per party and
## tells every member. Coordination only: a mark is a word between friends, never a claim, an owner or a chain fact
## (a cell's only holder is the last Code's receipt). A new mark replaces the old; "clear" drops it; it ends with the party.
## The siege (WP 14.6, `Siege`): members report their turns' tx hashes; the server keeps them with the mark (a new mark or
## a clear starts over) and passes them on. It checks nothing but the shape: every client reads each receipt itself.
##
## The pull (WP 18.6, LEARNINGS §113): each member tells the party which of the town's objects it has looked at here
## and how many of her cels it has found (ids from TownObjects and a count: never which cels, never where they hide).
## A party is drawn to what none of its members has examined: those motes glow brighter (TownSearch).
##
## The errand (WP 20.11, LEARNINGS §130, `Errand`): a party of three shares one errand (the key · the lock · the route);
## each member reports the op names of the steps it has taken. The server keeps them per member, checks only that a step
## is the sender's (Errand.roles) and in order (Errand.may), and passes them on; an undo takes back the sender's own
## last step, never another's (her "undo isolated"). A change of members starts the errand over. A member's word,
## never proven, never stored past the party.
##
##   C_PARTY_LEAVE (client → server) [62] json {}                          "I go alone"
##   C_PARTY_MARK  (client → server) [63] json {di, dj} | {clear: true}    "this cell, friends" (feature "muster")
##   C_PARTY_TURN  (client → server) [64] json {tx}                        "my siege turn's tx" (feature "siege")
##   C_PARTY_FINDS (client → server) [81] json {seen: [object id], cels}   "what I have looked at here" (feature "pull")
##   C_PARTY_ERRAND(client → server) [82] json {op} | {undo: true}         "my errand step" / "take mine back" ("errand")
##   S_PARTY       (server → member) [122] json {party: {id, qing, members: [{w, n, seen?, cels?, ops?}], mark?: {di, dj, by},
##                                                       turns?: [{w, tx}]}}
##                                                                         (members [] = no party)
##
## Pure: the server keeps one book (an instance); the client and the tests share the codes and `clean`.

const C_PARTY_LEAVE := 62
const C_PARTY_MARK := 63
const C_PARTY_TURN := 64
const C_PARTY_FINDS := 81
const C_PARTY_ERRAND := 82
const S_PARTY := 122
## Listed in S_WELCOME "features": "party" = forms parties (C_PARTY_LEAVE), "muster" = keeps a party's mark (C_PARTY_MARK),
## "siege" passes turns on (C_PARTY_TURN), "pull" shares what members have looked at (C_PARTY_FINDS), "errand" keeps a
## party's errand steps (C_PARTY_ERRAND).
const FEATURES := ["party", "muster", "siege", "pull", "errand"]
const SIZES := {C_PARTY_LEAVE: 32, C_PARTY_MARK: 64, C_PARTY_TURN: 128, C_PARTY_FINDS: 384, C_PARTY_ERRAND: 48}
const TURNS_MAX := 12      ## reported turns kept per siege (2 × MAX turns, with room for a few out of turn)
const MARK_HALF := 8       ## the war table's board: 17 × 17 cells round the QING's centre (WorldRules.BOARD_HALF)

const MAX := 3             ## her 3-Kid Coop
const WINDOW_S := 90.0     ## arrivals this close to a party's first count as together
const EXPECT_S := 180.0    ## an accepted "Join me" holds a place in the inviter's party this long

var parties := {}   ## id → {id, qing, members: [wallet], names: {wallet: name}, formed, open_until}
var of := {}        ## wallet → party id
var expect := {}    ## wallet → {with: inviter wallet, until}
var _next := 1


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() >= 1 and msg.size() <= int(SIZES[int(msg[0])])


static func leave_msg() -> PackedByteArray:
	return NetProto.json_msg(C_PARTY_LEAVE, {})


## "This cell, friends": an offset from the party QING's centre; clear = drop the mark.
static func mark_msg(di: int, dj: int, clear: bool = false) -> PackedByteArray:
	return NetProto.json_msg(C_PARTY_MARK, {"clear": true} if clear else {"di": di, "dj": dj})


## "My siege turn": a tx hash.
static func turn_msg(tx: String) -> PackedByteArray:
	return NetProto.json_msg(C_PARTY_TURN, {"tx": tx})


## "What I have looked at here": the town's object ids you have examined, and how many cels you have found.
static func finds_msg(seen: Array, cels: int) -> PackedByteArray:
	var f := finds_of({"seen": seen, "cels": cels})
	return NetProto.json_msg(C_PARTY_FINDS, f if not f.is_empty() else {"seen": [], "cels": 0})


## "My errand step" (an Errand.OPS name), or "take my last one back".
static func errand_msg(op: String, undo: bool = false) -> PackedByteArray:
	return NetProto.json_msg(C_PARTY_ERRAND, {"undo": true} if undo else {"op": op})


## Pure: a finds body → {seen: [known TownObjects ids, sorted, once each], cels: 0…TownFinds.COUNT}; {} when malformed.
static func finds_of(b) -> Dictionary:
	if not (b is Dictionary):
		return {}
	var raw = b.get("seen", [])
	var c = b.get("cels", 0)
	if not (raw is Array) or not (c is int or c is float):
		return {}
	var known := TownObjects.ids()
	var seen: Array = []
	for id in raw:
		var t := NetProto.str_of(id)
		if t in known and not t in seen:
			seen.append(t)
	seen.sort()
	return {"seen": seen, "cels": clampi(int(c), 0, TownFinds.COUNT)}


## Pure (client): what draws the party: the objects here that nobody in it has looked at, from the members who said
## what they have seen (you with `my_seen`, the others as the server passed on). {ids, told: members who said, of: the
## party's size}; ids [] until another member has said (nobody to be drawn with), and with no party.
static func pull(pt: Dictionary, me: String, my_seen: Array, present: Array) -> Dictionary:
	var ms: Array = pt.get("members", [])
	if ms.size() < 2:
		return {"ids": [], "told": 0, "of": 0}
	var seen := {}
	for id in my_seen:
		seen[String(id)] = true
	var told := 1
	for m in ms:
		if String(m["w"]) == me.to_lower() or not (m as Dictionary).has("seen"):
			continue
		told += 1
		for id in m["seen"]:
			seen[String(id)] = true
	if told < 2:
		return {"ids": [], "told": 1, "of": ms.size()}
	return {"ids": present.filter(func(id): return not seen.has(String(id))), "told": told, "of": ms.size()}


## "maria has looked at 6 things here and found 2 cels": the others' finds as the server passed them on.
static func finds_words(pt: Dictionary, me: String) -> Array:
	var out: Array = []
	for m in pt.get("members", []):
		if String(m["w"]) == me.to_lower() or not (m as Dictionary).has("seen"):
			continue
		var n := (m["seen"] as Array).size()
		out.append("%s has looked at %d thing%s here and found %d cel%s" % [_name_of(pt, String(m["w"])), n, "" if n == 1 else "s",
			int(m.get("cels", 0)), "" if int(m.get("cels", 0)) == 1 else "s"])
	return out


## Pure: a tx hash as 0x + 64 hex, lower case; "" when it is not one.
static func tx_of(v) -> String:
	if not (v is String):
		return ""
	var t := String(v).to_lower()
	if t.length() != 66 or not t.begins_with("0x") or not t.substr(2).is_valid_hex_number():
		return ""
	return t


## Pure: a C_PARTY_MARK body → {clear: true} | {di, dj} | {} (malformed or off the board).
static func mark_of(b: Dictionary) -> Dictionary:
	if b.get("clear", false) == true:
		return {"clear": true}
	var di = b.get("di")
	var dj = b.get("dj")
	if not (di is int or di is float) or not (dj is int or dj is float):
		return {}
	if float(di) != floor(float(di)) or float(dj) != floor(float(dj)):
		return {}
	if absi(int(di)) > MARK_HALF or absi(int(dj)) > MARK_HALF:
		return {}
	return {"di": int(di), "dj": int(dj)}


## The QING a room belongs to ("0xq/arcade" → "0xq").
static func qing_of(room: String) -> String:
	return room.get_slice("/", 0).to_lower()


## A received S_PARTY body, cleaned: {id, qing, members: [{w, n}]} with valid wallets only (at most MAX), or {} for none.
static func clean(b: Dictionary) -> Dictionary:
	var p = b.get("party", {})
	if not (p is Dictionary):
		return {}
	var out: Array = []
	var ms = p.get("members", [])
	if ms is Array:
		for m in ms:
			if not (m is Dictionary):
				continue
			var w := NetProto.clean_wallet(NetProto.str_of(m.get("w", "")))
			if w == "" or out.any(func(x): return x["w"] == w):
				continue
			var row := {"w": w, "n": NetProto.clean_text(NetProto.str_of(m.get("n", "")), 24)}
			if m.has("seen"):
				var f := finds_of(m)
				if not f.is_empty():
					row["seen"] = f["seen"]
					row["cels"] = f["cels"]
			if m.has("ops") and m["ops"] is Array:
				var ops: Array = []
				for o in m["ops"]:
					if o is String and String(o) in Errand.OPS and not String(o) in ops:
						ops.append(String(o))
				row["ops"] = ops  # op names only: a member's word (Errand)
			out.append(row)
			if out.size() >= MAX:
				break
	var q := NetProto.clean_wallet(NetProto.str_of(p.get("qing", "")))
	if out.size() < 2 or q == "":
		return {}
	var res := {"id": NetProto.str_of(p.get("id", "")).left(16), "qing": q, "members": out}
	var mk = p.get("mark", null)
	if mk is Dictionary:
		var m := mark_of(mk)
		var by := NetProto.clean_wallet(NetProto.str_of(mk.get("by", "")))
		if m.has("di") and out.any(func(x): return x["w"] == by):
			res["mark"] = {"di": m["di"], "dj": m["dj"], "by": by}  # only a member's mark, on the board
	var ts = p.get("turns", [])
	if res.has("mark") and ts is Array:
		var keep: Array = []
		for t in ts:
			if not (t is Dictionary):
				continue
			var tw := NetProto.clean_wallet(NetProto.str_of(t.get("w", "")))
			var tx := tx_of(t.get("tx"))
			if tx != "" and out.any(func(x): return x["w"] == tw) and not keep.any(func(k): return k["tx"] == tx):
				keep.append({"w": tw, "tx": tx})
			if keep.size() >= TURNS_MAX:
				break
		res["turns"] = keep  # hashes only: each is proven (or not) by its receipt on the client (Siege.prove)
	return res


# --- The book (server) -------------------------------------------------------------------------------------------------

## An accepted "Join me": `wallet` will travel to `inviter`.
func expect_join(wallet: String, inviter: String, now: float) -> void:
	expect[wallet.to_lower()] = {"with": inviter.to_lower(), "until": now + EXPECT_S}


## `wallet` (signed in) joined `room`. Returns the ids of the parties that changed (to tell their members; a dissolved
## party's id is returned too, with its last members in `last_members`).
func join(wallet: String, name: String, room: String, now: float) -> Array:
	var w := wallet.to_lower()
	var q := qing_of(room)
	if w == "" or q == "":
		return []
	var cur: String = of.get(w, "")
	if cur != "" and parties.has(cur) and String(parties[cur]["qing"]) == q:
		parties[cur]["names"][w] = name
		return []  # into a place of the same QING: the same visit, the same party
	var changed := leave(w, now)
	var target := ""
	var ex: Dictionary = expect.get(w, {})
	expect.erase(w)
	if not ex.is_empty() and now <= float(ex["until"]):
		var pid: String = of.get(String(ex["with"]), "")
		if pid != "" and parties.has(pid) and String(parties[pid]["qing"]) == q and (parties[pid]["members"] as Array).size() < MAX:
			target = pid
	if target == "":
		var best := ""
		for pid in parties:
			var p: Dictionary = parties[pid]
			if String(p["qing"]) != q or (p["members"] as Array).size() >= MAX or now > float(p["open_until"]):
				continue
			if best == "" or float(p["formed"]) < float(parties[best]["formed"]):
				best = pid
		target = best
	if target == "":
		target = "p%d" % _next
		_next += 1
		parties[target] = {"id": target, "qing": q, "members": [], "names": {}, "formed": now, "open_until": now + WINDOW_S}
	(parties[target]["members"] as Array).append(w)
	parties[target]["names"][w] = name
	parties[target].erase("ops")  # new members, new roles: the errand starts over (Errand)
	of[w] = target
	if not changed.has(target):
		changed.append(target)
	return changed


## `wallet` left its party (went alone, offline, or to another QING). Returns [the party's id] or [].
var last_members := {}  ## id → members, for a party that just dissolved (its last member is told "no party")


func leave(wallet: String, _now: float) -> Array:
	var w := wallet.to_lower()
	var pid: String = of.get(w, "")
	of.erase(w)
	if pid == "" or not parties.has(pid):
		return []
	var p: Dictionary = parties[pid]
	(p["members"] as Array).erase(w)
	(p["names"] as Dictionary).erase(w)
	(p.get("finds", {}) as Dictionary).erase(w)
	p.erase("ops")  # the errand starts over with the members left
	if (p["members"] as Array).size() <= 1:
		last_members[pid] = (p["members"] as Array).duplicate()
		for m in p["members"]:
			of.erase(m)
		parties.erase(pid)
	return [pid]


## Who to tell about party `pid` and what: [[wallets], body]. A dissolved party tells its last member and `gone` "none".
func notice(pid: String, gone: String = "") -> Array:
	if not parties.has(pid):
		var last: Array = last_members.get(pid, [])
		last_members.erase(pid)
		var to: Array = last.duplicate()
		if gone != "":
			to.append(gone)
		return [to, {"party": {"id": pid, "qing": "", "members": []}}]
	var p: Dictionary = parties[pid]
	var ms: Array = []
	var fs: Dictionary = p.get("finds", {})
	var es: Dictionary = p.get("ops", {})
	for m in p["members"]:
		var row := {"w": m, "n": String(p["names"].get(m, ""))}
		if fs.has(m):
			row["seen"] = (fs[m]["seen"] as Array).duplicate()
			row["cels"] = int(fs[m]["cels"])
		if es.has(m):
			row["ops"] = (es[m] as Array).duplicate()
		ms.append(row)
	var to2: Array = (p["members"] as Array).duplicate()
	if gone != "":
		to2.append(gone)  # the one who left hears they are out
	var body := {"party": {"id": pid, "qing": p["qing"], "members": ms if ms.size() >= 2 else []}}
	if p.has("mark") and ms.size() >= 2:
		body["party"]["mark"] = {"di": p["mark"]["di"], "dj": p["mark"]["dj"], "by": p["mark"]["by"]}
		if p.has("turns"):
			body["party"]["turns"] = (p["turns"] as Array).duplicate(true)
	return [to2, body]


## Expired "Join me" places are dropped; parties stay (they end when members leave).
func tick(now: float) -> void:
	for w in expect.keys():
		if now > float(expect[w]["until"]):
			expect.erase(w)


## `wallet` marks a cell for its party, or clears the mark. Returns [the party's id] when it changed, else [] (not in a
## party, off the board, or the same mark again).
func mark(wallet: String, m: Dictionary, now: float) -> Array:
	var w := wallet.to_lower()
	var pid: String = of.get(w, "")
	if pid == "" or not parties.has(pid) or m.is_empty():
		return []
	var p: Dictionary = parties[pid]
	if (p["members"] as Array).size() < 2:
		return []  # a party of one (still open for arrivals) is no party: nobody to tell
	if m.get("clear", false) == true:
		if not p.has("mark"):
			return []
		p.erase("mark")
		p.erase("turns")
		return [pid]
	var old: Dictionary = p.get("mark", {})
	if not old.is_empty() and int(old["di"]) == int(m["di"]) and int(old["dj"]) == int(m["dj"]):
		return []
	p["mark"] = {"di": int(m["di"]), "dj": int(m["dj"]), "by": w, "at": now}
	p.erase("turns")  # a new target: a new siege
	return [pid]


## `wallet` says what it has looked at here. [pid] when it changed (to tell the members), else []. Kept per member while
## they are in the party, gone when they leave it; never stored past it.
func finds(wallet: String, f: Dictionary, _now: float) -> Array:
	var w := wallet.to_lower()
	var pid: String = of.get(w, "")
	if pid == "" or not parties.has(pid) or f.is_empty():
		return []
	var p: Dictionary = parties[pid]
	if not p.has("finds"):
		p["finds"] = {}
	if (p["finds"] as Dictionary).get(w, {}) == f:
		return []
	p["finds"][w] = f
	return [pid] if (p["members"] as Array).size() >= 2 else []


## `wallet` takes an errand step (body {op}) or takes its own last one back ({undo: true}). [pid] when it changed, else []
## (no party of three, not the sender's step, out of order, or nothing to undo). Kept per member while the party lasts.
func errand(wallet: String, body: Dictionary, _now: float) -> Array:
	var w := wallet.to_lower()
	var pid: String = of.get(w, "")
	if pid == "" or not parties.has(pid) or body.is_empty():
		return []
	var p: Dictionary = parties[pid]
	var r := Errand.roles(String(p["qing"]), pid, p["members"])
	if r.is_empty():
		return []
	if not p.has("ops"):
		p["ops"] = {}
	var mine: Array = (p["ops"] as Dictionary).get(w, [])
	if body.get("undo", false) == true:
		if mine.is_empty():
			return []
		p["ops"][w] = Errand.undo(mine)  # her "undo isolated": only the sender's own last step
		return [pid]
	var op := String(body.get("op", ""))
	if Errand.may(r, w, op, p["ops"]) != "":
		return []
	mine.append(op)
	p["ops"][w] = mine
	return [pid]


## `wallet` reports a siege turn's tx (only with a mark: the siege is at the mark). [pid] when kept, else [].
func turn(wallet: String, tx: String, _now: float) -> Array:
	var w := wallet.to_lower()
	var pid: String = of.get(w, "")
	var t := tx_of(tx)
	if pid == "" or not parties.has(pid) or t == "":
		return []
	var p: Dictionary = parties[pid]
	if (p["members"] as Array).size() < 2 or not p.has("mark"):
		return []
	var ts: Array = p.get("turns", [])
	if ts.any(func(x): return x["tx"] == t) or ts.size() >= TURNS_MAX:
		return []
	ts.append({"w": w, "tx": t})
	p["turns"] = ts
	return [pid]


# --- Words (client) -----------------------------------------------------------------------------------------------------

## The dock's party row: "🐻 PARTY · maria · s⊕vereign" (the others, names as written); "" = no party.
static func row(pt: Dictionary, me: String) -> String:
	var others := _others(pt, me)
	return "" if others.is_empty() else "🐻 PARTY · %s" % " · ".join(others)  # the why is the row's tooltip


## The room line for a change from `before` to `after` (both {} or cleaned parties): "" when nothing to say.
static func change_text(before: Dictionary, after: Dictionary, me: String) -> String:
	var b := _others_w(before, me)
	var a := _others_w(after, me)
	if a.is_empty() and b.is_empty():
		return ""
	if a.is_empty():
		return "your party ended: you go on alone"
	var names := {}
	for m in after.get("members", []):
		names[String(m["w"])] = String(m["n"])
	var came: Array = a.keys().filter(func(w): return not b.has(w)).map(func(w): return names[w])
	var went: Array = b.keys().filter(func(w): return not a.has(w)).map(func(w): return String(b[w]))
	var parts: Array = []
	if not came.is_empty():
		parts.append("%s arrived with you" % " and ".join(came))
	if not went.is_empty():
		parts.append("%s went on alone" % " and ".join(went))
	if parts.is_empty():
		return ""
	return "%s · a party of %d" % [", ".join(parts), (after["members"] as Array).size()]


## The room line for a change of the party's mark ("" when it did not change): who marked which cell, or cleared it.
## Always says what a mark is: a target between friends, not a claim.
static func mark_text(before: Dictionary, after: Dictionary, me: String) -> String:
	var b: Dictionary = before.get("mark", {}) if String(before.get("id", "")) == String(after.get("id", "")) else {}
	var a: Dictionary = after.get("mark", {})
	if after.is_empty() or (a.is_empty() and b.is_empty()):
		return ""
	if not a.is_empty() and not b.is_empty() and a["di"] == b["di"] and a["dj"] == b["dj"] and a["by"] == b["by"]:
		return ""
	if a.is_empty():
		return "the party's mark is cleared"
	var who := "you" if String(a["by"]) == me.to_lower() else _name_of(after, String(a["by"]))
	return "%s marked cell %s for the party · a target, not a claim (the war table)" % [who, cell_words(int(a["di"]), int(a["dj"]))]


## "(+1, −2)" from the centre; "the centre" for (0, 0).
static func cell_words(di: int, dj: int) -> String:
	if di == 0 and dj == 0:
		return "the centre"
	var f := func(v: int) -> String: return ("+%d" % v) if v > 0 else ("−%d" % -v if v < 0 else "0")
	return "(%s, %s)" % [f.call(di), f.call(dj)]


static func _name_of(pt: Dictionary, w: String) -> String:
	for m in pt.get("members", []):
		if String(m["w"]) == w:
			return String(m["n"]) if String(m["n"]) != "" else NetProto.short_wallet(w)
	return NetProto.short_wallet(w)


static func _others(pt: Dictionary, me: String) -> Array:
	var out: Array = []
	for m in pt.get("members", []):
		if String(m["w"]) != me.to_lower():
			out.append(String(m["n"]) if String(m["n"]) != "" else NetProto.short_wallet(String(m["w"])))
	return out


static func _others_w(pt: Dictionary, me: String) -> Dictionary:
	var out := {}
	for m in pt.get("members", []):
		if String(m["w"]) != me.to_lower():
			out[String(m["w"])] = String(m["n"]) if String(m["n"]) != "" else NetProto.short_wallet(String(m["w"]))
	return out
