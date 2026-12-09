class_name BarDeck
extends RefCounted
## Your deck is your bars (docs/DESIGN_SPINE_2026-12-07.md §3.4; Maria asked for "the most basic and general 'cards' game
## possible", NoNukes thread, 2026-06-15). Pure: no reads, no scene.
##
## A card is one QING and two real numbers there, from the chain:
## - **your deck**: one card per QING where your YUE.Bar(QING) is non-zero (Session.bars, one Multicall at bars_block);
##   the card's numbers are YOUR Hypobar and Epibar there;
## - **Dysnomia's deck** (the house): one card per territory measured with bars (DevelopmentSnapshot: Σ YUE.Bar(QING) over
##   the known players at the snapshot's block); the card's numbers are that territory's totals.
## The two stats are her moieties' two bars: RAVEN = Hypobar (communal), EAGLE = Epibar (personal), each played as the
## floors of the tower it would build (Development.floors_for, 1..16, as BarColumns builds); the same floors are settled by the exact bars.
## Nothing here invents a number: an unread deck is "—", an empty one says how to get a card (one Su).
##
## Card: {qing, name, hypo, epi (PackedInt64Array), floors: [raven, eagle], block, owner: "you" | "dysnomia", reactors}.

const STATS := ["RAVEN", "EAGLE"]
const WHAT := ["Hypobar", "Epibar"]
const YOU := "you"
const HOUSE := "dysnomia"


static func card(qing: String, name: String, hypo: PackedInt64Array, epi: PackedInt64Array, block: int, owner: String,
		reactors: int = 1) -> Dictionary:
	return {"qing": qing.to_lower(), "name": name if name != "" else short(qing), "hypo": hypo, "epi": epi,
		"floors": [Development.floors_for(hypo), Development.floors_for(epi)], "block": block, "owner": owner, "reactors": reactors}


## Your deck from Session.bars ({address: [hypobar, epibar]}, only non-zero), read at `block`. `names`: {address: name}.
## Sorted strongest first (RAVEN floors, then EAGLE floors, then address), so the same bars give the same deck.
static func of_bars(bars: Dictionary, block: int, names: Dictionary = {}) -> Array:
	var out: Array = []
	for q in bars:
		var v = bars[q]
		if not (v is Array) or v.size() < 2:
			continue
		var h: PackedInt64Array = v[0]
		var e: PackedInt64Array = v[1]
		if BigInt.is_zero(h) and BigInt.is_zero(e):
			continue
		out.append(card(String(q), String(names.get(String(q).to_lower(), names.get(q, ""))), h, e, block, YOU))
	out.sort_custom(_stronger)
	return out


## Dysnomia's deck from DevelopmentSnapshot records ({address: {hypo, epi (decimal strings), reactors, block}}).
static func of_snapshot(records: Dictionary, names: Dictionary = {}) -> Array:
	var out: Array = []
	for q in records:
		var r: Dictionary = records[q]
		var h := BigInt.from_decimal(String(r.get("hypo", "0")))
		var e := BigInt.from_decimal(String(r.get("epi", "0")))
		if BigInt.is_zero(h) and BigInt.is_zero(e):
			continue
		out.append(card(String(q), String(names.get(String(q).to_lower(), "")), h, e, int(r.get("block", 0)), HOUSE,
			int(r.get("reactors", 0))))
	out.sort_custom(_stronger)
	return out


static func _stronger(a: Dictionary, b: Dictionary) -> bool:
	for k in 2:
		var c := compare(a, b, k)
		if c != 0:
			return c > 0
	return String(a["qing"]) < String(b["qing"])


## Who wins stat k: 1 = a, -1 = b, 0 = exactly equal. Floors first; the same floors go to the exact bars.
static func compare(a: Dictionary, b: Dictionary, k: int) -> int:
	var fa: int = a["floors"][k]
	var fb: int = b["floors"][k]
	if fa != fb:
		return 1 if fa > fb else -1
	var key := "hypo" if k == 0 else "epi"
	return BigInt.cmp(a[key], b[key])


## Why the deck can't be played yet ("" = it can). Each case is a different state, never a zero.
static func blocker(wallet: String, bars_block: int, size: int) -> String:
	if wallet == "":
		return "Connect a wallet: your deck is your bars."
	if bars_block < 0:
		return "Reading your bars… (one Multicall over every QING)"
	if size == 0:
		return "No bars yet: one Su at any QING deals you its card."
	return ""


## The exact bar behind stat k, grouped ("1,028,939,769").
static func exact_text(c: Dictionary, k: int) -> String:
	return grouped(BigInt.to_decimal(c["hypo"] if k == 0 else c["epi"]))


static func grouped(dec: String) -> String:
	var out := ""
	var n := dec.length()
	for i in n:
		out += dec[i]
		var left := n - 1 - i
		if left > 0 and left % 3 == 0:
			out += ","
	return out


static func short(a: String) -> String:
	return a.left(6) + "…" + a.right(4) if a.length() > 12 else a
