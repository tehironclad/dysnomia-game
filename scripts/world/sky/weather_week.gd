class_name WeatherWeek
extends RefCounted
## The week's weather, so far (WP 16.3, LEARNINGS §96). Pure: no engine, no network.
##
## The chain decides each 180-block window's weather (WeatherForecast: the window's first block hash, mixed with
## each QING's address). A window's first block exists only once it is mined, so nobody can say what next week
## brings; what CAN be said is what the past week brought. The game server reads each window's first block hash
## (WeatherLog), keeps 7 days of them, and tells the site and the games the week so far:
##
##   - `summarize`: one window across every QING that existed at its first block (founded at or before it): for each
##     kind, how many QINGs had it and the strongest one;
##   - `week`: the last WEEK_WINDOWS complete windows (a window counts once its last block is mined: "so far" never
##     includes an event that has not happened yet), the strongest of each kind with its QING and deciding block, the
##     totals, and how many windows were read (a window the server could not read is counted as missing, never as clear);
##   - `to_wire` / `from_wire`: the S_INFO "weather_week" body, and the check every reader runs on it.
##
## "Strongest": the higher strength (WeatherForecast: 0.5 … 1.0 in steps of 0.005), then the longer event. Full strength at
## the longest length comes round dozens of times a week (strength has 101 steps), so the record is the LATEST of the
## equals (then the lower address), and `ties` says how many were as strong: "the latest of 43 this strong". The same on
## every machine.

const VERSION := 1
const WEEK_WINDOWS := 336   ## 7 days of 180-block windows at PulseChain's ~10 s blocks
const KINDS := ["storm", "meteors", "flare", "frost", "eclipse"]
const NAME_MAX := 48


## The window's first block, its strength in thousandths (500 … 1000) and its length in blocks, as integers.
static func _rec(f: Dictionary, address: String) -> Dictionary:
	return {"q": address, "st": int(round(float(f["strength"]) * 1000.0)), "len": int(f["end"]) - int(f["start"]),
		"at": int(f["start"]), "az": int(f["azimuth_deg"])}


## Compares strength then length: 1 a is stronger, -1 b is, 0 as strong.
static func compare(a: Dictionary, b: Dictionary) -> int:
	if int(a["st"]) != int(b["st"]):
		return 1 if int(a["st"]) > int(b["st"]) else -1
	if int(a["len"]) != int(b["len"]):
		return 1 if int(a["len"]) > int(b["len"]) else -1
	return 0


## Does `a` (from window wa) take the record from `b` (window wb)? Stronger, or as strong and later (then the lower address).
static func stronger(a: Dictionary, wa: int, b: Dictionary, wb: int) -> bool:
	if b.is_empty():
		return true
	var c := compare(a, b)
	if c != 0:
		return c > 0
	if wa != wb:
		return wa > wb
	return String(a["q"]) < String(b["q"])


## One window across the QINGs in `rows` ([{address, block}]) founded at or before its first block `start`.
## `mixes` (optional, kept by the caller between windows): address → WeatherForecast.address_mix.
## {w, start, hash, qings, counts: {kind: n}, best: {kind: rec}} or {} when the hash is not a block hash.
static func summarize(hash_hex: String, start: int, rows: Array, mixes: Dictionary = {}) -> Dictionary:
	if not WeatherForecast._is_hash(hash_hex) or start < 0 or start % WeatherForecast.WINDOW_BLOCKS != 0:
		return {}
	var hm := WeatherForecast.hash_mix(hash_hex)
	var w := WeatherForecast.window_of(start)
	var counts := {}
	var best := {}
	var n := 0
	for r in rows:
		var a := String(r.get("address", "")).to_lower()
		if a.length() != 42 or int(r.get("block", 0)) > start:
			continue
		n += 1
		if not mixes.has(a):
			mixes[a] = WeatherForecast.address_mix(a)
		var f := WeatherForecast.decide_mixed(hm, mixes[a], hash_hex, start)
		var k := String(f["kind"])
		if k == "clear":
			continue
		counts[k] = int(counts.get(k, 0)) + 1
		var rec := _rec(f, a)
		var cur: Dictionary = best.get(k, {})
		var ties := 1 if cur.is_empty() or compare(rec, cur) > 0 else (int(cur["n"]) + 1 if compare(rec, cur) == 0 else int(cur["n"]))
		if stronger(rec, w, cur, w):
			best[k] = rec
		best[k]["n"] = ties
	return {"w": w, "start": start, "hash": hash_hex.to_lower(), "qings": n, "counts": counts, "best": best}


## The windows the week needs at `head`: the last WEEK_WINDOWS complete ones (newest first), as first blocks.
static func wanted(head: int) -> Array:
	var out: Array = []
	var last := last_complete(head)
	for w in range(last, maxi(-1, last - WEEK_WINDOWS), -1):
		out.append(w * WeatherForecast.WINDOW_BLOCKS)
	return out


## The newest window whose every block is mined by `head` (-1: none).
static func last_complete(head: int) -> int:
	if head < WeatherForecast.WINDOW_BLOCKS - 1:
		return -1
	return (head + 1) / WeatherForecast.WINDOW_BLOCKS - 1


## The wanted windows not in `summaries` (window → summary), newest first.
static func missing(summaries: Dictionary, head: int) -> Array:
	return wanted(head).filter(func(s): return not summaries.has(int(s) / WeatherForecast.WINDOW_BLOCKS))


## `summaries` without the windows older than the week at `head`.
static func trimmed(summaries: Dictionary, head: int) -> Dictionary:
	var first := last_complete(head) - WEEK_WINDOWS + 1
	var out := {}
	for w in summaries:
		if int(w) >= first and int(w) <= last_complete(head):
			out[int(w)] = summaries[w]
	return out


## The week at `head` from the stored window summaries:
## {windows, expected, from, to, qings, counts: {kind: n}, best: {kind: rec + {w, deciding, hash}}}.
static func week(summaries: Dictionary, head: int) -> Dictionary:
	var want := wanted(head)
	var out := {"windows": 0, "expected": want.size(), "from": -1, "to": -1, "qings": 0, "counts": {}, "best": {}}
	if want.is_empty():
		return out
	out["from"] = int(want[want.size() - 1])
	out["to"] = int(want[0]) + WeatherForecast.WINDOW_BLOCKS - 1
	for s in want:
		var sm = summaries.get(int(s) / WeatherForecast.WINDOW_BLOCKS)
		if not (sm is Dictionary) or sm.is_empty():
			continue
		out["windows"] += 1
		out["qings"] = maxi(int(out["qings"]), int(sm.get("qings", 0)))
		for k in sm.get("counts", {}):
			out["counts"][k] = int(out["counts"].get(k, 0)) + int(sm["counts"][k])
		for k in sm.get("best", {}):
			var b: Dictionary = sm["best"][k]
			var cur: Dictionary = out["best"].get(k, {})
			var bn := maxi(1, int(b.get("n", 1)))
			var ties := bn if cur.is_empty() or compare(b, cur) > 0 else (int(cur["n"]) + bn if compare(b, cur) == 0 else int(cur["n"]))
			if cur.is_empty() or stronger(b, int(sm["w"]), cur, int(cur["w"])):
				var rec := b.duplicate()
				rec["w"] = int(sm["w"])
				rec["deciding"] = int(sm["start"])
				rec["hash"] = String(sm["hash"])
				out["best"][k] = rec
			out["best"][k]["n"] = ties
	return out


## The S_INFO "weather_week" body. `names`: Callable(address) → the QING's registry name ("" unknown).
static func to_wire(wk: Dictionary, head: int, names: Callable = Callable()) -> Dictionary:
	var best := {}
	for k in KINDS:
		var b: Dictionary = wk.get("best", {}).get(k, {})
		if b.is_empty():
			continue
		var nm := NetProto.clean_text(String(names.call(b["q"])) if names.is_valid() else "", 1000)
		if nm.length() > NAME_MAX:
			nm = nm.left(NAME_MAX - 1).strip_edges() + "…"
		best[k] = {"qing": b["q"], "name": nm, "strength": int(b["st"]), "blocks": int(b["len"]),
			"at": int(b["at"]), "deciding": int(b["deciding"]), "hash": String(b["hash"]), "azimuth": int(b.get("az", 0)),
			"ties": maxi(1, int(b.get("n", 1)))}
	var counts := {}
	for k in KINDS:
		counts[k] = int(wk.get("counts", {}).get(k, 0))
	return {"v": VERSION, "head": head, "from": int(wk.get("from", -1)), "to": int(wk.get("to", -1)), "windows": int(wk.get("windows", 0)),
		"expected": int(wk.get("expected", 0)), "qings": int(wk.get("qings", 0)), "counts": counts, "best": best,
		"source": "each window's first block hash (WeatherForecast), read by the game server"}


## A received "weather_week" body, checked ({} if it is not one): every field typed and in range, kinds known,
## addresses and hashes well-formed. A reader shows only what passes.
static func from_wire(d) -> Dictionary:
	if not (d is Dictionary) or NetProto.int_of(d.get("v")) != VERSION:
		return {}
	var from := NetProto.int_of(d.get("from"), -1)
	var to := NetProto.int_of(d.get("to"), -1)
	var windows := NetProto.int_of(d.get("windows"), -1)
	var expected := NetProto.int_of(d.get("expected"))
	if from < 0 or to < from or windows < 0 or expected <= 0 or windows > expected or expected > WEEK_WINDOWS:
		return {}
	var out := {"from": from, "to": to, "windows": windows, "expected": expected, "qings": maxi(0, NetProto.int_of(d.get("qings"))),
		"head": NetProto.int_of(d.get("head"), -1), "counts": {}, "best": {}}
	var counts = d.get("counts")
	for k in KINDS:
		out["counts"][k] = maxi(0, NetProto.int_of(counts.get(k))) if counts is Dictionary else 0
	var best = d.get("best")
	if best is Dictionary:
		for k in KINDS:
			var b = best.get(k)
			if not (b is Dictionary):
				continue
			var q := NetProto.clean_wallet(NetProto.str_of(b.get("qing")))
			var st := NetProto.int_of(b.get("strength"))
			var n := NetProto.int_of(b.get("blocks"))
			var dec := NetProto.int_of(b.get("deciding"), -1)
			var at := NetProto.int_of(b.get("at"), -1)
			var h := NetProto.str_of(b.get("hash")).to_lower()
			if q == "" or st < 500 or st > 1000 or n <= 0 or n > WeatherForecast.WINDOW_BLOCKS or dec < from or dec > to \
					or dec % WeatherForecast.WINDOW_BLOCKS != 0 or at < dec or at >= dec + WeatherForecast.WINDOW_BLOCKS or not WeatherForecast._is_hash(h):
				continue
			out["best"][k] = {"qing": q, "name": NetProto.clean_text(NetProto.str_of(b.get("name")), NAME_MAX), "strength": st, "blocks": n,
				"at": at, "deciding": dec, "hash": h, "azimuth": posmod(NetProto.int_of(b.get("azimuth")), 360),
				"ties": clampi(NetProto.int_of(b.get("ties"), 1), 1, maxi(1, int(out["counts"][k])))}
	return out


## Plain words for one record: "RatKing QING · 100% for ~4.3 min from the SW · block 28,250,052 · the latest of 43 this strong".
static func line(kind: String, b: Dictionary) -> String:
	var nm := String(b.get("name", ""))
	if nm == "":
		nm = NetProto.short_wallet(String(b.get("qing", "")))
	var where := ""
	if kind == "storm":
		where = " from the %s" % WeatherForecast.compass(float(b.get("azimuth", 0)))
	var ties := int(b.get("ties", 1))
	var of := " · the latest of %s this strong" % TokenFormat.group(str(ties)) if ties > 1 else ""
	return "%s · %d%% for ~%s%s · block %s%s" % [nm, int(b["strength"]) / 10, WeatherForecast.minutes(int(b["blocks"])), where,
		TokenFormat.group(str(int(b["at"]))), of]


## "Week so far · 336 of 336 windows · to block 28,253,039" (or "… 290 of 336 windows read (46 missing: —)").
static func header(wk: Dictionary) -> String:
	var n := int(wk.get("windows", 0))
	var e := int(wk.get("expected", 0))
	var read := "%d of %d windows" % [n, e] if n == e else "%d of %d windows read (%d unread: —)" % [n, e, e - n]
	return "%s · to block %s" % [read, TokenFormat.group(str(int(wk.get("to", -1))))]


# --- The stored file (the server's data dir) ---------------------------------------------------------------------

## {v, windows: [summary]} for JSON.
static func to_file(summaries: Dictionary) -> Dictionary:
	var ws: Array = []
	var keys := summaries.keys()
	keys.sort()
	for w in keys:
		ws.append(summaries[w])
	return {"v": VERSION, "windows": ws}


## The stored file back (each window checked; a damaged one is dropped and read again from the chain).
static func from_file(d) -> Dictionary:
	var out := {}
	if not (d is Dictionary) or NetProto.int_of(d.get("v")) != VERSION or not (d.get("windows") is Array):
		return out
	for sm in d["windows"]:
		if not (sm is Dictionary):
			continue
		var start := NetProto.int_of(sm.get("start"), -1)
		var w := NetProto.int_of(sm.get("w"), -1)
		if start < 0 or w != WeatherForecast.window_of(start) or start % WeatherForecast.WINDOW_BLOCKS != 0 \
				or not WeatherForecast._is_hash(NetProto.str_of(sm.get("hash"))) or not (sm.get("best") is Dictionary) or not (sm.get("counts") is Dictionary):
			continue
		var best := {}
		for k in sm["best"]:
			var b = sm["best"][k]
			if String(k) in KINDS and b is Dictionary and NetProto.clean_wallet(NetProto.str_of(b.get("q"))) != "":
				best[String(k)] = {"q": String(b["q"]).to_lower(), "st": NetProto.int_of(b.get("st"), 0), "len": NetProto.int_of(b.get("len"), 0), "at": NetProto.int_of(b.get("at"), -1),
					"az": NetProto.int_of(b.get("az"), 0), "n": maxi(1, NetProto.int_of(b.get("n"), 1))}
		var counts := {}
		for k in sm["counts"]:
			if String(k) in KINDS:
				counts[String(k)] = maxi(0, NetProto.int_of(sm["counts"][k]))
		out[w] = {"w": w, "start": start, "hash": String(sm["hash"]).to_lower(), "qings": NetProto.int_of(sm.get("qings"), 0), "counts": counts, "best": best}
	return out
