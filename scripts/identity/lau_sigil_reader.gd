class_name LauSigilReader
extends RefCounted
## The chain side of the LAU sigil (WP 9.3): the three addresses LauSigil draws.


## Reads a LAU's Shio, Rod and Cone at one block: LAU.On(), then SHIO.Rho().
## {ok, block, lau, shio, rod, cone, error}. Reads with from = wallet.
static func read(lau: String, wallet: String) -> Dictionary:
	var out := {"ok": false, "block": -1, "lau": lau.to_lower(), "shio": "", "rod": "", "cone": "", "error": ""}
	var head: int = await Chain.refresh_head()
	if head < 0:
		out["error"] = "chain head unavailable"
		return out
	out["block"] = head
	var r1: Array = await Chain.multicall.run([Multicall.make_call(lau, "On()")], wallet, head)
	var on = Multicall.value(r1[0], ["address", "address", "uint64", "uint64", "address", "uint64", "uint64", "uint64"])
	if on == null:
		out["error"] = "LAU.On() could not be read"
		return out
	out["shio"] = String(on[4]).to_lower()
	var r2: Array = await Chain.multicall.run([Multicall.make_call(out["shio"], "Rho()")], wallet, head)
	var rho = Multicall.value(r2[0], ["address", "address", "uint256"])
	if rho == null:
		out["error"] = "SHIO.Rho() could not be read"
		return out
	out["rod"] = String(rho[0]).to_lower()
	out["cone"] = String(rho[1]).to_lower()
	out["ok"] = true
	return out
