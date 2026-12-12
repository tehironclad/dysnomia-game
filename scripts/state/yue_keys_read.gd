class_name YueKeysRead
extends RefCounted
## Reads Keys to your YUE (WP 20.1, LEARNINGS §117; rules in YueKeys): CHAN's opt-in logs (one eth_getLogs over the
## whole chain as the site does, else slices from FALLBACK_FROM), then CHAN.OptedIn(yue, c) for every candidate in one
## Multicall3 call pinned to the head block read first. No batches. A failed read is "—", never "none allowed".

const FALLBACK_FROM := 22_000_000  ## before the first opt-in seen (23,601,192) and the first LAU (22,815,864)
const SLICE := 2_000_000


## {ok, block, has_yue, history, last, now: {contract: bool}, cands, error}.
static func read(wallet: String, yue: String) -> Dictionary:
	wallet = wallet.to_lower()
	yue = yue.to_lower()
	if wallet.length() != 42:
		return {"ok": false, "error": "no wallet"}
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "the head block could not be read"}
	var logs = await _logs(head)
	if logs == null:
		return {"ok": false, "block": head, "error": "CHAN's opt-in logs could not be read"}
	var hist := YueKeys.history(logs, wallet, yue)
	var last := YueKeys.latest(hist)
	var has_yue := yue.length() == 42 and not BigInt.is_zero(BigInt.from_hex(yue))
	var out := {"ok": true, "block": head, "has_yue": has_yue, "history": hist, "last": last, "now": {}, "cands": []}
	if not has_yue:
		return out
	var cands := YueKeys.candidates(last, YueKeys.known())
	out["cands"] = cands
	var calls: Array = []
	for c in cands:
		calls.append(Multicall.make_call(Contracts.CHAN, "OptedIn(address,address)", [yue, c]))
	var res: Array = await Chain.multicall.run(calls, "", head)
	for i in cands.size():
		if i >= res.size() or res[i] == null:
			continue
		var v = Multicall.value(res[i], ["bool"])
		if v != null:
			out["now"][cands[i]] = bool(v[0])
	return out


static func _logs(head: int):
	var topics := [Contracts.TOPIC_OPT_IN]
	var r: Dictionary = await Chain.rpc.get_logs(Contracts.CHAN, topics, 0, head)
	if r.get("ok", false) and r.get("result") is Array:
		return r["result"]
	var all: Array = []
	var from := FALLBACK_FROM
	while from <= head:
		var to := mini(from + SLICE - 1, head)
		var part: Dictionary = await Chain.rpc.get_logs(Contracts.CHAN, topics, from, to)
		if not part.get("ok", false) or not (part.get("result") is Array):
			return null
		all.append_array(part["result"])
		from = to + 1
	return all
