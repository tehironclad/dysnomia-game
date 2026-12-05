class_name OrganismClass
extends RefCounted
## A territory's organism and her class for it (2026-12-05; the site's lib/organism-class.js, the same rule).
##
## A territory's organism is the first of her 18 tally-stick primes that divides its Entropy (QfnPackage.organism_of;
## that rule is our reading of her sieve, the primes and organisms are hers). Her Basel 1578 atlas sorts the 18 into
## two classes: 14 STOCK packages ("BLACK STOCK Prime Notch", primes 2–43) and 4 RED FOIL packages (QFN-15…18,
## primes 47–61). A territory none of them divides is ORIGO, the bare die. Those words are hers; there is no rank
## among them and no count in them. Maria ranks no territories: the game ranks them by development (Development,
## the Hypobar total), as the Field's list and the site's Ranks do.
##
## This replaced the entropy bands (Common → Mythic, the site's old cut-offs on the SIZE of Entropy; Entropy divides
## every Su, so a "Mythic" grew slowest) and then a count of how many share an organism ("1 of 473", our scale).
##   OrganismClass.k_of(entropy)    -1 unread, 0 ORIGO, 1…18
##   OrganismClass.class_of(k)      "stock" | "foil" | "bare" ("" unread)
##   OrganismClass.word(k)          "stock" | "red foil" | "bare die" ("—" unread)
##   OrganismClass.label(k)         "Velella · stock", "Nanomia · red foil", "ORIGO · bare die" ("—" unread)
##   OrganismClass.color(k)         the kingdom of her pair (1–6 Plant, 7–12 Animal, 13–18 Fungal), foils lighter, ORIGO violet

const ORIGO_COLOR := Color("#6b5a8e")
const UNREAD_COLOR := Color("#5d6578")
const WORDS := {"stock": "stock", "foil": "red foil", "bare": "bare die"}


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


static func class_of(k: int) -> String:
	if k < 0:
		return ""
	if k == 0:
		return "bare"
	return "foil" if is_foil(k) else "stock"


static func word(k: int) -> String:
	return String(WORDS.get(class_of(k), "—"))


static func label(k: int) -> String:
	return "—" if k < 0 else "%s · %s" % [name_of(k), word(k)]


## The label for a territory record.
static func line_for(q: Dictionary) -> String:
	return label(k_of(q.get("entropy")))


## Her pair's kingdom (Qingdom.pair), foils lighter, ORIGO violet, unread dim.
static func color(k: int) -> Color:
	if k < 0:
		return UNREAD_COLOR
	var pr = Qingdom.pair(k)
	if pr == null:
		return ORIGO_COLOR
	var c: Color = Qingdom.KINGDOMS[String(pr.kingdom)].night
	return c.lightened(0.35) if is_foil(k) else c
