class_name DescentRead
extends RefCounted
## The reads behind her descent (WP 20.6, Descent has the rules): one call a hop, in order, each at the block pinned
## when the lift set off; her six numbers in one Multicall at that block; your LAU's Rod and Cone with their Channels
## (QfnReader, one block) and SHA.React(Pi, Theta) as an eth_call. Read-only: nothing is signed or sent. Autoloads are
## looked up at run time.


static func head() -> int:
	return await Chain.refresh_head()


## Hop k from `from_addr` at `block` → Descent.parse_hop's answer.
static func hop(k: int, from_addr: String, block: int) -> Dictionary:
	var rs: Array = await Chain.multicall.run([Multicall.make_call(from_addr, String(Descent.HOPS[k]["call"]))], "", block)
	return Descent.parse_hop(k, rs[0] if rs.size() > 0 and rs[0] is Dictionary else {})


## Her six numbers at `block` (Descent.LIGHTS order; null unread).
static func lights(block: int) -> Array:
	var calls: Array = []
	for n in Descent.LIGHTS:
		calls.append(Multicall.make_call(Contracts.REACTIONS_LIB, String(n) + "()"))
	return Descent.parse_lights(await Chain.multicall.run(calls, "", block))


## Your LAU's Rod and Cone at `block`: {ok, rod, cone, rod_channel, cone_channel, block, why}.
static func yours(lau: String, wallet: String, block: int) -> Dictionary:
	if lau == "":
		return {"ok": false, "why": "no LAU: connect a wallet with a LAU to strike its Rod and Cone"}
	var r: Dictionary = await QfnReader.read(lau, wallet, block)
	if r.get("rod") == null or r.get("cone") == null:
		return {"ok": false, "why": String(r.get("error", "your LAU's Rod and Cone could not be read")), "block": block}
	var ci := QfnReactor.FA.find("Channel")
	return {"ok": true, "rod": String(r["rod"]), "cone": String(r["cone"]), "block": block,
		"rod_channel": QfnReactor.num(r["R"][ci]) if r.get("R") is Array else null,
		"cone_channel": QfnReactor.num(r["C"][ci]) if r.get("C") is Array else null}


## SHA.React(Pi, Theta) at `block`, as a call (from your wallet, as the site's simulation does) → Descent.parse_react.
static func strike(sha: String, pi: int, theta: int, wallet: String, block: int) -> Dictionary:
	var r: Dictionary = await Chain.rpc.eth_call(sha, Abi.encode_call("React(uint64,uint64)", [pi, theta]), wallet, block)
	return Descent.parse_react(r)
