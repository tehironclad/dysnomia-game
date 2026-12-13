class_name LauQingRead
extends RefCounted
## Reads LauQing (WP 20.13): MAP.New(lau) as an eth_call from the wallet at the head block, one call. Kept per LAU for
## this run (`cached`), so the identity card asks once; `forget` after a founding.

static var _cache: Dictionary = {}  ## lau → LauQing.lookup result


static func cached(lau: String) -> Dictionary:
	return _cache.get(lau.to_lower(), {})


static func forget(lau: String) -> void:
	_cache.erase(lau.to_lower())


static func read(wallet: String, lau: String) -> Dictionary:
	var head: int = await Chain.refresh_head()
	if head < 0:
		return LauQing.lookup(lau, {"ok": false, "kind": "transport", "error": {"message": "chain head unavailable"}}, -1)
	var sim: Dictionary = await Chain.rpc.eth_call(Contracts.MAP, Abi.encode_call("New(address)", [lau.to_lower()]), wallet, head)
	var l := LauQing.lookup(lau, sim, head)
	if String(l["state"]) != "unread":
		_cache[lau.to_lower()] = l
	return l
