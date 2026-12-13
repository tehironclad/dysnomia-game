class_name QfnPackage
extends RefCounted
## A territory drawn as one of the author's 18 Organic QFN-16 packages: a faithful port of the site's
## `lib/qfn.js` `of()` (entropy-ai-pulse), checked against tests/golden/qfn_package.json
## (`node tools/golden/qfn_package.js <entropy-ai-pulse>`).
##
## The vocabulary, the layout, the 18 organisms, the bank formulas and the four verbs are the author's
## (QFN.md §1 and §5.1 of her tsfi/2 notebook; her emails of 2026-11-30). WHICH territory number feeds
## WHICH bank is ours, and says so (`OURS`): a QING exposes no reactor poles (LEARNINGS §37), so the
## real pin map of docs/QFN_ROOT_DESIGN.md §2 is only readable for a reactor pair (`QfnReactor`).
##
##   organism  = the first of the 18 tally-stick primes 2…61 that divides Entropy(), else ORIGO (bare die)
##   banks     = north: Waat mod OFFSET (QING.GWAT), east: Entropy, south: the address, west: the founder
##   pins      = four 2-bit levels from the low bits of each bank's number
##   laminate  = platinum for a foil organism, else gold when the rotor (north + east) mean pin level is
##               strictly above the stator's (south + west), her GT; else copper-rose, her GE. In 24ths, exact.
##
## Pure and viewer-independent: the same territory always gives the same package.

const OFFSET := 476733977057179  ## QING.GWAT() is Waat % OFFSET != 0
const OURS := "which number feeds which bank is ours"

## The author's catalogue, in order (k, organism, what, tally-stick prime; foil side for #15–18).
const PACKAGES := [
	{"k": 1, "name": "Velella", "what": "Quad-Siphon Package", "p": 2},
	{"k": 2, "name": "Cranchiid", "what": "Quad-Lobe Nerve Capsule", "p": 3},
	{"k": 3, "name": "Peridinium", "what": "Quad-Cingulum Micro-Package", "p": 5},
	{"k": 4, "name": "Coscinodiscus", "what": "Quad-Raphe Aerogel Die", "p": 7},
	{"k": 5, "name": "Bathysiphon", "what": "Quad-Spire Module", "p": 11},
	{"k": 6, "name": "Euplectella", "what": "Quad-Lattice Framework Pack", "p": 13},
	{"k": 7, "name": "Chironex", "what": "Quad-Corner Statocyst Package", "p": 17},
	{"k": 8, "name": "Aulacantha", "what": "Quad-Podoconus Skeletoid Module", "p": 19},
	{"k": 9, "name": "Gonium", "what": "Quad-Coenobium Colony Pack", "p": 23},
	{"k": 10, "name": "Ciona", "what": "Quad-Siphon Ampullary Package", "p": 29},
	{"k": 11, "name": "Strongylocentrotus", "what": "Quad-Plate Podial Die", "p": 31},
	{"k": 12, "name": "Bugula", "what": "Quad-Lophophore Orifice Package", "p": 37},
	{"k": 13, "name": "Dunkleosteus", "what": "Quad-Groove Cephalic Armor Pack", "p": 41},
	{"k": 14, "name": "Lithothamnion", "what": "Quad-Ostiole Piezosiphon Module", "p": 43},
	{"k": 15, "name": "Myxobolus", "what": "Quad-Valve Filament Spore Package", "p": 47, "foil": true, "side": "west"},
	{"k": 16, "name": "Syringammina", "what": "Quad-Conduit Stercome Pack", "p": 53, "foil": true, "side": "east"},
	{"k": 17, "name": "Nanomia", "what": "Quad-Radial Canal Propulsion Die", "p": 59, "foil": true, "side": "south"},
	{"k": 18, "name": "Mnemiopsis", "what": "Quad-Balancer Lithocyte Capsule", "p": 61, "foil": true, "side": "north"},
]
const BARE := {"k": 0, "name": "ORIGO", "what": "Bare Die (the exposed slug alone)", "p": null}

## Her four banks (QFN.md §1, §5.1): side, pins, her process name, owner, Akiko/4 slope, rotor/stator
## (her 2026-12-02 GT/GE split), her Latin pair, her bank formula, and the verb she put on the bank
## (2026-11-30: Enter → msr, Play → mrt, Start → mtr, Join → rsm) with the real call it names. The verbs are hers;
## two calls are ours: her folio 113 and email name `VOID.Enter` for msr and "CHO:Join" for rsm (CHO has no Join), and
## the site intake chose CHO.Enter(LAU) (what binds a LAU) and QING.Join(LAU) (the room join). `her_call` keeps hers.
const BANKS := [
	{"side": "north", "pins": [1, 2, 3, 4], "proc": "rsm", "family": "GWAT", "akiko": 71280, "role": "rotor",
		"props": "Actio · Vis Motrix", "formula": "Channel = Base^Signal mod P", "verb": "Join", "call": "QING.Join(LAU)",
		"her_call": "CHO:Join (CHO has no Join)"},
	{"side": "east", "pins": [5, 6, 7, 8], "proc": "mtr", "family": "YUE", "akiko": 22528, "role": "rotor",
		"props": "Spatium · Massa", "formula": "Dynamo = Base^Signal mod Element", "verb": "Start", "call": "SEI.Start"},
	{"side": "south", "pins": [9, 10, 11, 12], "proc": "mrt", "family": "QING", "akiko": 42768, "role": "stator",
		"props": "Pondus · Resistentia", "formula": "Monopole = Chin^Identity mod P", "verb": "Play", "call": "CHOA.Play"},
	{"side": "west", "pins": [13, 14, 15, 16], "proc": "msr", "family": "LAU", "akiko": 9152, "role": "stator",
		"props": "Celeritas · Quantitas Motus", "formula": "Pole = Base^Secret mod P", "verb": "Enter", "call": "CHO.Enter(LAU)",
		"her_call": "VOID.Enter"},
]
const SRC := {
	"north": "QING.GWAT() = Waat mod 476,733,977,057,179 ≠ 0",
	"east": "Entropy (every Su divides by it)",
	"south": "the territory's address",
	"west": "the founder's wallet",
}

const LAMINATE := {
	"gold": "23.75kt Gold over 380 nm Dichroic Mylar",
	"platinum": "999 Fine Platinum over Polyimide Mylar",
	"copper": "Copper-Rose over Malachite Wax",
}

## Her colours (lib/qfn.js THEMES / lib/maria-palette.js). `neon` is her book's night ground with each bank
## in the brightest colour she uses for that hue; `ink` is the lithographic body proof exactly.
const BANK_NEON := {"north": Color("#eb389e"), "east": Color("#10b981"), "south": Color("#ffa500"), "west": Color("#4facfe")}
const BANK_INK := {"north": Color("#b8297a"), "east": Color("#248f5c"), "south": Color("#ad6629"), "west": Color("#2e70c7")}
const PAD_BASE := Color("#e0f5eb")  ## the body proof's mint pad
const BODY := [Color("#2e1065"), Color("#0e0520")]  ## her night ground
const EDGE := Color("#0adbfa")  ## Dysnomia cyan rim
const PIN1 := Color("#f2c733")  ## her HASP yellow
const RUBY := Color("#db2e5c")  ## AuncientRubyFoil
## Her EDO-22 lookup table (folio 193, 2026-12-02: a /FunctionType 0 sampled function, 22 samples from paper to
## copper; the site's MariaPalette.edo22). A territory's EDO-22 detent (her card field, Waat mod 22) picks one step.
const EDO22 := [Color("#beb2a9"), Color("#bdad9d"), Color("#bda992"), Color("#bca587"), Color("#bca17d"), Color("#bb9d73"),
	Color("#bb996a"), Color("#ba9561"), Color("#b99259"), Color("#b98e51"), Color("#b88a4a"), Color("#b88744"), Color("#b7833e"),
	Color("#b68038"), Color("#b67c33"), Color("#b5792e"), Color("#b57629"), Color("#b47326"), Color("#b36f22"), Color("#b36c1f"),
	Color("#b2691c"), Color("#b2661a")]
## Her foil sweeps, stop by stop (the HASP proof; folio 192 for copper).
const FOIL := {
	"gold": [Color("#b28221"), Color("#fcf2a6"), Color("#c9962b"), Color("#f7de7a"), Color("#bd8c26")],
	"platinum": [Color("#adbad1"), Color("#fafcff"), Color("#bfcce3"), Color("#f2f7ff")],
	"copper": [Color("#ad6629"), Color("#fce0d1"), Color("#f09c8b"), Color("#f0b868"), Color("#c9962b")],
}


## Accepts null, int, a decimal string or a "0x…" hex string. Returns null for nothing.
static func _big(v):
	if v == null:
		return null
	if v is int:
		return BigInt.from_int(absi(v)) if v >= 0 else null
	if v is float:
		return BigInt.from_int(int(v))
	if v is String:
		var s: String = (v as String).strip_edges()
		if s == "":
			return null
		if s.to_lower().begins_with("0x"):
			var h := s.substr(2)
			if h == "" or not h.is_valid_hex_number():
				return null
			return BigInt.from_hex(s)
		if not s.is_valid_int():
			return null
		if s.begins_with("-"):
			return BigInt.from_decimal(s.substr(1))
		return BigInt.from_decimal(s)
	return null


static func _pins(n) -> Array:
	var x: int = BigInt.to_int(BigInt.low_bits(n, 8))
	var out := []
	for _j in 4:
		out.append(x & 3)
		x >>= 2
	return out


static func bank(side: String) -> Dictionary:
	for b in BANKS:
		if b.side == side:
			return b
	return {}


## The organism a number selects: the first of the 18 primes dividing it, else ORIGO.
static func organism_of(number) -> Dictionary:
	var ent = _big(number)
	if ent == null:
		return BARE
	for p in PACKAGES:
		if BigInt.mod_int(ent, p.p) == 0:
			return p
	return BARE


## Everything the drawing shows, from the territory's record {entropy, waat, address, creator}
## (strings as the registry holds them; ints are accepted for entropy).
static func of(q: Dictionary) -> Dictionary:
	var ent = _big(q.get("entropy"))
	var waat = _big(q.get("waat"))
	var pkg: Dictionary = organism_of(q.get("entropy")) if ent != null else BARE
	var rem = null
	if waat != null:
		rem = BigInt.mod_int(waat, OFFSET)
	var gwat: bool = rem != null and rem != 0
	var nums := {
		"north": BigInt.from_int(rem) if rem != null else null,
		"east": ent,
		"south": _big(q.get("address")),
		"west": _big(q.get("creator")),
	}
	var banks := []
	for b in BANKS:
		var n = nums[b.side]
		var value = null
		if n != null:
			if b.side == "north":
				value = "true" if rem != 0 else "false (withdrawable)"
			else:
				value = BigInt.to_decimal(n)
		banks.append({
			"side": b.side, "pins": b.pins, "proc": b.proc, "family": b.family, "akiko": b.akiko, "role": b.role,
			"props": b.props, "formula": b.formula, "verb": b.verb, "call": b.call, "her_call": String(b.get("her_call", "")),
			"src": SRC[b.side],
			"levels": _pins(n) if n != null else null, "value": value,
		})
	var rotor := _mean24(banks, ["north", "east"], gwat)
	var stator := _mean24(banks, ["south", "west"], gwat)
	var material := "platinum" if pkg.get("foil", false) else ("gold" if rotor > stator else "copper")
	var anchor = null
	var addr = q.get("address")
	if addr is String and (addr as String).length() == 42 and (addr as String).to_lower().begins_with("0x") \
			and (addr as String).substr(2).is_valid_hex_number():
		anchor = (addr as String).to_lower().substr(0, 10)
	return {
		"pkg": pkg,
		"id": ("QFN-%02d" % pkg.k) if pkg.k else "ORIGO",
		"material": material,
		"laminate": LAMINATE[material],
		"balance": {"rotor": rotor, "stator": stator},
		"anchor": anchor,
		"hexagram": BigInt.mod_int(ent, 64) if ent != null else null,
		"edo": BigInt.mod_int(waat, 22) if waat != null else null,
		"gwat": gwat,
		"banks": banks,
	}


## Mean pin level × 24 over the given sides that have a number (a false or unread GWAT bank does not
## count); n is 4 or 8, so the result is a whole number and no rounding decides a tie.
static func _mean24(banks: Array, sides: Array, gwat: bool) -> int:
	var sum := 0
	var n := 0
	for b in banks:
		if not sides.has(b.side) or b.levels == null:
			continue
		if b.side == "north" and not gwat:
			continue
		for l in b.levels:
			sum += l
		n += 4
	return sum * 24 / n if n > 0 else 0


## The package's EDO-22 colour (her folio 193 step at its detent, Waat mod 22), or null when Waat was not read.
static func edo_color(d: Dictionary):
	var e = d.get("edo")
	return null if e == null else EDO22[int(e)]


## One line for the territory card: organism · laminate · the honesty note.
static func card_line(d: Dictionary) -> String:
	var name: String = d.pkg.name
	var laminate := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}[d.material] as String
	return "%s %s · %s · %s" % [d.id, name, laminate, OURS]


## The colour a pad shows at a level: unlit is her mint pad base, lit leans to the bank's colour.
static func pad_color(side: String, level: int) -> Color:
	var c: Color = BANK_NEON[side]
	return PAD_BASE.lerp(c, 0.25 + 0.25 * clampi(level, 0, 3))
