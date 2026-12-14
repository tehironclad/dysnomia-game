class_name Crest
extends RefCounted
## A house's coat of arms (WP 34.2, LEARNINGS §188): generated from its key, the same for everyone (the site's lib/crest.js
## is a port; goldens shared). Pure: a display list; CrestView draws it, CrestTextures puts it on the banners.
##
## Ours (heraldry for the houses players found; Houses): a heater shield (1 wide, 1.2 tall) in the house's colour
## (Houses.color_of_key), one of DIVISIONS in a metal (argent, or, sable), and a charge (CHARGES), one large or three in "two
## and one", in sable on a light metal or argent on sable. Choices come from the key's SHA-256, bytes after the hue's (the
## first 4 bytes pick the colour): byte 4 the division, byte 5 the metal, byte 6 the charge, byte 7 the count (0 mod 3 → three).
## Raven and Eagle wear their own arms (`of_side`): their colour, a sable square (■) or lozenge (◆).

const DIVISIONS := ["plain", "per pale", "per fess", "per bend", "per bend sinister", "quarterly", "chevron", "saltire",
	"chief", "pale", "fess"]
const METALS := {"argent": Color("#e9ecf2"), "or": Color("#e7c36b"), "sable": Color("#17171d")}
const METAL_ORDER := ["argent", "or", "sable"]
const CHARGES := ["star", "star of six", "sun", "annulet", "lozenge", "cross", "tower", "roundel"]
const W := 1.0
const H := 1.2
const BEND_W := 0.09


## Pure: the shield's outline (convex, clockwise from the top left).
static func shield() -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.62)])
	for i in range(1, 13):  # the right curve to the point: a quadratic from (1, 0.62) by (1, 1.02) to (0.5, 1.2)
		var t := float(i) / 12.0
		p.append(_quad(Vector2(1, 0.62), Vector2(1, 1.02), Vector2(0.5, 1.2), t))
	for i in range(11, 0, -1):  # the left, mirrored
		var t := float(i) / 12.0
		var q := _quad(Vector2(1, 0.62), Vector2(1, 1.02), Vector2(0.5, 1.2), t)
		p.append(Vector2(1.0 - q.x, q.y))
	p.append(Vector2(0, 0.62))
	return p


static func _quad(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return a * (1.0 - t) * (1.0 - t) + c * 2.0 * (1.0 - t) * t + b * t * t


static func _bytes(key: String) -> PackedByteArray:
	return key.sha256_buffer()


## Pure: the choices for a house key: {division, metal, charge, count}.
static func choices(key: String) -> Dictionary:
	var b := _bytes(key)
	return {"division": DIVISIONS[b[4] % DIVISIONS.size()], "metal": METAL_ORDER[b[5] % 3], "charge": CHARGES[b[6] % CHARGES.size()],
		"count": 3 if b[7] % 3 == 0 else 1}


## Pure: a band of half-width w along the line through a and b (long enough to cross the shield).
static func band(a: Vector2, b: Vector2, w: float) -> PackedVector2Array:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * w
	return PackedVector2Array([a + n, b + n, b - n, a - n])


## Pure: a division's polygons (not clipped: a renderer clips them to the shield).
static func division_polys(division: String) -> Array:
	match division:
		"per pale":
			return [PackedVector2Array([Vector2(0.5, -1), Vector2(2, -1), Vector2(2, 3), Vector2(0.5, 3)])]
		"per fess":
			return [PackedVector2Array([Vector2(-1, 0.55), Vector2(2, 0.55), Vector2(2, 3), Vector2(-1, 3)])]
		"per bend":
			return [PackedVector2Array([Vector2(-2, -2.4), Vector2(3, 3.6), Vector2(-2, 3.6)])]
		"per bend sinister":
			return [PackedVector2Array([Vector2(3, -2.4), Vector2(-2, 3.6), Vector2(3, 3.6)])]
		"quarterly":
			return [PackedVector2Array([Vector2(0.5, -1), Vector2(2, -1), Vector2(2, 0.55), Vector2(0.5, 0.55)]),
				PackedVector2Array([Vector2(-1, 0.55), Vector2(0.5, 0.55), Vector2(0.5, 3), Vector2(-1, 3)])]
		"chevron":
			return [PackedVector2Array([Vector2(-1, 1.15), Vector2(0.5, 0.42), Vector2(2, 1.15), Vector2(2, 1.47), Vector2(0.5, 0.74), Vector2(-1, 1.47)])]
		"saltire":
			return [band(Vector2(-1, -1.2), Vector2(2, 2.4), BEND_W), band(Vector2(2, -1.2), Vector2(-1, 2.4), BEND_W)]
		"chief":
			return [PackedVector2Array([Vector2(-1, -1), Vector2(2, -1), Vector2(2, 0.3), Vector2(-1, 0.3)])]
		"pale":
			return [PackedVector2Array([Vector2(0.38, -1), Vector2(0.62, -1), Vector2(0.62, 3), Vector2(0.38, 3)])]
		"fess":
			return [PackedVector2Array([Vector2(-1, 0.42), Vector2(2, 0.42), Vector2(2, 0.68), Vector2(-1, 0.68)])]
	return []


## Pure: a charge's polygons at c, radius r (an annulet is a ring of quads: no polygon here has a hole).
static func charge_polys(charge: String, c: Vector2, r: float) -> Array:
	match charge:
		"star", "star of six", "sun":
			var n := 5 if charge == "star" else (6 if charge == "star of six" else 8)
			var inner := 0.42 if charge != "sun" else 0.62
			var p := PackedVector2Array()
			for i in n * 2:
				var a := -PI * 0.5 + PI * float(i) / float(n)
				p.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else inner))
			return [p]
		"annulet":
			var out: Array = []
			for i in 24:
				var a0 := TAU * float(i) / 24.0
				var a1 := TAU * float(i + 1) / 24.0
				out.append(PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r,
					c + Vector2(cos(a1), sin(a1)) * r * 0.62, c + Vector2(cos(a0), sin(a0)) * r * 0.62]))
			return out
		"lozenge":
			return [PackedVector2Array([c + Vector2(0, -r), c + Vector2(0.7 * r, 0), c + Vector2(0, r), c + Vector2(-0.7 * r, 0)])]
		"cross":
			var a := 0.2 * r
			return [PackedVector2Array([c + Vector2(-a, -r), c + Vector2(a, -r), c + Vector2(a, -a), c + Vector2(r, -a), c + Vector2(r, a),
				c + Vector2(a, a), c + Vector2(a, r), c + Vector2(-a, r), c + Vector2(-a, a), c + Vector2(-r, a), c + Vector2(-r, -a), c + Vector2(-a, -a)])]
		"tower":
			var u := [[-0.6, 1.0], [-0.6, -0.5], [-0.75, -0.5], [-0.75, -0.95], [-0.45, -0.95], [-0.45, -0.75], [-0.15, -0.75], [-0.15, -0.95],
				[0.15, -0.95], [0.15, -0.75], [0.45, -0.75], [0.45, -0.95], [0.75, -0.95], [0.75, -0.5], [0.6, -0.5], [0.6, 1.0]]
			var p := PackedVector2Array()
			for v in u:
				p.append(c + Vector2(float(v[0]), float(v[1])) * r)
			return [p]
		"roundel", "square":
			if charge == "square":
				var s := r * 0.78
				return [PackedVector2Array([c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(s, s), c + Vector2(-s, s)])]
			var p := PackedVector2Array()
			for i in 24:
				var a := TAU * float(i) / 24.0
				p.append(c + Vector2(cos(a), sin(a)) * r * 0.8)
			return [p]
	return []


## Pure: where the charges go: one large in the middle, or three "two and one". → [[centre, radius]].
static func placements(count: int) -> Array:
	if count == 3:
		return [[Vector2(0.29, 0.33), 0.13], [Vector2(0.71, 0.33), 0.13], [Vector2(0.5, 0.8), 0.13]]
	return [[Vector2(0.5, 0.55), 0.24]]


## Pure: the arms as a display list: {shield, field: Color, parts: [{poly, color}] (clip to the shield), charges: [{poly, color}],
## edge: Color, choices}.
static func of(key: String, field: Color) -> Dictionary:
	var ch := choices(key)
	var metal: Color = METALS[ch["metal"]]
	var ink: Color = METALS["argent"] if ch["metal"] == "sable" else METALS["sable"]
	var parts: Array = []
	for p in division_polys(String(ch["division"])):
		parts.append({"poly": p, "color": metal})
	var charges: Array = []
	for pl in placements(int(ch["count"])):
		for p in charge_polys(String(ch["charge"]), pl[0], float(pl[1])):
			charges.append({"poly": p, "color": ink})
	return {"shield": shield(), "field": field, "parts": parts, "charges": charges, "edge": METALS["or"], "choices": ch}


## Pure: a side's arms: a house's from its key (Houses.PREFIX + key), Raven's and Eagle's their own; {} for no side.
static func of_side(side: String) -> Dictionary:
	if side.begins_with(Houses.PREFIX):
		var k := side.substr(Houses.PREFIX.length())
		return of(k, Houses.color_of_key(k))
	if side == "raven" or side == "eagle":
		var charges: Array = []
		for p in charge_polys("square" if side == "raven" else "lozenge", Vector2(0.5, 0.55), 0.26):
			charges.append({"poly": p, "color": METALS["sable"]})
		return {"shield": shield(), "field": LandTiles.SIDE[side], "parts": [], "charges": charges, "edge": METALS["or"],
			"choices": {"division": "plain", "metal": "sable", "charge": "square" if side == "raven" else "lozenge", "count": 1}}
	return {}
