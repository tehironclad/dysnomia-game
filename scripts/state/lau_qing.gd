class_name LauQing
extends RefCounted
## Your LAU's QING (WP 20.13, LEARNINGS §118). MAP makes one QING per token: `MAP.New(token)` (anyone may call it; the
## caller becomes the QING's staff, the token's owner() an owner; it is named "[token name] QING"). As an eth_call it is
## a free lookup: on a LAU that has one it reverts `QingAlreadyExists(token, qing)`, which names the QING; on a LAU without
## one it goes through (about 3.6M gas, nothing sent). Pure: what a lookup says, the card's line, the call to found it and
## the receipt's proof (MAP's own NewQing log naming this LAU). Unread is "—", never "none".

const LABEL := "Found your LAU's QING"
const GAS_NOTE := "about 3.6 million gas (it deploys a contract)"


## One lookup from `sim` (Rpc.eth_call's result for MAP.New(lau), from the wallet, at `block`):
## {state: "has"|"none"|"blocked"|"unread", lau, qing, block, why}.
static func lookup(lau: String, sim: Dictionary, block: int) -> Dictionary:
	var out := {"state": "unread", "lau": lau.to_lower(), "qing": "", "block": block, "why": ""}
	if lau == "" or BigInt.is_zero(BigInt.from_hex(lau)):
		out["state"] = "unread"
		out["why"] = "no LAU"
		return out
	if bool(sim.get("ok", false)):
		out["state"] = "none"
		return out
	if String(sim.get("kind", "")) != "revert":
		out["why"] = String(sim.get("error", {}).get("message", "no answer"))
		return out
	var rv: Dictionary = sim.get("revert", {})
	var args: Array = rv.get("args", [])
	if String(rv.get("name", "")) == "QingAlreadyExists" and args.size() >= 2 and String(args[0]).to_lower() == lau.to_lower():
		out["state"] = "has"
		out["qing"] = String(args[1]).to_lower()
		return out
	if String(rv.get("name", "")) in ["", "QingAlreadyExists"]:
		# an unknown revert, or one about another token, says nothing about this LAU: unread, never "none"
		out["why"] = String(rv.get("message", "an unknown refusal"))
		return out
	out["state"] = "blocked"
	out["why"] = String(rv.get("message", rv.get("name", "")))
	return out


## The identity card's line. `name` = the QING's name if the registry knows it.
static func card_line(l: Dictionary, name: String = "") -> String:
	match String(l.get("state", "unread")):
		"has":
			return "QING   your LAU's: %s (MAP, block %d)" % [name if name != "" else AccessGates.short(String(l["qing"])), int(l["block"])]
		"none":
			return "QING   your LAU has none yet (MAP, block %d): Basilica & DO… founds it" % int(l["block"])
		"blocked":
			return "QING   MAP makes none for your LAU: %s" % String(l["why"])
	return "QING   —%s" % ((" (%s)" % String(l["why"])) if String(l.get("why", "")) != "" else "")


## The founding as a call: only when the lookup said "none" for this LAU.
static func found_plan(l: Dictionary, lau: String) -> Dictionary:
	if lau == "" or String(l.get("lau", "")) != lau.to_lower():
		return {"ok": false, "error": "Your LAU was not looked up yet: nothing is sent on a guess."}
	match String(l.get("state", "unread")):
		"has":
			return {"ok": false, "error": "Your LAU has its QING already; a second New reverts QingAlreadyExists."}
		"blocked":
			return {"ok": false, "error": "MAP refuses it: %s" % String(l["why"])}
		"unread":
			return {"ok": false, "error": "Not read yet: nothing is sent on a guess."}
	return {"ok": true, "error": "", "label": LABEL, "to": Contracts.MAP, "sig": "New(address)", "args": [lau.to_lower()]}


## MAP's NewQing(address QING, address Integrative, uint256 Waat) log for this LAU in the receipt (all in data).
## {ok, qing, waat, block, message}.
static func verify_found(receipt: Dictionary, lau: String) -> Dictionary:
	for l in receipt.get("logs", []):
		if String(l.get("address", "")).to_lower() != Contracts.MAP:
			continue
		var ts: Array = l.get("topics", [])
		if ts.is_empty() or String(ts[0]).to_lower() != Contracts.TOPIC_NEW_QING:
			continue
		var data := Abi.strip0x(String(l.get("data", "")))
		if data.length() < 192:
			continue
		var v := Abi.decode(["address", "address", "uint256"], data)
		if String(v[1]).to_lower() != lau.to_lower():
			continue
		return {"ok": true, "qing": String(v[0]).to_lower(), "waat": BigInt.to_decimal(BigInt.from_hex(v[2])),
			"block": String(l.get("blockNumber", receipt.get("blockNumber", "0x0"))).hex_to_int(), "message": ""}
	return {"ok": false, "qing": "", "waat": "", "block": -1, "message": "the receipt carries no NewQing log from MAP for your LAU"}
