class_name QfnAnatomy
extends RefCounted
## Her organisms bank by bank (WP 12.12; study item 7): what lies at each side of each stock die, as her QFNs Book vol. I
## and her QFN-44 canon write it ("Pins 1–4 (North): Aerated steam intake…"), summarised in the site's intake
## (entropy-ai-pulse docs/intake/maria-notebook-deep-2026-12-04.md, appendix). All hers. The 14 stock organisms have it
## bank by bank. Her four red foils have no bank-by-bank table, but her Basel atlas (folios 5–6) gives each a morphology
## line of four like parts and a home bank (WP 20.12): Myxobolus "4 polar capsules, West CELERITAS", Syringammina
## "4 stercome conduits, East SPATIUM", Nanomia "4 radial canals, South PONDUS", Mnemiopsis "4 ciliated balancers, North
## ACTIO" (FOILS; the land draws these, QingdomLand). ORIGO, the bare die, has none. Her Velella's four nacre contact
## pads (PADS) she names per Akiko layer (Vol. "dynamicness programming"). Shown on the land's four bank gates (QfnBody)
## and in the package's Inspector entry. Pure.

const ANATOMY := {
	1: {"name": "Velella", "north": "aerated steam intake", "east": "outer chamber pneumatic storage", "south": "chitinous sail tare and drag",
		"west": "ventral gastrovascular canal", "slug": "central gastrozoid orifice", "note": "four siphons radial from the gastrozoid"},
	2: {"name": "Cranchiid", "north": "brachial retractor", "east": "ammoniacal coelom", "south": "hydrostatic buoyancy ballast",
		"west": "funnel siphon ejection", "slug": "central statocyst pocket", "note": "four lobes: optic, visceral, pedal, brachial"},
	3: {"name": "Peridinium", "north": "apical epitheca pore and upper sulcus", "east": "right transverse cingulum girdle",
		"south": "antapical hypotheca horns and lower sulcus", "west": "left transverse cingulum jet", "slug": "pusule at the cingulum and sulcus crossing", "note": ""},
	4: {"name": "Coscinodiscus", "north": "epivalve rimoportula jet", "east": "right areola cribrum chamber", "south": "hypovalve girdle band",
		"west": "left radial raphe siphon", "slug": "central hyaline annulus", "note": "a hexagonal cribrum sieve, four radial raphe slits"},
	5: {"name": "Bathysiphon", "north": "stepped terminal aperture", "east": "arenaceous spicule chimney wall", "south": "basal detrital ballast collar",
		"west": "granuloreticulopodial traction conduit", "slug": "", "note": "a tubular spire, four stepped aperture loculi"},
	6: {"name": "Euplectella", "north": "oscular crown ridge struts", "east": "graded-index silica waveguide cage", "south": "basal holdfast spicule tuft",
		"west": "helical parietal fenestrae", "slug": "oscular atrium", "note": "a square-lattice cylinder, four 45° helical ridges, a sieve plate"},
	7: {"name": "Chironex", "north": "upper lens", "east": "subumbrellar bell", "south": "velarium", "west": "radial bell pulsation",
		"slug": "manubrial gastric drain", "note": ""},
	8: {"name": "Aulacantha", "north": "apical astropyle proboscis", "east": "hollow silica needle cage", "south": "dual parapyle exhaust",
		"west": "axopodial bus", "slug": "podoconus apex", "note": ""},
	9: {"name": "Gonium", "north": "anterior flagellar quartet", "east": "dextral bridge quartet", "south": "posterior meniscus shunt quartet",
		"west": "sinistral ciliary quartet", "slug": "four central protoplasts", "note": "4 central and 12 peripheral cells: 16 cells, 16 pins"},
	10: {"name": "Ciona", "north": "oral branchial siphon", "east": "tunicin mantle chamber", "south": "peripheral vascular ampulla bulbs",
		"west": "atrial excurrent jet", "slug": "endostyle drain", "note": ""},
	11: {"name": "Strongylocentrotus", "north": "aboral madreporite stone canal", "east": "stereom trabecular vault", "south": "podial ball-check valves",
		"west": "ambulacral pore-doublet tube feet", "slug": "peristomial lantern orifice", "note": ""},
	12: {"name": "Bugula", "north": "eversible lophophore crown", "east": "frontal ascus sac", "south": "corner avicularium snap-valves",
		"west": "interzooidal stolon", "slug": "", "note": ""},
	13: {"name": "Dunkleosteus", "north": "four-bar gnathal linkage", "east": "cranio-thoracic dermal shield", "south": "lateral-line neuromast grooves",
		"west": "suborbital pressure conduit", "slug": "central nuchal pivot", "note": ""},
	14: {"name": "Lithothamnion", "north": "multiporate ostiole nozzles", "east": "perithallial conceptacle dome", "south": "hypothallial basal crust",
		"west": "piezosiphon spore canal", "slug": "conceptacle floor pit plug", "note": ""},
}

## Her four red foils (her Basel atlas, folios 5–6): four like parts and the home bank (side, her Latin word).
const FOILS := {
	15: {"name": "Myxobolus", "parts": "4 polar capsules", "home": "west", "latin": "CELERITAS"},
	16: {"name": "Syringammina", "parts": "4 stercome conduits", "home": "east", "latin": "SPATIUM"},
	17: {"name": "Nanomia", "parts": "4 radial canals", "home": "south", "latin": "PONDUS"},
	18: {"name": "Mnemiopsis", "parts": "4 ciliated balancers", "home": "north", "latin": "ACTIO"},
}

## Her Velella's four nacre contact pads (her Akiko/4 table: Space 1 LAU "Umbo Hinge", Space 2 QING "Pallial Meniscus",
## Space 3 YUE "Adductor Myostracum", Space 4 GWAT "Ventral Commissure"), keyed by the layer that owns the bank. Her table
## also gives each a slope, and there it pairs QING with 22,528 and YUE with 42,768, the reverse of her QFN.md, which the
## gates follow (LEARNINGS §38): we pair each pad with its LAYER, not its slope (our reading, said so).
const PADS := {"LAU": "Umbo Hinge", "QING": "Pallial Meniscus", "YUE": "Adductor Myostracum", "GWAT": "Ventral Commissure"}


## Pure: her Velella's pad on the bank this layer owns ("" for any other organism or layer).
static func pad(k: int, family: String) -> String:
	return String(PADS.get(family, "")) if k == 1 else ""


## Pure: what lies at this side ("north" … "west", or "slug") of organism k's die; "" when her files give none.
static func at(k: int, side: String) -> String:
	if FOILS.has(k):  # a red foil: its four parts on its home bank only
		var f: Dictionary = FOILS[k]
		return "%s (her home bank, %s)" % [f["parts"], f["latin"]] if side == String(f["home"]) else ""
	return String(ANATOMY.get(k, {}).get(side, ""))


## Pure: the whole die in one line, for the Inspector; "" when none.
static func line(k: int) -> String:
	if FOILS.has(k):
		var f: Dictionary = FOILS[k]
		return "Her %s, a red foil: %s, home bank %s (%s); her Basel atlas gives no bank-by-bank anatomy for it." % [
			f["name"], f["parts"], String(f["home"]).capitalize(), f["latin"]]
	if not ANATOMY.has(k):
		return ""
	var a: Dictionary = ANATOMY[k]
	var s := "Her %s, bank by bank: north %s · east %s · south %s · west %s" % [a["name"], a["north"], a["east"], a["south"], a["west"]]
	if String(a["slug"]) != "":
		s += " · the slug %s" % a["slug"]
	if String(a["note"]) != "":
		s += " (%s)" % a["note"]
	if k == 1:
		s += " Her four nacre pads: west (LAU) %s, south (QING) %s, east (YUE) %s, north (GWAT) %s (paired by layer: ours)" % [
			PADS["LAU"], PADS["QING"], PADS["YUE"], PADS["GWAT"]]
	return s + "."
