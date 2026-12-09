class_name HexagramLines
## WP 19.1 (LEARNINGS §116): her six lines are her six stages. Her Taiji narration (the Whisper translation, 1:59):
## "the six [lines] in the Taiji's 64 hexagrams correspond exactly to the six stages of the system's biological
## expansion". The game has six tiers (Development: Wild … Capital), and every territory has her YI hexagram, its card
## field # = QING.Entropy() mod 64 (QfnPackage), whose two trigrams her FET table names: upper = TRIGRAMS[# >> 3],
## lower = TRIGRAMS[# & 7] (QingdomLand.trigrams). So the territory's own hexagram grows line by line, from the bottom,
## as it develops: tier t lights t + 1 lines.
##
## Hers: the joining of lines to stages, the hexagram, its trigrams and their order. Ours: which line of a trigram each
## index bit is. Her table runs in the Fu Xi order (Qian, Dui, Li, Zhen, Xun, Kan, Gen, Kun), the binary order in which
## Qian is all solid and Kun all broken: bit 2 of the index is the bottom line, bit 1 the middle, bit 0 the top, and a
## set bit is a broken line. (Qian 0 ☰, Dui 1 ☱ broken on top, Zhen 3 ☳ solid at the bottom, Gen 6 ☶ solid on top.)
## Pure, and territory state only: no viewer's numbers. Unread Entropy = no lines; an unmeasured tier lights none.

const LINES := 6

## Her six stages, line 1 (the bottom) to line 6, in her own words: the growth timeline on her Taiji slide (2:20) and,
## the same six, her Lontara Tai Chi table ("Line 1 (初爻) — Stage I: Embryonic Blueprint" … "Line 6 (上爻) — Stage VI:
## Planetary Atoll & Rule 12 Return"). Her bead counts per stage (16, 256, 512, 2,048 …) are hers and not the game's
## tiers: only the order is taken.
const STAGES := ["Embryonic range", "Ontogeny", "Dual-taxon metamorphosis", "Colony reef and interposer",
	"Self-hosting quine and spores", "Planetary ring and Rule 12 cycle"]


## A trigram's three lines from the bottom, true = solid (her index 0..7, the Fu Xi order).
static func trigram_lines(i: int) -> Array:
	return [(i & 4) == 0, (i & 2) == 0, (i & 1) == 0]


## The hexagram's six lines from the bottom (lines 1–3 the lower trigram, 4–6 the upper), true = solid; [] unread.
static func lines(yi) -> Array:
	if yi == null:
		return []
	var n := int(yi)
	if n < 0 or n > 63:
		return []
	return trigram_lines(n & 7) + trigram_lines(n >> 3)


## How many lines a tier lights: Wild (0) the first, Capital (5) all six; unmeasured (< 0) none.
static func lit(tier: int) -> int:
	return 0 if tier < 0 else clampi(tier + 1, 0, LINES)


## Everything one territory needs: {lines, lit, upper, lower, yi}; {} when the hexagram is unread.
static func of(yi, tier: int) -> Dictionary:
	var ls := lines(yi)
	if ls.is_empty():
		return {}
	var tg := QingdomLand.trigrams(int(yi))
	return {"yi": int(yi), "lines": ls, "lit": lit(tier), "upper": String(tg["upper"]), "lower": String(tg["lower"])}


## Her stage for a tier ("Stage III · Dual-taxon metamorphosis"); an unmeasured tier: "—".
static func stage(tier: int) -> String:
	var n := lit(tier)
	if n <= 0:
		return "—"
	return "Stage %s · %s" % [["I", "II", "III", "IV", "V", "VI"][n - 1], STAGES[n - 1]]


## A trigram's English name from her table's "Gen:Mountain".
static func trigram_word(t: String) -> String:
	var p := t.split(":")
	return p[1] if p.size() > 1 else t


## The card's line: "Mountain over Water · 3 of 6 lines lit"; the hexagram unread: "—".
static func line(h: Dictionary, tier_known: bool) -> String:
	if h.is_empty():
		return "her six lines: —"
	var head := "%s over %s" % [trigram_word(h["upper"]), trigram_word(h["lower"])]
	if not tier_known:
		return "%s · lines lit: — (development unread)" % head
	return "%s · %d of 6 lines lit" % [head, int(h["lit"])]


## Ring k of the Heart (k = line index from the bottom) as arcs [from, to] in radians on the ring's own circle: a
## solid line one closed ring, a broken line two arcs with gaps at ±90°, clear of the bead at angle 0.
static func ring_arcs(solid: bool, gap: float = 0.5) -> Array:
	if solid:
		return [[0.0, TAU]]
	var h := gap * 0.5
	return [[-PI * 0.5 + h, PI * 0.5 - h], [PI * 0.5 + h, PI * 1.5 - h]]
