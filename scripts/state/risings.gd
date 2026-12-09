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
		var st := Stoke.su_of(String(tx.get("to", "")), String(tx.get("input", "")))
		var from := String(tx.get("from", "")).to_lower()
		if not st.is_empty() and String(st["qing"]) == q and (known.is_empty() or known.has(from)):
			out.append({"hash": String(tx.get("hash", "")).to_lower(), "from": from, "n": int(st["n"])})
	return out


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
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return {}
	var q := qing.to_lower()
	var out := {}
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
