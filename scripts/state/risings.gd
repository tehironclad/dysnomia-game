class_name Risings
extends RefCounted
## A town's risings (WP 21.3, docs/DESIGN_SEASONS_2026-12-09.md): the block each tier was reached and whose Su did it.
## Pure; the reads are RisingRead's.
##
## Bars only grow, so a town's total over a fixed set of players never falls, and the block where it first reached a
## tier's threshold is found exactly by halving a block range: about 25 reads at past blocks (checked 2026-12-09:
## HoneyPot's known players' total went 1,185 → 64,557 at block 26,913,426, one Su of Ω 63,372). The block's own
## transactions then name the Su (a plain CHEON.Su(q) or a stoke, `Stoke.su_of`) and its signer.
##
## The total is over KNOWN players (a floor, like every total in the game): a rising is when their total reached the
## line, and only a known player's Su is named as its raiser. Mined history never changes, so a found rising is kept
## for good (this computer: `user://risings.cfg`); a failed read keeps nothing ("—").

const LOW_BLOCK := 17_000_000  ## before PulseChain's fork; every Dysnomia contract came later, so every total here is 0
const PATH := "user://risings.cfg"
## Every measured town's risings at a block, shipped with the game (tools/update_risings.gd), so the plaque shows a
## town's history at once; the town's own read still fills a tier crossed since. Checked record by record (`valid`).
const SHIPPED := "res://assets/data/risings.json"
static var _shipped = null  # qing → {tier: rising}, loaded once


## Pure: the next block to read when halving (lo, hi]: total(lo) < threshold ≤ total(hi). -1 when hi is the answer.
static func mid(lo: int, hi: int) -> int:
	return -1 if hi - lo <= 1 else lo + (hi - lo) / 2


## Pure: the tiers a town at `total` has reached that `book` ({tier: rising}) lacks, lowest first (Outpost = 1 …).
static func missing(total, book: Dictionary) -> Array:
	var out: Array = []
	if total == null:
		return out
	var t := Development.tier_of(BigInt.coerce(total))
	for k in range(1, t + 1):
		if not book.has(k):
			out.append(k)
	return out


## Pure: a tier's threshold in Hypobar (BigInt; Outpost = 1).
static func threshold(tier: int) -> PackedInt64Array:
	return BigInt.from_decimal(Development.next_threshold(tier - 1)) if tier >= 1 else PackedInt64Array()


## Pure: the Su in a block that could have raised `qing` ([{hash, from, n}], in block order): its transactions that are
## CHEON.Su(qing) or a stoke at it (Stoke.su_of), from a known player (`known`: wallet → true; the total counts only
## them). `txs` are eth_getBlockByNumber's full transactions.
static func su_in(txs: Array, qing: String, known: Dictionary) -> Array:
	var q := qing.to_lower()
	var out: Array = []
	for tx in txs:
		if not (tx is Dictionary):
			continue
		# A contract creation's "to" is null: no Su (str(), never String(null)).
		var st := Stoke.su_of(_s(tx.get("to")), _s(tx.get("input")))
		var from := _s(tx.get("from")).to_lower()
		if not st.is_empty() and String(st["qing"]) == q and (known.is_empty() or known.has(from)):
			out.append({"hash": _s(tx.get("hash")).to_lower(), "from": from, "n": int(st["n"])})
	return out


## Pure: the block's other transactions that may be a Su at `qing` made through a contract (a player's own batcher, a
## constructor, a Multicall larger than ours; 2026-12-09: 33 of 56 risings came that way): from a known player, naming the
## QING in their calldata (a Su's logs never name it, LEARNINGS §87), and not a Su that `su_in` already found. Their
## receipts decide (`relayed`). At most `cap`, in block order.
static func relayed_candidates(txs: Array, qing: String, known: Dictionary, found: Array, cap: int = 8) -> Array:
	var q := qing.to_lower().trim_prefix("0x")
	var seen := {}
	for f in found:
		seen[String(f["hash"])] = true
	var out: Array = []
	for tx in txs:
		if not (tx is Dictionary) or out.size() >= cap:
			continue
		var from := _s(tx.get("from")).to_lower()
		var h := _s(tx.get("hash")).to_lower()
		if not known.has(from) or seen.has(h) or _s(tx.get("input")).to_lower().find(q) < 0:
			continue
		out.append({"hash": h, "from": from})
	return out


## Pure: a candidate as a Su from its receipt: the sender's YUE reactions to them (`Stoke.reactions`, one a Su, whichever
## contract made the call: Su reads tx.origin). {hash, from, n} or {} (none, or a failed transaction).
static func relayed(cand: Dictionary, receipt: Dictionary, yue: String) -> Dictionary:
	if yue == "" or String(receipt.get("status", "")) != "0x1":
		return {}
	var n := Stoke.reactions(receipt, yue, String(cand["from"]))
	return {"hash": String(cand["hash"]), "from": String(cand["from"]), "n": n} if n > 0 else {}


static func _s(v) -> String:
	return v if v is String else ""


## Pure: the rising's record from the block found and its Su: {tier, block, by, tx, others}. `by` is the signer when
## one known player's Su is in the block; with several, the first is named and `others` counts the rest (each may have
## carried it over); none (a Su not from a known player can't move the known total) leaves `by` "".
static func record(tier: int, block: int, sus: Array) -> Dictionary:
	var r := {"tier": tier, "block": block, "by": "", "tx": "", "others": 0}
	if not sus.is_empty():
		r["by"] = String(sus[0]["from"])
		r["tx"] = String(sus[0]["hash"])
		var who := {}
		for s in sus:
			who[String(s["from"])] = true
		r["others"] = who.size() - 1
	return r


## Pure: one plaque line: "SETTLEMENT · block 26,913,426 · by <name>" (`name_of`: wallet → shown name).
static func line(r: Dictionary, name_of: Callable) -> String:
	var by := String(r.get("by", ""))
	var who := ("by %s" % String(name_of.call(by))) if by != "" else "raiser —"
	if int(r.get("others", 0)) > 0:
		who += " (+%d in the same block)" % int(r["others"])
	return "%s · block %s · %s" % [Development.tier_name(int(r["tier"])).to_upper(), TokenFormat.group(str(int(r["block"]))), who]


## Pure: the moment's words, when the town is seen to rise: "HONEYPOT QING ROSE TO A TOWN" + "block … · by you".
static func moment(town: String, r: Dictionary, me: String, name_of: Callable) -> Array:
	var by := String(r.get("by", ""))
	var who := "—"
	if by != "":
		who = "you" if by == me.to_lower() else String(name_of.call(by))
	return ["%s ROSE TO %s" % [(town if town != "" else "THE TOWN").to_upper(), TownRise.a_tier(int(r["tier"])).to_upper()],
		"block %s · by %s" % [TokenFormat.group(str(int(r["block"]))), who]]


# --- The book (this computer; a found rising is mined history and never changes) ---------------------------------------

static func load_book(qing: String, path: String = PATH) -> Dictionary:
	var q := qing.to_lower()
	var out := {}
	if path == PATH:  # the player's own book starts from the shipped one (a tool's throwaway book never does)
		var sh: Dictionary = shipped().get(q, {})
		for t in sh:
			out[t] = sh[t]
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return out
	if not cf.has_section(q):
		return out
	for k in cf.get_section_keys(q):
		var v = cf.get_value(q, k)
		if v is Dictionary and k.is_valid_int():
			out[int(k)] = v
	return out


static func keep(qing: String, r: Dictionary, path: String = PATH) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	cf.set_value(qing.to_lower(), str(int(r["tier"])), {"tier": int(r["tier"]), "block": int(r["block"]), "by": String(r["by"]),
		"tx": String(r["tx"]), "others": int(r.get("others", 0))})
	cf.save(path)


## The shipped risings: qing → {tier: rising}. A file that is missing or malformed gives {} (the town reads its own).
static func shipped(path: String = SHIPPED) -> Dictionary:
	if _shipped != null and path == SHIPPED:
		return _shipped
	var out := parse_shipped(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")
	if path == SHIPPED:
		_shipped = out
	return out


## Pure: the shipped file's text → qing → {tier: rising}, keeping only records that pass `valid`.
static func parse_shipped(text: String) -> Dictionary:
	var out := {}
	var d = JSON.parse_string(text) if text != "" else null
	if not (d is Dictionary) or not (d.get("towns") is Dictionary):
		return out
	for q in d["towns"]:
		var rows = d["towns"][q]
		if not (rows is Dictionary) or not String(q).to_lower().begins_with("0x") or String(q).length() != 42:
			continue
		var book := {}
		for k in rows:
			var r = rows[k]
			if r is Dictionary and valid(r) and str(int(r["tier"])) == String(k):
				book[int(r["tier"])] = {"tier": int(r["tier"]), "block": int(r["block"]), "by": String(r["by"]).to_lower(),
					"tx": String(r["tx"]).to_lower(), "others": int(r.get("others", 0))}
		if not book.is_empty():
			out[String(q).to_lower()] = book
	return out


## Pure: a rising record as kept: a tier 1…5, a block past LOW_BLOCK, a raiser that is "" or an address, a tx that is
## "" or a hash, others ≥ 0.
static func valid(r: Dictionary) -> bool:
	if not (r.get("tier") is float or r.get("tier") is int) or not (r.get("block") is float or r.get("block") is int):
		return false
	var t := int(r["tier"])
	var by := String(r.get("by", ""))
	var tx := String(r.get("tx", ""))
	return t >= 1 and t < Development.TIERS.size() and int(r["block"]) > LOW_BLOCK \
		and (by == "" or (by.begins_with("0x") and by.length() == 42 and by.substr(2).is_valid_hex_number())) \
		and (tx == "" or (tx.begins_with("0x") and tx.length() == 66 and tx.substr(2).is_valid_hex_number())) \
		and int(r.get("others", 0)) >= 0
