class_name LauMintsRead
extends RefCounted
## The DO side of LauMints (LEARNINGS §103), read: every LAU this wallet owns (LauFinder: OwnershipUpdate logs, each
## proven by Saat(2)), the QINGs whose Asset() is one of them (the registry), and DO.Minters(QING) for each in ONE
## Multicall at one block. Also `minted_at`: one QING's DO.Minters (or your LAU's Basilica.Minters) at a given block,
## the re-read after a receipt. Unread is -1, never a guessed 0.


## {ok, error, block, laus: [{address, username, current}], rows: [{qing, name, asset, lau_label, minted}]}
static func read(wallet: String, territories: Array) -> Dictionary:
	var f: Dictionary = await LauFinder.find(wallet)
	if not f.get("ok", false):
		return {"ok": false, "error": String(f.get("error", "the LAUs could not be read")), "block": -1, "laus": [], "rows": []}
	var laus: Array = f.get("laus", [])
	var addrs: Array = []
	var label := {}
	for l in laus:
		addrs.append(String(l["address"]))
		label[String(l["address"])] = LauFinder.label(l)
	var rows := LauMints.do_candidates(territories, addrs)
	var block := int(f.get("block", -1))
	if rows.is_empty():
		return {"ok": true, "error": "", "block": block, "laus": laus, "rows": []}
	var calls: Array = []
	for r in rows:
		calls.append(Multicall.make_call(Contracts.DO, "Minters(address)", [r["qing"]]))
	var res: Array = await Chain.multicall.run(calls, "", block)
	for i in rows.size():
		var v = Multicall.value(res[i], ["uint256"]) if i < res.size() else null
		rows[i]["minted"] = (0 if BigInt.is_zero(BigInt.from_hex(v[0])) else 1) if v != null else -1
		rows[i]["lau_label"] = String(label.get(rows[i]["asset"], AccessGates.short(rows[i]["asset"])))
	return {"ok": true, "error": "", "block": block, "laus": laus, "rows": rows}


## `token`.Minters(`who`) at `block`: 1, 0, or -1 unread.
static func minted_at(token: String, who: String, block: int) -> int:
	var r: Array = await Chain.multicall.run([Multicall.make_call(token, "Minters(address)", [who])], "", block)
	var v = Multicall.value(r[0], ["uint256"]) if not r.is_empty() else null
	return (0 if BigInt.is_zero(BigInt.from_hex(v[0])) else 1) if v != null else -1
