class_name HouseHalls
extends RefCounted
## House halls (WP 37.1, LEARNINGS §191): where a house lives. A member of a STANDING house (Houses.stands: three or more) who
## raises a tower in a town (bars there: the town's board) hangs the house's arms on it; the town where a house has the most
## members with towers, at least MIN, is its HALL: its banners flank the Room's door and the hall's name stands over it.
## A tie at the top: no hall (shared towns are contested ground, as the war's towns are). Houses are room lines and towers are
## bars, both the chain's: the same for every viewer. Unread houses or an unread board: nothing hung, never a guess. Ours.

const MIN := 2


## Pure: the members of standing houses among `wallets` (a town's board): wallet → side key (Houses.PREFIX + key).
static func tower_houses(r: Dictionary, wallets: Array) -> Dictionary:
	var out := {}
	var member: Dictionary = r.get("member", {})
	for w in wallets:
		var lw := String(w).to_lower()
		var k := String(member.get(lw, ""))
		if k != "" and k != Houses.RAVEN and k != Houses.EAGLE and Houses.stands(r, k):
			out[lw] = Houses.PREFIX + k
	return out


## Pure: the hall a town's board makes: {} or {key, side, name, members: [wallets here, as the board orders them], count,
## of (the house's members)}.
static func hall_of(r: Dictionary, wallets: Array) -> Dictionary:
	var by := {}
	var order: Array = []
	var th := tower_houses(r, wallets)
	for w in wallets:
		var lw := String(w).to_lower()
		if not th.has(lw):
			continue
		var s := String(th[lw])
		if not by.has(s):
			by[s] = []
			order.append(s)
		by[s].append(lw)
	var best := ""
	var top := 0
	var tie := false
	for s in order:
		var n := (by[s] as Array).size()
		if n > top:
			best = s
			top = n
			tie = false
		elif n == top:
			tie = true
	if best == "" or tie or top < MIN:
		return {}
	var key := best.substr(Houses.PREFIX.length())
	var h: Dictionary = r["houses"][key]
	return {"key": key, "side": best, "name": String(h["name"]), "members": by[best], "count": top, "of": (h["members"] as Array).size()}


## Pure: the hall's sign over the Room's door: [title, sub].
static func sign(h: Dictionary) -> Array:
	if h.is_empty():
		return ["", ""]
	return ["HALL OF %s" % String(h["name"]).to_upper(), "%d of its %d members raise towers here" % [int(h["count"]), int(h["of"])]]


## Pure: every house's halls over the moon. towns_of: wallet → {qing: true} (the towns where it has bars; HallsRead); a member
## whose towns are unread is left out. → [{qing, key, side, name, count, of}], most members first, then by address.
static func halls(r: Dictionary, towns_of: Dictionary) -> Array:
	var boards := {}
	for w in towns_of:
		for q in towns_of[w]:
			if not boards.has(q):
				boards[q] = []
			boards[q].append(String(w).to_lower())
	var out: Array = []
	for q in boards:
		(boards[q] as Array).sort()
		var h := hall_of(r, boards[q])
		if not h.is_empty():
			h["qing"] = String(q).to_lower()
			out.append(h)
	out.sort_custom(func(a, b): return int(a["count"]) > int(b["count"]) or (int(a["count"]) == int(b["count"]) and String(a["qing"]) < String(b["qing"])))
	return out


## Pure: a house's halls, as words for its row ("halls: Zürich QING (3)"); "" none.
static func line_for(key: String, all_halls: Array, name_of: Callable) -> String:
	var bits: Array = []
	for h in all_halls:
		if String(h["key"]) == key:
			bits.append("%s (%d)" % [String(name_of.call(String(h["qing"]))), int(h["count"])])
	return ("hall%s: %s" % ["" if bits.size() == 1 else "s", ", ".join(bits)]) if not bits.is_empty() else ""
