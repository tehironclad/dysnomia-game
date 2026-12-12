class_name LivelyPick
extends RefCounted
## Where "Explore" lands (2026-11-30): somewhere alive. First the known QING with
## the most players online now, from the game server's own counts (S_INFO
## `rooms`: [{room, players}], a room being a QING address or "<qing>/<place>";
## both count toward the QING); else a town close to rising (WP 21.7: the fewest Su
## to its next tier, TownRise.closest; somewhere a Su does something you can see);
## else the QING that spoke last on chain (The Wire, WP 20.2: its rows, newest
## first); else a developed one (tier ≥ 2 in the development snapshot); else any.
## Pure: the server's counts come in, a pick goes out; no counts = no "online" claim.


## Players per QING address from the server's room counts, only for addresses in `known`
## (address → true). Unknown rooms are ignored.
static func counts(rooms: Array, known: Dictionary) -> Dictionary:
	var out := {}
	for r in rooms:
		if not (r is Dictionary):
			continue
		var key := String(r.get("room", "")).to_lower()
		var qing := key.split("/", true, 1)[0]
		var n := int(r.get("players", 0))
		if qing == "" or n <= 0 or not known.has(qing):
			continue
		out[qing] = int(out.get(qing, 0)) + n
	return out


## {address, name, why, players}: the busiest known QING, else a developed one (a row of
## `dev_rows`, each with "i" into `all` and a tier), else any of `all`; {} if `all` is empty.
## `rng_pick` breaks ties and picks among the fallbacks (the caller's random number).
static func pick(rooms: Array, all: Array, dev_rows: Array, rng_pick: int, talk_rows: Array = [], rising: Array = []) -> Dictionary:
	if all.is_empty():
		return {}
	var known := {}
	for i in all.size():
		known[String(all[i].get("address", "")).to_lower()] = i
	var c := counts(rooms, known)
	var best := ""
	var best_n := 0
	for a in c:
		var n := int(c[a])
		if n > best_n or (n == best_n and best != "" and a < best):
			best = a
			best_n = n
	if best != "":
		var q: Dictionary = all[int(known[best])]
		return {"address": best, "name": String(q.get("name", best)), "players": best_n,
			"why": "%d player%s online now" % [best_n, "" if best_n == 1 else "s"]}
	for c2 in rising:  # TownRise.closest: fewest Su first; only registry QINGs
		var a2 := String(c2.get("address", "")).to_lower()
		if known.has(a2):
			var q2: Dictionary = all[int(known[a2])]
			var r2: Dictionary = c2["rise"]
			return {"address": a2, "name": String(q2.get("name", a2)), "players": 0, "rising": true,
				"why": "rises to %s in %s" % [TownRise.a_tier(int(r2["next"])), TownRise.su_words(int(r2["su"]))]}
	for t in talk_rows:  # The Wire: newest first; only registry QINGs
		var a := String(t.get("qing", "")).to_lower()
		if known.has(a):
			var q: Dictionary = all[int(known[a])]
			return {"address": a, "name": String(q.get("name", a)), "players": 0, "talk": true,
				"why": "the last room line on chain (block %d)" % int(t.get("last_block", -1))}
	if not dev_rows.is_empty():
		var r: Dictionary = dev_rows[absi(rng_pick) % dev_rows.size()]
		var q: Dictionary = all[int(r["i"])]
		return {"address": String(q.get("address", "")).to_lower(), "name": String(q.get("name", "")), "players": 0,
			"why": "developed · %s" % FieldIndex.tier_text(r)}
	var q: Dictionary = all[absi(rng_pick) % all.size()]
	return {"address": String(q.get("address", "")).to_lower(), "name": String(q.get("name", "")), "players": 0, "why": "a QING at random"}
