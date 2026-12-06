class_name TallyBook
extends RefCounted
## The Post Office's tally wall (the Ledger Quarter, 2026-12-06): every AFFECTION payment into this QING, read from
## AFFECTION's own Transfer logs (topics [Transfer, any, QING]) over the last SPAN blocks; one split tally stick each
## (TallyStick). The QING keeps the foil; the payer holds the stock, so your own payments show both halves joined.
## Nothing is drawn without a log: a failed read is "—", an empty window says so.

const SPAN := 600000  ## blocks read back from the head (≈ 70 days at 10 s)
const KEEP := 24      ## sticks on the wall


static func topics(qing: String) -> Array:
	return [Contracts.TOPIC_TRANSFER, null, "0x" + Abi.strip0x(qing).to_lower().lpad(64, "0")]


## Pure: the rows for AFFECTION Transfer logs into `qing`, newest first, at most `keep`:
## [{tx, block, log_index, from, amount_wei}]. Logs from another emitter, topic or receiver are left out.
static func rows_from_logs(logs: Array, qing: String, keep: int = KEEP) -> Array:
	var to := "0x" + Abi.strip0x(qing).to_lower().lpad(64, "0")
	var seen := {}
	var out: Array = []
	for lg in logs:
		if String(lg.get("address", "")).to_lower() != Contracts.AFFECTION:
			continue
		var t: Array = lg.get("topics", [])
		if t.size() < 3 or String(t[0]).to_lower() != Contracts.TOPIC_TRANSFER or String(t[2]).to_lower() != to:
			continue
		var k := LogScanner.log_key(lg)
		if seen.has(k):
			continue
		seen[k] = true
		out.append({
			"tx": String(lg.get("transactionHash", "")).to_lower(),
			"block": String(lg.get("blockNumber", "0x0")).hex_to_int(),
			"log_index": String(lg.get("logIndex", "0x0")).hex_to_int(),
			"from": "0x" + String(t[1]).to_lower().right(40),
			"amount_wei": BigInt.to_decimal(BigInt.from_hex(String(lg.get("data", "0x0")))),
		})
	out.sort_custom(func(a, b): return a["block"] > b["block"] or (a["block"] == b["block"] and a["log_index"] > b["log_index"]))
	return out.slice(0, keep)


## Reads the wall (async): {ok, rows, from_block, to_block} or {ok: false, error}.
static func read(qing: String) -> Dictionary:
	var chain: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Chain")
	if chain == null or qing == "":
		return {"ok": false, "error": "no chain"}
	var head: int = await chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "the chain head could not be read"}
	var from := maxi(0, head - SPAN)
	var scanner: LogScanner = chain.get("logs")
	var r: Dictionary = await scanner.scan(Contracts.AFFECTION, topics(qing), from, head)
	if not r["ok"]:
		return {"ok": false, "error": "eth_getLogs failed"}
	return {"ok": true, "rows": rows_from_logs(r["logs"], qing), "from_block": from, "to_block": head}
