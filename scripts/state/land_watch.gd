class_name LandWatch
extends RefCounted
## Land changing hands (WP 29.1, LEARNINGS §174). Pure: which proven takes are new since a cursor, and what each meant
## for a wallet. The rows are WorldClaims.rows() (every proven take, all QINGs: a VITUS mint in a Code transaction).
##
## A take's kind, for the watching wallet:
##   first   nobody held the cell before (a first claim)
##   retake  someone else held it, and someone else took it
##   lost    YOU held it, someone else took it (the alert, with "Win it back")
##   won     you took a cell someone else held
##   mine    you took a cell nobody held
##   again   you took a cell you already held (Code banks more there)
## "Held" is the land rush's rule: the last proven take on the cell. Nothing here is a chain owner: WORLD keeps a value
## per cell, not an owner. A cursor is {block, index} of the newest take seen; {} = never looked (then nothing is news:
## the first look only sets the cursor, as the away card does).

const MAX_EVENTS := 24  ## a long absence: the newest this many (the rest summed in `more`)


## Pure: the cursor after these rows: the newest take's {block, index}; {} when there are none.
static func cursor_of(rows: Array) -> Dictionary:
	var best := {}
	for r in rows:
		if best.is_empty() or _after(r, best):
			best = {"block": int(r["block"]), "index": int(r["index"])}
	return best


## Pure: is take r after the cursor c?
static func _after(r: Dictionary, c: Dictionary) -> bool:
	if c.is_empty():
		return true
	return int(r["block"]) > int(c["block"]) or (int(r["block"]) == int(c["block"]) and int(r["index"]) > int(c["index"]))


static func _older(a: Dictionary, b: Dictionary) -> bool:
	return int(a["block"]) < int(b["block"]) or (int(a["block"]) == int(b["block"]) and int(a["index"]) < int(b["index"]))


## Pure: the takes after `since`, oldest first, each {row, kind, prev (the holder before it, "" none), cell (the
## LandRush cell key "qing|lat|lon")}. since {} = the first look: nothing is news. → {events, more, cursor}.
static func events(rows: Array, since: Dictionary, wallet: String) -> Dictionary:
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a, b): return _older(a, b))
	var me := wallet.to_lower()
	var holder := {}  ## cell → the wallet of its last take so far
	var out: Array = []
	for r in sorted:
		var k := String(r["qing"]) + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
		var prev := String(holder.get(k, ""))
		var by := String(r["wallet"]).to_lower()
		holder[k] = by
		if since.is_empty() or not _after(r, since):
			continue
		out.append({"row": r, "kind": kind_of(prev, by, me), "prev": prev, "cell": k})
	var more := maxi(0, out.size() - MAX_EVENTS)
	if more > 0:
		out = out.slice(out.size() - MAX_EVENTS)
	return {"events": out, "more": more, "cursor": cursor_of(rows) if not rows.is_empty() else since}


## Pure: a take's kind for the wallet `me` ("" = no wallet: only first / retake).
static func kind_of(prev: String, by: String, me: String) -> String:
	if me != "" and by == me:
		if prev == "":
			return "mine"
		return "again" if prev == me else "won"
	if me != "" and prev == me:
		return "lost"
	return "first" if prev == "" else "retake"


## Pure: the cells a wallet holds now (the last take on each is theirs). → [cell keys].
static func held(rows: Array, wallet: String) -> Array:
	var last := {}
	for r in rows:
		var k := String(r["qing"]) + "|" + WorldClaims.cell_key(String(r["lat"]), String(r["lon"]))
		if not last.has(k) or _older(last[k], r):
			last[k] = r
	var out: Array = []
	for k in last:
		if String(last[k]["wallet"]).to_lower() == wallet.to_lower():
			out.append(k)
	out.sort()
	return out


## Pure: the holder of a cell now (the wallet of its last take; "" none). qing + Code's two arguments.
static func holder_of(rows: Array, qing: String, lat: String, lon: String) -> Dictionary:
	var k := WorldClaims.cell_key(lat, lon)
	var best := {}
	for r in rows:
		if String(r["qing"]) != qing.to_lower() or WorldClaims.cell_key(String(r["lat"]), String(r["lon"])) != k:
			continue
		if best.is_empty() or _older(best, r):
			best = r
	return best


## Pure: one event in words. name_of(wallet) → a name ("" = the short wallet); town_of(qing) → a town's name.
## cell: the board offset text ("(+1, −2)") or "" when it is off this QING's board.
static func line(ev: Dictionary, name_of: Callable, town_of: Callable, cell: String = "") -> String:
	var r: Dictionary = ev["row"]
	var who := _name(name_of, String(r["wallet"]))
	var prev := _name(name_of, String(ev.get("prev", "")))
	var town := String(town_of.call(String(r["qing"]))) if town_of.is_valid() else NetProto.short_wallet(String(r["qing"]))
	var at := ("cell %s at %s" % [cell, town]) if cell != "" else ("a cell at %s" % town)
	var proof := " (VITUS mint, block %s)" % TokenFormat.group(str(int(r["block"])))
	match String(ev["kind"]):
		"lost":
			return "%s took your %s%s" % [who, at, proof]
		"won":
			return "You took %s from %s%s" % [at, prev, proof]
		"mine":
			return "You claimed %s, the first to hold it%s" % [at, proof]
		"again":
			return "You banked more on your %s%s" % [at, proof]
		"retake":
			return "%s took %s from %s%s" % [who, at, prev, proof]
	return "%s claimed %s, the first to hold it%s" % [who, at, proof]


static func _name(name_of: Callable, w: String) -> String:
	if w == "":
		return "—"
	var n := String(name_of.call(w)) if name_of.is_valid() else ""
	return n if n != "" else NetProto.short_wallet(w)


## Pure: a board offset as text: "(+1, −2)", "(0, 0)".
static func offset_text(di: int, dj: int) -> String:
	return "(%s, %s)" % [_signed(di), _signed(dj)]


static func _signed(v: int) -> String:
	if v == 0:
		return "0"
	return ("+%d" % v) if v > 0 else ("−%d" % -v)


## Pure: the losses among events, newest first (for the alert and "while you were away").
static func losses(evs: Array) -> Array:
	var out: Array = []
	for e in evs:
		if String(e["kind"]) == "lost":
			out.push_front(e)
	return out
