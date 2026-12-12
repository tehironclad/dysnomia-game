class_name WorldMoves
extends RefCounted
## WORLD's two moves, ready to switch on (WP 6.3, LEARNINGS §114): a take (WORLD.Code at a board cell) and a raid
## (WAR.Faa on a ladder place). Pure: the gate, the exact calls, what a receipt proves, the purse. The writes themselves
## run in the war table through Wallet.send (simulate from the wallet → sign → receipt → the mined tx must equal the
## request) and are then re-read from the chain (the board, the purse) at the receipt's block or later.
##
## Nothing here can run before launch: `gate` says why, with the evidence. It opens only when World watch has verified a
## wired WORLD on chain AND a person has read the launch-day smoke (tools/world_launch_smoke.gd) and written its answers
## into WorldRules.LAUNCH (a block, and Code's argument order). A raid also needs a WAR whose World() is that WORLD
## (World watch reads it) and the H2O it mints (WAR.Water()).

const ZERO_TOPIC := "0x0000000000000000000000000000000000000000000000000000000000000000"


## Pure: may a take be sent? live: World watch's verdict; world: its verified address; launch: WorldRules.LAUNCH.
## {ok, why}. The order must be one the smoke can answer ("registry" | "swapped").
static func gate(live: bool, world: String, launch: Dictionary) -> Dictionary:
	if not live or world == "":
		return {"ok": false, "why": "WORLD is not deployed (World watch has verified no wired WORLD on chain)."}
	if int(launch.get("block", -1)) <= 0:
		return {"ok": false, "why": "WORLD is live, but the launch-day smoke has not been read yet (WorldRules.LAUNCH has no block): Code stays off until a person has checked its argument order on the chain."}
	if not String(launch.get("order", "")) in ["registry", "swapped"]:
		return {"ok": false, "why": "WorldRules.LAUNCH names no argument order the smoke answered (\"registry\" or \"swapped\"): Code stays off."}
	return {"ok": true, "why": "WORLD live and checked at block %d (order: %s)." % [int(launch["block"]), String(launch["order"])]}


## Pure: may a raid be sent? The take's gate, plus a WAR wired to this WORLD and its H2O known.
static func raid_gate(live: bool, world: String, war: String, h2o: String, launch: Dictionary) -> Dictionary:
	var g := gate(live, world, launch)
	if not g["ok"]:
		return g
	if war == "":
		return {"ok": false, "why": "WAR is not deployed (or not wired to this WORLD): no raid to send."}
	if h2o == "":
		return {"ok": false, "why": "WAR's H2O (Water()) did not read: a raid's reward could not be checked, so it stays off."}
	return {"ok": true, "why": "WAR live at %s." % war}


## Pure: the take at board cell (di, dj). centre: Code's two centre arguments (LaunchSmoke.centre_args for the order).
## {to, data, args: [a0, a1, qing], text}.
static func code_tx(world: String, centre: Array, di: int, dj: int, qing: String) -> Dictionary:
	var a := WorldCells.cell_args(centre, di, dj)
	var q := qing.to_lower()
	return {"to": world.to_lower(), "data": Abi.encode_call("Code(int256,int256,address)", [a[0], a[1], q]), "args": [a[0], a[1], q],
		"text": "WORLD.Code(%s, %s, %s)" % [_dec(a[0]), _dec(a[1]), q]}


## Pure: the raid on ladder place `position` of this QING (counted from 1: WorldCells.ladder[i] is position i + 1). {to, data, text}.
static func faa_tx(war: String, qing: String, position: int) -> Dictionary:
	var q := qing.to_lower()
	return {"to": war.to_lower(), "data": Abi.encode_call("Faa(address,uint256)", [q, str(position)]),
		"text": "WAR.Faa(%s, %d)" % [q, position]}


## Pure: the first ladder INDEX at or after `from` that holds a creator (a raid's target; its position is index + 1); -1 when none.
static func next_target(ladder: Array, from: int = 0) -> int:
	var n := ladder.size()
	for k in n:
		var i := (from + k) % n
		if not BigInt.is_zero(BigInt.coerce(ladder[i])):
			return i
	return -1


## Pure: what `token` minted (Transfer from 0x0) to `to` in a receipt; an empty array when nothing.
static func minted(receipt: Dictionary, token: String, to: String) -> PackedInt64Array:
	var sum := PackedInt64Array()
	var want := ZERO_TOPIC.left(26) + to.to_lower().trim_prefix("0x")
	for l in receipt.get("logs", []):
		var t: Array = l.get("topics", [])
		if String(l.get("address", "")).to_lower() != token.to_lower() or t.size() != 3:
			continue
		if String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER or String(t[1]).to_lower() != ZERO_TOPIC or String(t[2]).to_lower() != want:
			continue
		var v := BigInt.from_hex(String(l.get("data", "0x0")))
		sum = v if sum.is_empty() else BigInt.add(sum, v)
	return sum


## Pure: what a take's receipt proves. Status 1 to WORLD; VITUS minted to YOU = "taken" (the cell grew by your Hypobar);
## no mint = "no take" (your roll was below the cell, or 0: Su and Beat still ran). `targets` = who "you" is for this
## WORLD (WorldFlavour.mint_targets, WP 14.7: your wallet and your YUE for Maria's; your wallet for Entropy World). A mint
## to anyone else is not yours: refused. OPEN (LEARNINGS §81): a take with Dione 0 may mint nothing; then it reads "no
## take" and the board's re-read (the cell's value) is what tells.
static func take_verdict(receipt: Dictionary, world: String, vitus: String, targets: Array) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {"ok": false, "why": "the receipt's status is not 1"}
	if String(receipt.get("to", "")).to_lower() != world.to_lower():
		return {"ok": false, "why": "the receipt is not a call to WORLD"}
	var block := String(receipt.get("blockNumber", "0x0")).hex_to_int()
	var cap := WorldCells.capture_in(receipt, vitus)
	if cap.is_empty():
		return {"ok": true, "result": "no take", "block": block, "vitus": PackedInt64Array()}
	var to := String(cap["yue"])
	if not targets.has(to):
		return {"ok": false, "why": "VITUS was minted to %s, not to you" % to}
	return {"ok": true, "result": "taken", "block": block, "vitus": minted(receipt, vitus, to), "to": to}


## Pure: what a raid's receipt proves. Status 1 to WAR; H2O minted to you (`targets`, as a take's) = "struck"; none =
## "dry" (no creator there, or your roll did not beat its mark).
static func raid_verdict(receipt: Dictionary, war: String, h2o: String, targets: Array) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {"ok": false, "why": "the receipt's status is not 1"}
	if String(receipt.get("to", "")).to_lower() != war.to_lower():
		return {"ok": false, "why": "the receipt is not a call to WAR"}
	var block := String(receipt.get("blockNumber", "0x0")).hex_to_int()
	var got := PackedInt64Array()
	for t in targets:
		var m := minted(receipt, h2o, String(t))
		if not m.is_empty():
			got = m if got.is_empty() else BigInt.add(got, m)
	return {"ok": true, "result": "dry" if got.is_empty() else "struck", "block": block, "h2o": got}


## Pure: the purse's calls: your VITUS and H2O wherever this WORLD mints them (`holders`: WorldFlavour.holders, your
## wallet and/or your YUE), WAR's CO2 (one counter for everyone). Missing addresses are left out; `purse_take` keeps
## the order and adds a token's holders together.
static func purse_calls(vitus: String, h2o: String, war: String, holders: Array) -> Array:
	var out: Array = []
	for hd in holders:
		if vitus != "" and String(hd) != "":
			out.append(["vitus", Multicall.make_call(vitus, "balanceOf(address)", [String(hd)])])
	for hd in holders:
		if h2o != "" and String(hd) != "":
			out.append(["h2o", Multicall.make_call(h2o, "balanceOf(address)", [String(hd)])])
	if war != "":
		out.append(["co2", Multicall.make_call(war, "CO2()")])
	return out


## Pure: the purse from the multicall's results: each token summed over its holders. A failed or absent read of any of
## a token's holders leaves that token absent ("—"), never 0 and never a part.
static func purse_take(calls: Array, results: Array, block: int) -> Dictionary:
	var out := {"block": block}
	var failed := {}
	for i in calls.size():
		var k := String(calls[i][0])
		var v = Multicall.value(results[i], ["uint256"]) if i < results.size() else null
		if v == null:
			failed[k] = true
			continue
		var b := BigInt.from_hex(v[0])
		out[k] = b if not out.has(k) else BigInt.add(out[k], b)
	for k in failed:
		out.erase(k)
	return out


static func _dec(h: String) -> String:
	var neg := h.begins_with("-")
	return ("-" if neg else "") + BigInt.to_decimal(BigInt.from_hex(h.trim_prefix("-")))
