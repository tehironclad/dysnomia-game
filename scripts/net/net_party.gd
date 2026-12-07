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
##
##   C_PARTY_LEAVE (client → server) [62] json {}                          "I go alone"
##   S_PARTY       (server → member) [122] json {party: {id, qing, members: [{w, n}]}}   (members [] = no party)
##
## Pure: the server keeps one book (an instance); the client and the tests share the codes and `clean`.

const C_PARTY_LEAVE := 62
const S_PARTY := 122
## Listed in S_WELCOME "features" by a server that forms parties; a client sends C_PARTY_LEAVE only to such a server.
const FEATURES := ["party"]
const SIZES := {C_PARTY_LEAVE: 32}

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
			out.append({"w": w, "n": NetProto.clean_text(NetProto.str_of(m.get("n", "")), 24)})
			if out.size() >= MAX:
				break
	var q := NetProto.clean_wallet(NetProto.str_of(p.get("qing", "")))
	if out.size() < 2 or q == "":
		return {}
	return {"id": NetProto.str_of(p.get("id", "")).left(16), "qing": q, "members": out}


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
	for m in p["members"]:
		ms.append({"w": m, "n": String(p["names"].get(m, ""))})
	var to2: Array = (p["members"] as Array).duplicate()
	if gone != "":
		to2.append(gone)  # the one who left hears they are out
	var body := {"party": {"id": pid, "qing": p["qing"], "members": ms if ms.size() >= 2 else []}}
	return [to2, body]


## Expired "Join me" places are dropped; parties stay (they end when members leave).
func tick(now: float) -> void:
	for w in expect.keys():
		if now > float(expect[w]["until"]):
			expect.erase(w)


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
