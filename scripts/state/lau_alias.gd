class_name LauAlias
extends RefCounted
## Names you keep on your LAU (WP 20.15, LEARNINGS §121). LAU.Alias(address, name) (owner only) keeps your name for any
## address under your Soul (VOID.Alias, her attribute library); LAU.Alias(address) reads it back, again for the owner
## alone (tx.origin: a stranger gets OwnableUnauthorizedAccount; through Multicall3 from the owner it answers) and
## reverts AliasNotFound when you never named it. Seen simulated 2026-12-09: 0 to 32 UTF-8 bytes pass, 33 revert
## 0xf14029c2 (the text, its length, 32; the same error as Username's 12); ≈ 232,000 gas.
## Public all the same: the write is a transaction anyone can read, your SHIO logs "Alias[<address>] set to <name>"
## (the site's trace), and it mints 1 LAU into your LAU while below its cap. The game names a token by this alias
## first, then by this machine's (TokenAlias), the chain's name always beside it.
## Pure apart from `read` (one eth_call from your wallet at the head) and its cache.

const MAX_BYTES := 32
const READ_SIG := "Alias(address)"
const WRITE_SIG := "Alias(address,string)"
const WRITE_LABEL := "Keep this name on my LAU"
const NOTE := "Public: the transaction shows the name, your SHIO logs \"Alias[<address>] set to <name>\" for anyone, and it mints 1 LAU into your LAU (while below its cap). Only you can read it back. ≈ 232,000 gas."

static var _cache := {}  ## "lau|address" → parse_read(…)


## Pure: why a name can't be kept ("" = it can).
static func problem(text: String) -> String:
	var t := text.strip_edges()
	if t == "":
		return "Type a name first."
	var n := t.to_utf8_buffer().size()
	if n > MAX_BYTES:
		return "Your LAU keeps at most %d bytes (this is %d; an emoji or accent takes more than one)." % [MAX_BYTES, n]
	for c in t:
		if c.unicode_at(0) < 32 or c.unicode_at(0) == 127:
			return "One line, no control characters."
	return ""


## Pure: an eth_call's answer to LAU.Alias(address) → {state "set"|"none"|"unread", alias, block, why}.
static func parse_read(r: Dictionary, block: int) -> Dictionary:
	var out := {"state": "unread", "alias": "", "block": block, "why": ""}
	if bool(r.get("ok", false)):
		var v := Abi.decode(["string"], String(r.get("result", "")))
		if v.is_empty():
			out["why"] = "an empty answer"
			return out
		out["alias"] = String(v[0])
		out["state"] = "set" if String(v[0]) != "" else "none"
		return out
	var rv: Dictionary = r.get("revert", {})
	match String(rv.get("name", "")):
		"AliasNotFound":
			out["state"] = "none"
		"OwnableUnauthorizedAccount":
			out["why"] = "only the LAU's owner can read it"
		_:
			out["why"] = String(r.get("message", rv.get("name", "the read failed")))
	return out


## Pure: the transaction to keep `text` as your LAU's name for `address`. `current` = parse_read of it now.
static func write_plan(lau: String, address: String, text: String, current: Dictionary = {}) -> Dictionary:
	var t := text.strip_edges()
	if lau == "":
		return {"ok": false, "error": "No LAU read: a name is kept on your LAU, so nothing is sent on a guess."}
	if address.length() != 42:
		return {"ok": false, "error": "No address selected."}
	var p := problem(t)
	if p != "":
		return {"ok": false, "error": p}
	if String(current.get("state", "")) == "set" and String(current.get("alias", "")) == t:
		return {"ok": false, "error": "Your LAU already keeps “%s” for it (block %d)." % [t, int(current.get("block", -1))]}
	return {"ok": true, "error": "", "label": WRITE_LABEL, "to": lau.to_lower(), "sig": WRITE_SIG, "args": [address.to_lower(), t]}


## Pure: the write is done only when the receipt is yours, to your LAU, succeeded, AND the name reads back.
##   reread = parse_read of LAU.Alias(address) at the receipt's block.
static func verify(receipt: Dictionary, wallet: String, lau: String, reread: Dictionary, text: String) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {"ok": false, "why": "the transaction failed (status %s)" % String(receipt.get("status", "—"))}
	if String(receipt.get("from", "")).to_lower() != wallet.to_lower() or String(receipt.get("to", "")).to_lower() != lau.to_lower():
		return {"ok": false, "why": "the receipt is not your wallet's call to your LAU"}
	if String(reread.get("state", "")) != "set":
		return {"ok": false, "why": "the name does not read back (%s)" % (String(reread.get("why", "")) if String(reread.get("why", "")) != "" else String(reread.get("state", "—")))}
	if String(reread.get("alias", "")) != text.strip_edges():
		return {"ok": false, "why": "it reads back as “%s”" % String(reread["alias"])}
	return {"ok": true, "why": ""}


## Pure: a token's label. Your LAU's name first, else this machine's, the chain's name always last.
static func label(chain_alias: String, local_alias: String, chain_name: String) -> String:
	if chain_alias != "":
		return "“%s” (your name, kept on your LAU) · %s" % [chain_alias, chain_name]
	return TokenAlias.label(local_alias, chain_name)


static func cached(lau: String, address: String) -> Dictionary:
	return _cache.get("%s|%s" % [lau.to_lower(), address.to_lower()], {})


static func forget(lau: String, address: String) -> void:
	_cache.erase("%s|%s" % [lau.to_lower(), address.to_lower()])


## Reads your LAU's name for `address` (from your wallet: the read is the owner's alone), at `block` (the head when < 0).
static func read(wallet: String, lau: String, address: String, block: int = -1) -> Dictionary:
	if wallet == "" or lau == "" or address.length() != 42:
		return {"state": "unread", "alias": "", "block": -1, "why": "no LAU"}
	var b := block
	if b < 0:
		b = await Chain.refresh_head()
		if b < 0:
			return {"state": "unread", "alias": "", "block": -1, "why": "chain head unavailable"}
	var r: Dictionary = await Chain.rpc.eth_call(lau, Abi.encode_call(READ_SIG, [address.to_lower()]), wallet, b)
	var out := parse_read(r, b)
	if String(out["state"]) != "unread":
		_cache["%s|%s" % [lau.to_lower(), address.to_lower()]] = out
	return out
