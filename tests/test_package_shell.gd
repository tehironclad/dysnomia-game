extends TestCase
## Her packages as buildings (WP 12.4, PackageShell): each kind stands its own count of leads, in her
## counter-clockwise order; a doorway keeps its gap; the feet are lit only by the territory's own pin levels.

const SIZE := Vector3(11.0, 6.0, 7.0)


func test_counts_by_kind() -> void:
	eq(PackageShell.layout("dip40", SIZE).size(), 40, "a DIP-40: twenty a side, two sides")
	eq(PackageShell.layout("pll44", SIZE).size(), 44, "a PLL-44: eleven a side, four sides")
	eq(PackageShell.layout("tssop56", SIZE).size(), 56)
	eq(PackageShell.layout("qsop28", SIZE).size(), 28)
	eq(PackageShell.layout("nope", SIZE), [], "an unknown kind stands nothing")
	var sides := {}
	for s in PackageShell.layout("dip40", SIZE):
		sides[s.side] = int(sides.get(s.side, 0)) + 1
	eq(sides, {0: 20, 2: 20}, "a dual in-line package: the front and the back")


func test_order_and_gap() -> void:
	var all := PackageShell.layout("dip40", SIZE)
	for i in all.size():
		eq(int(all[i].pin), i, "pins numbered in order")
	var front: Array = all.filter(func(s): return s.side == 0)
	for i in front.size() - 1:
		check(float(front[i + 1].along) > float(front[i].along), "the front runs left to right")
	var gapped := PackageShell.layout("dip40", SIZE, [[-1.3, 1.3]])
	check(gapped.size() < 40, "the door keeps its gap")
	for s in gapped:
		if s.side == 0:
			check(absf(float(s.along)) > 1.3, "no lead in the doorway (at %.2f)" % float(s.along))
	# A skipped lead keeps its number: the pins after the door are numbered as on the whole package.
	eq(int(gapped[gapped.size() - 1].pin), 39)


func test_feet_lit_by_the_territory() -> void:
	eq(PackageShell.foot_color({}, 3).a, 0.0, "no package: unlit")
	var q: Dictionary = Registry.all()[0] if Registry.count() > 0 else {}
	if q.is_empty():
		return
	var pkg := QfnPackage.of(q)
	for pin in 16:
		var b: Dictionary = pkg.banks[pin / 4]
		var c := PackageShell.foot_color(pkg, pin)
		if b.levels == null:
			eq(c.a, 0.0, "a bank with no number stays dark")
		else:
			check(absf(c.a - (0.15 + 0.25 * int(b.levels[pin % 4]))) < 0.001, "lit by its level")
	eq(PackageShell.foot_color(pkg, 17), PackageShell.foot_color(pkg, 1), "her sixteen, round and round")


func test_leads_down_the_side_walls() -> void:
	var s := PackageShell.layout("dip40", SIZE, [[-1.3, 1.3]], [1, 3])
	eq(s.size(), 40, "the door's gap is on the front; the leads stand on the side walls")
	for x in s:
		check(int(x.side) in [1, 3], "a side wall")


## Her ontogeny on the die paddle (DevelopmentSite.ball_grid): 16 → 64 → 144 → 256 → 361 with the tier, less the
## balls where the plaza's own things stand.
func test_ontogeny() -> void:
	eq(DevelopmentSite.ball_grid(0).size(), 0, "Wild: the bare paddle")
	var last := 0
	for t in range(1, 6):
		var g := DevelopmentSite.ball_grid(t)
		var n: int = DevelopmentSite.BALLS[t]
		check(g.size() <= n * n and g.size() > last, "tier %d: more balls than the tier before, at most %d" % [t, n * n])
		last = g.size()
		for p in g:
			check(absf(p.x) <= DevelopmentSite.PADDLE and absf(p.y) <= DevelopmentSite.PADDLE, "on the paddle")
			check(p.length() >= 11.5, "clear of the room and the pylons")
	eq(DevelopmentSite.ball_grid(4), DevelopmentSite.ball_grid(4), "the same for everyone")
	eq(DevelopmentSite.BALLS.slice(1, 5).map(func(n): return n * n), [16, 64, 144, 256], "her ontogeny's counts")


## The monolith's bond wires (her QFN-16's sixteen) and the rim's hubs (sixteen), and her LFBGA-2048's joints.
func test_monolith_hubs_tower() -> void:
	var w := VoidMonolith.wires()
	eq(w.size(), 16, "sixteen bond wires")
	for pair in w:
		check((pair[1] as Vector3).y < (pair[0] as Vector3).y, "each falls from its pad to the ground")
		check(absf((pair[1] as Vector3).x) > absf((pair[0] as Vector3).x), "and lands out from the die")
	eq(QfnBody.hub_spots().size(), 16, "sixteen raised hubs")
	var spec := {"kind": "supertall", "roof": 320.0}
	var ms := LandmarkPlan.masses(spec)
	var js := TowerPackages.joints(ms, 320.0)
	eq(js.size(), 7, "the supertall: one mass at each of the seven joints between her eight layers")
	eq(TowerPackages.ball_spots(js[0]).size(), 64, "sixteen balls a side under each slab")
