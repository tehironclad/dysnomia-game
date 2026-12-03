class_name Cascade
extends RefCounted
## One Su → Beat, as charge travelling outward through the contracts (Phase 9 WP 9.1).
##
## The author's read order (tsfi_streebog_magma_soeng_beat_regen_interop.c, 2026 emails), which is
## the soeng chain in LEARNINGS §4:
##   QI.ReactSoul(soul) → QI.ReactWaat(waat) → MAI.React(soul, waat) → XIA.Charge(waat) → XIE.Power(waat)
##   → ZI.Spin(waat) → PANG.Push(waat) → META.Beat(waat) → RING.Moments(soul)
## Every hop is an eth_call from the player's wallet (most of them look the player up by tx.origin),
## all pinned to one block. META.Beat takes a Waat (§13.8). The Waat and the Soul are read in the same
## block first (QING.Waat(), LAU.Saat(1)), never taken from a snapshot. A hop that reverts or can't be
## read shows "—" with the reason; nothing is drawn as live without a read behind it.

const HOPS := [
	{"key": "qi_soul", "contract": "QI", "call": "ReactSoul", "sig": "ReactSoul(uint64)", "args": ["soul"],
		"outs": ["Qi"], "plain": "Eris at your On.Phi ÷ your entropy"},
	{"key": "qi_waat", "contract": "QI", "call": "ReactWaat", "sig": "ReactWaat(uint256)", "args": ["waat"],
		"outs": ["Qi"], "plain": "Eris held by the QING ÷ its Entropy"},
	{"key": "mai", "contract": "MAI", "call": "React", "sig": "React(uint64,uint256)", "args": ["soul", "waat"],
		"outs": ["Mai"], "plain": "the QING's token on your LAU ÷ your entropy"},
	{"key": "xia", "contract": "XIA", "call": "Charge", "sig": "Charge(uint256)", "args": ["waat"],
		"outs": ["Charge"], "plain": "modExp(Qi, Mai, Fomalhaute on your LAU)"},
	{"key": "xie", "contract": "XIE", "call": "Power", "sig": "Power(uint256)", "args": ["waat"],
		"outs": ["Charge", "Omicron", "Omega"], "plain": "a fresh Charge (your entropy moves on every CHO lookup, §4), your Fornax ÷ entropy, the QING's Fornax ÷ Entropy"},
	{"key": "zi", "contract": "ZI", "call": "Spin", "sig": "Spin(uint256)", "args": ["waat"],
		"outs": ["Iota", "Omicron", "Omega", "Eta"], "plain": "Power folded through Yuan(Tethys); Tethys ÷ entropy"},
	{"key": "pang", "contract": "PANG", "call": "Push", "sig": "Push(uint256)", "args": ["waat"],
		"outs": ["Iota", "Omicron", "Eta", "Omega", "Charge"], "plain": "Power + Spin folded through Yuan(QING)"},
	{"key": "beat", "contract": "META", "call": "Beat", "sig": "Beat(uint256)", "args": ["waat"],
		"outs": ["Dione", "Charge", "Deimos", "Yeo"], "plain": "the heart: Dione, Charge, Deimos, Yeo (range)"},
	{"key": "moments", "contract": "RING", "call": "Moments", "sig": "Moments(uint64)", "args": ["soul"],
		"outs": ["Moments"], "plain": "RING.Moments for your Soul, as returned"},
]

const ADDRESSES := {
	"QI": Contracts.QI, "MAI": Contracts.MAI, "XIA": Contracts.XIA, "XIE": Contracts.XIE, "ZI": Contracts.ZI,
	"PANG": Contracts.PANG, "META": Contracts.META, "RING": Contracts.RING,
}


## Pure: the nine calls for a Soul (decimal) and a Waat (decimal), in order. Big ints stay BigInt.
static func calls(soul: String, waat: String) -> Array:
	var out: Array = []
	for h in HOPS:
		var args: Array = []
		for a in h["args"]:
			args.append(BigInt.from_decimal(soul if a == "soul" else waat))
		out.append(Multicall.make_call(ADDRESSES[h["contract"]], h["sig"], args))
	return out


## Pure: one hop's result → {key, ok, values: [[name, decimal]], error}. Reverts are named.
static func parse_hop(h: Dictionary, r: Dictionary) -> Dictionary:
	var out := {"key": h["key"], "ok": false, "values": [], "error": ""}
	if not r.get("ok", false):
		var data := String(r.get("data", ""))
		if Abi.strip0x(data).length() >= 8:
			out["error"] = "reverted: " + String(Abi.decode_revert(data)["message"])
		else:
			var ce: Dictionary = r.get("chunk_error", {})
			out["error"] = "not read (%s)" % String(ce.get("message", "RPC failed")) if not ce.is_empty() else "reverted without a reason"
		return out
	var types: Array = []
	for o in h["outs"]:
		types.append("uint256")
	var v = Multicall.value(r, types)
	if v == null:
		out["error"] = "returned too little data"
		return out
	for i in types.size():
		out["values"].append([h["outs"][i], BigInt.to_decimal(BigInt.from_hex(v[i]))])
	out["ok"] = true
	return out


## Reads the cascade for `wallet` at `qing`: {ok, block, soul, waat, hops: [parse_hop…], error}.
static func read(wallet: String, lau: String, qing: String) -> Dictionary:
	var out := {"ok": false, "block": -1, "soul": "", "waat": "", "hops": [], "error": "", "qing": qing.to_lower()}
	if lau == "":
		out["error"] = "no LAU: the cascade starts from your Soul"
		return out
	var head: int = await Chain.refresh_head()
	if head < 0:
		out["error"] = "chain head unavailable"
		return out
	out["block"] = head
	var r1: Array = await Chain.multicall.run([Multicall.make_call(qing, "Waat()"), Multicall.make_call(lau, "Saat(uint256)", [1])], wallet, head)
	var w = Multicall.value(r1[0], ["uint256"])
	var s = Multicall.value(r1[1], ["uint256"])
	if w == null or s == null:
		out["error"] = "QING.Waat() or LAU.Saat(1) could not be read"
		return out
	out["waat"] = BigInt.to_decimal(BigInt.from_hex(w[0]))
	out["soul"] = BigInt.to_decimal(BigInt.from_hex(s[0]))
	var r2: Array = await Chain.multicall.run(calls(out["soul"], out["waat"]), wallet, head)
	for i in HOPS.size():
		out["hops"].append(parse_hop(HOPS[i], r2[i] if i < r2.size() else {}))
	out["ok"] = true
	return out


## How far the charge got: the number of hops, in order, that returned a value before the first one
## that didn't. The view animates only this far.
static func reach(hops: Array) -> int:
	var n := 0
	for h in hops:
		if not h["ok"]:
			break
		n += 1
	return n


## The Guide's text for a read (BBCode).
static func text(res: Dictionary) -> String:
	const DIM := "#8e97a9"
	if not res.get("ok", false):
		return "[color=%s]The cascade: — (%s)[/color]\n" % [DIM, String(res.get("error", "not read yet"))]
	var t := "[color=%s]Read from your wallet at block %d · Soul %s · Waat %s…[/color]\n" % [DIM, res["block"], res["soul"], String(res["waat"]).left(12)]
	for i in HOPS.size():
		var h: Dictionary = HOPS[i]
		var r: Dictionary = res["hops"][i]
		t += "\n[b]%d  %s.%s[/b]  [color=%s]%s[/color]\n" % [i + 1, h["contract"], h["call"], DIM, h["plain"]]
		if r["ok"]:
			var parts: Array[String] = []
			for nv in r["values"]:
				parts.append("%s %s" % [nv[0], TokenFormat.group(String(nv[1]))])
			t += "    [code]%s[/code]\n" % " · ".join(parts)
		else:
			t += "    [color=#ffd27a]— %s[/color]\n" % r["error"]
	t += "\n[color=%s]Each line is an eth_call from your wallet, all at block %d; the order is the author's.[/color]\n" % [DIM, res["block"]]
	return t
