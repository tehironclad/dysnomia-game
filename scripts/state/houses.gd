class_name Houses
extends RefCounted
## Houses (WP 33.1, LEARNINGS §187): sides the players make. Pure; HousesRead does the reads.
##
## Ours (the owner, 2026-12-14: "more sides… if other people start claiming", "no caps"): a house is founded and joined by a
## public room line (CHOA.Chat, gas only) in any registry QING, from FROM_BLOCK on:
##   ⚑ house <name>   found the house (the first line naming it founds it), or join it if it stands already
##   ⚑ join <name>    join a house that exists; "raven" / "eagle" choose one of Maria's two moieties on purpose
##   ⚑ leave          back to the side your bars give you
## A wallet's latest line (block, then log index) is its membership. A house STANDS (fights as a side) once it has STANDING
## members; until then its members fight for the side their bars give them. No caps, no founder powers: a name, a colour,
## members. Names: ≤ NAME_MAX UTF-8 bytes, the key is ChatLog.normalize (case, lookalike letters and invisible characters
## folded), so "Rаven" (Cyrillic а) is Raven. Raven and Eagle cannot be founded; a line for them joins them.
## A line whose speaker is not read (SoulBook) is not counted: the read says partial, never a guess.

const TAG := "⚑"
const FROM_BLOCK := 28302600  ## the game began reading house lines at this block (2026-12-14)
const STANDING := 3
const NAME_MAX := 24
const RAVEN := "raven"
const EAGLE := "eagle"
const PREFIX := "h:"  ## a house's side key = PREFIX + its name key
## House colours: a hue from the key's hash, turned away from Raven's platinum-blue (0.60), Eagle's ruby (0.97) and the
## paint's amber and the seat's gold (0.10): within KEEP_OFF of one, it turns on by TURN, again until none is near (≤ 4 passes).
const AVOID := [0.60, 0.97, 0.10]
const KEEP_OFF := 0.08
const TURN := 0.13


## Pure: a line's house op: {op: "house"|"join"|"leave", name (as written), key} or {} (not a house line, or a bad name).
static func parse(text: String) -> Dictionary:
	var t := text.strip_edges()
	if not t.begins_with(TAG):
		return {}
	var rest := t.substr(TAG.length()).strip_edges()
	var sp := rest.find(" ")
	var verb := (rest if sp < 0 else rest.substr(0, sp)).to_lower()
	var arg := "" if sp < 0 else rest.substr(sp + 1)
	if verb == "leave" and arg.strip_edges() == "":
		return {"op": "leave", "name": "", "key": ""}
	if verb != "house" and verb != "join":
		return {}
	var nm := clean(arg)
	if nm == "":
		return {}
	return {"op": verb, "name": nm, "key": key_of(nm)}


## Pure: a name as kept: whitespace collapsed, at most NAME_MAX UTF-8 bytes, "" when empty or too long.
static func clean(name: String) -> String:
	var n := " ".join(name.strip_edges().split(" ", false))
	if n == "" or n.to_utf8_buffer().size() > NAME_MAX or n.begins_with(TAG):
		return ""
	return n


## Pure: the key two names share when they read the same.
static func key_of(name: String) -> String:
	return ChatLog.normalize(name)


## Pure: the line that does it ("⚑ house Night Owls", "⚑ join raven", "⚑ leave").
static func line_for(op: String, name: String = "") -> String:
	return "%s leave" % TAG if op == "leave" else "%s %s %s" % [TAG, op, clean(name)]


## Pure: who is where. lines: [{wallet, block, log_index, text}] (speakers resolved; any order). → {houses: key → {key, name,
## founder, block, members: [wallets]}, member: wallet → key (RAVEN | EAGLE | a house key), lines: n counted}. Order: block,
## then log index. A join to a house nobody founded yet is ignored; a line for Raven/Eagle names the moiety.
static func replay(lines: Array) -> Dictionary:
	var ls := lines.duplicate()
	ls.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["log_index"]) < int(b["log_index"])))
	var houses := {}
	var member := {}
	var n := 0
	for l in ls:
		var p := parse(String(l["text"]))
		if p.is_empty():
			continue
		var w := String(l["wallet"]).to_lower()
		if w == "":
			continue
		n += 1
		match String(p["op"]):
			"leave":
				member.erase(w)
			"house", "join":
				var k := String(p["key"])
				if k == RAVEN or k == EAGLE:
					member[w] = k
				elif houses.has(k):
					member[w] = k
				elif p["op"] == "house":
					houses[k] = {"key": k, "name": String(p["name"]), "founder": w, "block": int(l["block"]), "members": []}
					member[w] = k
	for w in member:
		var k := String(member[w])
		if houses.has(k):
			houses[k]["members"].append(w)
	for k in houses:
		(houses[k]["members"] as Array).sort()
	return {"houses": houses, "member": member, "lines": n}


## Pure: does a house stand (fight as a side)?
static func stands(r: Dictionary, key: String) -> bool:
	return r.get("houses", {}).has(key) and (r["houses"][key]["members"] as Array).size() >= STANDING


## Pure: the side a wallet fights for: its house's side key (PREFIX + key) when the house stands, the moiety it joined on purpose,
## else the side its bars give it (bars_side: "raven" | "eagle" | "" even). Unread bars and no choice → bars_side as given.
static func side_of(r: Dictionary, wallet: String, bars_side: String) -> String:
	var k := String(r.get("member", {}).get(wallet.to_lower(), ""))
	if k == RAVEN or k == EAGLE:
		return k
	if k != "" and stands(r, k):
		return PREFIX + k
	return bars_side


## Pure: the houses as rows, standing first, then by members, then by founding: [{key, name, members, stands, founder, block}].
static func rows(r: Dictionary) -> Array:
	var out: Array = []
	for k in r.get("houses", {}):
		var h: Dictionary = r["houses"][k]
		out.append({"key": k, "name": String(h["name"]), "members": (h["members"] as Array).size(), "stands": stands(r, k),
			"founder": String(h["founder"]), "block": int(h["block"])})
	out.sort_custom(func(a, b): return (a["stands"] and not b["stands"]) or (a["stands"] == b["stands"] and (int(a["members"]) > int(b["members"])
		or (int(a["members"]) == int(b["members"]) and int(a["block"]) < int(b["block"])))))
	return out


## Pure: a house's colour, from its key (the same for everyone).
static func color_of_key(key: String) -> Color:
	return Color.from_hsv(hue_of_key(key), 0.72, 1.0)


## Pure: a house's hue (0…1) from its key's SHA-256 (the site's lib/houses.js does the same).
static func hue_of_key(key: String) -> float:
	var h := float(key.sha256_text().left(8).hex_to_int() % 3600) / 3600.0
	for _pass in 4:  # until no reserved colour is near (a turn can land near another)
		var moved := false
		for a in AVOID:
			var d := absf(h - float(a))
			if minf(d, 1.0 - d) < KEEP_OFF:
				h = fmod(h + TURN, 1.0)
				moved = true
		if not moved:
			break
	return h


## Pure: a wallet's house line in words ("you are in Night Owls (2 of 3 to stand)").
static func you_line(r: Dictionary, wallet: String) -> String:
	var k := String(r.get("member", {}).get(wallet.to_lower(), ""))
	if k == "":
		return "you are in no house: your bars choose your side"
	if k == RAVEN or k == EAGLE:
		return "you chose %s %s" % [Moiety.GLYPH[k], Moiety.TITLE[k]]
	var h: Dictionary = r["houses"][k]
	var n := (h["members"] as Array).size()
	if n >= STANDING:
		return "you fight for the house %s (%d members)" % [h["name"], n]
	return "you are in %s: %d of %d members to stand (until then your bars choose your side)" % [h["name"], n, STANDING]
