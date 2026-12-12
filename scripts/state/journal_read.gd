class_name JournalRead
extends RefCounted
## Reads your journal (WP 20.14): LAU.On().Shio at the head (QfnReader.shio_of), then the SHIO's LogEvent lines over the
## whole chain in one eth_getLogs with its address (the site's way, as LauFinder's), else in LogScanner windows from
## LauFinder.FALLBACK_FROM (no LAU is older). Cached per LAU for the run. {ok, block, shio, lines, error}.

static var _cache: Dictionary = {}  ## lau → the last good read


static func cached(lau: String) -> Dictionary:
	return _cache.get(lau.to_lower(), {})


static func read(wallet: String, lau: String) -> Dictionary:
	var out := {"ok": false, "block": -1, "shio": "", "lines": [], "error": ""}
	if lau == "":
		out["error"] = "no LAU"
		return out
	var head: int = await Chain.refresh_head()
	out["block"] = head
	if head < 0:
		out["error"] = "the chain's head block not read"
		return out
	var r1: Array = await Chain.multicall.run([Multicall.make_call(lau, "On()")], wallet, head)
	var shio := QfnReader.shio_of(r1[0]) if not r1.is_empty() else ""
	if shio == "":
		out["error"] = "LAU.On() gave no SHIO"
		return out
	out["shio"] = shio
	var logs: Array = []
	var g: Dictionary = await Chain.rpc.request("eth_getLogs", [{"address": shio, "topics": [Contracts.TOPIC_VOID_CHAT], "fromBlock": "0x0", "toBlock": "0x%x" % head}])
	if g.get("ok", false) and g.get("result") is Array:
		logs = g["result"]
	else:
		var s: Dictionary = await Chain.logs.scan(shio, [Contracts.TOPIC_VOID_CHAT], LauFinder.FALLBACK_FROM, head)
		if not s["ok"]:
			out["error"] = "your SHIO's lines were read only to block %d" % int(s.get("scanned_to", -1))
			return out
		logs = s["logs"]
	out["lines"] = Journal.lines(logs, shio)
	out["ok"] = true
	_cache[lau.to_lower()] = out
	return out
