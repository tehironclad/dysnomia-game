extends TestCase
## QfnPackage against the site's own lib/qfn.js `of()`: tests/golden/qfn_package.json, made by
## `node tools/golden/qfn_package.js <entropy-ai-pulse>` (real territories + edge cases).

const QP := preload("res://scripts/qfn/qfn_package.gd")
const GOLDEN := "res://tests/golden/qfn_package.json"


## JSON numbers arrive as floats: whole floats back to int, recursively.
static func _norm(v):
	if v is float and v == floorf(v):
		return int(v)
	if v is Array:
		var out := []
		for x in v:
			out.append(_norm(x))
		return out
	return v


func test_matches_site_golden_exactly() -> void:
	var g = load_json(GOLDEN)
	if g == null:
		return
	var cases: Array = g.cases
	check(cases.size() >= 50, "golden has its cases (%d)" % cases.size())
	var organisms := {}
	var laminates := {}
	for i in cases.size():
		var c: Dictionary = cases[i]
		var want: Dictionary = c.out
		var d: Dictionary = QP.of(c["in"])
		var tag := "case %d (%s)" % [i, str(c["in"].get("address", "-"))]
		eq(d.id, want.id, tag + " id")
		eq(d.pkg.k, _norm(want.k), tag + " k")
		eq(d.pkg.name, want.name, tag + " name")
		eq(d.pkg.p, _norm(want.p), tag + " p")
		eq(bool(d.pkg.get("foil", false)), want.foil, tag + " foil")
		eq(d.material, want.material, tag + " material")
		eq(d.balance.rotor, _norm(want.rotor), tag + " rotor")
		eq(d.balance.stator, _norm(want.stator), tag + " stator")
		eq(d.anchor, want.anchor, tag + " anchor")
		eq(d.hexagram, _norm(want.hexagram), tag + " hexagram")
		eq(d.edo, _norm(want.edo), tag + " edo")
		eq(d.gwat, want.gwat, tag + " gwat")
		eq(d.banks.size(), 4, tag + " four banks")
		for j in 4:
			var wb: Dictionary = want.banks[j]
			var b: Dictionary = d.banks[j]
			eq(b.side, wb.side, tag + " bank side")
			eq(b.levels, _norm(wb.levels), tag + " %s levels" % wb.side)
			eq(b.value, wb.value, tag + " %s value" % wb.side)
		organisms[d.id] = true
		laminates[d.material] = true
	check(laminates.size() == 3, "all three laminates covered")
	check(organisms.size() >= 10, "many organisms covered (%d)" % organisms.size())


func test_same_territory_same_package() -> void:
	var q := {"entropy": "393752164582214", "waat": "22", "address": "0xD127839B83CBF537C29B7D268C135F745A0DA2E8",
		"creator": "0x0474606332105a1da6fc8ef7de2470551d389cb9"}
	var a: Dictionary = QP.of(q)
	var b: Dictionary = QP.of(q.duplicate())
	eq(str(a), str(b), "pure: the same record gives the same package")
	eq(a.anchor, "0xd127839b", "anchor is lower-case")


func test_card_line_and_colours() -> void:
	var d: Dictionary = QP.of({"entropy": "61", "waat": "22", "address": "0x" + "f".repeat(40), "creator": "0x" + "0".repeat(40)})
	eq(QP.card_line(d), "QFN-18 Mnemiopsis · platinum · " + QP.OURS)
	eq(QP.card_line(QP.of({})), "ORIGO ORIGO · copper-rose · " + QP.OURS)
	check(QP.pad_color("north", 3).is_equal_approx(QP.BANK_NEON.north), "full level = the bank colour")
	check(not QP.pad_color("east", 0).is_equal_approx(QP.PAD_BASE), "unlit still hints its bank")
	eq(QP.bank("west").verb, "Enter")
	eq(QP.bank("north").call, "QING.Join(LAU)")
	# Her folio 113: msr = VOID.Enter, rsm = CHO:Join; the calls above are ours and say so (RESEARCH_AUNCIENT_LEDGER §2).
	eq(String(QP.bank("west").get("her_call", "")), "VOID.Enter")
	check(String(QP.bank("north").get("her_call", "")).begins_with("CHO:Join"), "her rsm call kept")
	eq(String(QP.bank("east").get("her_call", "")), "", "Start is hers as written")
	var d2: Dictionary = QP.of({"entropy": "61", "waat": "22", "address": "0x" + "f".repeat(40), "creator": "0x" + "0".repeat(40)})
	for b in d2.banks:
		check(b.has("her_call"), "%s carries her_call" % b.side)
	var slopes := 0
	for b in QP.BANKS:
		slopes += b.akiko
		eq(b.akiko % 176, 0, "%s slope is a multiple of 176" % b.side)
	eq(slopes, 145728, "the four Akiko slopes")


func test_organisms_are_the_tally_primes() -> void:
	var sum_lo := 0
	var sum_hi := 0
	for p in QP.PACKAGES:
		if p.p <= 43:
			sum_lo += p.p
		else:
			sum_hi += p.p
			check(p.get("foil", false), "%s past 43 is foil" % p.name)
	eq(sum_lo, 281)
	eq(sum_hi, 220)
	eq(QP.organism_of("1").name, "ORIGO", "1 has no prime factor")
	eq(QP.organism_of(2 * 3).name, "Velella", "the first dividing prime wins")
	eq(QP.organism_of(67).name, "ORIGO", "67 is past the stick")


## WP 10.6: her EDO-22 table (folio 193), paper to copper, and a territory's step from its own Waat.
func test_edo22_ramp_and_detent() -> void:
	eq(QP.EDO22.size(), 22, "22 steps")
	eq((QP.EDO22[0] as Color).to_html(false), "beb2a9", "paper first")
	eq((QP.EDO22[21] as Color).to_html(false), "b2661a", "copper last")
	for i in 21:
		var a: Color = QP.EDO22[i]
		var b: Color = QP.EDO22[i + 1]
		check(a.get_luminance() > b.get_luminance(), "step %d is darker than step %d" % [i + 1, i])
	var d: Dictionary = QP.of({"entropy": "61", "waat": "2200000000000000000000005", "address": "0x" + "f".repeat(40)})
	eq(d.edo, 5, "detent = Waat mod 22, exact past 2^63 (22·10^23 + 5)")
	eq(QP.edo_color(d), QP.EDO22[5])
	var none: Dictionary = QP.of({"entropy": "61", "address": "0x" + "f".repeat(40)})
	eq(none.edo, null, "no Waat, no detent")
	eq(QP.edo_color(none), null, "and no colour: nothing is guessed")
	var strip := EdoStrip.new()
	strip.set_detent(null)
	check(not strip.visible, "the HUD strip hides with no detent")
	strip.set_detent(7)
	check(strip.visible and strip.tooltip_text.contains("7 of 22"), strip.tooltip_text)
	strip.free()
