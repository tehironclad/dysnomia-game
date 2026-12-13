extends TestCase
## QingdomLand (Phase 11): her specimen in relief. Matched to the site's own lib/qingdom-land.js
## (tests/golden/qingdom_land.json, `node tools/golden/qingdom_land.js <entropy-ai-pulse>`): real territories, each
## of her 21 forms alone in its quarter, each of the 19 organisms alone. Heights and ink within 1e-6 m.

const GOLDEN := "res://tests/golden/qingdom_land.json"
const TOL := 1e-6


## The plan's signature, as the golden tool computes it from the site's primitives.
static func signature(pl: Dictionary) -> float:
	var P: PackedFloat64Array = pl.prims
	var s := 0.0
	for i in P.size() / QingdomLand.STRIDE:
		var o := i * QingdomLand.STRIDE
		var v := P[o + QingdomLand.F_T] + 2.0 * P[o + QingdomLand.F_CH] + P[o + QingdomLand.F_AMP] + P[o + QingdomLand.F_A] \
			+ P[o + QingdomLand.F_B] + P[o + QingdomLand.F_LVL] + P[o + QingdomLand.F_SRC] * 3.0 + (5.0 if P[o + QingdomLand.F_INK] > 0.0 else 0.0)
		for j in 7:
			v += P[o + QingdomLand.F_G + j] * (j + 1)
		s += v * ((i % 17) + 1)
	return s


func _same(pl: Dictionary, want: Dictionary, tag: String) -> void:
	eq(pl.count, int(want.count), tag + " primitives")
	near(signature(pl), float(want.sig), maxf(1e-6, absf(float(want.sig)) * 1e-12), tag + " signature")
	for p in want.at:
		var s := QingdomLand.sample(pl, p[0], p[1])
		var at := "%s at (%.2f, %.2f)" % [tag, p[0], p[1]]
		near(s.h, p[2], TOL, at + " height")
		near(s.inkO, p[3], TOL, at + " organism ink")
		near(s.inkS, p[4], TOL, at + " segment ink")
		eq(int(s.inkL), int(p[5]), at + " unit level")
		near(s.raised, p[6], TOL, at + " raised")
		near(QingdomLand.height(pl, p[0], p[1]), p[2], TOL, at + " height()")


func test_territories_match_the_site() -> void:
	var g = load_json(GOLDEN)
	if g == null:
		fail("no golden")
		return
	eq(int(g.version), QingdomLand.VERSION, "the golden is for this version of the land")
	check(g.territories.size() >= 60, "a spread of territories (%d)" % g.territories.size())
	for t in g.territories:
		var pl := QingdomLand.plan(t["in"])
		eq(pl.id, t.id, String(t.address) + " organism")
		var forms := []
		for x in pl.quarters:
			forms.append(x.form)
		eq(forms, t.forms, String(t.address) + " forms")
		_same(pl, t, String(t.address))


func test_every_form_and_organism_matches_the_site() -> void:
	var g = load_json(GOLDEN)
	if g == null:
		fail("no golden")
		return
	eq(g.forms.size(), 21, "her 18 segments and 3 machines")
	for f in g.forms:
		_same(QingdomLand.plan(f.q), f, String(f.form))
	eq(g.organisms.size(), 19, "her 18 organisms and ORIGO")
	for o in g.organisms:
		_same(QingdomLand.plan(o.q), o, "organism %d" % int(o.k))
	for u in g.units:
		var ours := QingdomLand.chain_units(u.levels)
		for i in 4:
			for key in ["u0", "u1", "uc", "hl", "hw", "A"]:
				near(float(ours[i][key]), float(u.units[i][key]), 1e-9, "unit %d %s" % [i, key])
			eq(int(ours[i].L), int(u.units[i].L))


func test_bins_give_the_same_grid() -> void:
	# The fast grid (primitives binned by cell) is exactly the pure height at every grid point.
	var reg: Array = Registry.all()
	for q in [reg[0], reg[200], reg[611]]:
		var pl := QingdomLand.plan(q)
		var b := QingdomLand.bins(pl, 16.0, false)
		var n := 49
		var rows: Array = QingdomLand.grid_rows(pl.prims, b, n, 0, n)
		var sp := QingdomLand.SIZE_M / (n - 1)
		var worst := 0.0
		for r in n:
			for c in n:
				var want := QingdomLand.height(pl, -QingdomLand.HALF + c * sp, -QingdomLand.HALF + r * sp)
				worst = maxf(worst, absf(float(rows[0][r * n + c]) - want))
		check(worst < 1e-5, "%s: binned grid = pure heights (worst %s m, float32 store)" % [q.name, str(worst)])
		var ib := QingdomLand.bins(pl, 16.0, true)
		var tn := 37
		var ink: PackedByteArray = QingdomLand.ink_rows(pl.prims, ib, tn, 0, tn)
		var tx := QingdomLand.SIZE_M / tn
		for r in range(0, tn, 3):
			for c in range(0, tn, 3):
				var s := QingdomLand.sample(pl, -QingdomLand.HALF + (c + 0.5) * tx, -QingdomLand.HALF + (r + 0.5) * tx)
				var k := (r * tn + c) * 3
				eq(ink[k], int(roundf(clampf(float(s.inkO) / QingdomLand.INK_M, 0.0, 1.0) * 255.0)), "organism ink texel")
				eq(ink[k + 1], int(roundf(clampf(float(s.inkS) / QingdomLand.INK_M, 0.0, 1.0) * 255.0)), "segment ink texel")


func test_the_body() -> void:
	var pl := QingdomLand.plan(Registry.all()[3])
	eq(QingdomLand.height(pl, 0.0, 0.0), QingdomLand.CORE_H, "the Core plain")
	eq(QingdomLand.height(pl, 80.0, -88.0), QingdomLand.CORE_H, "still the plain inside 120 m")
	eq(QingdomLand.height(pl, QingdomLand.HALF, 12.5), 0.0, "the border meets its neighbour at 0 m")
	eq(QingdomLand.quarter_of(10.0, -10.0), "north", "diagonals go to north/south, as the borders do")
	eq(QingdomLand.quarter_of(30.0, 2.0), "east")
	check(QingdomLand.describe(pl).contains(pl.organism), "the Inspector line names the organism")
	eq(QingdomLand.FORM_RELIEF.size(), 21, "every form says how it reads")
	eq(QingdomLand.ORGANISM_RELIEF.size(), 19, "every organism says how it reads")


func test_sky_constellation_is_the_organism() -> void:
	# Her night: the organism's die as a constellation, from the same plan as the ground, never more than the
	# shader holds; ORIGO's single ring still draws.
	var reg: Array = Registry.all()
	for q in [reg[0], reg[1], reg[5]]:
		var pl := QingdomLand.plan(q)
		var con := DeepFieldSky.constellation(pl)
		var lines: PackedVector4Array = con.lines
		var stars: PackedVector3Array = con.stars
		check(lines.size() > 0 and lines.size() <= DeepFieldSky.CON_MAX, "%s: lines (%d)" % [pl.organism, lines.size()])
		check(stars.size() > 0 and stars.size() <= DeepFieldSky.CON_MAX, "%s: stars (%d)" % [pl.organism, stars.size()])
		for l in lines:
			check(absf(l.x) <= 1.3 and absf(l.y) <= 1.3 and absf(l.z) <= 1.3 and absf(l.w) <= 1.3, "inside the sky patch")
		eq(DeepFieldSky.constellation(pl), con, "the same plan, the same constellation")
	var bare := QingdomLand.plan({"pkg": {"k": 0, "name": "ORIGO"}, "id": "ORIGO", "quarters": []})
	eq((DeepFieldSky.constellation(bare).lines as PackedVector4Array).size(), 8, "ORIGO: the slug's ring as an octagon")


func test_the_inspector_says_what_is_hers_and_ours() -> void:
	var pl := QingdomLand.plan(Registry.get_territory("0xd127839b83cbf537c29b7d268c135f745a0da2e8"))
	var t := DeepFieldTerrain.explain(pl)
	check(t.contains("From Maria's work:") and t.contains("Ours:"), "both labelled")
	check(t.contains(String(pl.organism)), "names the organism")
	for x in pl.quarters:
		if x.form != null:
			check(t.contains(String(x.name)), "names the %s form" % String(x.side))
