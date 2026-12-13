class_name MoveLog
extends RefCounted
## The later moves as levels (WP 13.13, LEARNINGS §80; Basilica and DO, §103), each read per wallet from what the chain keeps of it.
##
## Measured on the chain 2026-12-07 (receipts of real transactions):
## - A room line: `CHOA.Chat(QING, line)` leaves CHOA's 0-value Transfer(CHOA → the poster's YUE) and the QING's
##   `LogEvent` (0xb916…, nothing indexed). Bot contracts also make CHOA Transfers, to themselves, so a candidate counts
##   only when its receipt also holds a room LogEvent from a known QING. One topic-filtered scan finds them:
##   CHOA, [Transfer, CHOA, your YUE].
## - Fuel: a Fornax Transfer from your wallet (or your LAU) to a known QING (VenueActions' Fuel is exactly this).
## - A fair round: a mint ticket for a midway game (MintTicket, LEARNINGS §115; this computer's ledger), or an older
##   coded AFFECTION ticket (TicketCode) for a midway game, from your wallet or LAU to a known QING,
##   paid in full (FairProgress' rule (a)). Coded tickets start at FairProgress.FROM_BLOCK.
## - A Beat: `META.Beat` leaves NO log (two real Beat receipts: status 1, zero logs; META has emitted 7 logs ever). So no
##   scan can find one. A Beat counts from a receipt this machine verified (CoreActions) or a transaction hash the player
##   gives, checked here: from = the wallet, to = META, Beat(uint256), status 1. Otherwise it is unread ("—"), never "no".
## - A first journey: kept on this machine by JourneyBook (its stops are Su receipts); journeys made elsewhere are not
##   seen, so none here is "—", never "no". (The plan's "border crossing" is a walk: nothing on chain records it.)
##
## - Your LAU's Basilica and DO (2026-12-08, LEARNINGS §103): a Transfer of ΒΑΣΙΛΙΚΗ / 搞 from 0x0 to your current LAU
##   (one topic-filtered scan each). Basilica.Mint() and DO.Take(QING) pay the caller's current LAU, so a mint to it is
##   yours; DO's note names the QING from the Take's calldata. The scans run per LAU (switching LAU reads the new one).
##
## A found move is kept with its tx and block (past logs never change); a scan that found nothing keeps the block it read
## to and reads only the newer tail next time. A failed read is never kept.

const FROM_BLOCK := 21000000  ## Contracts.VOID_CHAT_FROM_BLOCK: players' moves start after it
const FILE := "user://move_log.cfg"
const BEAT_SELECTOR := "0xd5215e06"  ## META.Beat(uint256)
const BASILICA_FROM := 23815141  ## Basilica's deploy block
const DO_FROM := 23833935        ## DO's deploy block
const ZERO := "0x0000000000000000000000000000000000000000"
const ROOM_CHECKS := 4  ## receipts checked per read, oldest first, before the rest wait for the next read

static var path := FILE

## Each is {} = read and none (false), a Dictionary with "tx" = found, null = unread.
var room = null
var fuel = null
var fair = null
var beat = null   ## a proof {tx, block} or null: a Beat leaves no log, so never "none"
var journey = null  ## {block, stops} of a finished journey on this machine, or null
var basilica = null  ## the ΒΑΣΙΛΙΚΗ mint to your LAU {tx, block}, {} none, null unread
var do_take = null   ## a 搞 mint to your LAU {tx, block, qing}, {} none, null unread
var block := -1


static func pad(addr: String) -> String:
	return "0x" + Abi.strip0x(addr).to_lower().lpad(64, "0")


static func _addr(topic) -> String:
	return "0x" + String(topic).to_lower().right(40)


static func _found(lg: Dictionary, qing: String) -> Dictionary:
	return {"tx": String(lg.get("transactionHash", "")).to_lower(), "block": String(lg.get("blockNumber", "0x0")).hex_to_int(),
		"qing": qing}


## Pure: the oldest Transfer in `logs` emitted by `token` to a known QING (`qings`: address → anything), with value > 0;
## for AFFECTION only a full-price coded midway ticket. {} when none. `newest`: the latest instead (KeepingLamps).
static func transfer_to_qing(logs: Array, token: String, qings: Dictionary, fair_only: bool = false, newest: bool = false) -> Dictionary:
	var best := {}
	for lg in logs:
		if String(lg.get("address", "")).to_lower() != token.to_lower():
			continue
		var t: Array = lg.get("topics", [])
		if t.size() < 3 or String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		var to := _addr(t[2])
		if not qings.has(to):
			continue
		var v := BigInt.from_hex(String(lg.get("data", "0x0")))
		if BigInt.is_zero(v):
			continue
		var f := _found(lg, to)
		if fair_only:
			var d := TicketCode.decode(v)
			if not d["ok"] or not TicketCode.is_fair(int(d["item"])) or not Prices.covers(d):
				continue
			f["item"] = int(d["item"])
		if best.is_empty() or (int(f["block"]) > int(best["block"]) if newest else int(f["block"]) < int(best["block"])):
			best = f
	return best


## Pure: a receipt that is a room line paid to `yue`: status 1, CHOA's Transfer(CHOA → yue) and a room LogEvent from a
## known QING. {tx, block, qing} or {}.
static func room_in(receipt: Dictionary, yue: String, qings: Dictionary) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {}
	var paid := false
	var room := ""
	for lg in receipt.get("logs", []):
		var a := String(lg.get("address", "")).to_lower()
		var t: Array = lg.get("topics", [])
		if t.is_empty():
			continue
		var t0 := String(t[0]).to_lower()
		if a == Contracts.CHOA and t0 == Contracts.TOPIC_TRANSFER and t.size() >= 3 \
				and _addr(t[1]) == Contracts.CHOA and _addr(t[2]) == yue.to_lower():
			paid = true
		elif t0 == Contracts.TOPIC_ROOM_CHAT and qings.has(a):
			room = a
	if not paid or room == "":
		return {}
	return {"tx": String(receipt.get("transactionHash", "")).to_lower(), "block": String(receipt.get("blockNumber", "0x0")).hex_to_int(),
		"qing": room}


## Pure: is this transaction a Beat by `wallet`? {ok, why}.
static func beat_ok(tx: Dictionary, receipt: Dictionary, wallet: String) -> Dictionary:
	if tx.is_empty() or receipt.is_empty():
		return {"ok": false, "why": "no such transaction"}
	if String(tx.get("from", "")).to_lower() != wallet.to_lower():
		return {"ok": false, "why": "sent by another wallet"}
	if String(tx.get("to", "")).to_lower() != Contracts.META:
		return {"ok": false, "why": "not a call to META"}
	if not String(tx.get("input", "")).to_lower().begins_with(BEAT_SELECTOR):
		return {"ok": false, "why": "a call to META, but not Beat"}
	if String(receipt.get("status", "")) != "0x1":
		return {"ok": false, "why": "it reverted (status 0)"}
	return {"ok": true, "why": ""}


## Pure: the first finished journey (not practice, not abandoned) among `js`: {block, stops} or null.
static func journey_in(js: Array):
	for j in js:
		if not (j is Dictionary) or j.is_empty() or Journey.is_practice(j) or bool(j.get("abandoned", false)) or not Journey.done(j):
			continue
		var st: Array = j.get("stamps", [])
		return {"block": int(st[-1].get("block", -1)) if not st.is_empty() else -1, "stops": (j.get("stops", []) as Array).size()}
	return null


## Pure: a fact for the ladder from a kept value: true found, false read and none, null unread.
static func fact(v):
	if v == null:
		return null
	return not (v as Dictionary).is_empty()


## Pure: the row's note ("Sunny QING · block 28,1…") for a found move, "" otherwise.
static func note(v, names: Dictionary = {}) -> String:
	if not (v is Dictionary) or (v as Dictionary).is_empty():
		return ""
	var q := String(v.get("qing", ""))
	var where := String(names.get(q, q.left(8) + "…" if q != "" else ""))
	var b := int(v.get("block", -1))
	return ("%s · block %s" % [where, ArcadeScores.grouped(b)]) if where != "" else "block %s" % ArcadeScores.grouped(b)


# --- The cache ----------------------------------------------------------------------------------------------------------

static func _load() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(path)
	return c


static func cached(wallet: String) -> Dictionary:
	var v = _load().get_value("moves", wallet.to_lower(), {})
	return v if v is Dictionary else {}


static func _keep(wallet: String, d: Dictionary) -> void:
	var c := _load()
	c.set_value("moves", wallet.to_lower(), d)
	c.save(path)


## A Beat whose receipt was verified (CoreActions, from Wallet.send): kept as the proof.
static func add_beat(wallet: String, tx: String, block: int) -> void:
	if wallet == "" or tx == "":
		return
	var d := cached(wallet)
	var changed := false
	if not (d.get("beat") is Dictionary):
		d["beat"] = {"tx": tx.to_lower(), "block": block}
		changed = true
	var last = d.get("beat_last")  # the newest one too: its lamp (KeepingLamps)
	if not (last is Dictionary) or block > int(last.get("block", -1)):
		d["beat_last"] = {"tx": tx.to_lower(), "block": block}
		changed = true
	if changed:
		_keep(wallet, d)


## A transaction hash the player gives as their Beat: checked on the chain, kept when it is one. {ok, why, block}.
static func prove_beat(wallet: String, tx_hash: String) -> Dictionary:
	var h := tx_hash.strip_edges().to_lower()
	if not (h.begins_with("0x") and h.length() == 66 and h.substr(2).is_valid_hex_number()):
		return {"ok": false, "why": "a transaction hash is 0x and 64 hex digits"}
	var t := await Chain.rpc.request("eth_getTransactionByHash", [h])
	var r := await Chain.rpc.get_receipt(h)
	if not t["ok"] or not r["ok"]:
		return {"ok": false, "why": "the chain could not be read: try again"}
	var tx: Dictionary = t["result"] if t["result"] is Dictionary else {}
	var rc: Dictionary = r["result"] if r["result"] is Dictionary else {}
	var v := beat_ok(tx, rc, wallet)
	if not v["ok"]:
		return {"ok": false, "why": v["why"]}
	var b := String(rc.get("blockNumber", "0x0")).hex_to_int()
	add_beat(wallet, h, b)
	return {"ok": true, "why": "", "block": b}


## The kept moves (no network): for the ladder before or without a read.
static func of_cache(wallet: String) -> MoveLog:
	var m := MoveLog.new()
	var d := cached(wallet)
	for k in ["room", "fuel", "fair", "basilica", "do_take"]:
		var v = d.get(k)
		if v is Dictionary and not (v as Dictionary).is_empty():
			m.set(k, v)
	if d.get("beat") is Dictionary:
		m.beat = d["beat"]
	m.journey = journey_in([JourneyBook.current(wallet)] + JourneyBook.past(wallet))
	return m


## Reads the moves not yet found (the newer tail of each scan). `qings`: address → true for every known QING.
static func read(wallet: String, lau: String, yue: String, qings: Dictionary) -> MoveLog:
	var m := of_cache(wallet)
	var d := cached(wallet)
	var to: Dictionary = d.get("to", {}) if d.get("to") is Dictionary else {}
	var head: int = await Chain.refresh_head()
	if head < 0 or qings.is_empty():
		return m
	m.block = head
	var from_topics: Array = [pad(wallet)] if lau == "" else [pad(wallet), pad(lau)]
	var changed := false
	# Fuel and the fair: Transfers from you, filtered to the QINGs here.
	for spec in [["fuel", Contracts.FORNAX, FROM_BLOCK, false], ["fair", Contracts.AFFECTION, FairProgress.FROM_BLOCK, true]]:
		var key: String = spec[0]
		if m.get(key) != null:
			continue
		var start := maxi(int(spec[2]), int(to.get(key, -1)) + 1)
		var s: Dictionary = await Chain.logs.scan(spec[1], [Contracts.TOPIC_TRANSFER, from_topics], start, head)
		if not s["ok"]:
			continue  # unread stays unread
		var f := transfer_to_qing(s["logs"], spec[1], qings, spec[3])
		m.set(key, f)
		to[key] = head
		if not f.is_empty():
			d[key] = f
		changed = true
	# A fair round bought by minting (LEARNINGS §115) leaves no Transfer to a QING: this computer's ledger holds it,
	# proven from its receipt when bought (ArcadePay.first_fair; the call stands on the chain).
	if m.fair == null or (m.fair is Dictionary and (m.fair as Dictionary).is_empty()):
		var lf := ArcadePay.first_fair(wallet, qings)
		if not lf.is_empty():
			m.fair = lf
			d["fair"] = lf
			changed = true
	# Basilica and DO: a mint (Transfer from 0x0) to your current LAU; the scan's progress is kept per LAU.
	if lau != "":
		for spec in [["basilica", Contracts.BASILICA, BASILICA_FROM], ["do_take", Contracts.DO, DO_FROM]]:
			var key: String = spec[0]
			if m.get(key) != null:
				continue
			var tk := "%s:%s" % [key, lau.to_lower()]
			var start := maxi(int(spec[2]), int(to.get(tk, -1)) + 1)
			var s: Dictionary = await Chain.logs.scan(spec[1], [Contracts.TOPIC_TRANSFER, pad(ZERO), pad(lau)], start, head)
			if not s["ok"]:
				continue
			var f := first_mint(s["logs"], spec[1], lau)
			if not f.is_empty() and key == "do_take":
				var t := await Chain.rpc.request("eth_getTransactionByHash", [String(f["tx"])])
				if t["ok"] and t["result"] is Dictionary:
					f["qing"] = take_qing(String(t["result"].get("input", "")))
			m.set(key, f)
			to[tk] = head
			if not f.is_empty():
				d[key] = f
			changed = true
	# Room lines: CHOA's Transfer to your YUE, each candidate confirmed by its receipt.
	if m.room == null and yue != "":
		var start := maxi(FROM_BLOCK, int(to.get("room", -1)) + 1)
		var s: Dictionary = await Chain.logs.scan(Contracts.CHOA, [Contracts.TOPIC_TRANSFER, pad(Contracts.CHOA), pad(yue)], start, head)
		if s["ok"]:
			var logs: Array = s["logs"]
			logs.sort_custom(func(a, b): return String(a.get("blockNumber", "0x0")).hex_to_int() < String(b.get("blockNumber", "0x0")).hex_to_int())
			var found := {}
			var read_all := true
			var next_from := head  ## where the next read starts when this one stops early
			for i in logs.size():
				if i >= ROOM_CHECKS:
					read_all = false
					next_from = String(logs[i].get("blockNumber", "0x0")).hex_to_int() - 1
					break
				var r := await Chain.rpc.get_receipt(String(logs[i].get("transactionHash", "")))
				if not r["ok"] or not (r["result"] is Dictionary):
					read_all = false
					next_from = String(logs[i].get("blockNumber", "0x0")).hex_to_int() - 1
					break
				found = room_in(r["result"], yue, qings)
				if not found.is_empty():
					break
			if not found.is_empty():
				m.room = found
				d["room"] = found
				changed = true
			elif read_all:
				m.room = {}
				to["room"] = head
				changed = true
			elif next_from >= start:
				to["room"] = next_from  # the candidates checked were not room lines: the rest next time
				changed = true
	if changed:
		d["to"] = to
		_keep(wallet, d)
	return m


## Pure: the oldest mint (Transfer from 0x0) of `token` to `lau` in `logs`, {tx, block}; {} when none.
static func first_mint(logs: Array, token: String, lau: String) -> Dictionary:
	var best := {}
	for lg in logs:
		if String(lg.get("address", "")).to_lower() != token.to_lower():
			continue
		var t: Array = lg.get("topics", [])
		if t.size() < 3 or String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER or _addr(t[1]) != ZERO or _addr(t[2]) != lau.to_lower():
			continue
		var f := _found(lg, "")
		f.erase("qing")
		if best.is_empty() or int(f["block"]) < int(best["block"]):
			best = f
	return best


## Pure: the QING a DO.Take(address) calldata names, or "".
static func take_qing(input: String) -> String:
	var d := input.to_lower()
	if not d.begins_with(Contracts.selector("Take(address)")) or d.length() < 74:
		return ""
	return "0x" + d.substr(34, 40)


## The ladder's facts and notes from this record.
func facts() -> Dictionary:
	return {"room": fact(room), "fuel": fact(fuel), "fair": fact(fair), "beat": true if beat is Dictionary else null,
		"journey": true if journey is Dictionary else null, "basilica": fact(basilica), "do": fact(do_take)}
