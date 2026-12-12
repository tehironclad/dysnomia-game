class_name SoulBook
extends RefCounted
## Who spoke (WP 20.15, LEARNINGS §121). A room line carries its speaker's chain name, Soul and Aura, never a wallet.
## CHO.GetAddressBySoul(Soul) (a view) names the wallet behind the Soul, and the line's own Aura checks it:
## Aura = wallet mod MotzkinPrime. Never CHO.GetUserBySoul: it rewrites CHO's Entropy, so it is no read.
## CHO.GetUserTokenAddress(wallet) at the SAME block gives the LAU it plays NOW (it may have switched since it spoke),
## its organism is the package its avatar wears (PlayerSpecimen.for_wallet: the wallet mod P, what everyone sees), and
## its tower is a row of the room's own board when that QING's board was read here. Each entry keeps its block, for
## this run only. Unread is "—", never a guess; a Soul no player has is said so (SoulNotEntered).
## Pure apart from `resolve` (two Multicalls at one block, cached per Soul).

const SIG := "GetAddressBySoul(uint64)"
const NOT_ENTERED := "0xbba4853d"  ## SoulNotEntered(uint64)
const ZERO := "0x0000000000000000000000000000000000000000"

static var _known := {}  ## soul (decimal) → entry_of(…)
static var _asking := {}


## Pure: one Soul's entry from its two Multicall results, both read at `block`.
##   addr_r: GetAddressBySoul(soul) {ok, data}; lau_r: GetUserTokenAddress(wallet) {ok, data} or {} when not asked.
## → {soul, state "known"|"none"|"unread", wallet, lau ("" = none, null = unread), block, aura_ok (true|false|null)}
static func entry_of(soul: String, aura: String, addr_r: Dictionary, lau_r: Dictionary, block: int) -> Dictionary:
	var e := {"soul": soul, "state": "unread", "wallet": "", "lau": null, "block": block, "aura_ok": null}
	if addr_r.is_empty() or addr_r.has("chunk_error"):
		return e
	if not bool(addr_r.get("ok", false)):
		if String(addr_r.get("data", "")).to_lower().begins_with(NOT_ENTERED):
			e["state"] = "none"
		return e
	var v = Multicall.value(addr_r, ["address"])
	if v == null:
		return e
	var w := String(v[0]).to_lower()
	if w == ZERO:
		e["state"] = "none"
		return e
	e["state"] = "known"
	e["wallet"] = w
	if aura != "":
		e["aura_ok"] = aura_of(w) == aura
	if not lau_r.is_empty() and not lau_r.has("chunk_error") and bool(lau_r.get("ok", false)):
		var lv = Multicall.value(lau_r, ["address"])
		if lv != null:
			e["lau"] = "" if String(lv[0]).to_lower() == ZERO else String(lv[0]).to_lower()
	return e


## Pure: Aura = uint160(wallet) mod MotzkinPrime, as LAU.Saat(2) reads it (decimal).
static func aura_of(wallet: String) -> String:
	if wallet.length() != 42:
		return ""
	return str(BigInt.mod_int(BigInt.from_hex(wallet), Contracts.MOTZKIN_PRIME))


## The entry kept for a Soul this run, or {} (not asked yet: "—").
static func cached(soul: String) -> Dictionary:
	return _known.get(soul, {})


static func asking(soul: String) -> bool:
	return _asking.has(soul)


## Tests only.
static func remember(e: Dictionary) -> void:
	_known[String(e["soul"])] = e


static func forget_all() -> void:
	_known.clear()
	_asking.clear()


## Pure: a board's tower line for `wallet` in the line's own QING.
##   here = {qing, board: [{wallet, hypobar, …}] sorted by Hypobar, block} from the scene's TerritoryState, or {}.
static func tower_line(wallet: String, qing: String, here: Dictionary) -> String:
	if wallet == "":
		return "TOWER     —"
	if here.is_empty() or String(here.get("qing", "")).to_lower() != qing.to_lower():
		return "TOWER     — (read in this room's own territory)"
	var board: Array = here.get("board", [])
	var blk := int(here.get("block", -1))
	if blk < 0:
		return "TOWER     — (the board is not read yet)"
	for i in board.size():
		if String(board[i].get("wallet", "")).to_lower() == wallet.to_lower():
			return "TOWER     #%d of %d here by Hypobar (board, block %d)" % [i + 1, board.size(), blk]
	return "TOWER     none here: no bars (board, block %d)" % blk


## Pure: the speaker card for a room line `l` ({name, soul, aura, block, tx, qing}) from its entry `e` (cached(soul)).
## Six short rows, each fact with where it was read; the last says the block both CHO reads were pinned to.
static func card(l: Dictionary, e: Dictionary, here: Dictionary = {}) -> String:
	var soul := String(l.get("soul", ""))
	var lines: Array = ["SPOKE     %s · Soul %s · Aura %s" % [
		String(l.get("name", "")) if String(l.get("name", "")) != "" else "(no name)", soul if soul != "" else "—",
		String(l.get("aura", "—"))]]
	if soul == "":
		lines.append("WALLET    — (this line carries no Soul)")
		return "\n".join(lines)
	if e.is_empty():
		lines.append("WALLET    — (asking CHO.GetAddressBySoul…)" if asking(soul) else "WALLET    —")
		return "\n".join(lines)
	match String(e["state"]):
		"none":
			lines.append("WALLET    none: no player has this Soul")
			lines.append("READ      CHO.GetAddressBySoul: SoulNotEntered, block %d" % int(e["block"]))
			return "\n".join(lines)
		"unread":
			lines.append("WALLET    — (the read failed; try again)")
			return "\n".join(lines)
	var w := String(e["wallet"])
	var check := ""
	if e["aura_ok"] == true:
		check = " · Aura ✓"
	elif e["aura_ok"] == false:
		check = " · Aura ✗ (wallet mod Motzkin ≠ the line's)"
	lines.append("WALLET    %s%s" % [w, check])
	var lau = e["lau"]
	if lau == null:
		lines.append("LAU       —")
	elif String(lau) == "":
		lines.append("LAU       none now")
	else:
		lines.append("LAU       %s · now" % lau)
	var t := PlayerSpecimen.title(PlayerSpecimen.for_wallet(w))
	lines.append("ORGANISM  %s (its avatar's package: wallet mod P)" % (t if t != "" else "—"))
	lines.append(tower_line(w, String(l.get("qing", "")), here))
	lines.append("READ      CHO.GetAddressBySoul + GetUserTokenAddress, block %d" % int(e["block"]))
	return "\n".join(lines)


## Pure: the one-line form, for a tooltip: "Soul … → 0xabcd…1234 (block N) ✓".
static func short_line(l: Dictionary) -> String:
	var soul := String(l.get("soul", ""))
	var e := cached(soul)
	if soul == "" or e.is_empty():
		return ""
	match String(e["state"]):
		"none":
			return "Soul %s: no player (block %d)" % [soul, int(e["block"])]
		"unread":
			return ""
	return "Soul %s → wallet %s (CHO.GetAddressBySoul, block %d)%s" % [soul, AccessGates.short(String(e["wallet"])), int(e["block"]),
		" ✓ Aura" if e["aura_ok"] == true else (" ✗ Aura" if e["aura_ok"] == false else "")]


## Reads every Soul not yet known: [[soul, aura], …]. One Multicall for the wallets, one for their LAUs, both at
## the head block read first. A failed read keeps nothing (it may be asked again).
static func resolve(pairs: Array) -> void:
	var want: Array = []
	var aura := {}
	for p in pairs:
		var s := String(p[0])
		if s == "" or _known.has(s) or _asking.has(s) or aura.has(s):
			continue
		aura[s] = String(p[1]) if p.size() > 1 else ""
		want.append(s)
	if want.is_empty():
		return
	for s in want:
		_asking[s] = true
	var head: int = await Chain.refresh_head()
	if head < 0:
		for s in want:
			_asking.erase(s)
		return
	var calls: Array = []
	for s in want:
		calls.append(Multicall.make_call(Contracts.CHO, SIG, [s]))
	var r1: Array = await Chain.multicall.run(calls, "", head)
	var wallets: Array = []
	for i in want.size():
		var v = Multicall.value(r1[i], ["address"])
		wallets.append(String(v[0]).to_lower() if v != null and String(v[0]).to_lower() != ZERO else "")
	var c2: Array = []
	var idx := {}
	for i in want.size():
		if wallets[i] != "":
			idx[i] = c2.size()
			c2.append(Multicall.make_call(Contracts.CHO, "GetUserTokenAddress(address)", [wallets[i]]))
	var r2: Array = await Chain.multicall.run(c2, "", head) if not c2.is_empty() else []
	for i in want.size():
		var e := entry_of(want[i], aura[want[i]], r1[i], r2[idx[i]] if idx.has(i) else {}, head)
		_asking.erase(want[i])
		if String(e["state"]) != "unread":
			_known[want[i]] = e
