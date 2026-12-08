class_name TournamentRead
extends RefCounted
## Her tournament, read (WP 17.3, LEARNINGS §104): what BearTournament needs from the chain, and nothing else.
##
## `draw_now`: the bears present (you + the signed-in players here on the game server: the server verified their wallets)
## → CHAN.Yan(wallet) → YUE.Bar(this QING), both in Multicall3 at ONE head block, and that block's hash; her five Court
## bears play the shipped snapshot's cards (the same on every copy of this build, so anyone can replay them).
## `replay_line`: a posted `🧸 bears v1 …` line back to its bracket: each player's code (the first 8 hex of a wallet)
## matched against the wallets this machine knows (the known players, the speaker, you, the players here), their bars
## read at the line's block, the house's cards only if this build ships the snapshot the line names; else "—".
## Unread is never zero: a failed read says which, and nothing is drawn from it.


## `wallets` → {ok, error, block, rows: [{wallet, hypobar, epibar}], no_yue: [wallet]}: their YUE.Bar(`qing`) at `block`
## (−1 = the head now). A wallet with no YUE has no bars anywhere (no_yue); one whose bars here are zero is not a row.
static func bars_at(qing: String, wallets: Array, block := -1) -> Dictionary:
	var out := {"ok": false, "error": "", "block": block, "rows": [], "no_yue": []}
	if block < 0:
		block = await Chain.refresh_head()
		if block < 0:
			out["error"] = "the chain's head: —"
			return out
	out["block"] = block
	if wallets.is_empty():
		out["ok"] = true
		return out
	var c1: Array = []
	for w in wallets:
		c1.append(Multicall.make_call(Contracts.CHAN, "Yan(address)", [String(w)]))
	var r1: Array = await Chain.multicall.run(c1, "", block)
	var yues: Array = []
	for i in wallets.size():
		var v = Multicall.value(r1[i], ["address"]) if i < r1.size() else null
		if v == null:
			out["error"] = "CHAN.Yan(%s) at block %d: —" % [BearTournament.short(String(wallets[i])), block]
			return out
		var y := String(v[0]).to_lower()
		if y == "" or BigInt.is_zero(BigInt.from_hex(y)):
			out["no_yue"].append(String(wallets[i]).to_lower())
		else:
			yues.append([String(wallets[i]).to_lower(), y])
	if yues.is_empty():
		out["ok"] = true
		return out
	var c2: Array = []
	for p in yues:
		c2.append(Multicall.make_call(String(p[1]), "Bar(address)", [qing]))
	var r2: Array = await Chain.multicall.run(c2, "", block)
	for i in yues.size():
		var v = Multicall.value(r2[i], ["uint256", "uint256"]) if i < r2.size() else null
		if v == null:
			out["error"] = "YUE.Bar(QING) for %s at block %d: —" % [BearTournament.short(String(yues[i][0])), block]
			return out
		var hb := BigInt.from_hex(v[0])
		var eb := BigInt.from_hex(v[1])
		if not BigInt.is_zero(hb) or not BigInt.is_zero(eb):
			out["rows"].append({"wallet": yues[i][0], "hypobar": hb, "epibar": eb})
	out["ok"] = true
	return out


## The block's hash ("" unread): BlockClock (eth_getBlockByNumber, cached).
static func hash_of(block: int) -> String:
	var b: Dictionary = await BlockClock.read(block)
	return String(b.get("hash", ""))


## Her house: her Court bears with Dysnomia's cards from the shipped snapshot. {block, bears} ({-1, []} when none ships).
static func house() -> Dictionary:
	var recs := DevelopmentSnapshot.shipped_records()
	var block := DevelopmentSnapshot.shipped_block()
	if recs.is_empty() or block <= 0:
		return {"block": -1, "bears": []}
	return {"block": block, "bears": BearTournament.house_bears(BarDeck.of_snapshot(recs, names_of(recs.keys())))}


## Draws a bracket now in `qing`: {ok, why, t, field, out, house_block, block}. `present`: the wallets here.
static func draw_now(qing: String, qing_name: String, present: Array, names: Dictionary = {}) -> Dictionary:
	var res := {"ok": false, "why": "", "t": {}, "field": [], "out": [], "house_block": -1, "block": -1}
	var b: Dictionary = await bars_at(qing, present)
	res["block"] = int(b["block"])
	if not bool(b["ok"]):
		res["why"] = String(b["error"])
		return res
	var p := BearTournament.player_bears(present, b["rows"], int(b["block"]), qing, qing_name, names)
	var out: Array = p["out"]
	for w in b["no_yue"]:
		for o in out:
			if String(o["wallet"]) == String(w):
				o["why"] = "no YUE yet: Play makes one, then one Su here deals a card"
	res["out"] = out
	var h := house()
	res["house_block"] = int(h["block"])
	var field := BearTournament.entrants(p["bears"], h["bears"])
	res["field"] = field
	var hash := await hash_of(int(b["block"]))
	var t := BearTournament.draw(field, int(b["block"]), hash)
	res["t"] = t
	res["ok"] = bool(t["ok"])
	res["why"] = String(t.get("why", ""))
	return res


## A posted line replayed: {ok, why, t, champion_ok, field, parsed}. `known`: wallets this machine may match codes to.
## `line_block`: the block the line was mined in (> 0): a draw must come before its line, or it was drawn knowing the hash.
static func replay_line(text: String, qing: String, qing_name: String, known: Array, names: Dictionary = {}, line_block := -1) -> Dictionary:
	var parsed := BearTournament.parse(text)
	var res := {"ok": false, "why": "", "t": {}, "champion_ok": false, "field": [], "parsed": parsed}
	if parsed.is_empty():
		res["why"] = "not a bracket line"
		return res
	var block := int(parsed["block"])
	if line_block > 0 and block >= line_block:
		res["ok"] = true
		res["why"] = "drawn at block %d but posted in block %d: a draw comes before its line" % [block, line_block]
		return res
	var m := match_codes(parsed["ids"], known)
	if not String(m["why"]).is_empty():
		res["why"] = String(m["why"])
		return res
	var cards := {}
	var house_ids: Array = parsed["ids"].filter(func(c): return BearTournament.HOUSE_IDS.has(c))
	if not house_ids.is_empty():
		var h := house()
		if int(h["block"]) != int(parsed["house_block"]):
			res["why"] = "the house played the snapshot of block %d; this build ships block %d: —" % [int(parsed["house_block"]),
				int(h["block"])]
			return res
		for hb in h["bears"]:
			cards[String(hb["id"])] = hb["card"]
	var wallets: Array = m["wallets"].values()
	var b: Dictionary = await bars_at(qing, wallets, block)
	if not bool(b["ok"]):
		res["why"] = String(b["error"])
		return res
	var by_wallet := {}
	for r in b["rows"]:
		by_wallet[String(r["wallet"])] = r
	var field: Array = []
	for c in parsed["ids"]:
		if BearTournament.HOUSE_IDS.has(c):
			if not cards.has(c):
				res["why"] = "%s is not in this build's house: —" % c
				return res
			for hb in house()["bears"]:
				if String(hb["id"]) == String(c):
					field.append({"id": c, "kind": "house", "name": hb["name"], "card": hb["card"]})
			continue
		var w := String(m["wallets"][c])
		if not by_wallet.has(w):
			res["why"] = "%s had no bars here at block %d: the line can't be right" % [BearTournament.short(w), block]
			return res
		var r: Dictionary = by_wallet[w]
		var card := BarDeck.card(qing, qing_name, r["hypobar"], r["epibar"], block, w)
		cards[c] = card
		field.append({"id": c, "kind": "player", "wallet": w, "name": String(names.get(w, BearTournament.short(w))), "card": card})
	var hash := await hash_of(block)
	var rp := BearTournament.replay(parsed, hash, cards)
	rp["field"] = field
	rp["parsed"] = parsed
	return rp


## Pure: each player code in `codes` → a wallet from `known` whose first 8 hex it is. {wallets: {code: wallet}, why}:
## why names the first code this machine can't place ("—": unknown here, never a guess) or two wallets that share it.
static func match_codes(codes: Array, known: Array) -> Dictionary:
	var by := {}
	for w0 in known:
		var w := String(w0).to_lower()
		if w.length() != 42:
			continue
		var c := w.substr(2, 8)
		if by.has(c) and String(by[c]) != w:
			by[c] = ""  # two wallets share it: ambiguous
		elif not by.has(c):
			by[c] = w
	var out := {}
	for c in codes:
		if BearTournament.HOUSE_IDS.has(c):
			continue
		if not by.has(c):
			return {"wallets": out, "why": "who is %s…? not a wallet this machine knows: —" % c}
		if String(by[c]) == "":
			return {"wallets": out, "why": "%s… is two wallets this machine knows: —" % c}
		out[c] = by[c]
	return {"wallets": out, "why": ""}


## The wallets this machine can match a line's codes to: you, the speaker, the known players, the players here.
static func known_wallets(extra: Array = []) -> Array:
	var out := {}
	for w in extra:
		if String(w).length() == 42:
			out[String(w).to_lower()] = true
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root if tree else null
	var players: Node = root.get_node_or_null("Players") if root else null
	if players and players.has_method("all"):
		for p in players.all():
			out[String(p.get("wallet", "")).to_lower()] = true
	for w in present_wallets():
		out[w] = true
	out.erase("")
	return out.keys()


## The wallets here now: yours (Session) and the signed-in players in this room on the game server (never guests).
static func present_wallets() -> Array:
	var out: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root if tree else null
	if root == null:
		return out
	var s: Node = root.get_node_or_null("Session")
	if s and String(s.get("wallet")) != "":
		out.append(String(s.get("wallet")).to_lower())
	var net: Node = root.get_node_or_null("Net")
	var cl = net.get("client") if net else null
	if cl != null:
		for id in cl.peers:
			var pr: Dictionary = cl.peers[id]
			var w := String(pr.get("wallet", "")).to_lower()
			if w.length() == 42 and not bool(pr.get("guest", false)) and not out.has(w):
				out.append(w)
	return out


## The chain's names for territories (the Registry), {address: name}.
static func names_of(addrs: Array) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var reg: Node = tree.root.get_node_or_null("Registry") if tree else null
	var out := {}
	if reg == null:
		return out
	for a in addrs:
		var t: Dictionary = reg.get_territory(String(a))
		if not t.is_empty():
			out[String(a).to_lower()] = String(t.get("name", ""))
	return out
