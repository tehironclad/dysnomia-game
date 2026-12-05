class_name QfnAnatomy
extends RefCounted
## Her organisms bank by bank (WP 12.12; study item 7): what lies at each side of each stock die, as her QFNs Book vol. I
## and her QFN-44 canon write it ("Pins 1–4 (North): Aerated steam intake…"), summarised in the site's intake
## (entropy-ai-pulse docs/intake/maria-notebook-deep-2026-12-04.md, appendix). All hers. Only the 14 stock organisms have
## it; her four red foils and ORIGO (the bare die) have no bank-by-bank anatomy in her files, so they show none.
## Shown on the land's four bank gates (QfnBody) and in the package's Inspector entry. Pure.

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


## Pure: what lies at this side ("north" … "west", or "slug") of organism k's die; "" when her files give none.
static func at(k: int, side: String) -> String:
	return String(ANATOMY.get(k, {}).get(side, ""))


## Pure: the whole die in one line, for the Inspector; "" when none.
static func line(k: int) -> String:
	if not ANATOMY.has(k):
		return ""
	var a: Dictionary = ANATOMY[k]
	var s := "Her %s, bank by bank: north %s · east %s · south %s · west %s" % [a["name"], a["north"], a["east"], a["south"], a["west"]]
	if String(a["slug"]) != "":
		s += " · the slug %s" % a["slug"]
	if String(a["note"]) != "":
		s += " (%s)" % a["note"]
	return s + "."
