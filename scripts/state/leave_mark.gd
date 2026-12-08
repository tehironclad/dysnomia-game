class_name LeaveMark
extends RefCounted
## Pure (WP 15.3): a room line is the game's real "I was here".
##
## - `offer`: on arrival, invite your first line here, only when the room's read lines hold none of yours (AwayDiff.is_own:
##   the same Aura) and you can post. It is an invitation, never a claim that you never posted: the room's read history
##   is only its last lines.
## - `side_of`: which moiety a room line's speaker leans to HERE (Moiety, by this QING's bars), found from territory
##   state only. A chain line's Aura is uint160(wallet) % the Motzkin prime (LEARNINGS §1), so a known player on this
##   QING's board whose wallet gives the same Aura is the speaker; a site-accelerated line carries no Aura but its
##   tx.from wallet, matched as it is. No board row → "" (no mark; never a guess).
## - `etch_text`: the Core wall's line with that mark: "■ ann: hello".

const ARRIVE_WAIT_S := 60.0  ## how long after arrival the offer may still come (the room's history read)
const FAR_M := 60.0          ## the compass's CORE label says "post from here" past this


static func offer(lines: Array, loaded: bool, me: Dictionary, can_post: bool) -> bool:
	if not loaded or not can_post:
		return false
	if String(me.get("aura", "")) == "" and String(me.get("soul", "")) == "" and String(me.get("wallet", "")) == "":
		return false  # who you are is not read: no claim either way
	for l in lines:
		if ChatLines.is_chain_shaped(l) and AwayDiff.is_own(l, me):
			return false
	return true


## The Aura of a wallet ("0x…"), as the decimal string room lines carry.
static func aura_of(wallet: String) -> String:
	if wallet.length() < 3:
		return ""
	return str(BigInt.mod_int(BigInt.from_hex(wallet), Contracts.MOTZKIN_PRIME))


## The board (TerritoryState.board: [{wallet, hypobar, epibar}]) → {aura: side, wallet: side} for each known player.
static func sides_by_aura(board: Array) -> Dictionary:
	var out := {}
	for r in board:
		var w := String(r.get("wallet", "")).to_lower()
		var a := aura_of(w)
		if a == "":
			continue
		var sd := Moiety.side(r["hypobar"], r["epibar"])
		out[a] = sd
		out[w] = sd
	return out


## A line's speaker's side here: "raven", "eagle", or "" (even, unknown, or no Aura on the line).
static func side_of(l: Dictionary, sides: Dictionary) -> String:
	var a := String(l.get("aura", ""))
	if a != "":
		return String(sides.get(a, ""))
	var w := String(l.get("wallet", "")).to_lower()
	return String(sides.get(w, "")) if w.begins_with("0x") else ""


static func etch_text(l: Dictionary, side: String) -> String:
	var g := Moiety.glyph(side) if side != "" else ""
	return "%s%s: %s" % [(g + " ") if g != "" else "", l["name"], ChatLines.clean_text(String(l["text"]), 60)]


## The arrival ticker's words.
static func offer_text(place: String, key: String) -> String:
	return "YOUR LINE HERE · %s opens the chat bar: your words in %s's room, on the chain" % [key, place]
