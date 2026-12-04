extends TestCase
## Qingdom (Phase 11): her four kingdoms on the four banks and her segment packages as the quarters' forms, against
## the site's own lib/qingdom.js over every territory in the snapshot (tests/golden/qingdom.json,
## `node tools/golden/qingdom.js <entropy-ai-pulse>`).

const GOLDEN := "res://tests/golden/qingdom.json"


static func _ints(a):
	if a == null:
		return null
	var out := []
	for x in a:
		out.append(int(x))
	return out


func _same(ours, want: Dictionary, tag: String) -> void:
	if want == null:
		eq(ours, null, tag)
		return
	eq(ours.id, want.id, tag + " organism")
	eq(ours.material, want.material, tag + " material")
	if want.get("pair") == null:
		eq(ours.pair, null, tag + " no pair")
	else:
		var pr: Dictionary = want.pair
		eq(ours.pair.k, int(pr.k), tag + " pair k")
		eq(ours.pair.segment.id, pr.segment, tag + " pair segment")
		eq(ours.pair.side, pr.side, tag + " pair side")
		eq(ours.pair.tier, int(pr.tier), tag + " pair tier")
		eq(ours.pair.ogham, pr.ogham, tag + " pair ogham")
		eq(ours.pair.ogham_name, pr.ogham_name, tag + " pair ogham name")
	for i in 4:
		var a: Dictionary = ours.quarters[i]
		var b: Dictionary = want.quarters[i]
		eq(a.side, b.side, tag + " side order")
		eq(a.kingdom, b.kingdom, tag + " kingdom")
		eq(a.form.id if a.form != null else null, b.form, "%s %s form" % [tag, a.side])
		eq(a.by, b.get("by"), "%s %s by" % [tag, a.side])
		eq(a.number, b.number, "%s %s number" % [tag, a.side])
		eq(a.levels, _ints(b.levels), "%s %s levels" % [tag, a.side])


func test_every_territory_matches_the_site() -> void:
	var g = load_json(GOLDEN)
	if g == null:
		fail("no golden")
		return
	check(g.territories.size() >= 900, "every territory (%d)" % g.territories.size())
	for t in g.territories:
		_same(Qingdom.of(t["in"]), t.out, String(t.address))
	for e in g.edges:
		_same(Qingdom.of(e["in"]), e.out, String(e.label))
	for p in g.players:
		var k = Qingdom.player(p.lau, p.wallet)
		if p.out == null:
			eq(k, null)
		else:
			_same(k, p.out, "player " + String(p.lau))
	for c in g.contracts:
		_same(Qingdom.contract(c.address), c.out, "contract " + String(c.address))


func test_her_catalogue() -> void:
	eq(Qingdom.KINGDOMS.size(), 4)
	eq(Qingdom.SEGMENTS.size(), 18)
	for k in ["plant", "animal", "fungal"]:
		eq(Qingdom.segments_of(k).size(), 6, k)
	eq(Qingdom.MACHINES.size(), 3)
	eq(Qingdom.ORGANISMS.size(), 19)
	eq(Qingdom.BANK_KINGDOM, {"north": "plant", "east": "machine", "south": "animal", "west": "fungal"})
	eq(Qingdom.form("plant", null), null, "no number, no form")
	eq(Qingdom.form("machine", 7).id, "M-2", "7 mod 3 = 1")
	eq(Qingdom.form("fungal", 13).id, "SEG-14", "13 mod 6 = 1 → her second fungal segment")
	eq(Qingdom.player("", "not a wallet"), null)
	eq(Qingdom.player("0xd32c39fee49391c7952d1b30b15921b0d3b42e69", "").id, "QFN-04", "her LAU, as /identity draws it")


func test_north_reads_waat_over_offset() -> void:
	# every Waat on the chain is a whole multiple of Offset, so the north quarter reads the quotient
	var q := {"entropy": "61", "waat": str(QfnPackage.OFFSET * 7), "address": "0x" + "f".repeat(40)}
	var k := Qingdom.of(q)
	eq(Qingdom.quarter(k, "north").number, "7")
	eq(Qingdom.quarter(k, "north").form.id, "SEG-02", "7 mod 6 = 1 → Chara")
	eq(Qingdom.quarter(k, "north").levels, [3, 1, 0, 0], "7 = 0b0111")


func test_her_pairs() -> void:
	# her QFN-44 canon: organism QFN-k with segment QFN-SEG-k, in the quarter of the segment's kingdom
	for k in range(1, 19):
		var p: Dictionary = Qingdom.pair(k)
		eq(p.segment.id, "SEG-%02d" % k)
		eq(p.side, "north" if k <= 6 else ("south" if k <= 12 else "west"), "pair %d side" % k)
		eq(p.tier, int(ceil(k / 3.0)))
		eq(p.ogham.unicode_at(0), 0x1680 + k, "Ogham U+1681..U+1692")
	eq(Qingdom.pair(0), null, "ORIGO has no pair")
	eq(Qingdom.pair(19), null)
	eq(Qingdom.pair(null), null)
	eq(Qingdom.pair(2).ogham_name, "Luis")
	# a territory of QFN-18 (61 divides its number) takes Pilobolus in the west even with no founder: her pair
	var k := Qingdom.of({"entropy": "61", "address": "0x" + "f".repeat(40)})
	eq(Qingdom.quarter(k, "west").form.id, "SEG-18")
	eq(Qingdom.quarter(k, "west").by, "pair")
	eq(Qingdom.quarter(k, "west").levels, null, "her form, pads unread")
	eq(Qingdom.quarter(k, "north").form, null, "no number, no pair: no form")
