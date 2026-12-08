class_name PostWindows
extends RefCounted
## The Post Office's windows (WP 17.10, LEARNINGS §102): her M/G/1 → M/G/3 at JOE's counter. Pure.
##
## Hers (her GASP IV proof, "A Post Office Queueing Situation" and "M/G/1 vs M/G/3"): one server, then three, under
## heavy load with priority queueing; mean wait ~3.4 s (M/G/1) → 0.095 s (M/G/3). Her queue: NNQ = 7, N = 32.
## Ours, and measured: JOE's window serves this room's letters (its room lines, each a write on the chain). A
## transaction that carries several lines (ChatOutbox's batch: one Multicall3 aggregate3, one approval) is served at
## three windows: the two side windows open for it. That is a chain fact anyone can check: the lines share a tx hash.
## Each of YOUR letters shows its wait from the moment you signed (this computer's clock: when the wallet handed back
## the tx hash) to its receipt's block (the chain's: that block's timestamp, whole seconds). Anyone else's letter was
## signed on another computer: its wait is "—". The hall shows the mean per letter, one window against three, beside
## hers. Our waits are a public chain's ~10 s blocks, not her simulated clerks: the board says so and never claims
## that three windows are faster unless the numbers measured here say it.

const HER_MG1_S := 3.4
const HER_MG3_S := 0.095
const HER_MG1_TEXT := "~3.4 s"
const HER_MG3_TEXT := "0.095 s"
const HER_SOURCE := "her GASP IV proof: M/G/1 vs M/G/3, priority queueing under heavy load"
const ONE := 1     ## JOE alone: one line, one transaction
const THREE := 3   ## her M/G/3: a transaction carrying several lines
const SKEW_MS := 1500  ## a block's time is whole seconds and its slot starts before it is built: a wait down to −1.5 s is "under 1 s"


## How many windows serve a transaction carrying `lines` room lines.
static func windows_for(lines: int) -> int:
	return THREE if lines > 1 else ONE


## Which windows are open now: the newest chain-shaped line's transaction and how many of `lines` it carries.
## {windows, tx, lines, block}; no line = JOE alone, tx "".
static func open_now(lines: Array) -> Dictionary:
	var newest := {}
	for l in lines:
		if l is Dictionary and _chain_shaped(l):
			newest = l
	if newest.is_empty():
		return {"windows": ONE, "tx": "", "lines": 0, "block": -1}
	var tx := String(newest.get("tx", "")).to_lower()
	var n := 0
	for l in lines:
		if l is Dictionary and _chain_shaped(l) and String(l.get("tx", "")).to_lower() == tx:
			n += 1
	return {"windows": windows_for(n), "tx": tx, "lines": n, "block": int(newest.get("block", -1))}


## The window (0 = JOE's, 1 = left, 2 = right) for each of `n` letters served at one moment, front first: a batch's
## arrival opens three windows and the letters it moves on share them; otherwise all go to JOE's, one after another.
static func assign(n: int, windows: int) -> Array:
	var out: Array = []
	for i in maxi(n, 0):
		out.append(i % THREE if windows >= THREE else 0)
	return out


## One record's wait (a Ledger record): {ok, ms, text, why}. ms = block time (the chain's) − signing (this computer's).
static func wait_of(rec: Dictionary) -> Dictionary:
	var signed := int(rec.get("signed_ms", -1))
	var bt := int(rec.get("block_time", -1))
	if signed <= 0:
		return {"ok": false, "ms": -1, "text": "—", "why": "the moment of signing was not kept on this computer"}
	if bt <= 0:
		return {"ok": false, "ms": -1, "text": "—", "why": "its block's time could not be read"}
	var ms := bt * 1000 - signed
	if ms < -SKEW_MS:
		return {"ok": false, "ms": -1, "text": "—", "why": "this computer's clock is %s ahead of the chain's" % seconds(-ms)}
	ms = maxi(ms, 0)
	return {"ok": true, "ms": ms, "text": "under 1 s" if ms < 1000 else seconds(ms), "why": ""}


## "9 s", "1 min 04 s": a wait to the whole second (a block's time is whole seconds).
static func seconds(ms: int) -> String:
	var s := int(round(float(ms) / 1000.0))
	if s < 60:
		return "%d s" % s
	return "%d min %02d s" % [s / 60, s % 60]


## Your letters in `room` from the Ledger's records (tagged by ChatFeed: room, lines), newest first:
## [{tx, block, lines, windows, wait}].
static func letters(records: Array, room: String) -> Array:
	var out: Array = []
	var q := room.to_lower()
	for r in records:
		if not (r is Dictionary) or not bool(r.get("ok", false)) or String(r.get("room", "")).to_lower() != q or q == "":
			continue
		var n := maxi(1, int(r.get("lines", 1)))
		out.append({"tx": String(r.get("hash", "")).to_lower(), "block": int(r.get("block", -1)), "lines": n,
			"windows": windows_for(n), "wait": wait_of(r)})
	out.reverse()
	return out


## The hall's means, per letter (every line in a transaction waited that transaction's wait):
## {one: {letters, txs, measured, mean_ms}, three: {…}}; mean_ms −1 = nothing measured.
static func means(records: Array, room: String) -> Dictionary:
	var acc := {ONE: [0, 0, 0, 0], THREE: [0, 0, 0, 0]}  # letters, txs, measured letters, sum ms
	for L in letters(records, room):
		var a: Array = acc[int(L["windows"])]
		a[0] += int(L["lines"])
		a[1] += 1
		var w: Dictionary = L["wait"]
		if bool(w["ok"]):
			a[2] += int(L["lines"])
			a[3] += int(w["ms"]) * int(L["lines"])
		acc[int(L["windows"])] = a
	var out := {}
	for k in [ONE, THREE]:
		var a: Array = acc[k]
		out["one" if k == ONE else "three"] = {"letters": a[0], "txs": a[1], "measured": a[2],
			"mean_ms": (a[3] / a[2]) if a[2] > 0 else -1}
	return out


## The board over the counter, two columns: hers, then ours (measured here). Never claims three windows are faster
## unless both means are measured and say so.
static func board_text(m: Dictionary, wallet: String) -> String:
	return board_hers() + "\n\n" + board_ours(m, wallet)


static func board_hers() -> String:
	return "HER WINDOWS\nM/G/1, one clerk: %s\nM/G/3, three clerks: %s\n(%s)" % [HER_MG1_TEXT, HER_MG3_TEXT, HER_SOURCE]


static func board_ours(m: Dictionary, wallet: String) -> String:
	var t := "YOURS HERE · signing (this computer's clock) → its block (the chain's time)\n"
	if wallet == "":
		return t + "No wallet connected: the waits are your own letters'."
	var one: Dictionary = m.get("one", {})
	var three: Dictionary = m.get("three", {})
	t += "JOE alone: %s\n" % _row(one)
	t += "Three windows: %s\n" % _row(three)
	if int(one.get("mean_ms", -1)) >= 0 and int(three.get("mean_ms", -1)) >= 0:
		var a := int(one["mean_ms"])
		var b := int(three["mean_ms"])
		if b < a:
			t += "Here three windows served a letter %s sooner on average." % seconds(a - b)
		elif b > a:
			t += "Here three windows did not serve sooner: %s later on average (the chain's blocks set the pace)." % seconds(b - a)
		else:
			t += "Here the two waits are the same to the second."
	elif int(one.get("letters", 0)) + int(three.get("letters", 0)) == 0:
		t += "No letters of yours here yet. Lines typed while one is being signed go together, and two more windows open."
	return t


static func _row(a: Dictionary) -> String:
	var n := int(a.get("letters", 0))
	if n == 0:
		return "no letters yet"
	var head := "%d letter%s, %d approval%s" % [n, "" if n == 1 else "s", int(a.get("txs", 0)), "" if int(a.get("txs", 0)) == 1 else "s"]
	if int(a.get("mean_ms", -1)) < 0:
		return head + " · mean wait —"
	var unmeasured := n - int(a.get("measured", 0))
	return head + " · mean wait %s%s" % [seconds(int(a["mean_ms"])), (" (%d unmeasured)" % unmeasured) if unmeasured > 0 else ""]


## A letter's wait as shown: short for the plaque at its post ("waited 9 s", "wait —"), long for the spool board
## (yours: the wait and its two clocks; anyone else's: signed on another computer).
static func tag_of(line: Dictionary, by_tx: Dictionary, short: bool) -> String:
	var tx := String(line.get("tx", "")).to_lower()
	if by_tx.has(tx):
		var w: Dictionary = by_tx[tx]["wait"]
		if short:
			return "waited %s" % w["text"] if bool(w["ok"]) else "wait —"
		return ("yours · waited %s (signed: this computer's clock · block time: the chain's)" % w["text"]) if bool(w["ok"]) \
			else "yours · wait —: %s" % w["why"]
	return "wait —" if short else "wait —: signed on another computer"


## letters() keyed by tx.
static func by_tx(ls: Array) -> Dictionary:
	var out := {}
	for L in ls:
		out[String(L["tx"])] = L
	return out


static func _chain_shaped(l: Dictionary) -> bool:
	var tx := String(l.get("tx", ""))
	return tx.begins_with("0x") and tx.length() == 66 and int(l.get("block", -1)) > 0
