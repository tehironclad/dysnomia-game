class_name ClaimRun
extends RefCounted
## Claim ×N, sent (WP 31.2, LEARNINGS §185): the one place a claim is built, checked, signed and proven, shared by the war
## table's button and the plaza's painting. ClaimBatch.tx → ClaimBatch.verify (right before the wallet sees it) →
## Wallet.send (it simulates from your wallet, signs, checks the mined transaction is this one and reads the receipt) →
## ClaimBatch.verdict (each take proven by its VITUS mint). Nothing here guesses: a failure says which step.


## → {ok, words, taken (-1 unknown, 0 none, n), block, hash}. territory: the town's registry record; cells: [Vector2i].
static func send(territory: Dictionary, cells: Array) -> Dictionary:
	if cells.is_empty():
		return {"ok": false, "words": "nothing painted to claim", "taken": 0}
	var world := String(World.address_of("WORLD"))
	var vitus := String(World.point("WORLD", "vitus"))
	if world == "" or vitus == "" or int(WorldRules.LAUNCH.get("block", -1)) <= 0:
		return {"ok": false, "words": "WORLD is not read as live here", "taken": 0}
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var centre := LaunchSmoke.centre_args(String(WorldRules.LAUNCH["order"]), lat_w, lon_w)
	var q := String(territory.get("address", "")).to_lower()
	var t := ClaimBatch.tx(world, centre, cells, q)
	var bad := ClaimBatch.verify(String(t.get("to", "")), String(t.get("data", "")), world, centre, q, cells.size())
	if t.is_empty() or bad != "":
		return {"ok": false, "words": "not sent: the claim did not check out (%s); the game's bug, not yours" % bad, "taken": 0}
	var label := "Claim ×%d at %s" % [cells.size(), String(territory.get("name", "a QING"))]
	var res: Dictionary = await Wallet.send(label, String(t["to"]), String(t["data"]))
	if not res.get("ok", false):
		return {"ok": false, "words": String(res.get("message", "not sent")), "taken": 0}
	var mined := {"to": String(t["to"]), "from": String(Session.wallet).to_lower(), "input": String(t["data"]), "hash": String(res["hash"])}
	var v := ClaimBatch.verdict(mined, res["receipt"], world, vitus, cells.size())
	return {"ok": true, "words": "%s · block %d (tx %s)" % [String(v["words"]), int(res["block"]), String(res["hash"]).left(12)],
		"taken": int(v["taken"]), "block": int(res["block"]), "hash": String(res["hash"])}
