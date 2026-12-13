class_name InstarRead
extends RefCounted
## RING.Eta() from your wallet (WP 20.8, LEARNINGS §128): one eth_call at the wagon's block (from = the wallet: RING reads
## tx.origin), never sent. Its answer decides her chrysalis (Instars.eta_of). Cached per wallet + block; a failed read is
## not kept (asked again next time), and is "unread", never "reverts".

static var _cache := {}  ## "wallet|block" → Instars.eta_of(…)


static func cached(wallet: String, block: int) -> Dictionary:
	return _cache.get("%s|%d" % [wallet.to_lower(), block], {})


static func read(wallet: String, block: int) -> Dictionary:
	if wallet == "":
		return {"state": "unread", "why": "no wallet"}
	var key := "%s|%d" % [wallet.to_lower(), block]
	if _cache.has(key):
		return _cache[key]
	var tag := ("0x%x" % block) if block >= 0 else "latest"
	var r: Dictionary = await Chain.rpc.eth_call(Contracts.RING, Contracts.SELECTORS["Eta()"], wallet.to_lower(), tag)
	var e := Instars.eta_of(r)
	if String(e["state"]) != "unread":
		_cache[key] = e
	return e
