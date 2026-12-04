class_name OrganismRarity
extends RefCounted
## How rare a territory is: how many territories share its organism (2026-12-04; the site's lib/rarity.js, the same rule).
##
## A territory's organism is the first of her 18 tally-stick primes that divides its Entropy (QfnPackage.organism_of;
## that rule is our reading of her sieve, the primes and organisms are hers). Its rarity is how many territories share
## that organism, counted over the registry: a fact, not a scale. Her four RED FOIL organisms (QFN-15…18) are marked.
## The colour is the kingdom of her pair for that organism (her QFN-44 canon: QFN-k with QFN-SEG-k; 1–6 Plant,
## 7–12 Animal, 13–18 Fungal), foils lighter, ORIGO violet: the Field's Organism colours.
##
## This replaces the entropy bands (Common → Mythic, the site's old cut-offs on the SIZE of Entropy). Entropy divides
## every Su (Ω = Fornax ÷ Entropy), so a "Mythic" grew slowest, and the bands matched nothing she drew. Real counts do
## not follow her T1–T6 pair tiers either (T6 has 11 territories, T5 4), so there are no tier names here.
##   OrganismRarity.k_of(entropy)        -1 unread, 0 ORIGO, 1…18
##   OrganismRarity.counts(list)         {k: n} over territory records
##   OrganismRarity.shared()             counts over Registry.all(), cached until the registry grows
##   OrganismRarity.label(k, counts)     "Velella · 1 of 473" ("Velella" with no counts; "—" unread)

const ORIGO_COLOR := Color("#6b5a8e")
const UNREAD_COLOR := Color("#5d6578")

static var _cache := {}
static var _cache_n := -1


static func k_of(entropy) -> int:
	if entropy == null or QfnPackage._big(entropy) == null:
		return -1
	var o: Dictionary = QfnPackage.organism_of(entropy)
	return int(o.get("k", 0))


static func name_of(k: int) -> String:
	if k < 0:
		return "—"
	if k == 0:
		return "ORIGO"
	return String(QfnPackage.PACKAGES[k - 1].name)


static func is_foil(k: int) -> bool:
	return k >= 15 and k <= 18


## Her pair's kingdom (Qingdom.pair), foils lighter, ORIGO violet, unread dim.
static func color(k: int) -> Color:
	if k < 0:
		return UNREAD_COLOR
	var pr = Qingdom.pair(k)
	if pr == null:
		return ORIGO_COLOR
	var c: Color = Qingdom.KINGDOMS[String(pr.kingdom)].night
	return c.lightened(0.35) if is_foil(k) else c


static func counts(list: Array) -> Dictionary:
	var out := {}
	for q in list:
		if not (q is Dictionary):
			continue
		var k := k_of((q as Dictionary).get("entropy"))
		if k >= 0:
			out[k] = int(out.get(k, 0)) + 1
	return out


static func shared() -> Dictionary:
	var all: Array = Registry.all()
	if all.size() != _cache_n:
		_cache = counts(all)
		_cache_n = all.size()
	return _cache


static func label(k: int, c: Dictionary = {}) -> String:
	if k < 0:
		return "—"
	var nm := name_of(k)
	if c.is_empty():
		return nm
	return "%s · 1 of %s" % [nm, _thousands(int(c.get(k, 0)))]


## The line for a territory record, counted over the registry, with her foil mark.
static func line_for(q: Dictionary) -> String:
	var k := k_of(q.get("entropy"))
	return label(k, shared()) + (" · foil" if is_foil(k) else "")


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
