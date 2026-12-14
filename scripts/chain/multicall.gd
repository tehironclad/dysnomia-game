class_name Multicall
extends RefCounted
## Batched reads through Multicall3.aggregate3 (one eth_call per chunk).
## ≤ CHUNK calls per eth_call, ≤ PARALLEL chunks in flight.
##
## Each call: {target: "0x…", data: "0x…", allow_failure: bool = true}.
## Result per call, in order: {ok: bool, data: "0x…"}; if the whole chunk
## failed: {ok: false, data: "", chunk_error: <rpc failure dictionary>}.

const CHUNK := 300
const PARALLEL := 6

var rpc: Rpc


func _init(p_rpc: Rpc) -> void:
	rpc = p_rpc


static func encode(calls: Array) -> String:
	var tuples: Array = []
	for c in calls:
		tuples.append([c["target"], c.get("allow_failure", true), c["data"]])
	return Contracts.selector("aggregate3((address,bool,bytes)[])") \
		+ Abi.encode(["(address,bool,bytes)[]"], [tuples])


static func decode(return_data: String) -> Array:
	var out: Array = []
	var dec := Abi.decode(["(bool,bytes)[]"], return_data)
	if dec.is_empty():
		return out  # empty return data: a failed read, never a list of fake results
	for pair in dec[0]:
		out.append({"ok": pair[0], "data": pair[1]})
	return out


## Pure: the calls inside aggregate3 calldata ([{target, allow_failure, data}]), or [] when `data` is not an
## aggregate3 call in its one canonical encoding (decoded, re-encoded and compared byte for byte). What the game checks
## before it asks a wallet to sign a batch (Wallet.call_refusal, Stoke.verify).
static func decode_calls(data: String) -> Array:
	var d := data.strip_edges().to_lower()
	var sel := Contracts.selector("aggregate3((address,bool,bytes)[])").to_lower()
	if not d.begins_with(sel) or d.length() <= sel.length():
		return []
	var dec := Abi.decode(["(address,bool,bytes)[]"], "0x" + d.substr(sel.length()))
	if dec.is_empty() or not (dec[0] is Array):
		return []
	var out: Array = []
	for t in dec[0]:
		if not (t is Array) or t.size() != 3:
			return []
		out.append({"target": String(t[0]).to_lower(), "allow_failure": bool(t[1]), "data": String(t[2]).to_lower()})
	if out.is_empty() or encode(out).to_lower() != d:
		return []
	return out


## Runs every call; `from` matters for tx.origin-keyed reads. `block` may be a
## {"blockHash": …} pin so all chunks read the same state.
func run(calls: Array, from: String = "", block = "latest") -> Array:
	var results: Array = []
	results.resize(calls.size())
	var chunks: Array = []
	for start in range(0, calls.size(), CHUNK):
		chunks.append([start, calls.slice(start, mini(start + CHUNK, calls.size()))])
	var state := {"next": 0}
	var waiter := _Waiter.new()
	for i in mini(PARALLEL, chunks.size()):
		_run_worker(chunks, state, results, from, block, waiter)
	if chunks.size() > 0:
		await waiter.finished
	return results


class _Waiter:
	extends RefCounted
	signal finished
	var active := 0


func _run_worker(chunks: Array, state: Dictionary, results: Array, from: String, block, waiter: _Waiter) -> void:
	waiter.active += 1
	while state["next"] < chunks.size():
		var chunk: Array = chunks[state["next"]]
		state["next"] += 1
		var start: int = chunk[0]
		var part: Array = chunk[1]
		var r := await rpc.eth_call(Contracts.MULTICALL3, encode(part), from, block)
		if r["ok"]:
			var decoded := decode(r["result"])
			for j in mini(decoded.size(), part.size()):
				results[start + j] = decoded[j]
			# A short or empty answer ("0x" from a node mid-restart) fills nothing: those calls failed, never null (2026-12-14)
			for j in range(decoded.size(), part.size()):
				results[start + j] = {"ok": false, "data": "", "chunk_error": {"ok": false, "kind": "decode",
					"error": {"message": "the node's answer held %d of %d results" % [decoded.size(), part.size()]}}}
		else:
			for j in part.size():
				results[start + j] = {"ok": false, "data": "", "chunk_error": r}
	waiter.active -= 1
	if waiter.active == 0:
		waiter.finished.emit()


## Helper: build a call for a known signature.
static func make_call(target: String, signature: String, args: Array = [], allow_failure: bool = true) -> Dictionary:
	return {"target": target, "data": Abi.encode_call(signature, args), "allow_failure": allow_failure}


## Helper: decode one result, or null if it failed / is too short.
static func value(result: Dictionary, out_types: Array):
	if not result.get("ok", false):
		return null
	var d: String = result["data"]
	if Abi.strip0x(d).length() < 64 * out_types.size():
		return null
	return Abi.decode(out_types, d)
