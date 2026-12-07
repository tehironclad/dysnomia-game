class_name JourneyArrival
extends RefCounted
## Practice journeys (WP 13.11, Journey, LEARNINGS §77): arriving at the next stop stamps it with the head block, read here
## (eth_getBlockByNumber "latest": its number and hash, one request). A stop is stamped once a new block has come since the
## last stamp: up to TRIES reads, WAIT_S apart. Unread = not stamped ("—"), never a made-up block.

const TRIES := 4
const WAIT_S := 6.0


## Stamps the practice journey's next stop if it is `qing`. {stamped, why, journey, index, block}.
static func stamp_here(host: Node, wallet: String, qing: String) -> Dictionary:
	var j := JourneyBook.current(wallet)
	if not Journey.is_practice(j) or Journey.done(j) or String(Journey.next_stop(j).get("qing", "")) != qing.to_lower():
		return {"stamped": false, "why": "not the next stop", "journey": j}
	var why := "—"
	for t in TRIES:
		var r: Dictionary = await Chain.rpc.get_block("latest")
		if not is_instance_valid(host) or not host.is_inside_tree():
			return {"stamped": false, "why": "left", "journey": j}
		if r.get("ok", false) and r["result"] is Dictionary:
			var b: Dictionary = r["result"]
			var res := JourneyBook.on_arrive(wallet, qing, String(b.get("number", "")).hex_to_int(), String(b.get("hash", "")))
			if res["stamped"]:
				res["block"] = String(b.get("number", "")).hex_to_int()
				return res
			why = String(res["why"])
			if why != "wait for a new block":
				return res
		if t < TRIES - 1:
			await host.get_tree().create_timer(WAIT_S).timeout
	return {"stamped": false, "why": why, "journey": j}
