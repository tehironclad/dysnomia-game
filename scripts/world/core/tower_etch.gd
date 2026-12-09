class_name TowerEtch
extends RefCounted
## Towers you can read (WP 15.6, LEARNINGS §87): etched into each tower's glass, one floor above the podium on the face
## toward the Core, its floor count (BarColumns.floors_for, the same integer the tower is built from) and the block of
## its wallet's latest Su HERE. Lit seven-segment numerals drawn by tower.gdshader from a short code array (no textures).
##
## Where "latest Su here" comes from (checked on the chain 2026-12-08): a Su leaves three Transfer logs (CHEON → the
## player's YUE for 0, the mint 0x0 → YUE, then YUE → wallet) and none of them names the QING; only the transaction's
## calldata does (CHEON.Su(address qing)). So:
## - ONE eth_getLogs over every tower's YUE (an address list, OR'd topics) for Transfer(YUE → wallet) in the last
##   LOOKBACK blocks: each is a reaction (a Su, or a CHOA.Play);
## - for each tower, newest first, up to TX_PER_WALLET of its reactions' transactions are read (eth_getTransactionByHash,
##   cached for the session: a mined transaction never changes) until one is CHEON.Su(this QING).
## A tower then reads "SU <block>" (found), or nothing about Su ("none here since block N" in the directory when every
## newer reaction was checked), or nothing at all when a read failed or a reaction went through a contract we can't
## decode (unknown, never a guess). Territory state: the same for every viewer.

const LOOKBACK := 60480       ## a week of 10 s blocks
const TX_PER_WALLET := 3      ## transactions read per tower at most (most towers need one)
const MAX_CHARS := 20         ## tower.gdshader's `etch` array

## Seven-segment codes (bits: a top 1, b upper right 2, c lower right 4, d bottom 8, e lower left 16, f upper left 32,
## g middle 64, a dot 128). "S" is drawn as the displays draw it (the 5's shape).
const GLYPHS := {"0": 63, "1": 6, "2": 91, "3": 79, "4": 102, "5": 109, "6": 125, "7": 7, "8": 127, "9": 111,
	"F": 113, "L": 56, "S": 109, "U": 62, " ": 0, "-": 64, ".": 128}

static var _tx_qing := {}     ## tx hash → the QING its CHEON.Su named, "" for a reaction that is not a Su, "?" unknown


## Pure: the QING a transaction's call names if it is CHEON.Su(address) sent straight to CHEON, or a stoke (Stoke.su_of);
## "" for CHOA.Play (a reaction that is no Su); "?" for anything else (a contract in between: we can't tell).
## `qings` (address → true, the registry): through a contract of the player's own (a batcher; 2026-12-09, 33 of 56 town
## risings came that way) the reaction proves a Su and Su reads tx.origin, so the calldata naming exactly ONE registered
## QING says where; none or several stay "?".
static func su_qing(to: String, input: String, qings: Dictionary = {}) -> String:
	to = to.to_lower()
	input = input.to_lower()
	if to == Contracts.CHOA:
		return ""
	var sel := String(Contracts.SELECTORS.get("Su(address)", "0x753a0c09"))
	if to == Contracts.CHEON:
		if not input.begins_with(sel) or input.length() < sel.length() + 64:
			return ""  # another CHEON call mints nothing: not a Su
		return "0x" + input.substr(sel.length() + 24, 40)
	if to == Contracts.MULTICALL3.to_lower():  # a stoke (WP 21.2): N CHEON.Su(q) in one batch, checked call by call
		var st := Stoke.su_of(to, input)
		if not st.is_empty():
			return String(st["qing"])
	return named_qing(input, qings)


## Pure: the one registered QING an input names (as an ABI word: 24 zeros, then the address), or "?" for none or several.
static func named_qing(input: String, qings: Dictionary) -> String:
	var found := ""
	var d := input.to_lower()
	for q in qings:
		var word := "000000000000000000000000" + String(q).to_lower().trim_prefix("0x")
		if d.find(word) >= 0:
			if found != "":
				return "?"
			found = String(q).to_lower()
	return found if found != "" else "?"


## Pure: each wallet's reactions from the logs, newest first: {wallet: [{block, tx, index}]}. A log counts only when it
## is Transfer(from = its own emitter, to = the wallet whose YUE that emitter is) (`yue_of`: wallet → YUE).
static func reactions(logs: Array, yue_of: Dictionary) -> Dictionary:
	var wallet_of := {}
	for w in yue_of:
		wallet_of[String(yue_of[w]).to_lower()] = String(w).to_lower()
	var out := {}
	for l in logs:
		var emitter := String(l.get("address", "")).to_lower()
		var tp: Array = l.get("topics", [])
		if not wallet_of.has(emitter) or tp.size() < 3:
			continue
		var w: String = wallet_of[emitter]
		if String(tp[1]).to_lower() != PlayerRecord.topic_of(emitter) or String(tp[2]).to_lower() != PlayerRecord.topic_of(w):
			continue
		if not out.has(w):
			out[w] = []
		out[w].append({"block": String(l.get("blockNumber", "0x0")).hex_to_int(), "tx": String(l.get("transactionHash", "")).to_lower(),
			"index": String(l.get("logIndex", "0x0")).hex_to_int()})
	for w in out:
		(out[w] as Array).sort_custom(func(a, b): return a["block"] > b["block"] or (a["block"] == b["block"] and a["index"] > b["index"]))
	return out


## Pure: one tower's answer from its reactions (newest first) and what their transactions named (`named`: tx → QING,
## "" not a Su, "?" unknown; a tx missing from it was not read). {block} = its latest Su here; {since} = no Su here in any
## reaction newer than that block (all of them read); {} = unknown.
static func decide(cands: Array, named: Dictionary, qing: String, from_block: int) -> Dictionary:
	qing = qing.to_lower()
	for i in cands.size():
		var tx := String(cands[i]["tx"])
		if not named.has(tx):
			return {"since": int(cands[i - 1]["block"])} if i > 0 else {}  # read this far: none here newer than the last read
		var q := String(named[tx])
		if q == "?":
			return {}
		if q == qing:
			return {"block": int(cands[i]["block"])}
	return {"since": from_block}  # every reaction in the window read: none was a Su here


## Pure: the etched line: "42 FL" and, when known, "SU 28252315". Codes for the shader (at most MAX_CHARS).
static func text_of(floors: int, su_block: int) -> String:
	if floors <= 0:
		return ""
	var s := "%d FL" % floors
	if su_block > 0:
		s += "  SU %d" % su_block
	return s.left(MAX_CHARS)


static func codes_of(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(MAX_CHARS)
	for i in mini(text.length(), MAX_CHARS):
		out[i] = int(GLYPHS.get(text[i], 0))
	return out


## Pure: the directory's line about Su ("" when unknown).
static func directory_line(r: Dictionary) -> String:
	if r.has("block"):
		return "LAST SU HERE #%s" % TokenFormat.group(str(r["block"]))
	if r.has("since"):
		return "NO SU HERE SINCE #%s" % TokenFormat.group(str(r["since"]))
	return ""


## Reads every tower's latest Su here (see the header). {ok, head, from, by: {wallet: decide()}} or {ok: false, error}.
static func read(qing: String, board: Array) -> Dictionary:
	var yue_of := {}
	for r in board:
		var y := String(r.get("yue", "")).to_lower()
		if y != "" and String(r.get("wallet", "")) != "":
			yue_of[String(r["wallet"]).to_lower()] = y
	if yue_of.is_empty():
		return {"ok": true, "head": -1, "from": -1, "by": {}}
	var head: int = await Chain.refresh_head()
	if head < 0:
		return {"ok": false, "error": "chain head unavailable"}
	var from := maxi(0, head - LOOKBACK)
	var yues: Array = []
	var wallets: Array = []
	for w in yue_of:
		yues.append(yue_of[w])
		wallets.append(PlayerRecord.topic_of(w))
	var topic_yues: Array = yues.map(func(y): return PlayerRecord.topic_of(y))
	var r: Dictionary = await Chain.logs.scan(yues, [Contracts.TOPIC_TRANSFER, topic_yues, wallets], from, head)
	if not r["ok"]:
		return {"ok": false, "error": "the YUE logs could not be read"}
	var by_wallet := reactions(r["logs"], yue_of)
	var qings := {}
	for t in Registry.all():
		qings[String(t["address"]).to_lower()] = true
	var out := {}
	for w in yue_of:
		var cands: Array = (by_wallet.get(w, []) as Array).slice(0, TX_PER_WALLET)
		for c in cands:
			var tx := String(c["tx"])
			if not _tx_qing.has(tx):
				var t: Dictionary = await Chain.rpc.request("eth_getTransactionByHash", [tx])
				if not t.get("ok", false) or not (t.get("result") is Dictionary):
					break  # unread: decide() stops here
				var to_v = t["result"].get("to")  # null for a contract creation
				_tx_qing[tx] = su_qing(to_v if to_v is String else "", String(t["result"].get("input", "")), qings)
			if _tx_qing[tx] == qing.to_lower():
				break
		var all_read: bool = (by_wallet.get(w, []) as Array).size() <= TX_PER_WALLET
		var d := decide(cands, _tx_qing, qing, from)
		if d.has("since") and not all_read and int(d["since"]) == from:
			d = {"since": int(cands[-1]["block"])}  # older reactions were not read
		out[w] = d
	return {"ok": true, "head": head, "from": from, "by": out}
