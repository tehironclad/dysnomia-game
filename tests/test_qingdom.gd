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
	for i in 4:
		var a: Dictionary = ours.quarters[i]
		var b: Dictionary = want.quarters[i]
		eq(a.side, b.side, tag + " side order")
		eq(a.kingdom, b.kingdom, tag + " kingdom")
		eq(a.form.id if a.form != null else null, b.form, "%s %s form" % [tag, a.side])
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
