class_name LauSigil
extends RefCounted
## A LAU's YI sigil (Phase 9 WP 9.3): three hypotrochoids, one per part of the LAU's reactor.
##
## The author draws each LAU as a hypotrochoid (her own: R=19, r=7, d=5) and set one rule
## (2026-06-26): however it is drawn, the owner must be able to make out their Shio and both Sha.
## So the sigil is three distinct, labelled strokes, each from its own on-chain address:
##   SHIO  LAU.On().Shio            ice, the large outer figure
##   ROD   SHIO.Rho().Rod  (a SHA)  gold, inside on the left, drawn as c
##   CONE  SHIO.Rho().Cone (a SHA)  magenta, inside on the right, drawn as its mirror c̄
##                                  (LEARNINGS: Rod and Cone as c and c̄)
## The two Sha sit side by side, never on top of each other: two Sha can share a shape (any R = 3r
## is three-lobed), and the owner must still tell them apart.
## R, r, d come from the address by integer arithmetic only (BigInt mod small numbers), so the same
## LAU draws the same sigil on every machine, for every viewer. A failed read draws nothing ("—").
## Pure: no chain access here (LauSigilReader reads the addresses), so tools can use it headless.
## Verified live 2026-12-01: LAU.On() word 0 (Phi) = word 4 (Shio); word 1 (Mu) = SHIO.Rho().Rod.

const SHIO_COLOR := Color("#7fe9ff")
const ROD_COLOR := Color("#ffd36b")
const CONE_COLOR := Color("#ff4fd8")


static func _mod(addr: String, m: int) -> int:
	return BigInt.mod_int(BigInt.from_hex(addr), m)


static func gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a


## Pure: a hypotrochoid's {R, r, d} from an address. R in [lo, lo + span), r in [3, R - 2] and never
## R / 2 (that one is a line), d in [2, r + 3]. Different moduli for each so the digits mix.
static func curve(addr: String, lo: int, span: int) -> Dictionary:
	var big_r := lo + _mod(addr, span)
	var r := 3 + _mod(addr, 9973) % (big_r - 4)
	if r * 2 == big_r:
		r += 1
	var d := 2 + _mod(addr, 7919) % (r + 2)
	return {"R": big_r, "r": r, "d": d}


## Pure: the three curves. Empty strings give empty curves (drawn as nothing, never guessed).
static func params(shio: String, rod: String, cone: String) -> Dictionary:
	var out := {}
	for pair in [["shio", shio, 13, 17], ["rod", rod, 7, 9], ["cone", cone, 7, 9]]:
		out[pair[0]] = curve(pair[1], pair[2], pair[3]) if pair[1] != "" else {}
	return out


## Pure: points of x = (R−r)cos t + d cos((R−r)t/r), y = (R−r)sin t − d sin((R−r)t/r), closed after
## r / gcd(R, r) turns, scaled so the figure's outer radius (R − r + d) is `radius`. Mirror = c̄.
static func points(c: Dictionary, radius: float, n_per_turn: int = 90, mirror: bool = false) -> PackedVector2Array:
	var out := PackedVector2Array()
	if c.is_empty():
		return out
	var big_r: int = c["R"]
	var r: int = c["r"]
	var d: int = c["d"]
	var k := float(big_r - r)
	var turns := r / gcd(big_r, r)
	var n := n_per_turn * turns
	var s := radius / (k + d)
	for i in n + 1:
		var t := TAU * turns * i / n
		var y := k * sin(t) - d * sin(k * t / r)
		out.append(Vector2(k * cos(t) + d * cos(k * t / r), -y if mirror else y) * s)
	return out


## Pure: where each stroke goes in a square of side `side`: {key: [centre, radius, mirror]}.
static func layout(side: float) -> Dictionary:
	var c := Vector2(side, side) * 0.5
	var big := side * 0.46
	return {"shio": [c, big, false], "rod": [c + Vector2(-big * 0.42, 0), big * 0.36, false],
		"cone": [c + Vector2(big * 0.42, 0), big * 0.36, true]}


## Pure: the three strokes placed in a square of side `side`: {key: PackedVector2Array}.
static func strokes(p: Dictionary, side: float, n_per_turn: int = 90) -> Dictionary:
	var out := {}
	var lay := layout(side)
	for k in ["shio", "rod", "cone"]:
		var pts := points(p.get(k, {}), lay[k][1], n_per_turn, lay[k][2])
		for i in pts.size():
			pts[i] += lay[k][0]
		out[k] = pts
	return out
