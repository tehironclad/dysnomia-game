class_name Journey
extends RefCounted
## The journey (docs/DESIGN_SPINE_2026-12-07.md §3.3, her WAGONBED / Oregon Trail form; WP 13.3, LEARNINGS §73). Pure: no
## reads, no scene, no files.
##
## A journey is a route of 3–6 QINGs you choose. Each stop is stamped by a Su you sign there (chain: the receipt's tx, block
## and block hash are the stamp); a stop is stamped in order and only after the journey was planned. The road after each
## stamped stop has a trail event decided by that stamp's block hash (ours: a game event, never a chain event, labelled with
## its block, the way the weather is decided): clear, a dust storm, a broken axle, a meteor shower, a methane frost or a
## stranger on the road. You face it with one card from your deck (BarDeck: your bars at a QING as RAVEN/EAGLE floors), each
## card once a journey; it passes when the card's floors reach the event's mark. An event still open when the next stop is
## stamped was missed. The end of the trail is the last stop's stamp, and a Beat there after it (chain) when the wagon rolls.
## The trail log is one room line, `🛞 trail …` (line()), which anyone can replay: the stops' blocks give the block hashes,
## and the hashes give the events (replay()).
##
## Journey: {v, wallet, planned_block, stops: [{qing, name}], stamps: [{tx, block, hash}], faced: {"k": {card, name, stat,
## floor, pass}}, beat: {block} | {}, abandoned: bool, practice: bool}. Every number in it came from a receipt or a card.
##
## A PRACTICE journey (spine §6: "practice journeys, no wallet, nothing signed, must exist"; WP 13.11, LEARNINGS §77) is
## the same road for free: each stop is stamped by ARRIVING there (`arrive`: the head block read on arrival, its number and
## hash; no tx), the trail events come from those hashes the same way, and you face them with a hand the house deals you:
## PRACTICE_HAND of Dysnomia's cards (BarDeck.of_snapshot, the territories' totals), picked by the first stamp's hash
## (`practice_hand`). No Beat, no room line, never on the report card: nothing in it is yours on chain.

const MARK := "🛞"
const MIN_STOPS := 3
const MAX_STOPS := 6
const VERSION := 1

## The trail's events (ours). stat: 0 RAVEN (Hypobar floors), 1 EAGLE (Epibar floors), 2 either (the better of the two).
## weight: out of 10 (clear 3 in 10).
const EVENTS := [
	{"kind": "clear", "title": "a clear road", "stat": -1, "weight": 3,
		"words": "Nothing on the road. The wagon rolls on."},
	{"kind": "dust", "title": "a dust storm", "stat": 0, "weight": 2,
		"words": "Dust rolls over the road. Dig in with RAVEN: the floors you built together hold the wagon down."},
	{"kind": "axle", "title": "a broken axle", "stat": 0, "weight": 1,
		"words": "An axle cracks on a crater lip. RAVEN: the town's floors lend you the timber."},
	{"kind": "meteors", "title": "a meteor shower", "stat": 1, "weight": 2,
		"words": "Stones fall across the trail. EAGLE: your own floors see them coming."},
	{"kind": "frost", "title": "a methane frost", "stat": 1, "weight": 1,
		"words": "The road glazes over. EAGLE: your own fire keeps the wheels turning."},
	{"kind": "stranger", "title": "a stranger on the road", "stat": 2, "weight": 1,
		"words": "Someone waits by the road with a question. Either bar answers: the better of your card's two."},
]
const MARK_MIN := 2   ## an event's mark, in floors: MARK_MIN … MARK_MIN + MARK_SPAN - 1
const MARK_SPAN := 9
const PRACTICE_HAND := 6  ## the house's cards dealt for a practice journey


# --- Planning -------------------------------------------------------------------------------------------------------------

## A new journey over `stops` ([{qing, name}] or addresses), planned at `planned_block` (the head when planned; stamps must
## come after it). {} when the route is not 3–6 distinct QINGs.
static func plan(wallet: String, stops: Array, planned_block: int, practice: bool = false) -> Dictionary:
	var out: Array = []
	var seen := {}
	for s in stops:
		var q := (String(s["qing"]) if s is Dictionary else String(s)).to_lower()
		if not _is_address(q) or seen.has(q):
			return {}
		seen[q] = true
		out.append({"qing": q, "name": String(s.get("name", "")) if s is Dictionary else ""})
	if out.size() < MIN_STOPS or out.size() > MAX_STOPS:
		return {}
	return {"v": VERSION, "wallet": wallet.to_lower(), "planned_block": planned_block, "stops": out, "stamps": [],
		"faced": {}, "beat": {}, "abandoned": false, "practice": practice}


static func is_practice(j: Dictionary) -> bool:
	return bool(j.get("practice", false))


static func why_not(stops: Array) -> String:
	if stops.size() < MIN_STOPS:
		return "a journey has %d to %d stops: %d chosen" % [MIN_STOPS, MAX_STOPS, stops.size()]
	if stops.size() > MAX_STOPS:
		return "a journey has at most %d stops" % MAX_STOPS
	return ""


# --- Stamps (Su receipts) -------------------------------------------------------------------------------------------------

## The index of the next stop to stamp; stops.size() once all are stamped.
static func next_index(j: Dictionary) -> int:
	return (j.get("stamps", []) as Array).size()


static func next_stop(j: Dictionary) -> Dictionary:
	var i := next_index(j)
	var stops: Array = j.get("stops", [])
	return stops[i] if i < stops.size() else {}


static func done(j: Dictionary) -> bool:
	return not j.is_empty() and next_index(j) >= (j["stops"] as Array).size()


## Stamps the next stop with a Su's receipt. {ok, why, journey}: only the next stop, only at its QING, only after the journey
## was planned and after the previous stamp, and a tx once.
static func stamp(j: Dictionary, qing: String, tx: String, block: int, block_hash: String) -> Dictionary:
	if j.is_empty() or bool(j.get("abandoned", false)):
		return {"ok": false, "why": "no journey"}
	if is_practice(j):
		return {"ok": false, "why": "a practice journey is stamped by arriving, not by a Su"}
	if done(j):
		return {"ok": false, "why": "the trail is finished"}
	var nxt := next_stop(j)
	if String(nxt["qing"]) != qing.to_lower():
		return {"ok": false, "why": "the next stop is %s" % _name(nxt)}
	if block <= int(j.get("planned_block", -1)):
		return {"ok": false, "why": "that Su came before the journey was planned"}
	var stamps: Array = j["stamps"]
	if not stamps.is_empty() and block <= int(stamps[-1]["block"]):
		return {"ok": false, "why": "that Su came before the last stamp"}
	if not _is_hash(tx) or not _is_hash(block_hash):
		return {"ok": false, "why": "the receipt has no tx or block hash: —"}
	for s in stamps:
		if String(s["tx"]) == tx.to_lower():
			return {"ok": false, "why": "that tx already stamped a stop"}
	var out := j.duplicate(true)
	(out["stamps"] as Array).append({"tx": tx.to_lower(), "block": block, "hash": block_hash.to_lower()})
	return {"ok": true, "why": "", "journey": out}


## Practice: arriving at `qing` (the head block read on arrival: its number and hash) stamps the next stop when it is that
## stop. Not before the journey was planned (the first stop may be stamped in the planning block: you stand there), and after
## the last stamp. {ok, why, journey}.
static func arrive(j: Dictionary, qing: String, block: int, block_hash: String) -> Dictionary:
	if j.is_empty() or bool(j.get("abandoned", false)):
		return {"ok": false, "why": "no journey"}
	if not is_practice(j):
		return {"ok": false, "why": "this journey is stamped by a Su at each stop"}
	if done(j):
		return {"ok": false, "why": "the trail is finished"}
	var nxt := next_stop(j)
	if String(nxt["qing"]) != qing.to_lower():
		return {"ok": false, "why": "the next stop is %s" % _name(nxt)}
	if block < int(j.get("planned_block", -1)):
		return {"ok": false, "why": "that block came before the journey was planned"}
	var stamps: Array = j["stamps"]
	if not stamps.is_empty() and block <= int(stamps[-1]["block"]):
		return {"ok": false, "why": "wait for a new block"}
	if not _is_hash(block_hash):
		return {"ok": false, "why": "the block has no hash: —"}
	var out := j.duplicate(true)
	(out["stamps"] as Array).append({"tx": "", "block": block, "hash": block_hash.to_lower(), "arrived": true})
	return {"ok": true, "why": "", "journey": out}


## Practice: the house's hand for this journey, PRACTICE_HAND cards of `house` (BarDeck.of_snapshot) picked by the first
## stamp's hash (SHA-256("hand:<hash>:<i>"), distinct), in the deck's order; [] before the first stamp or for a real journey.
static func practice_hand(j: Dictionary, house: Array) -> Array:
	var stamps: Array = j.get("stamps", [])
	if not is_practice(j) or stamps.is_empty() or house.is_empty():
		return []
	var picked := {}
	var i := 0
	while picked.size() < mini(PRACTICE_HAND, house.size()) and i < 64:
		var d := _sha("hand:%s:%d" % [String(stamps[0]["hash"]), i])
		picked[(d[0] * 256 + d[1]) % house.size()] = true
		i += 1
	var idx: Array = picked.keys()
	idx.sort()
	return idx.map(func(n): return house[n])


## A Beat confirmed at `qing` in `block`: the end of the trail when every stop is stamped and it is at the last stop, after
## its stamp. Returns the journey with the Beat, or {} if it does not end the trail.
static func beat(j: Dictionary, qing: String, block: int) -> Dictionary:
	if is_practice(j) or not done(j) or not (j.get("beat", {}) as Dictionary).is_empty():
		return {}
	var last: Dictionary = j["stops"][-1]
	if String(last["qing"]) != qing.to_lower() or block <= int(j["stamps"][-1]["block"]):
		return {}
	var out := j.duplicate(true)
	out["beat"] = {"block": block}
	return out


# --- Trail events (block hashes) ------------------------------------------------------------------------------------------

## The event on the road after stop k (0 … stops − 2), decided by stop k's stamp: SHA-256("trail:<block hash>:<k>").
## {} when stop k is not stamped yet or is the last stop.
static func event(j: Dictionary, k: int) -> Dictionary:
	var stamps: Array = j.get("stamps", [])
	if k < 0 or k >= stamps.size() or k >= (j["stops"] as Array).size() - 1:
		return {}
	return event_for(String(stamps[k]["hash"]), k, int(stamps[k]["block"]))


## Pure: the event a block hash decides for leg k.
static func event_for(block_hash: String, k: int, block: int) -> Dictionary:
	var d := _sha("trail:%s:%d" % [block_hash.to_lower(), k])
	var roll := d[0] % 10
	var e: Dictionary = EVENTS[0]
	var acc := 0
	for x in EVENTS:
		acc += int(x["weight"])
		if roll < acc:
			e = x
			break
	var out := e.duplicate()
	out["leg"] = k
	out["block"] = block
	out["target"] = 0 if String(e["kind"]) == "clear" else MARK_MIN + d[1] % MARK_SPAN
	return out


## What a card brings to an event: the floors of its stat (the better of the two for "either").
static func card_floor(card: Dictionary, stat: int) -> int:
	var f: Array = card.get("floors", [0, 0])
	if stat == 2:
		return maxi(int(f[0]), int(f[1]))
	return int(f[clampi(stat, 0, 1)])


## The state of leg k: "pending" (stop k not stamped), "clear", "open", "passed", "failed", "missed", "none" (last stop).
static func leg_state(j: Dictionary, k: int) -> String:
	if k >= (j.get("stops", []) as Array).size() - 1:
		return "none"
	var e := event(j, k)
	if e.is_empty():
		return "pending"
	if String(e["kind"]) == "clear":
		return "clear"
	var f: Dictionary = (j.get("faced", {}) as Dictionary).get(str(k), {})
	if not f.is_empty():
		return "passed" if bool(f["pass"]) else "failed"
	return "missed" if next_index(j) > k + 1 else "open"


## The cards already played on this journey (their QINGs).
static func used_cards(j: Dictionary) -> Dictionary:
	var out := {}
	for k in j.get("faced", {}):
		out[String(j["faced"][k]["card"])] = true
	return out


## Faces leg k's open event with `card` (a BarDeck card of yours). {ok, why, journey, pass}.
static func face(j: Dictionary, k: int, card: Dictionary) -> Dictionary:
	var st := leg_state(j, k)
	if st != "open":
		return {"ok": false, "why": {"pending": "the road is not reached yet", "clear": "the road is clear",
			"missed": "the next stop is already stamped: this one was missed", "none": "the last stop has no road after it"}.get(st,
			"already faced"), "pass": false}
	if not _playable(j, card):
		return {"ok": false, "why": "only a card from your own deck" if not is_practice(j) else "only a card of the house's hand",
			"pass": false}
	var q := String(card.get("qing", "")).to_lower()
	if used_cards(j).has(q):
		return {"ok": false, "why": "that card is already played on this journey", "pass": false}
	var e := event(j, k)
	var fl := card_floor(card, int(e["stat"]))
	var ok := fl >= int(e["target"])
	var out := j.duplicate(true)
	out["faced"][str(k)] = {"card": q, "name": String(card.get("name", "")), "stat": int(e["stat"]), "floor": fl, "pass": ok}
	return {"ok": true, "why": "", "journey": out, "pass": ok}


## The best card left for leg k's event (highest floor of its stat; ties: the deck's order), or {}.
static func best_card(j: Dictionary, k: int, deck: Array) -> Dictionary:
	var e := event(j, k)
	if e.is_empty() or int(e["stat"]) < 0:
		return {}
	var used := used_cards(j)
	var best := {}
	var top := -1
	for c in deck:
		if not _playable(j, c) or used.has(String(c["qing"]).to_lower()):
			continue
		var f := card_floor(c, int(e["stat"]))
		if f > top:
			top = f
			best = c
	return best


## Your own cards on a journey; the house's on a practice one.
static func _playable(j: Dictionary, card: Dictionary) -> bool:
	return String(card.get("owner", "")) == (BarDeck.HOUSE if is_practice(j) else BarDeck.YOU)


## {stops, stamped, faced, passed, missed, clear, beat}: the trail's tally.
static func tally(j: Dictionary) -> Dictionary:
	var t := {"stops": (j.get("stops", []) as Array).size(), "stamped": next_index(j), "faced": 0, "passed": 0, "missed": 0,
		"clear": 0, "beat": not (j.get("beat", {}) as Dictionary).is_empty()}
	for k in maxi(0, t["stops"] - 1):
		match leg_state(j, k):
			"passed":
				t["faced"] += 1
				t["passed"] += 1
			"failed":
				t["faced"] += 1
			"missed":
				t["missed"] += 1
			"clear":
				t["clear"] += 1
	return t


static func summary(j: Dictionary) -> String:
	if j.is_empty():
		return "—"
	var t := tally(j)
	var s := ("practice · %d of %d stops reached" if is_practice(j) else "%d of %d stops stamped") % [t["stamped"], t["stops"]]
	var hard: int = t["faced"] + t["missed"]
	if hard > 0:
		s += " · %d of %d trail events passed" % [t["passed"], hard]
	if t["beat"]:
		s += " · a Beat at the end"
	return s


## The identity card's line: the journey under way, else the last one, else how to start one.
static func card_line(cur: Dictionary, past: Array, key: String) -> String:
	if not cur.is_empty():
		var nxt := next_stop(cur)
		return "trail  %s%s" % [summary(cur), (" · next: %s" % _name(nxt)) if not nxt.is_empty() else ""]
	for p in past:
		if not bool(p.get("abandoned", false)) or not (p.get("stamps", []) as Array).is_empty():
			var st: Array = p["stamps"]
			return "trail  last: %s · ended block %d%s" % [summary(p), int(st[-1]["block"]),
				" (abandoned)" if bool(p.get("abandoned", false)) else ""]
	return "trail  none yet (%s plans a journey: 3–6 QINGs, a Su at each; or practise one free)" % key


# --- The room line --------------------------------------------------------------------------------------------------------

## The trail log as one room line: 🛞 trail <stamped>/<stops> <last stamp's tx> v1:<stop>,… where a stop is
## <QING's first 8 hex>.<block in base 36>[.<card's first 8 hex><p|f>] and a Beat at the end adds +b.<block>. "" until the
## first stamp.
static func line(j: Dictionary) -> String:
	var stamps: Array = j.get("stamps", [])
	if stamps.is_empty() or is_practice(j):  # a practice trail is never posted
		return ""
	var parts: Array = []
	for i in stamps.size():
		var s := "%s.%s" % [String(j["stops"][i]["qing"]).substr(2, 8), _b36(int(stamps[i]["block"]))]
		var f: Dictionary = (j.get("faced", {}) as Dictionary).get(str(i), {})
		if not f.is_empty():
			s += ".%s%s" % [String(f["card"]).substr(2, 8), "p" if bool(f["pass"]) else "f"]
		parts.append(s)
	var out := "%s trail %d/%d %s v%d:%s" % [MARK, stamps.size(), (j["stops"] as Array).size(), stamps[-1]["tx"], VERSION,
		",".join(parts)]
	var b: Dictionary = j.get("beat", {})
	if not b.is_empty():
		out += "+b.%s" % _b36(int(b["block"]))
	return out


static var _re: RegEx = null


## Pure: a room line back into {stamped, stops, ticket, legs: [{qing8, block, card8, pass}], beat (block or -1)}, or {}.
static func parse(text: String) -> Dictionary:
	if _re == null:
		_re = RegEx.create_from_string("^🛞 trail ([1-6])/([3-6]) (0x[0-9a-f]{64}) v1:([0-9a-z.,]+?)(?:\\+b\\.([0-9a-z]{1,8}))?\\s*$")
	var m := _re.search(text.strip_edges())
	if m == null:
		return {}
	var stamped := int(m.get_string(1))
	var legs: Array = []
	for p in m.get_string(4).split(","):
		var bits := String(p).split(".")
		if bits.size() < 2 or bits.size() > 3 or String(bits[0]).length() != 8 or not String(bits[0]).is_valid_hex_number():
			return {}
		var leg := {"qing8": String(bits[0]), "block": _from_b36(String(bits[1])), "card8": "", "pass": false}
		if leg["block"] < 0:
			return {}
		if bits.size() == 3:
			var c := String(bits[2])
			if c.length() != 9 or not c.substr(0, 8).is_valid_hex_number() or not (c[8] == "p" or c[8] == "f"):
				return {}
			leg["card8"] = c.substr(0, 8)
			leg["pass"] = c[8] == "p"
		legs.append(leg)
	if legs.size() != stamped or stamped > int(m.get_string(2)):
		return {}
	for i in range(1, legs.size()):
		if int(legs[i]["block"]) <= int(legs[i - 1]["block"]):
			return {}
	var b := m.get_string(5)
	return {"stamped": stamped, "stops": int(m.get_string(2)), "ticket": m.get_string(3), "legs": legs,
		"beat": _from_b36(b) if b != "" else -1}


## Pure: a parsed line's events from its stops' block hashes ({block: hash}), and whether each claimed result can stand:
## a card played on a clear road, or on the last stop, or twice, cannot. [{leg, event, card8, pass, ok, why}].
static func replay(parsed: Dictionary, hashes: Dictionary) -> Array:
	var out: Array = []
	var used := {}
	var legs: Array = parsed.get("legs", [])
	for i in legs.size():
		var leg: Dictionary = legs[i]
		var h := String(hashes.get(int(leg["block"]), ""))
		var r := {"leg": i, "event": {}, "card8": leg["card8"], "pass": leg["pass"], "ok": true, "why": ""}
		if i < int(parsed["stops"]) - 1:
			r["event"] = event_for(h, i, int(leg["block"])) if h != "" else {}
		if h == "":
			r["ok"] = false
			r["why"] = "block %d's hash: —" % int(leg["block"])
		elif leg["card8"] != "":
			if (r["event"] as Dictionary).is_empty() or String(r["event"]["kind"]) == "clear":
				r["ok"] = false
				r["why"] = "a card played where the road was clear"
			elif used.has(leg["card8"]):
				r["ok"] = false
				r["why"] = "a card played twice"
			used[leg["card8"]] = true
		out.append(r)
	return out


# --- Routes (ours: along her trigrams) ------------------------------------------------------------------------------------

## A territory record's hexagram (her YI: Entropy mod 64, as QfnPackage.of), or -1 if unread. 10^6 is a multiple of 64, so
## the last six digits of the decimal Entropy decide it.
static func yi_of(record: Dictionary) -> int:
	var e := String(record.get("entropy", ""))
	if not _digits(e):
		return -1
	return int(e.right(6)) % 64


## Suggested routes from `here`: each next stop's lower trigram is the last stop's upper trigram (her hexagrams chained,
## ours as a rule), the most developed first (ties: SHA-256 of the address); route v leaves by the v-th best first stop. `rows`:
## [{address, name, yi, tier}] (tier −1 = unmeasured). Returns [{stops: [{qing, name}], why}] (up to `count`).
static func suggest(here: Dictionary, rows: Array, stops: int = 4, count: int = 3) -> Array:
	var out: Array = []
	if int(here.get("yi", -1)) < 0:
		return out
	var seen_routes := {}
	for v in count * 3:
		if out.size() >= count:
			break
		var route: Array = [{"qing": String(here["address"]).to_lower(), "name": String(here.get("name", ""))}]
		var used := {route[0]["qing"]: true}
		var yi := int(here["yi"])
		var why: Array = []
		while route.size() < stops:
			var want := yi >> 3  # the upper trigram of the last stop …
			var cands: Array = []
			for r in rows:
				var a := String(r["address"]).to_lower()
				var ry := int(r.get("yi", -1))
				if ry < 0 or used.has(a) or (ry & 7) != want:  # … is the lower trigram of the next
					continue
				cands.append([int(r.get("tier", -1)), _sha("route:%s" % a)[0], a, r])
			if cands.is_empty():
				break
			cands.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and (x[1] > y[1] or (x[1] == y[1] and x[2] < y[2]))))
			# Variant v leaves from the v-th best first stop (so the routes differ), then takes the best each time.
			var best: Dictionary = cands[mini(v, cands.size() - 1) if route.size() == 1 else 0][3]
			var bq := String(best["address"]).to_lower()
			route.append({"qing": bq, "name": String(best.get("name", ""))})
			used[bq] = true
			why.append(QingdomLand.TRIGRAMS[want].split(":")[1])
			yi = int(best["yi"])
		if route.size() < MIN_STOPS:
			continue
		var sig := ",".join(route.map(func(s): return s["qing"]))
		if seen_routes.has(sig):
			continue
		seen_routes[sig] = true
		out.append({"stops": route, "why": "along " + " → ".join(why)})
	return out


# --- Helpers --------------------------------------------------------------------------------------------------------------

static func _name(s: Dictionary) -> String:
	var n := String(s.get("name", ""))
	return n if n != "" else BarDeck.short(String(s.get("qing", "")))


static func _sha(s: String) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(s.to_utf8_buffer())
	return h.finish()


static func _is_address(a: String) -> bool:
	return a.length() == 42 and a.begins_with("0x") and a.substr(2).is_valid_hex_number()


static func _is_hash(a: String) -> bool:
	return a.length() == 66 and a.begins_with("0x") and a.substr(2).is_valid_hex_number()


static func _digits(s: String) -> bool:
	for c in s:
		if c < "0" or c > "9":
			return false
	return s != ""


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
