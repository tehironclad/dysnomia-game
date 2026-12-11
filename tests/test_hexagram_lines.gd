extends TestCase
## WP 19.1: her six lines (HexagramLines). The bit order is checked against the trigrams' own shapes, written out here
## by their names (independent of the bit rule): ☰ Heaven, ☱ Lake, ☲ Flame, ☳ Thunder, ☴ Wind, ☵ Water, ☶ Mountain, ☷ Earth,
## each bottom → top, true = solid.

const SHAPES := {
	"Heaven": [true, true, true], "Lake": [true, true, false], "Flame": [true, false, true], "Thunder": [true, false, false],
	"Wind": [false, true, true], "Water": [false, true, false], "Mountain": [false, false, true], "Earth": [false, false, false],
}


func test_trigrams_match_their_names() -> void:
	for i in 8:
		var word := HexagramLines.trigram_word(QingdomLand.TRIGRAMS[i])
		eq(HexagramLines.trigram_lines(i), SHAPES[word], "trigram %d %s" % [i, word])


func test_all_64_split_into_her_two_trigrams() -> void:
	for yi in 64:
		var tg := QingdomLand.trigrams(yi)
		var want: Array = SHAPES[HexagramLines.trigram_word(tg["lower"])] + SHAPES[HexagramLines.trigram_word(tg["upper"])]
		eq(HexagramLines.lines(yi), want, "hexagram %d" % yi)


func test_known_hexagrams() -> void:
	eq(HexagramLines.lines(0), [true, true, true, true, true, true], "Qian over Qian: all solid")
	eq(HexagramLines.lines(63), [false, false, false, false, false, false], "Kun over Kun: all broken")
	# Water over Thunder (upper Kan 5, lower Zhen 3): solid at the bottom, then broken, broken, broken, solid, broken.
	eq(HexagramLines.lines(5 * 8 + 3), [true, false, false, false, true, false], "Water over Thunder")


func test_lit_by_tier() -> void:
	eq(HexagramLines.lit(-1), 0, "unmeasured lights none")
	eq(HexagramLines.lit(0), 1, "Wild: the first line")
	eq(HexagramLines.lit(2), 3, "Settlement: three")
	eq(HexagramLines.lit(5), 6, "Capital: all six")
	eq(HexagramLines.lit(9), 6, "never more than six")


func test_unread_gives_nothing() -> void:
	eq(HexagramLines.lines(null), [], "null Entropy")
	eq(HexagramLines.lines(64), [], "out of range")
	eq(HexagramLines.of(null, 3), {}, "of(null)")
	eq(HexagramLines.line({}, true), "the six lines: —", "the card says —")


func test_card_line() -> void:
	var h := HexagramLines.of(6 * 8 + 5, 2)  # Mountain over Water at Settlement
	eq(h["upper"], "Gen:Mountain", "upper")
	eq(h["lower"], "Kan:Water", "lower")
	eq(HexagramLines.line(h, true), "Mountain over Water · 3 of 6 lines lit", "with the tier")
	eq(HexagramLines.line(h, false), "Mountain over Water · lines lit: — (development unread)", "tier unread")


func test_ring_arcs() -> void:
	eq(HexagramLines.ring_arcs(true).size(), 1, "a solid line is one closed ring")
	var b := HexagramLines.ring_arcs(false)
	eq(b.size(), 2, "a broken line is two arcs")
	for a in b:
		check(float(a[0]) < float(a[1]), "arc runs forward")
	# the bead's angle (0) is inside the first arc, the gaps at ±90°
	check(float(b[0][0]) < 0.0 and float(b[0][1]) > 0.0, "bead on the first arc")
	check(float(b[0][1]) < PI * 0.5 and float(b[1][0]) > PI * 0.5, "a gap at +90°")


func test_heart_rings_follow_the_lines() -> void:
	var yi := 5 * 8 + 3  # Water over Thunder: solid, broken, broken, broken, solid, broken
	var want := [true, false, false, false, true, false]
	for i in 6:
		eq(HeartOrrery.ring_solid(yi, 5, i), want[i], "ring %d at Capital" % i)
	check(HeartOrrery.ring_solid(null, 5, 1), "hexagram unread: a closed ring")
	check(HeartOrrery.ring_solid(yi, -1, 1), "tier unread: a closed ring")
	var m := HeartOrrery.arc_tube(2.5, 0.035, HexagramLines.ring_arcs(false), 32, 6)
	eq(m.get_surface_count(), 1, "a broken line is one mesh")
	var n := (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	eq(n, 2 * (32 * 6 * 6 + 2 * 6 * 3), "two arcs: tube quads and two caps each")


## Her stage names follow the lit lines; an unmeasured tier has no stage.
func test_stages() -> void:
	eq(HexagramLines.STAGES.size(), 6)
	eq(HexagramLines.stage(-1), "—")
	eq(HexagramLines.stage(0), "Stage I · Embryonic range")
	eq(HexagramLines.stage(2), "Stage III · Dual-taxon metamorphosis")
	eq(HexagramLines.stage(5), "Stage VI · Planetary ring and Rule 12 cycle")
	eq(HexagramLines.stage(9), "Stage VI · Planetary ring and Rule 12 cycle")
