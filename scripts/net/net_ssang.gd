class_name NetSsang
extends RefCounted
## Ssang over the game server (WP 23.4, LEARNINGS §146, docs/SERVER.md §8j): the keys of a live "ssang" match, passed
## between its two players. The match itself is an ordinary invite and NetMatch record (sit, concede, the "final" move,
## C_RESULT); only the keys, sixty a second, go here, because they are not moves for the log: the server neither keeps nor
## judges them, it checks that the sender plays that live match and passes them to the other player, in order.
##
##   C_SSANG (client → server) [83] json {match, from, bits, h}: my keys for steps from … from + len(bits) − 1 ("0"/"1"),
##                                       and [[step, number], …]: my game's state numbers (SsangLockstep.CHECK)
##   S_SSANG (server → client) [124] json {match, by: 0|1, from, bits, h}
##
## Each machine plays a step only when both players' keys for it are here (SsangLockstep); a key is never guessed.

const C_SSANG := 83
const S_SSANG := 124
## Listed in S_WELCOME "features".
const FEATURES := ["ssang", "ladder"]  ## ladder: the Ssang ladder (WP 23.5, SsangLadder)
const SIZES := {C_SSANG: 600}
const SENDER_RATE := 30.0   ## C_SSANG a second (twenty a second is the pace; catching up after a stall goes faster)
const SENDER_BURST := 60.0


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() <= int(SIZES[int(msg[0])])


static func msg(match_id: String, body: Dictionary) -> PackedByteArray:
	return NetProto.json_msg(C_SSANG, {"match": match_id, "from": int(body.get("from", 0)), "bits": String(body.get("bits", "")),
		"h": body.get("h", [])})


## A C_SSANG / S_SSANG body, cleaned: {match, from, bits, h (+ by)}; {} when it is not one.
static func clean(b: Dictionary) -> Dictionary:
	var id := NetProto.str_of(b.get("match", "")).left(16)
	var bits := NetProto.str_of(b.get("bits", ""))
	var from := NetProto.int_of(b.get("from", -1), -1)
	if id == "" or from < 0 or from > 10000000 or bits.length() > SsangLockstep.MAX_BITS:
		return {}
	for ch in bits:
		if ch != "0" and ch != "1":
			return {}
	var h: Array = []
	if b.get("h") is Array:
		for e in (b["h"] as Array).slice(0, 4):
			if e is Array and e.size() == 2 and (e[0] is int or e[0] is float) and (e[1] is int or e[1] is float) \
					and absf(float(e[0])) <= 10000000.0 and absf(float(e[1])) <= 2147483647.0:
				h.append([int(e[0]), int(e[1])])
	var out := {"match": id, "from": from, "bits": bits, "h": h}
	if b.has("by"):
		var by := NetProto.int_of(b.get("by", -1), -1)
		if by != 0 and by != 1:
			return {}
		out["by"] = by
	return out
