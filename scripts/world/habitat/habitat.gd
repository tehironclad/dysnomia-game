class_name Habitat
extends RefCounted
## Every QING its own place (WP 13.6, LEARNINGS §69; docs/DESIGN_UNIQUE_QINGS_2026-12-07.md). Pure.
## Her 18 organisms are all sea creatures, each with a real habitat, and her QFNs Book atlas has volumes for those
## habitats (vents, trench, sea ice, plankton, comb jellies…). A territory's habitat follows its organism (hers: the first
## of her tally-stick primes dividing Entropy, QfnPackage.organism_of); the frozen look of each habitat and its forms are
## ours. Its climate follows its latitude (chain: HECKE.Compliment(Waat) projected by Coords, the Field's own place):
## the sun's path tilts with it, and the polar land keeps an ice sheet. Scenery only, never a number: no habitat changes a
## price, a bar or a move. Territory state only, so every viewer (and a neighbour's border) sees the same land.

## id → {name, organisms (her k), volumes (her atlas, by name), ground [hi, lo], pattern, pattern_k, tint, motes, mote_d,
##        ice (the habitat's own), flora [{kind, a, b, glow, size, n}], words}
## pattern: 0 none, 1 polygon cracks, 2 ripples, 3 growth rings, 4 pores, 5 strata, 6 die grid (HabitatPattern in the shader).
const HABITATS := {
	"float_sea": {"name": "frozen float-sea", "organisms": [1, 17], "volumes": "Vol 82, 63",
		"ground": [Color("#0e3550"), Color("#04121e")], "pattern": 1, "pattern_k": 0.55, "tint": Color("#6fc9ff"),
		"motes": Color("#7fd8ff"), "mote_d": 0.03, "ice": 0.25,
		"flora": [{"kind": "float", "a": Color("#2b6fd6"), "b": Color("#bfe3ff"), "glow": 0.45, "size": Vector2(2.6, 6.0), "n": 520}],
		"words": "the ocean's surface, frozen: a glassy sheet cracked into plates, the sailors' floats held in it with their sails up"},
	"glow_deep": {"name": "the glowing deep", "organisms": [2, 18], "volumes": "Vol 88, 89, 83",
		"ground": [Color("#161046"), Color("#05031a")], "pattern": 0, "pattern_k": 0.0, "tint": Color("#8a7dff"),
		"motes": Color("#3dffd2"), "mote_d": 0.22, "ice": 0.0,
		"flora": [{"kind": "bell", "a": Color("#2a2a7a"), "b": Color("#62fff0"), "glow": 1.1, "size": Vector2(2.5, 8.0), "n": 260}],
		"words": "deep water's dark, lit by its animals: bioluminescent specks in the ground and tall glass bells with lit comb rows"},
	"bloom": {"name": "plankton bloom", "organisms": [3, 8], "volumes": "Vol 63, 83",
		"ground": [Color("#0a3a3c"), Color("#021416")], "pattern": 4, "pattern_k": 0.35, "tint": Color("#4ff0e0"),
		"motes": Color("#5aa8ff"), "mote_d": 0.3, "ice": 0.0,
		"flora": [{"kind": "spiked", "a": Color("#c9e6e2"), "b": Color("#7af7ff"), "glow": 0.35, "size": Vector2(1.8, 5.0), "n": 560}],
		"words": "a bloom frozen where it glowed: blue sparks underfoot, silica skeletons with their spines out"},
	"sea_ice": {"name": "sea ice", "organisms": [4], "volumes": "Vol 76, 85",
		"ground": [Color("#5b7690"), Color("#1d2c3c")], "pattern": 1, "pattern_k": 0.8, "tint": Color("#d8f0ff"),
		"motes": Color("#ffffff"), "mote_d": 0.0, "ice": 0.55,
		"flora": [{"kind": "pillbox", "a": Color("#b9d6e6"), "b": Color("#ffe9a6"), "glow": 0.3, "size": Vector2(2.0, 5.0), "n": 620}],
		"words": "pack ice cracked into pressure polygons, diatoms' glass pillboxes caught in it"},
	"pond": {"name": "frozen pond", "organisms": [9], "volumes": "Vol 61",
		"ground": [Color("#1d4a26"), Color("#06160a")], "pattern": 3, "pattern_k": 0.5, "tint": Color("#8cff8a"),
		"motes": Color("#b4ff7a"), "mote_d": 0.04, "ice": 0.3,
		"flora": [{"kind": "plate16", "a": Color("#3f9a3c"), "b": Color("#c8ff6a"), "glow": 0.3, "size": Vector2(2.5, 6.0), "n": 460}],
		"words": "fresh water frozen in growth rings, sixteen-cell colonies lying flat in the ice"},
	"ooze_dunes": {"name": "ooze dunes", "organisms": [5], "volumes": "Vol 107, 108, 91–103",
		"ground": [Color("#5a5040"), Color("#1c1812")], "pattern": 2, "pattern_k": 0.7, "tint": Color("#ffd9a0"),
		"motes": Color("#ffe0a0"), "mote_d": 0.0, "ice": 0.0,
		"flora": [{"kind": "tubes", "a": Color("#8a7458"), "b": Color("#d8c19a"), "glow": 0.0, "size": Vector2(1.8, 5.0), "n": 540}],
		"words": "sea-floor ooze in long ripples, foraminifera's tubes of stuck grains standing in it"},
	"trench": {"name": "trench floor", "organisms": [16], "volumes": "Vol 84, 75",
		"ground": [Color("#1a1a22"), Color("#040406")], "pattern": 2, "pattern_k": 0.25, "tint": Color("#9aa0c0"),
		"motes": Color("#ff8a5a"), "mote_d": 0.02, "ice": 0.0,
		"flora": [{"kind": "mound", "a": Color("#4a4652"), "b": Color("#8b7f92"), "glow": 0.0, "size": Vector2(2.5, 7.0), "n": 300}],
		"words": "the hadal floor: fine black ooze in slow swells, the giant single cells' lumpy mounds"},
	"sponge_reef": {"name": "glass-sponge reef", "organisms": [6], "volumes": "Vol 75, 57, 59",
		"ground": [Color("#2a3440"), Color("#0a0e14")], "pattern": 4, "pattern_k": 0.4, "tint": Color("#cfe8ff"),
		"motes": Color("#cfe8ff"), "mote_d": 0.05, "ice": 0.0,
		"flora": [{"kind": "basket", "a": Color("#d6e6ee"), "b": Color("#9fd0ff"), "glow": 0.3, "size": Vector2(2.5, 7.0), "n": 300}],
		"words": "a deep reef of glass: lattice baskets of spicules standing on a sieved slate floor"},
	"shallows": {"name": "warm shallows", "organisms": [7, 14], "volumes": "(no volume names them)",
		"ground": [Color("#6a2a3a"), Color("#1e0a10")], "pattern": 3, "pattern_k": 0.35, "tint": Color("#ffb0c0"),
		"motes": Color("#9ffcff"), "mote_d": 0.03, "ice": 0.0,
		"flora": [{"kind": "knobs", "a": Color("#d4607a"), "b": Color("#ffc0b0"), "glow": 0.05, "size": Vector2(1.8, 4.8), "n": 560}],
		"words": "a warm reef turned to stone: coral-pink crusts of knobs, the box jellies' shallows"},
	"rock_reef": {"name": "rocky reef", "organisms": [10, 11, 12], "volumes": "Vol 64, 81, 53",
		"ground": [Color("#5a3220"), Color("#180c06")], "pattern": 4, "pattern_k": 0.3, "tint": Color("#ffb060"),
		"motes": Color("#ffffff"), "mote_d": 0.0, "ice": 0.0,
		"flora": [{"kind": "spiked", "a": Color("#5a1e3a"), "b": Color("#c05a8a"), "glow": 0.0, "size": Vector2(1.4, 3.8), "n": 420},
			{"kind": "barrel", "a": Color("#b07a40"), "b": Color("#ffd08a"), "glow": 0.0, "size": Vector2(1.8, 4.6), "n": 260}],
		"words": "a rocky reef in rust and ochre: urchins with their spines out, sea squirts' barrels with their two siphons"},
	"fossil_bed": {"name": "fossil bed", "organisms": [13], "volumes": "(no volume names them)",
		"ground": [Color("#6a6050"), Color("#201c16")], "pattern": 5, "pattern_k": 0.6, "tint": Color("#f0e2c0"),
		"motes": Color("#ffffff"), "mote_d": 0.0, "ice": 0.0,
		"flora": [{"kind": "slab", "a": Color("#cdbf9e"), "b": Color("#8a7c62"), "glow": 0.0, "size": Vector2(2.0, 6.0), "n": 380}],
		"words": "banded shale with the armoured fish's bone plates weathering out of it"},
	"spore_field": {"name": "spore field", "organisms": [15], "volumes": "(no volume names them)",
		"ground": [Color("#4a2a4a"), Color("#140814")], "pattern": 4, "pattern_k": 0.5, "tint": Color("#ff9ae8"),
		"motes": Color("#ffb0f0"), "mote_d": 0.06, "ice": 0.0,
		"flora": [{"kind": "spore", "a": Color("#e8c8e0"), "b": Color("#ff6ad8"), "glow": 0.3, "size": Vector2(1.8, 4.6), "n": 520}],
		"words": "a field of the parasite's spores: paired valves, each with its four polar capsules"},
	"bare_die": {"name": "the bare die", "organisms": [0], "volumes": "—",
		"ground": [Color("#3a3c44"), Color("#101116")], "pattern": 6, "pattern_k": 0.6, "tint": Color("#d6e0f0"),
		"motes": Color("#ffffff"), "mote_d": 0.0, "ice": 0.0, "flora": [],
		"words": "ORIGO, the exposed slug: silicon grey ruled in its die grid, where nothing grows"},
}

## Climate bands by |latitude| (ours): the tropics and polar circles as Earth's, on Dysnomia's chain coordinates.
const TROPIC := 23.0
const POLAR := 66.0
const POLAR_ICE := 0.55   ## the ice sheet a polar territory keeps (the shader's ice_cover, with the habitat's own)
const MAX_TILT := 72.0    ## the sun's path never tilts past this, so a polar day still has a low sun
const DEFAULT_TILT := 28.0  ## the old fixed tilt: an unread latitude keeps it


## Pure: the habitat id for her organism number (0..18).
static func id_for(k: int) -> String:
	for id in HABITATS:
		if (HABITATS[id]["organisms"] as Array).has(k):
			return id
	return "bare_die"


## Pure: the climate at a latitude (degrees; null = unread). tilt: the sun path's tilt in degrees, signed (south of the
## equator the sun crosses the north).
static func climate(lat) -> Dictionary:
	if lat == null:
		return {"band": "", "name": "—", "ice": 0.0, "tilt": DEFAULT_TILT, "lat": null}
	var l := float(lat)
	var a := absf(l)
	var band := "polar" if a > POLAR else ("temperate" if a > TROPIC else "tropical")
	var ice := POLAR_ICE * clampf((a - POLAR) / 10.0 + 0.5, 0.5, 1.0) if band == "polar" else 0.0
	return {"band": band, "name": band, "ice": ice, "tilt": signf(l if l != 0.0 else 1.0) * minf(a, MAX_TILT), "lat": l}


## Pure: a territory's whole habitat from its record {entropy, lat}.
static func of(q: Dictionary) -> Dictionary:
	var ent = q.get("entropy")
	var k := int(QfnPackage.organism_of(ent).get("k", 0)) if ent != null and str(ent) != "" else -1
	var id := id_for(k) if k >= 0 else ""
	var h: Dictionary = HABITATS[id].duplicate(true) if id != "" else {}
	var c := climate(q.get("lat"))
	return {"id": id, "k": k, "habitat": h, "climate": c,
		"ice": clampf(float(h.get("ice", 0.0)) + float(c["ice"]), 0.0, 0.85)}


## Pure: one line for the territory card and the Inspector.
static func line(hb: Dictionary) -> String:
	if String(hb.get("id", "")) == "":
		return "Habitat: — (Entropy not read)"
	var c: Dictionary = hb["climate"]
	var where := "%s, %s°%s" % [c["name"], str(snappedf(absf(float(c["lat"])), 0.1)), "N" if float(c["lat"]) >= 0.0 else "S"] \
		if c["lat"] != null else "latitude —"
	return "%s · %s" % [String(hb["habitat"]["name"]), where]


## Pure: the Inspector's words: what is hers and what is ours.
static func explain(hb: Dictionary) -> String:
	if String(hb.get("id", "")) == "":
		return "Habitat: — (the territory's Entropy was not read, so its organism is unknown)."
	var h: Dictionary = hb["habitat"]
	var c: Dictionary = hb["climate"]
	var org := String(Qingdom.ORGANISMS[int(hb["k"])][0])
	return ("Habitat: %s. The organism here is the %s (Maria's: the first of the primes dividing Entropy); its habitat is %s (the atlas: %s). " +
		"The land is drawn as %s (ours). Climate: %s (latitude from HECKE.Compliment(Waat), the chain's; the sun's path tilts " +
		"%.0f°%s). Scenery only: no habitat changes a number.") % [h["name"], org, h["words"], h["volumes"], h["name"],
		c["name"], absf(float(c["tilt"])), (", and the ice sheet stays" if c["band"] == "polar" else "")]
