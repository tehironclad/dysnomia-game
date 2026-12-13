class_name YueKeys
extends RefCounted
## Keys to your YUE (WP 20.1, LEARNINGS §117): which contracts may move game tokens out of your YUE, and taking a key
## away. Her rule (TSVOS Vol. 2:367; her CHAN draft, March 2025; her release of June 2026: "all user rights begin
## exclusively upon explicit opt-in"): an outside contract is locked out of a YUE until the wallet calls
## CHAN.OptIn(contract, true); CHAN.YueWithdraw reverts PlayerMustOptIn(wallet, YUE, caller) otherwise.
##
## The facts: CHAN.OptedIn(yue, contract) at one block is the truth (the YUE first: checked live 2026-12-09, the site's
## contract guide names the argument Wallet); CHAN's NewSpenderContractOptIn(origin, yue, contract, allow) logs (none
## of it indexed: filter the data) are the history and name contracts the game would not think to ask about. The game
## only takes a key away: OptIn(c, false), simulate → sign → receipt (its own log checked here) → re-read. It never
## gives one (Wallet.call_refusal refuses OptIn(c, true)). Pure; YueKeysRead does the reading.

## The game's own contracts, always asked about (logged or not), by name.
const KNOWN := ["CHEON", "CHOA", "META", "RING", "SEI", "CHO", "CHAN", "MAP", "VOID", "AFFECTION", "QI", "MAI", "XIA",
	"XIE", "ZI", "PANG"]


## The contracts of KNOWN as {address: name} (lower-case).
static func known() -> Dictionary:
	var consts: Dictionary = load("res://scripts/chain/contracts.gd").get_script_constant_map()
	var out := {}
	for k in KNOWN:
		out[String(consts[k]).to_lower()] = String(k)
	return out


## One CHAN log as {origin, yue, contract, allow, block, tx}; {} when it is not one.
static func parse(log: Dictionary) -> Dictionary:
	var topics: Array = log.get("topics", [])
	if topics.is_empty() or String(topics[0]).to_lower() != Contracts.TOPIC_OPT_IN:
		return {}
	if String(log.get("address", "")).to_lower() != Contracts.CHAN:
		return {}
	var d := Abi.strip0x(String(log.get("data", ""))).to_lower()
	if d.length() < 256 or not NetProto.is_hex(d.left(256)):
		return {}
	return {
		"origin": "0x" + d.substr(24, 40),
		"yue": "0x" + d.substr(64 + 24, 40),
		"contract": "0x" + d.substr(128 + 24, 40),
		"allow": not BigInt.is_zero(BigInt.from_hex("0x" + d.substr(192, 64))),
		"block": String(log.get("blockNumber", "0x0")).hex_to_int(),
		"tx": String(log.get("transactionHash", "")).to_lower(),
	}


## This wallet's opt-ins (sent from it, or naming its YUE), oldest first.
static func history(logs: Array, wallet: String, yue: String) -> Array:
	var w := wallet.to_lower()
	var y := yue.to_lower()
	var no_yue := y == "" or BigInt.is_zero(BigInt.from_hex(y))
	var out: Array = []
	for l in logs:
		var r := parse(l)
		if r.is_empty():
			continue
		if r["origin"] == w or (not no_yue and r["yue"] == y):
			out.append(r)
	out.sort_custom(func(a, b): return int(a["block"]) < int(b["block"]))
	return out


## The newest log per contract: {contract: row}.
static func latest(hist: Array) -> Dictionary:
	var out := {}
	for r in hist:
		var c := String(r["contract"])
		if not out.has(c) or int(r["block"]) >= int(out[c]["block"]):
			out[c] = r
	return out


## What to ask CHAN.OptedIn about: every contract this wallet ever named, then the game's own.
static func candidates(last: Dictionary, known_map: Dictionary) -> Array:
	var out: Array = []
	for c in last:
		out.append(String(c))
	for c in known_map:
		if not out.has(String(c)):
			out.append(String(c))
	return out


## A contract's name: "your own wallet", a game contract, a territory (names), else short.
static func name_of(addr: String, wallet: String, names: Dictionary) -> String:
	var a := addr.to_lower()
	if a == wallet.to_lower():
		return "your own wallet"
	if names.has(a):
		return String(names[a])
	return AccessGates.short(a)


## The rows to show: {contract, name, state ("allowed" | "not allowed" | "—"), block, tx, set ("allow" | "revoke" | ""),
## before_yue (its newest log was sent before the wallet had a YUE)}.
## `now` maps contract → bool (an OptedIn answer); a contract missing from it is "—". Allowed first, then those this
## wallet once named, newest first; the game's own contracts that are not allowed and never named are left out
## (counted by `quiet`).
static func rows(cands: Array, now: Dictionary, last: Dictionary, wallet: String, names: Dictionary) -> Array:
	var out: Array = []
	for c in cands:
		var st := "—"
		if now.has(c):
			st = "allowed" if bool(now[c]) else "not allowed"
		var l: Dictionary = last.get(c, {})
		if st == "not allowed" and l.is_empty():
			continue
		out.append({"contract": c, "name": name_of(c, wallet, names), "state": st,
			# your own wallet's key is what lets YOU call CHAN.YueWithdraw (game tokens only): no Stop is offered for it
			"self": c.to_lower() == wallet.to_lower(),
			"block": int(l.get("block", -1)), "tx": String(l.get("tx", "")),
			"set": ("allow" if bool(l["allow"]) else "revoke") if not l.is_empty() else "",
			# sent while the wallet had no YUE: CHAN keyed it to the zero YUE, so it binds none (the site says the same)
			"before_yue": not l.is_empty() and BigInt.is_zero(BigInt.from_hex(String(l["yue"])))})
	out.sort_custom(func(a, b):
		var ra := 0 if a["state"] == "allowed" else (1 if a["state"] == "—" else 2)
		var rb := 0 if b["state"] == "allowed" else (1 if b["state"] == "—" else 2)
		if ra != rb:
			return ra < rb
		return int(a["block"]) > int(b["block"]))
	return out


## How many of the asked contracts are not allowed and were never named (left out of rows).
static func quiet(cands: Array, now: Dictionary, last: Dictionary) -> int:
	var n := 0
	for c in cands:
		if now.has(c) and not bool(now[c]) and not last.has(c):
			n += 1
	return n


## The section's one line. `read` = {ok, block, has_yue, error}.
static func summary(rs: Array, read: Dictionary) -> String:
	if not bool(read.get("ok", false)):
		return "Who may draw from your YUE: — (%s)." % String(read.get("error", "not read"))
	if not bool(read.get("has_yue", false)):
		return "No YUE yet, so nothing can draw from one (read at block %d)." % int(read.get("block", -1))
	var allowed: Array = rs.filter(func(r): return r["state"] == "allowed").map(func(r): return String(r["name"]))
	var unknown := rs.filter(func(r): return r["state"] == "—").size()
	var tail := (" %d could not be read (—)." % unknown) if unknown > 0 else ""
	if allowed.is_empty():
		return "No contract may draw from your YUE (CHAN.OptedIn, block %d).%s" % [int(read["block"]), tail]
	return "%d may move game tokens out of your YUE (CHAN.OptedIn, block %d): %s.%s" % [allowed.size(), int(read["block"]),
		", ".join(PackedStringArray(allowed)), tail]


## The one move: take a contract's key away.
static func stop_call(contract: String) -> Dictionary:
	return {"to": Contracts.CHAN, "sig": "OptIn(address,bool)", "args": [contract.to_lower(), false],
		"label": "Stop %s drawing from your YUE" % AccessGates.short(contract)}


## The receipt carries CHAN's own log for this stop: from this wallet, naming the contract, allow = false.
static func verify_stop(receipt: Dictionary, wallet: String, contract: String) -> Dictionary:
	for l in receipt.get("logs", []):
		var r := parse(l)
		if r.is_empty():
			continue
		if r["origin"] == wallet.to_lower() and r["contract"] == contract.to_lower():
			if r["allow"]:
				return {"ok": false, "message": "CHAN logged this contract as ALLOWED, not stopped"}
			return {"ok": true, "row": r}
	return {"ok": false, "message": "the receipt has no CHAN opt-in log for this contract"}
