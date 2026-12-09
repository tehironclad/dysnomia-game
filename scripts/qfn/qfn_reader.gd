class_name QfnReader
extends RefCounted
## WP 10.5: a LAU's reactor pair read from the chain for QfnReactor.build (LEARNINGS §37). Read-only, the same
## route as the site's lib/qfn-reactor.js read(): LAU.On().Shio, then SHIO.Rho() → (Rod, Cone, Barn), then both
## SHA.View()s and both SHA.Dynamo()s in ONE Multicall3 call; every call pinned to the one head block.
## A step that fails leaves its numbers null and says why in `error`; QfnReactor.build then shows "—" and no
## check as passed. Nothing is invented.

const ON_TYPES := ["address", "address", "uint64", "uint64", "address", "uint64", "uint64", "uint64"]
const RHO_TYPES := ["address", "address", "uint256"]
const VIEW_N := 13  ## SHA.View(): 13 uint64 words, in QfnReactor.FA order


## {kind, lau, shio, rod, cone, barn, R, C, dynamo: {rod, cone}, block, error}: the read QfnReactor.build takes.
static func empty(lau: String) -> Dictionary:
	return {"kind": "lau", "lau": lau.to_lower(), "shio": null, "rod": null, "cone": null, "barn": null,
		"R": null, "C": null, "dynamo": {"rod": null, "cone": null}, "block": null, "error": ""}


## LAU.On()'s answer → the Shio's address, or "" (a failed or short answer, or the zero address).
static func shio_of(result: Dictionary) -> String:
	var on = Multicall.value(result, ON_TYPES)
	if on == null:
		return ""
	var a := String(on[4]).to_lower()
	return "" if _zero(a) else a


## SHIO.Rho()'s answer → [rod, cone, barn (hex string)], or [] unless it is exactly (Rod, Cone, Barn): YANG.Rho()
## also answers Rho() with 24 words, and is not a SHIO.
static func rho_of(result: Dictionary) -> Array:
	if not result.get("ok", false) or Abi.strip0x(String(result.get("data", ""))).length() != 64 * 3:
		return []
	var rho = Multicall.value(result, RHO_TYPES)
	if rho == null:
		return []
	var rod := String(rho[0]).to_lower()
	var cone := String(rho[1]).to_lower()
	if _zero(rod) or _zero(cone):
		return []
	return [rod, cone, String(rho[2])]


## A View() answer → its 13 words (hex strings), or null.
static func view_of(result: Dictionary):
	var types := []
	for i in VIEW_N:
		types.append("uint64")
	return Multicall.value(result, types)


## A Dynamo() answer → its word (hex string), or null.
static func dynamo_of(result: Dictionary):
	var d = Multicall.value(result, ["uint64"])
	return null if d == null else d[0]


## The poles' four answers (Rod.View, Cone.View, Rod.Dynamo, Cone.Dynamo) folded into `out`.
static func fold_poles(out: Dictionary, results: Array) -> Dictionary:
	out["R"] = view_of(results[0]) if results.size() > 0 else null
	out["C"] = view_of(results[1]) if results.size() > 1 else null
	out["dynamo"] = {"rod": dynamo_of(results[2]) if results.size() > 2 else null,
		"cone": dynamo_of(results[3]) if results.size() > 3 else null}
	if out["R"] == null or out["C"] == null:
		out["error"] = "SHA.View() could not be read"
	return out


## Reads `lau`'s reactor pair at the head block (or at `block`, e.g. a printed plate's), with from = `wallet`
## (harmless here; the game's reads all pass it).
static func read(lau: String, wallet: String = "", block: int = -1) -> Dictionary:
	var out := empty(lau)
	if not is_addr(lau):
		out["error"] = "not an address"
		return out
	var head: int = block if block >= 0 else await Chain.refresh_head()
	if head < 0:
		out["error"] = "chain head unavailable"
		return out
	out["block"] = head
	var r1: Array = await Chain.multicall.run([Multicall.make_call(lau, "On()")], wallet, head)
	out["shio"] = shio_of(r1[0])
	if out["shio"] == "":
		out["shio"] = null
		out["error"] = "LAU.On() gave no Shio"
		return out
	var r2: Array = await Chain.multicall.run([Multicall.make_call(out["shio"], "Rho()")], wallet, head)
	var rho := rho_of(r2[0])
	if rho.is_empty():
		out["error"] = "SHIO.Rho() gave no Rod and Cone"
		return out
	out["rod"] = rho[0]
	out["cone"] = rho[1]
	out["barn"] = rho[2]
	var r3: Array = await Chain.multicall.run([
		Multicall.make_call(rho[0], "View()"), Multicall.make_call(rho[1], "View()"),
		Multicall.make_call(rho[0], "Dynamo()"), Multicall.make_call(rho[1], "Dynamo()")], wallet, head)
	return fold_poles(out, r3)


## One line per check for a panel or a tool: "✓ Tune  ✓ Bond … (6 / 6, block N)"; "—" before a read.
static func lanes_line(d: Dictionary) -> String:
	if d.is_empty() or d.get("block") == null:
		return "—"
	var parts := PackedStringArray()
	for l in d.lanes:
		var st := QfnReactor.step_of(String(l.key), String(l.name))   # her SHA step, where its name differs
		parts.append("%s %s%s" % ["✓" if l.ok == true else ("✗" if l.ok == false else "·"), l.name,
			(" (her %s)" % st) if st != "" and not String(l.name).contains(st) else ""])
	return "%s   (%d / %d, block %d)" % ["  ".join(parts), d.passed, d.lanes.size(), int(d.block)]


static func is_addr(a: String) -> bool:
	return a.length() == 42 and a.to_lower().begins_with("0x") and a.substr(2).is_valid_hex_number(false)


static func _zero(a: String) -> bool:
	return a == "" or a == "0x0000000000000000000000000000000000000000"
