class_name LauMints
extends RefCounted
## Basilica and DO (LEARNINGS §103): two tokens wired to CHO (each one's Cho() is the game's CHO) that pay ONE token to
## the caller's LAU, once. Basilica (ΒΑΣΙΛΙΚΗ): Mint(), once per LAU (Basilica.Minters(LAU) = 1 after). DO (搞): Take(QING),
## once per QING (DO.Minters(QING) = 1 after); "the code will be the same as basilica … you will be rewarded 1 of the new
## token", its author wrote (26 Jun 2025). Pure: what a read says, the call to make, and the receipt's proof. The write
## itself is the game's rule (Wallet.send simulates first; the receipt's own Transfer log from 0x0 to your LAU is checked;
## Session.refresh re-reads Minters at the receipt's block). Nothing here mints on a guess: unread is "—".

const ONE := "1000000000000000000"  ## 1 token (18 decimals): what each mint pays
const ZERO := "0x0000000000000000000000000000000000000000"
const BASILICA_NAME := "Basilica"
const BASILICA_SYMBOL := "ΒΑΣΙΛΙΚΗ"
const DO_NAME := "DO"
const DO_SYMBOL := "搞"
const BASILICA_LABEL := "Mint your Basilica"
const DO_LABEL := "Take a QING for DO"


## Your LAU's Basilica, from PlayerState (one Multicall, one block):
## {state: "unread"|"no_lau"|"minted"|"open", can: bool, line: String, block: int}.
static func basilica(ps: PlayerState) -> Dictionary:
	if ps == null or not ps.ok:
		return {"state": "unread", "can": false, "block": -1, "line": "%s: — (not read)" % BASILICA_SYMBOL}
	if not ps.has_lau():
		return {"state": "no_lau", "can": false, "block": ps.block,
			"line": "%s: one is minted to a LAU, and this wallet has none yet (the Void forges one)." % BASILICA_SYMBOL}
	if ps.basilica_minted < 0:
		return {"state": "unread", "can": false, "block": ps.block,
			"line": "%s: — (Basilica.Minters(your LAU) did not read at block %d)" % [BASILICA_SYMBOL, ps.block]}
	if ps.basilica_minted == 1:
		return {"state": "minted", "can": false, "block": ps.block,
			"line": "%s: your LAU's one is minted (Basilica.Minters(LAU) = 1 at block %d)." % [BASILICA_SYMBOL, ps.block]}
	return {"state": "open", "can": true, "block": ps.block,
		"line": "%s: your LAU has not minted its one yet (Basilica.Minters(LAU) = 0 at block %d): Mint sends 1 to your LAU." % [BASILICA_SYMBOL, ps.block]}


## The identity card's line: "ΒΑΣΙΛΙΚΗ  minted (block N)" / "not minted yet: Basilica & DO…" / "—".
static func card_line(ps: PlayerState) -> String:
	var b := basilica(ps)
	match String(b["state"]):
		"minted":
			return "%s  your LAU's one is minted (block %d)" % [BASILICA_SYMBOL, int(b["block"])]
		"open":
			return "%s  your LAU's one is not minted yet (block %d): Basilica & DO…" % [BASILICA_SYMBOL, int(b["block"])]
		"no_lau":
			return "%s  — (minted to a LAU: none yet)" % BASILICA_SYMBOL
	return "%s  —" % BASILICA_SYMBOL


## The Basilica mint as a call: {ok, error, label, to, sig, args, token, lau}. Only when the read says "open".
static func basilica_plan(ps: PlayerState) -> Dictionary:
	var b := basilica(ps)
	if not bool(b["can"]):
		var why := {"unread": "Not read yet: nothing is sent on a guess.", "no_lau": "No LAU to mint to: the Void forges one.",
			"minted": "Your LAU has minted its one already: a second Mint reverts."}
		return {"ok": false, "error": String(why.get(String(b["state"]), "—"))}
	return {"ok": true, "error": "", "label": BASILICA_LABEL, "to": Contracts.BASILICA, "sig": "Mint()", "args": [],
		"token": Contracts.BASILICA, "lau": ps.lau}


## The QINGs DO may pay you for: those whose Asset() is one of your LAUs (LauFinder: every LAU this wallet owns, each
## proven by Saat(2) = wallet % Motzkin). Measured 2026-12-08: Take(QING) went through only from the wallet owning the
## QING's asset LAU (not always its current LAU), paid to its current LAU; from anyone else it reverts FuckOff(caller).
## `territories` = Registry rows ({address, asset, name}); `laus` = [address]. Sorted by name, then address.
static func do_candidates(territories: Array, laus: Array) -> Array:
	var mine := {}
	for l in laus:
		mine[String(l).to_lower()] = true
	var out: Array = []
	for t in territories:
		var a := String(t.get("asset", "")).to_lower()
		if a != "" and mine.has(a):
			out.append({"qing": String(t.get("address", "")).to_lower(), "name": String(t.get("name", "")), "asset": a})
	out.sort_custom(func(x, y): return x["qing"] < y["qing"] if x["name"] == y["name"] else x["name"] < y["name"])
	return out


## DO for one QING, from a read of DO.Minters(qing) at `block` (-1 = unread, 0 = not taken, 1 = taken) and your LAU:
## {state: "unread"|"no_lau"|"taken"|"open", can: bool, line: String}.
static func do_for(qing_name: String, minted: int, block: int, has_lau: bool) -> Dictionary:
	var q := qing_name if qing_name != "" else "this QING"
	if minted < 0:
		return {"state": "unread", "can": false, "line": "%s for %s: — (DO.Minters did not read)" % [DO_SYMBOL, q]}
	if minted == 1:
		return {"state": "taken", "can": false,
			"line": "%s for %s: taken already (DO.Minters(QING) = 1 at block %d): its one 搞 has been paid." % [DO_SYMBOL, q, block]}
	if not has_lau:
		return {"state": "no_lau", "can": false, "line": "%s for %s: not taken yet, but DO pays a LAU and this wallet has none." % [DO_SYMBOL, q]}
	return {"state": "open", "can": true,
		"line": "%s for %s: not taken yet (DO.Minters(QING) = 0 at block %d): Take sends 1 搞 to your LAU, if DO agrees (it is checked first)." % [DO_SYMBOL, q, block]}


## The DO take as a call: {ok, error, label, to, sig, args, token, lau}.
static func do_plan(qing: String, minted: int, lau: String) -> Dictionary:
	if minted != 0:
		return {"ok": false, "error": "Not read yet: nothing is sent on a guess." if minted < 0 else "Taken already: a second Take reverts."}
	if lau == "":
		return {"ok": false, "error": "No LAU to pay: the Void forges one."}
	if not (qing.begins_with("0x") and qing.length() == 42):
		return {"ok": false, "error": "No QING here."}
	return {"ok": true, "error": "", "label": DO_LABEL, "to": Contracts.DO, "sig": "Take(address)", "args": [qing.to_lower()],
		"token": Contracts.DO, "lau": lau}


## The receipt's proof: a Transfer of `token` from 0x0 to your LAU of at least 1 token (HoldingsMoves.verify_transfer).
static func verify(receipt: Dictionary, token: String, lau: String) -> Dictionary:
	return HoldingsMoves.verify_transfer(receipt, token, ZERO, lau, BigInt.from_decimal(ONE))
