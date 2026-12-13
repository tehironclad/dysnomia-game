class_name HoldingsMoves
extends RefCounted
## "Where to keep it" (2026-11-30; LEARNINGS §35): the pure rules behind the holdings panel.
## A player's tokens sit in three places that the contracts weigh differently:
##   Yuan(X) = wallet + 10·LAU + 40·YUE  (CHOA.Yuan; PlayerState.yuan)
## but WORLD readiness wants Fomalhaute and Fornax ON THE LAU (Readiness), qZů on the LAU above
## 3e13 wei shrinks Yeo everywhere, and a YUE is a one-way desk: nothing a player moves there
## comes back out (YUE.Withdraw takes only game tokens, through CHAN; LEARNINGS §25) and what it
## holds is for sale to anyone through Hung at the territory's rate.
## Moves (each through the write rule: simulate → sign → receipt → the token's Transfer log → re-read):
##   wallet → LAU   token.transfer(LAU, amount)        (any ERC-20)
##   LAU → wallet   LAU.Withdraw(token, amount)        (the LAU's owner; the LAU transfers to its owner)
##   wallet → YUE   token.transfer(YUE, amount)        (ONE WAY: the panel makes you say so twice)

const PLACES := ["wallet", "lau", "yue"]
const WEIGHT := {"wallet": 1, "lau": 10, "yue": 40}
const LABEL := {"wallet": "wallet", "lau": "LAU", "yue": "YUE"}
## The tokens the panel moves: key → [address, name]. CROWS and WITHOUT are shown, never moved.
const MOVABLE := {
	"fomalhaute": "Fomalhaute", "fornax": "Fornax", "tethys": "Tethys", "qzu": "qZů", "affection": "AFFECTION",
}
const DIRECTIONS := [["wallet", "lau"], ["lau", "wallet"], ["wallet", "yue"]]
const QZU_LAU_CEILING_HEX := "0x1b48eb57e000"  # 3e13 wei: above it, qZů on the LAU shrinks Yeo (Readiness)


static func address_of(key: String) -> String:
	return String(PlayerState.TOKENS.get(key, ""))


static func direction_label(d: Array) -> String:
	return "%s → %s (×%d → ×%d)" % [LABEL[d[0]], LABEL[d[1]], WEIGHT[d[0]], WEIGHT[d[1]]]


## A typed amount as wei: "all" = `balance`; "12" or "1.5" in tokens (`decimals`). Empty for bad text
## (nothing, negative, too many decimals, more than the balance).
static func amount_wei(text: String, decimals: int, balance: PackedInt64Array) -> PackedInt64Array:
	var t := text.strip_edges().to_lower()
	if t == "all" or t == "everything":
		return balance.duplicate()
	if t == "" or t.begins_with("-") or decimals < 0 or decimals > 36:
		return PackedInt64Array()
	var parts := t.split(".")
	if parts.size() > 2:
		return PackedInt64Array()
	var ip: String = parts[0]
	var fp: String = parts[1] if parts.size() == 2 else ""
	if ip == "":
		ip = "0"
	if not ip.is_valid_int() or (fp != "" and not fp.is_valid_int()) or fp.length() > decimals:
		return PackedInt64Array()
	var wei := BigInt.from_decimal(ip + fp.rpad(decimals, "0"))
	if BigInt.is_zero(wei) or BigInt.cmp(wei, balance) > 0:
		return PackedInt64Array()
	return wei


## The write for a move: {ok, to, sig, args, label, one_way} or {ok: false, error}.
static func plan(key: String, from: String, to: String, amount: PackedInt64Array, ps: PlayerState) -> Dictionary:
	var token := address_of(key)
	if token == "" or not MOVABLE.has(key):
		return {"ok": false, "error": "That token is shown, not moved."}
	return _plan(token, String(MOVABLE[key]), from, to, amount, ps)


## WP 28.6: a move of one more token the panel was handed (a QING's own token, for a WORLD roll): wallet ⇄ LAU only, never
## the one-way YUE. The same write and the same Transfer-log check as the five.
static func plan_token(token: String, name: String, from: String, to: String, amount: PackedInt64Array, ps: PlayerState) -> Dictionary:
	if token.length() != 42 or not token.begins_with("0x"):
		return {"ok": false, "error": "That token is shown, not moved."}
	if to == "yue":
		return {"ok": false, "error": "Only wallet ⇄ LAU for this token: nothing a player sends to a YUE comes back."}
	return _plan(token.to_lower(), name, from, to, amount, ps)


static func _plan(token: String, name: String, from: String, to: String, amount: PackedInt64Array, ps: PlayerState) -> Dictionary:
	if BigInt.is_zero(amount):
		return {"ok": false, "error": "Type an amount (or \"all\")."}
	if ps == null or ps.wallet == "":
		return {"ok": false, "error": "Connect a wallet first."}
	var amt := TokenFormat.wei_to_tokens(amount)
	match [from, to]:
		["wallet", "lau"]:
			if not ps.has_lau():
				return {"ok": false, "error": "You have no LAU yet (register one at the Void)."}
			return {"ok": true, "to": token, "sig": "transfer(address,uint256)", "args": [ps.lau, BigInt.to_decimal(amount)],
				"label": "Move %s %s from your wallet to your LAU" % [amt, name], "one_way": false,
				"log_from": ps.wallet, "log_to": ps.lau}
		["lau", "wallet"]:
			if not ps.has_lau():
				return {"ok": false, "error": "You have no LAU yet."}
			return {"ok": true, "to": ps.lau, "sig": "Withdraw(address,uint256)", "args": [token, BigInt.to_decimal(amount)],
				"label": "Move %s %s from your LAU to your wallet" % [amt, name], "one_way": false,
				"log_from": ps.lau, "log_to": ps.wallet}
		["wallet", "yue"]:
			if not ps.has_yue():
				return {"ok": false, "error": "You have no YUE yet (your first Su makes one)."}
			return {"ok": true, "to": token, "sig": "transfer(address,uint256)", "args": [ps.yue, BigInt.to_decimal(amount)],
				"label": "Send %s %s to your YUE (one way)" % [amt, name], "one_way": true,
				"log_from": ps.wallet, "log_to": ps.yue}
	return {"ok": false, "error": "Nothing moves %s → %s: a YUE gives nothing back to a player (its Withdraw takes only game tokens, through CHAN)." % [LABEL.get(from, from), LABEL.get(to, to)]}


## Finds `token`'s own Transfer(from → to, ≥ amount) log in a receipt. {ok, value} or {ok: false, message}.
static func verify_transfer(receipt: Dictionary, token: String, from: String, to: String, amount: PackedInt64Array) -> Dictionary:
	var want_from := Abi.strip0x(from).to_lower()
	var want_to := Abi.strip0x(to).to_lower()
	for lg in receipt.get("logs", []):
		if String(lg.get("address", "")).to_lower() != token.to_lower():
			continue
		var topics: Array = lg.get("topics", [])
		if topics.size() < 3 or String(topics[0]).to_lower() != Contracts.TOPIC_TRANSFER:
			continue
		if String(topics[1]).to_lower().right(40) != want_from or String(topics[2]).to_lower().right(40) != want_to:
			continue
		var value := BigInt.from_hex(String(lg.get("data", "0x0")))
		if BigInt.cmp(value, amount) < 0:
			return {"ok": false, "message": "The transfer moved only %s; you asked for %s." % [TokenFormat.wei_to_tokens(value), TokenFormat.wei_to_tokens(amount)]}
		return {"ok": true, "value": value}
	return {"ok": false, "message": "The receipt has no Transfer of this token from %s to %s." % [AccessGates.short(from), AccessGates.short(to)]}


## Plain-words advice from the holdings as read (every line names its rule), none from guesses.
static func advice(ps: PlayerState) -> PackedStringArray:
	var out: PackedStringArray = []
	if ps == null or not ps.ok:
		return out
	if not ps.has_lau():
		out.append("No LAU: WORLD readiness and the ×10 weight need one (the Void registers it).")
	for tk in ["fomalhaute", "fornax"]:
		var name: String = MOVABLE[tk]
		var on_lau := ps.balance(tk, "lau")
		var on_wallet := ps.balance(tk, "wallet")
		if BigInt.is_zero(on_lau) and not BigInt.is_zero(on_wallet) and ps.has_lau():
			out.append("%s sits on your wallet: WORLD readiness wants it on your LAU (move wallet → LAU)." % name)
		elif BigInt.is_zero(ps.total(tk)):
			out.append("No %s anywhere: readiness needs some on your LAU." % name)
	if ps.has_lau() and BigInt.cmp(ps.balance("qzu", "lau"), BigInt.from_hex(QZU_LAU_CEILING_HEX)) > 0:
		out.append("qZů on your LAU is above 3e13 wei: it shrinks your range (Yeo) everywhere; LAU → wallet keeps it counted (×1) without that.")
	for tk2 in ["tethys", "qzu"]:
		if not BigInt.is_zero(ps.balance(tk2, "yue")):
			out.append("%s on your YUE counts ×40 for Yuan, and is for sale to anyone through Hung at the territory's rate." % MOVABLE[tk2])
	if ps.has_yue():
		out.append("A YUE is one way: what you send there never comes back to you (its Withdraw takes only game tokens, and only through CHAN).")
	return out


## One table row per token: {key, name, wallet, lau, yue, yuan} as display strings ("—" where unread).
static func rows(ps: PlayerState) -> Array:
	var out: Array = []
	if ps == null:
		return out
	var keys: Array = MOVABLE.keys()
	keys.append("crows")
	for k in keys:
		var row := {"key": k, "name": String(MOVABLE.get(k, "CROWS"))}
		for p in PLACES:
			# Unread (the whole read failed, or no LAU/YUE to hold it) shows "—", never 0.
			var have: bool = ps.ok and ps.holdings.has(k) and ps.holdings[k].has(p)
			row[p] = TokenFormat.wei_to_tokens(ps.balance(k, p)) if have else "—"
		row["yuan"] = TokenFormat.wei_to_tokens(ps.yuan(k)) if ps.ok and ps.holdings.has(k) else "—"
		out.append(row)
	return out
