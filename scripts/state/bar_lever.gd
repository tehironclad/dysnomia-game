class_name BarLever
extends RefCounted
## "Why your bars moved" (Phase 9 WP 9.2): after a Su, the before/after bars and the two Fornax
## balances that drove them, read at the receipt's block (LEARNINGS §4, §25, both [live]):
##   Fornax held BY THE QING contract → Omega = ⌊Fornax(QING) / QING.Entropy⌋ → your Hypobar here.
##     The venue's number: the same for everyone, and anyone who sends the QING Fornax raises it.
##   Fornax on YOUR LAU → Omicron = ⌊Fornax(LAU) / your entropy⌋ → your Epibar here. Yours alone.
## Neither has anything to do with range: range comes from holding this territory's own token, best
## on your YUE (§4, §13.4). The card says so and never says more Fornax means more range.


## Pure: the card's lines. Balances and bars are BigInt (PackedInt64Array); empty = not read ("—").
static func card(tname: String, block: int, hypo: Array, epi: Array, fornax_qing: PackedInt64Array, fornax_lau: PackedInt64Array) -> PackedStringArray:
	var out := PackedStringArray()
	out.append("WHY YOUR BARS MOVED · %s · read at block %d" % [tname, block])
	out.append("Hypobar  %s → %s  (+%s)" % [_n(hypo[0]), _n(hypo[1]), _delta(hypo[0], hypo[1])])
	out.append("    ← Omega: Fornax held by the QING (%s) ÷ its Entropy. The same for everyone here." % _n(fornax_qing))
	out.append("Epibar   %s → %s  (+%s)" % [_n(epi[0]), _n(epi[1]), _delta(epi[0], epi[1])])
	out.append("    ← Omicron: Fornax on your LAU (%s) ÷ your entropy. Yours alone." % _n(fornax_lau))
	out.append("Range is a different lever: it comes from holding %s's own token, best on your YUE." % tname)
	return out


static func _n(v) -> String:
	var b := v as PackedInt64Array
	return "—" if b.is_empty() else TokenFormat.group(BigInt.to_decimal(b))


static func _delta(a, b) -> String:
	var x := a as PackedInt64Array
	var y := b as PackedInt64Array
	if x.is_empty() or y.is_empty() or BigInt.cmp(y, x) < 0:
		return "—"
	return TokenFormat.group(BigInt.to_decimal(BigInt.sub(y, x)))


## Reads the two Fornax balances at a block: [fornax_qing, fornax_lau] (empty when not read).
static func read_fornax(wallet: String, lau: String, qing: String, block: int) -> Array:
	var r: Array = await Chain.multicall.run([
		Multicall.make_call(Contracts.FORNAX, "balanceOf(address)", [qing]),
		Multicall.make_call(Contracts.FORNAX, "balanceOf(address)", [lau]),
	], wallet, block)
	var out: Array = []
	for i in 2:
		var v = Multicall.value(r[i], ["uint256"]) if i < r.size() else null
		out.append(BigInt.from_hex(v[0]) if v != null else PackedInt64Array())
	return out
