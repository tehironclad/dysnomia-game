class_name Qingdom
extends RefCounted
## A territory as a qingdom (Phase 11, LEARNINGS §38): her four kingdoms on its four banks. A faithful port of the
## site's lib/qingdom.js (entropy-ai-pulse), checked against tests/golden/qingdom.json
## (`node tools/golden/qingdom.js <entropy-ai-pulse>`). The shared design: entropy-ai-pulse docs/QINGDOM_DESIGN.md.
##
##   organism  = QfnPackage.of(q).pkg: the first of her 18 tally-stick primes dividing the number (her die: ORGANISMS)
##   kingdoms  = one per bank. WHICH kingdom sits on WHICH bank is ours (OURS): the site tags its sections Field ❖ Plant,
##               Economy ◈ Machine, Ranks ▲ Animal, Void ✦ Fungal, and the quarters carry the same places
##               (north Join, east Start, south Play, west Enter)
##   pair      = HERS: every organism QFN-k (her stator) pairs with her segment QFN-SEG-k (her rotor), k = 1..18, on
##               guardian Gk under the Ogham letter U+1680+k (her QFN-44 canon's package directory; "pairs 1-to-1 with
##               QFN-k" in every section of her newer QFN_SEGMENTS.md). Organisms 1–6 pair with Plantae, 7–12 with
##               Animalia, 13–18 with Fungi, so the quarter of the pair's kingdom takes her pair ("by": "pair").
##               ORIGO has no pair.
##   forms     = each other quarter takes one of her segment packages of its kingdom (QFN_SEGMENTS.md) by its bank's own
##               number mod 6 (ours); her Machine kingdom has no segment set, so one of the three machines she names
##               (vol. I p. 3) by the number mod 3. A bank with no number and no pair has no form (null), never a guessed
##               one; a pair quarter whose number is unread keeps her form with unread levels.
##   levels    = four 2-bit levels from the bank number's low bits (as QfnPackage reads a bank) set the sizes. The north
##               (GWAT) bank reads Waat ÷ Offset: every Waat on the chain is a whole multiple of Offset (2026-12-03, all
##               940 territories), so QfnPackage's north number, Waat mod Offset, is 0 everywhere (GWAT() false).
## Pure and viewer-independent.

const P := 953467954114363
const OURS := "which kingdom sits on which bank is ours"

## Her four kingdoms (The QFNs Book vol. I p. 3) and her colours for them (book headings; light tints at night).
const KINGDOMS := {
	"plant": {"key": "plant", "sigil": "❖", "name": "Plant", "her": "Atropa belladonna xylem weirs, stomata & diatoms",
		"ink": Color("#047857"), "night": Color("#10b981")},
	"machine": {"key": "machine", "sigil": "◈", "name": "Machine", "her": "Dysnomia dynamos, crossbars & LFBGA cores",
		"ink": Color("#0e7490"), "night": Color("#67e8f9")},
	"animal": {"key": "animal", "sigil": "▲", "name": "Animal", "her": "Teddy .dna, foraminifera & siphons",
		"ink": Color("#9d174d"), "night": Color("#f472b6")},
	"fungal": {"key": "fungal", "sigil": "✦", "name": "Fungal", "her": "Mycelial hyphae, anastomosis & Prion LISP gates",
		"ink": Color("#6b21a8"), "night": Color("#c084fc")},
}
const BANK_KINGDOM := {"north": "plant", "east": "machine", "south": "animal", "west": "fungal"}

## Her segment packages (QFN_SEGMENTS.md §2, her IDs), six per living kingdom, in her order.
const SEGMENTS := [
	{"id": "SEG-01", "hex": "0x18510001", "kingdom": "plant", "name": "Equisetum", "what": "Siliceous Collar Node-Internode Phytomer"},
	{"id": "SEG-02", "hex": "0x18510002", "kingdom": "plant", "name": "Chara", "what": "Giant Internodal Cytoplasmic Streaming Cylinder"},
	{"id": "SEG-03", "hex": "0x18510003", "kingdom": "plant", "name": "Lemna", "what": "Thalloid Frond-Node Meristematic Budding"},
	{"id": "SEG-04", "hex": "0x18510004", "kingdom": "plant", "name": "Marchantia", "what": "Hexagonal Thallus Areola Air-Pore Chamber"},
	{"id": "SEG-05", "hex": "0x18510005", "kingdom": "plant", "name": "Salicornia", "what": "Succulent Articulated Cladode Water-Storing Barrel"},
	{"id": "SEG-06", "hex": "0x18510006", "kingdom": "plant", "name": "Utricularia", "what": "Piezovacuum Bladder Valve & Trigger-Hair Trap"},
	{"id": "SEG-07", "hex": "0x18510007", "kingdom": "animal", "name": "Chaetopterus", "what": "Parchment-Worm Parapodial Paddle Fan"},
	{"id": "SEG-08", "hex": "0x18510008", "kingdom": "animal", "name": "Tomopteris", "what": "Pelagic Flapper Parapodium with Bioluminescent Canal"},
	{"id": "SEG-09", "hex": "0x18510009", "kingdom": "animal", "name": "Milnesium", "what": "Tardigrade Lobopod Cuticular Somite Barrel"},
	{"id": "SEG-10", "hex": "0x1851000A", "kingdom": "animal", "name": "Colossendeis", "what": "Pycnogonid Pantopod Articulated Trunk Node"},
	{"id": "SEG-11", "hex": "0x1851000B", "kingdom": "animal", "name": "Acanthopleura", "what": "Chiton Shell Plate Articulamentum & Aesthete"},
	{"id": "SEG-12", "hex": "0x1851000C", "kingdom": "animal", "name": "Membranipora", "what": "Bryozoan Calcified Box-Zooid Hydrostatic Cystid"},
	{"id": "SEG-13", "hex": "0x1851000D", "kingdom": "fungal", "name": "Neurospora", "what": "Septate Hyphal Chamber with Woronin Body Plug"},
	{"id": "SEG-14", "hex": "0x1851000E", "kingdom": "fungal", "name": "Rhizoctonia", "what": "Dolipore Septum & Curved Parenthosome Membrane Cap"},
	{"id": "SEG-15", "hex": "0x1851000F", "kingdom": "fungal", "name": "Coprinopsis", "what": "Clamp Connection Lateral Nuclear Bypass Arch"},
	{"id": "SEG-16", "hex": "0x18510010", "kingdom": "fungal", "name": "Geotrichum", "what": "Arthroconidia Uniserial Fission Disarticulation"},
	{"id": "SEG-17", "hex": "0x18510011", "kingdom": "fungal", "name": "Cladonia", "what": "Podetial Scyphus Cup & Thalline Squamule"},
	{"id": "SEG-18", "hex": "0x18510012", "kingdom": "fungal", "name": "Pilobolus", "what": "Subsporangial Vesicle High-Turgor Discharge"},
]
## The three machines she names for her Machine kingdom (vol. I p. 3).
const MACHINES := [
	{"id": "M-1", "hex": null, "kingdom": "machine", "name": "MONIAC", "what": "Hydraulic Dynamo"},
	{"id": "M-2", "hex": null, "kingdom": "machine", "name": "Whirlwind", "what": "LFBGA Core"},
	{"id": "M-3", "hex": null, "kingdom": "machine", "name": "VSEn CTC", "what": "Crossbar"},
]
## Her pairs' Ogham letters, U+1681 (k = 1) .. U+1692 (k = 18). She names Luis (k = 2) through Úr pair by pair; Beith
## (k = 1) follows her sequence.
const OGHAM := ["Beith", "Luis", "Fearn", "Sail", "Nion", "Uath", "Dair", "Tinne", "Coll", "Ceirt", "Muin", "Gort",
	"nGéadal", "Straif", "Ruis", "Ailm", "Onn", "Úr"]
const KINGDOM_BANK := {"plant": "north", "machine": "east", "animal": "south", "fungal": "west"}
## Her organisms (vol. I pp. 9–10): what each is, and the die she describes. 0 is the bare die, ORIGO.
const ORGANISMS := {
	0: ["the bare die", "the exposed slug alone: ORIGO, 2,150 mg, the centre every package shares"],
	1: ["by-the-wind sailor (a hydrozoan)", "a chitinous float with four radial siphons and a central drain"],
	2: ["glass squid", "a cartilage brain capsule, four lobes round a statocyst"],
	3: ["dinoflagellate", "an armoured theca cut by the cingulum and sulcus grooves"],
	4: ["centric diatom", "an opaline silica frustule with four raphe slits"],
	5: ["agglutinated foraminifer", "a quartz-grain tube of four stepped chambers"],
	6: ["glass sponge (Venus' flower basket)", "a cage of hexactine spicules over a basal sieve plate"],
	7: ["box jellyfish", "a tetraradial bell with four rhopalia and their statoliths"],
	8: ["phaeodarian radiolarian", "a capsule with its astropyle intake and silica needles"],
	9: ["colonial green alga", "a flat sixteen-cell colony with four flagellar banks"],
	10: ["sea squirt (a tunicate)", "a tunicin mantle with branchial and atrial siphons"],
	11: ["sea urchin", "a stereom plate with paired pore-doublets"],
	12: ["bryozoan", "a calcified zooid box with four avicularian snap-valves"],
	13: ["placoderm fish (fossil)", "a dermal-bone joint with four lateral-line grooves"],
	14: ["coralline red alga", "a calcified conceptacle with four pore canals"],
	15: ["myxozoan parasite", "a bivalved spore with four polar capsules"],
	16: ["xenophyophore (a giant foraminifer)", "a barite and stercome network of four tubes"],
	17: ["siphonophore", "a nectophore bell with four radial canals and a jet nozzle"],
	18: ["comb jelly", "an apical statolith on four balancer tufts, eight comb rows"],
}


## The segments of one kingdom, in her order.
static func segments_of(kingdom: String) -> Array:
	var out := []
	for s in SEGMENTS:
		if s.kingdom == kingdom:
			out.append(s)
	return out


## The form a quarter takes for its bank number `n` (a BigInt limb array, an int, or null): her segment by n mod 6,
## or for the Machine kingdom her machine by n mod 3. null when there is no number.
static func form(kingdom: String, n) -> Variant:
	if n == null:
		return null
	if n is int:
		n = BigInt.from_int(absi(n))
	if kingdom == "machine":
		return MACHINES[BigInt.mod_int(n, 3)]
	return segments_of(kingdom)[BigInt.mod_int(n, 6)]


## Her pair for organism k (1..18): {k, organism "QFN-kk", segment, kingdom, side, tier 1..6, guardian "Gkk", ogham,
## ogham_name}. null for ORIGO or anything else. Her tiers hold three pairs each (her TSVOS TYPE rows; their names
## are lore, and four name undeployed contracts, so only the number is shown).
static func pair(k) -> Variant:
	if not (k is int) or k < 1 or k > 18:
		return null
	var s: Dictionary = SEGMENTS[k - 1]
	return {"k": k, "organism": "QFN-%02d" % k, "segment": s, "kingdom": s.kingdom, "side": KINGDOM_BANK[s.kingdom],
		"tier": int(ceil(k / 3.0)), "guardian": "G%02d" % k, "ogham": String.chr(0x1680 + k), "ogham_name": OGHAM[k - 1]}


static func _big(v):
	if v == null or (v is String and (v as String).strip_edges() == ""):
		return null
	if v is int:
		return BigInt.from_int(v) if v >= 0 else null
	return BigInt.coerce(v)


## Four 2-bit levels from a number's low bits (QfnPackage's pin rule), or null.
static func pins(n) -> Variant:
	if n == null:
		return null
	var out := []
	for j in 4:
		out.append(BigInt.mod_int(n, 4) if not (n is int) else (n >> (2 * j)) & 3)
		if not (n is int):
			n = BigInt.divmod(n, BigInt.from_int(4))[0]
	return out


## q: {entropy, waat, address, creator} as QfnPackage.of takes it. → {pkg, id, material, organism, quarters, d}
static func of(q: Dictionary) -> Dictionary:
	var d := QfnPackage.of(q)
	var waat = _big(q.get("waat"))
	var quo = null
	if waat != null:
		quo = BigInt.divmod(waat, BigInt.from_int(QfnPackage.OFFSET))[0]
	var nums := {"north": quo, "east": _big(q.get("entropy")), "south": _big(q.get("address")), "west": _big(q.get("creator"))}
	var pr = pair(int(d.pkg.get("k", 0)))
	var quarters := []
	for b in d.banks:
		var side: String = b.side
		var k: String = BANK_KINGDOM[side]
		var n = nums[side]
		var num_s = null
		if n != null:
			num_s = str(n) if n is int else BigInt.to_decimal(n)
		var hers: bool = pr != null and pr.side == side
		var by = "pair" if hers else ("number" if n != null else null)
		quarters.append({"side": side, "kingdom": k, "sigil": KINGDOMS[k].sigil, "form": pr.segment if hers else form(k, n),
			"by": by, "levels": pins(n), "number": num_s})
	return {"pkg": d.pkg, "id": d.id, "material": d.material, "organism": ORGANISMS[int(d.pkg.get("k", 0))],
		"pair": pr, "quarters": quarters, "d": d}


## A quarter by side.
static func quarter(k: Dictionary, side: String) -> Dictionary:
	for x in k.quarters:
		if x.side == side:
			return x
	return {}


static func _addr(a) -> bool:
	return a is String and (a as String).length() == 42 and (a as String).to_lower().begins_with("0x") \
		and (a as String).substr(2).is_valid_hex_number(false)


## A player: her package for the LAU (the LAU's address mod P, as /identity draws it), else for the wallet. null
## when neither is an address.
static func player(lau, wallet) -> Variant:
	var a = lau if _addr(lau) else wallet
	if not _addr(a):
		return null
	var ent := BigInt.to_decimal(BigInt.from_int(BigInt.mod_int(BigInt.from_hex(a), P)))
	return of({"entropy": ent, "address": a, "creator": wallet if _addr(wallet) else null})


## A contract (an artifact): its address mod P picks the organism, as /mirror does.
static func contract(address) -> Variant:
	if not _addr(address):
		return null
	var ent := BigInt.to_decimal(BigInt.from_int(BigInt.mod_int(BigInt.from_hex(address), P)))
	return of({"entropy": ent, "address": address})
