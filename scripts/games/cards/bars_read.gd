class_name BarsRead
extends RefCounted
## Decks from the chain (WP 17.4, LEARNINGS §105): what BarsMatch and DeckLine need, and nothing else.
##
## `decks_at(wallets, block)`: CHAN.Yan(wallet) for each player, then YUE.Bar(QING) for each of their YUEs over every
## territory founded at or before `block`, in Multicall3 at that ONE block. Each deck is BarDeck.of_bars: the same bars give
## the same deck, strongest first, on every machine. A wallet with no YUE has an empty deck (no_yue); a failed read is an
## error and no deck at all, never an empty one. The territory list is the Registry's: if it has not caught up to `block`,
## it catches up first, so two machines read the same QINGs (if they still disagree, NetMatch's digests say so).


## `wallets` → {ok, error, block, decks: [[card]], no_yue: [bool]}
static func decks_at(wallets: Array, block: int) -> Dictionary:
	var out := {"ok": false, "error": "", "block": block, "decks": [], "no_yue": []}
	var tree := Engine.get_main_loop() as SceneTree
	var reg: Node = tree.root.get_node_or_null("Registry")
	var chain: Node = tree.root.get_node_or_null("Chain")
	if reg == null or chain == null:
		out["error"] = "the chain: —"
		return out
	if block <= 0:
		out["error"] = "no block to read at"
		return out
	if int(reg.cursor_block) < block:
		await reg.catch_up()
	if int(reg.cursor_block) < block:
		out["error"] = "the territory list reaches block %d, not %d yet: —" % [int(reg.cursor_block), block]
		return out
	var qings: Array = []
	var names := {}
	for q in reg.all():
		if int(q.get("block", 0)) <= block:
			var a := String(q["address"]).to_lower()
			qings.append(a)
			names[a] = String(q.get("name", ""))
	var c1: Array = []
	for w in wallets:
		c1.append(Multicall.make_call(Contracts.CHAN, "Yan(address)", [String(w)]))
	var r1: Array = await chain.multicall.run(c1, "", block)
	var yues: Array = []
	for i in wallets.size():
		var v = Multicall.value(r1[i], ["address"]) if i < r1.size() else null
		if v == null:
			out["error"] = "CHAN.Yan(%s) at block %d: —" % [BarDeck.short(String(wallets[i])), block]
			return out
		var y := String(v[0]).to_lower()
		yues.append("" if y == "" or BigInt.is_zero(BigInt.from_hex(y)) else y)
	var c2: Array = []
	for y in yues:
		if y != "":
			for q in qings:
				c2.append(Multicall.make_call(y, "Bar(address)", [q]))
	var r2: Array = await chain.multicall.run(c2, "", block) if not c2.is_empty() else []
	var at := 0
	for i in wallets.size():
		var y := String(yues[i])
		out["no_yue"].append(y == "")
		var bars := {}
		if y != "":
			for q in qings:
				var v = Multicall.value(r2[at], ["uint256", "uint256"]) if at < r2.size() else null
				at += 1
				if v == null:
					out["error"] = "YUE.Bar for %s at block %d: —" % [BarDeck.short(String(wallets[i])), block]
					out["decks"] = []
					return out
				var hb := BigInt.from_hex(v[0])
				var eb := BigInt.from_hex(v[1])
				if not BigInt.is_zero(hb) or not BigInt.is_zero(eb):
					bars[q] = [hb, eb]
		out["decks"].append(BarDeck.of_bars(bars, block, names))
	out["ok"] = true
	return out


## One wallet's deck at `block` (-1 = the head now): {ok, error, block, deck, no_yue}.
static func deck_of(wallet: String, block := -1) -> Dictionary:
	if block < 0:
		var chain: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Chain")
		block = await chain.refresh_head() if chain else -1
		if block < 0:
			return {"ok": false, "error": "the chain's head: —", "block": -1, "deck": [], "no_yue": false}
	var r: Dictionary = await decks_at([wallet], block)
	return {"ok": r["ok"], "error": r["error"], "block": block, "deck": r["decks"][0] if r["ok"] else [],
		"no_yue": r["no_yue"][0] if r["ok"] else false}
