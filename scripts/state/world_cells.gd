class_name WorldCells
extends RefCounted
## WORLD's cells round a QING, read from the chain (Phase 14.3, LEARNINGS §81). Only with a WORLD that World watch has
## verified as wired (World.address_of("WORLD")); before launch nothing here runs and the war table stays PREVIEW.
## One Multicall3 call at one block reads:
##   Bun(lat, lon, QING) for the 17 × 17 board (the cell's value; 0 = never taken),
##   Buzz(lat, coder, QING) for each board latitude (your creator credit there; the coder is your YUE for Maria's WORLD,
##   your wallet for Entropy World: WorldFlavour.coder, WP 14.7),
##   Tail(QING, 1 … LADDER_MAX) (the creator ladder a raid aims at; 0 = no creator at that place). Positions count from 1
##   (WP 14.7): `ladder[i]` is position i + 1.
## Who took a cell last is not stored on chain. It comes from Code transactions: the site's /api/world-claims lists the
## latest Code per cell (an accelerator), and a cell is shown as taken by someone only when that tx's receipt holds VITUS's
## mint to their YUE (`capture_in`). Unread is "—", never 0.
## Board axes: di along Code's first argument (Latitude), dj along its second, from the centre `LaunchSmoke.centre_args`
## gives for WorldRules.LAUNCH.order.

const LADDER_MAX := 32
const ZERO_TOPIC := "0x0000000000000000000000000000000000000000000000000000000000000000"

var ok := false
var why := ""
var block := -1
var centre: Array = []  ## [arg0, arg1] signed hex
var cells := {}  ## "di,dj" → PackedInt64Array (Bun)
var credit := {}  ## di → PackedInt64Array (your Buzz at that latitude)
var ladder: Array = []  ## PackedInt64Array per position (Tail); absent past a failed read
var captures := {}  ## "di,dj" → {yue, block, tx[, wallet]} (verified by the receipt's VITUS mint)
var world_addr := ""
var hill: Array = []  ## WorldClaims.hill for this QING (the chain's index only)
var claims_note := ""  ## where the takes came from


static func key(di: int, dj: int) -> String:
	return "%d,%d" % [di, dj]


## Pure: a signed value plus a small offset, as signed hex.
static func signed_add(v, k: int) -> String:
	var p := BigInt.from_signed(v)
	var neg: bool = p[0]
	var m: PackedInt64Array = p[1]
	var kk := BigInt.from_int(absi(k))
	if BigInt.is_zero(m):
		neg = false
	var out_neg := neg
	var out: PackedInt64Array
	if neg == (k < 0) or k == 0:
		out = BigInt.add(m, kk)
	elif BigInt.cmp(m, kk) >= 0:
		out = BigInt.sub(m, kk)
	else:
		out = BigInt.sub(kk, m)
		out_neg = not neg
	if BigInt.is_zero(out):
		return "0x0"
	return ("-0x" if out_neg else "0x") + BigInt.to_hex(out)


## Pure: Code's arguments for a board cell.
static func cell_args(c: Array, di: int, dj: int) -> Array:
	return [signed_add(c[0], di), signed_add(c[1], dj)]


## Pure: a cell's board offset from the centre ({} when it is off the board). lat/lon: signed values (the site gives
## decimal strings).
static func offset_of(c: Array, lat, lon) -> Dictionary:
	var h := WorldRules.BOARD_HALF
	for di in range(-h, h + 1):
		if not LaunchSmoke.same_signed(signed_add(c[0], di), lat):
			continue
		for dj in range(-h, h + 1):
			if LaunchSmoke.same_signed(signed_add(c[1], dj), lon):
				return {"di": di, "dj": dj}
	return {}


## Pure: a capture in a Code receipt: status 1 and VITUS minted (Transfer from 0x0) to a YUE. {} otherwise.
static func capture_in(receipt: Dictionary, vitus: String) -> Dictionary:
	if String(receipt.get("status", "")) != "0x1":
		return {}
	for l in receipt.get("logs", []):
		var t: Array = l.get("topics", [])
		if String(l.get("address", "")).to_lower() == vitus.to_lower() and t.size() == 3 \
				and String(t[0]).to_lower() == Contracts.TOPIC_TRANSFER and String(t[1]).to_lower() == ZERO_TOPIC:
			return {"yue": "0x" + String(t[2]).right(40).to_lower(), "block": String(receipt.get("blockNumber", "0x0")).hex_to_int(),
				"tx": String(receipt.get("transactionHash", ""))}
	return {}


## Pure: the multicall for a board (Bun ×81, Buzz ×9, Tail ×LADDER_MAX), in that order.
static func calls_for(world: String, qing: String, c: Array, yue: String) -> Array:
	var h := WorldRules.BOARD_HALF
	var out: Array = []
	for di in range(-h, h + 1):
		for dj in range(-h, h + 1):
			var a := cell_args(c, di, dj)
			out.append(Multicall.make_call(world, "Bun(int256,int256,address)", [a[0], a[1], qing]))
	for di in range(-h, h + 1):
		out.append(Multicall.make_call(world, "Buzz(int256,address,address)", [signed_add(c[0], di), yue if yue != "" else "0x" + "0".repeat(40), qing]))
	for i in LADDER_MAX:
		out.append(Multicall.make_call(world, "Tail(address,uint256)", [qing, "0x%x" % (i + 1)]))  # positions from 1
	return out


## Pure: fill from the multicall's results (calls_for's order). A failed call leaves its entry absent ("—").
func take(results: Array, with_credit: bool) -> void:
	var h := WorldRules.BOARD_HALF
	var n := (h * 2 + 1)
	var i := 0
	for di in range(-h, h + 1):
		for dj in range(-h, h + 1):
			var v = Multicall.value(results[i], ["uint256"]) if i < results.size() else null
			if v != null:
				cells[key(di, dj)] = BigInt.from_hex(v[0])
			i += 1
	for di in range(-h, h + 1):
		var v = Multicall.value(results[i], ["uint256"]) if i < results.size() else null
		if v != null and with_credit:
			credit[di] = BigInt.from_hex(v[0])
		i += 1
	ladder.clear()
	for p in LADDER_MAX:
		var v = Multicall.value(results[n * n + n + p], ["uint256"]) if n * n + n + p < results.size() else null
		if v == null:
			break
		ladder.append(BigInt.from_hex(v[0]))


## Pure: how many ladder places hold a creator (a raid's targets).
func creators() -> int:
	var k := 0
	for v in ladder:
		if not BigInt.is_zero(v):
			k += 1
	return k


## Reads a board. lat_word/lon_word: the territory's (signed hex); yue: yours ("" = a guest: no credit).
static func read(world: String, vitus: String, qing: String, lat_word: String, lon_word: String, yue: String) -> WorldCells:
	var w := WorldCells.new()
	if world == "":
		w.why = "WORLD is not deployed"
		return w
	w.world_addr = world.to_lower()
	w.centre = LaunchSmoke.centre_args(String(WorldRules.LAUNCH["order"]), lat_word, lon_word)
	var head := await Chain.refresh_head()
	if head < 0:
		w.why = "chain head unavailable"
		return w
	var res: Array = await Chain.multicall.run(calls_for(world, qing, w.centre, yue), "", head)
	if res.is_empty() or res[0].has("chunk_error"):
		w.why = "the board did not read (RPC)"
		return w
	w.block = head
	w.take(res, yue != "")
	w.ok = true
	await w._captures(vitus, qing)
	return w


## The last take per board cell: from the chain's own index (WorldClaims: VITUS's mints in Code transactions, WP 6.3),
## else the site's index with each tx confirmed by its receipt. Failures leave the cell without a capture ("—"); the
## values above stand on their own. `hill` (WorldClaims.hill over every cell of this QING, not only the board's) comes
## with the chain index.
func _captures(vitus: String, qing: String) -> void:
	if vitus == "":
		return
	var ix: Dictionary = await WorldClaims.refresh(world_addr, vitus, World.deployed_block())
	if ix.get("ok", false):
		var last := WorldClaims.latest(WorldClaims.rows(), qing)
		for k in last:
			var row: Dictionary = last[k]
			var o := offset_of(centre, String(row["lat"]), String(row["lon"]))
			if not o.is_empty():
				captures[key(int(o["di"]), int(o["dj"]))] = {"yue": String(row["yue"]), "block": int(row["block"]), "tx": String(row["tx"]), "wallet": String(row["wallet"])}
		hill = WorldClaims.hill(last)
		claims_note = "takes indexed from the chain to block %d%s" % [int(ix["scanned_to"]), " (more to read)" if bool(ix.get("partial", false)) else ""]
		return
	claims_note = "the chain's index did not read (%s): the site's index, each take checked by its receipt" % String(ix.get("why", "—"))
	var r: Dictionary = await Chain.site.get_json("/api/world-claims", {"qing": qing})
	if not r.get("ok", false) or not (r["data"] is Dictionary) or String(r["data"].get("status", "")) != "world-deployed":
		return
	for c in r["data"].get("cells", []):
		if not (c is Dictionary):
			continue
		var o := offset_of(centre, String(c.get("lat", "")), String(c.get("lon", "")))
		if o.is_empty():
			continue
		var k := key(int(o["di"]), int(o["dj"]))
		if captures.has(k):
			continue
		var rc: Dictionary = await Chain.rpc.get_receipt(String(c.get("hash", "")))
		if rc.get("ok", false) and rc["result"] is Dictionary:
			var cap := capture_in(rc["result"], vitus)
			if not cap.is_empty():
				captures[k] = cap
