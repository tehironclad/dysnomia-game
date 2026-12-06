class_name TallyStick
extends RefCounted
## A split tally stick for a payment (the Ledger Quarter, 2026-12-06).
##
## Hers: "Split Exchequer Tally Stick (63 = 2^6 - 1 Notches)", "42 BLACK Stock Notches … 21 RED Foil Notches" (tsfi/2
## notebook, dynamicness_programming_programming.md:147); folio 126 p. 3, "Stock=0x2A Foil=0x15 -> 0x3F". Her STOCK and
## FOIL organism classes are the tally's two halves: the stock (the payer's, the longer) and the foil (the receiver's).
## Ours: the notches for an AFFECTION amount, after the Exchequer's own widths (a hand for the largest unit, a thumb, a
## finger, a barleycorn, a cut): 100 Ⓐ, 10 Ⓐ, 1 Ⓐ, 0.1 Ⓐ, 0.01 Ⓐ; the split at her 42 : 21 (two thirds stock).
## Every stick is a real AFFECTION Transfer (its log: tx, block, from, to, amount); nothing is drawn without one.

## The notch kinds, largest first: [name, Ⓐ in hundredths, width (m), depth (m)].
const KINDS := [["hand", 10000, 0.05, 0.022], ["thumb", 1000, 0.03, 0.018], ["finger", 100, 0.018, 0.014],
	["barleycorn", 10, 0.01, 0.009], ["cut", 1, 0.004, 0.006]]
const MAX_NOTCHES := 63  ## her 2^6 − 1
const STOCK_FRAC := 42.0 / 63.0
const LENGTH_M := 0.9


## Pure: an amount in wei (decimal string) as notch counts, largest first: [[kind, count], …] (hundredths of Ⓐ; what is
## smaller than a cut is not notched and is said in `rest`). Capped at her 63 notches in all.
static func notches(amount_wei: String) -> Dictionary:
	var w := BigInt.from_decimal(amount_wei if amount_wei != "" else "0")
	var hundredths := BigInt.to_decimal(BigInt.div(w, BigInt.from_decimal("10000000000000000")))
	var left := int(hundredths) if hundredths.length() < 15 else 999999999999
	var out: Array = []
	var total := 0
	for k in KINDS:
		var unit: int = k[1]
		var c := left / unit
		left -= c * unit
		c = mini(c, MAX_NOTCHES - total)
		total += c
		if c > 0:
			out.append([String(k[0]), c])
	var rest := BigInt.to_decimal(BigInt.sub(w, BigInt.mul(BigInt.from_decimal(hundredths), BigInt.from_decimal("10000000000000000"))))
	return {"notches": out, "count": total, "rest_wei": rest, "capped": total >= MAX_NOTCHES}


## Pure: where each notch sits along the stick (0..1 from the handle end), in order, evenly spaced over the notched
## length (the last 90 %): [[kind, t, width, depth], …].
static func layout(n: Dictionary) -> Array:
	var flat: Array = []
	for pair in n.get("notches", []):
		var k: Array = KINDS.filter(func(x): return x[0] == pair[0])[0]
		for i in int(pair[1]):
			flat.append([String(pair[0]), 0.0, float(k[2]), float(k[3])])
	var count := flat.size()
	for i in count:
		flat[i][1] = 0.1 + 0.88 * (float(i) + 0.5) / float(maxi(count, 1))
	return flat


## Pure: the words on a stick's label: "3 Ⓐ · block 28,230,000 · 0x1234…abcd".
static func label(amount_wei: String, block: int, tx: String) -> String:
	return "%s Ⓐ · block %s · %s…%s" % [TokenFormat.wei_to_tokens(BigInt.from_decimal(amount_wei)), TokenFormat.group(str(block)),
		tx.left(6), tx.right(4)]
