class_name QingdomLand
extends RefCounted
## A qingdom's land: her specimen in relief (Phase 11, docs/phase11/land.md). A faithful port of the site's
## lib/qingdom-land.js (entropy-ai-pulse), checked against tests/golden/qingdom_land.json
## (`node tools/golden/qingdom_land.js <entropy-ai-pulse>`), so the site's chart and this ground are one map.
## The shared design: entropy-ai-pulse docs/QINGDOM_DESIGN.md §2.
##
## The territory is 724 m square, x east, z south (north = −Z), the Core at the centre:
##   - the Core plain: flat (CORE_H) to PLAIN_IN_M from the Core; the forms fade in up to PLAIN_OUT_M;
##   - the organism's die (her drawing, lib/qfn.js die(); Qingdom.ORGANISMS) is the large form, DIE_M metres to one
##     unit of her drawing, so its 22-unit radius reaches 282 m;
##   - each quarter (the wedge between the diagonals) holds a chain of four units of its form (Qingdom: one of her
##     segment packages, or a machine in the east) along its axis from CHAIN_U0 to CHAIN_U1, each unit sized by one of
##     the quarter's pin levels. A quarter with no form is plain;
##   - the body's edge falls to 0 m over the outer BEVEL_M, so neighbours meet level at the force field.
## Forms are primitives (rings, strokes, discs, boxes, ellipses, triangles) with compact support in three channels:
## plateaus (terraced; the highest wins), rounded forms on top (the highest wins) and cuts (the deepest wins). Each
## primitive's height is capped by its width, so its grade stays walkable; only terrace risers are steeper.
##
## HERS: the organisms, their dies and drawings, the segment and machine names, the kingdoms.
## OURS: which number picks which form (Qingdom), the scale, and how each form becomes relief (FORM_RELIEF).
## Pure and viewer-independent: 64-bit doubles, the same plan and heights on every machine.

const VERSION := 3  ## 2: her organism–segment pairs (Qingdom.pair); 3: the ranges of her two trigrams
const OURS := "how a form becomes relief is ours; the forms and their names are hers"
const SIZE_M := 724.0
const HALF := 362.0
const CORE_H := 16.0  ## the Core plain's height (m)
const PLAIN_IN_M := 120.0  ## the forms fade in from here…
const PLAIN_OUT_M := 190.0  ## …and are whole from here (distance from the Core)
const BEVEL_M := 56.0  ## the body's edge: from the border inward the land rises from 0 to CORE_H
const ENV_IN := 8.0
const ENV_OUT := 60.0  ## and the forms fade in over the same edge
const TERRACE := 2.5  ## plateau steps (m)
const RISER := 0.45  ## the riser's share of a step
const INK_M := 16.0  ## ink distances are kept up to this (m)
const DIE_M := 12.8  ## metres per unit of her die drawing
const DIE_CX := 100.0
const DIE_CY := 95.0
const CHAIN_U0 := 124.0
const CHAIN_U1 := 318.0
const GAP := 5.0
const AMP := [4.0, 7.0, 10.0, 13.0]  ## a unit's height by pin level (before the slope cap)
const HW := [40.0, 56.0, 72.0, 88.0]  ## a unit's half-width by pin level (never past 0.62 of its distance from the Core)
const SLOPE_DOME := 0.62
const SLOPE_MESA := 0.45
const SLOPE_MOUNT := 0.4  ## a range part's steepest grade (≈ 22°); parts add, so a flank can be steeper
const AXIS_IN := 36.0  ## ranges fade out toward the quarters' axes (their chains, the roads to the gates)…
const AXIS_OUT := 150.0  ## …and are whole this far from the nearest axis

const CH_MESA := 0
const CH_DOME := 1
const CH_CUT := 2
const CH_INK := 3
const CH_MOUNT := 4  ## a range's parts: they add
const CH_MOUNT_CUT := 5  ## a range's basins and craters: the deepest wins
const T_RING := 0
const T_SEG := 1
const T_DISC := 2
const T_BOX := 3
const T_ELL := 4
const T_TRI := 5
const SRC_ORGANISM := 0
const SRC_SEGMENT := 1
const SRC_RANGE := 2

## One primitive in a plan's `prims` (PackedFloat64Array), STRIDE numbers each.
const STRIDE := 18
const F_T := 0
const F_CH := 1
const F_MESA := 2
const F_STROKE := 3
const F_AMP := 4
const F_A := 5
const F_B := 6
const F_INK := 7
const F_SRC := 8
const F_LVL := 9
const F_REACH := 10
const F_G := 11  ## geometry, 7 numbers: ring/disc cx cz r · seg ax az bx bz · box cx cz hx hz rr ca sa · ell cx cz ru rv ca sa · tri ax az bx bz cx cz

## The quarters: outward axis A and lateral P (A turned clockwise, seen from above with north up).
const SIDES := {
	"north": [0.0, -1.0, 1.0, 0.0],
	"east": [1.0, 0.0, 0.0, 1.0],
	"south": [0.0, 1.0, -1.0, 0.0],
	"west": [-1.0, 0.0, 0.0, -1.0],
}
const SIDE_ORDER := ["north", "east", "south", "west"]

## How each form and organism reads in relief (OURS: the words for the Inspector and the pages).
const FORM_RELIEF := {
	"SEG-01": "a hollow ribbed stem; each unit ends in a raised nodal collar fringed with teeth",
	"SEG-02": "a streaming causeway of long cells, the cyclosis loop cut along each, a node between cells",
	"SEG-03": "flat oval frond pads, each budding a smaller daughter frond on alternate sides",
	"SEG-04": "a low thallus plate walled into hexagonal chambers, an air pore in each",
	"SEG-05": "rounded succulent barrels joined by collars",
	"SEG-06": "rimmed bladder basins hanging off a stolon, trigger hairs at each mouth",
	"SEG-07": "a parchment tube with a pair of round paddle fans on each unit",
	"SEG-08": "a body with its glowing canal cut down the middle and a pair of swept flappers on each unit",
	"SEG-09": "somite barrels, each with a pair of clawed lobopod legs",
	"SEG-10": "a thin trunk of nodes with long jointed legs",
	"SEG-11": "eight overlapping shell plates, two per unit, ringed by the girdle",
	"SEG-12": "calcified box zooids two abreast, each with a sunken membrane and an orifice",
	"SEG-13": "a septate hypha: a septum with its pore and a Woronin plug on each unit",
	"SEG-14": "a hypha swelling into a dolipore barrel on each unit, between two curved caps",
	"SEG-15": "a hypha with a septum and a lateral clamp arch on each unit",
	"SEG-16": "rectangular blocks breaking apart along the chain",
	"SEG-17": "scyphus cups on a stalk, each a raised rim round a sunken cup, scales at its foot",
	"SEG-18": "a stalk swelling into a discharge bulb, its cap aimed outward",
	"M-1": "walled tanks joined by a pipe, a weir notched in each outer wall",
	"M-2": "a substrate plate under a grid of solder-ball domes",
	"M-3": "bars along and across, contacts where they cross",
}
const ORGANISM_RELIEF := {
	0: "one ring round the plain: the bare slug's edge",
	1: "concentric float rings, four siphon canals cut along the diagonals, the drain drawn on the plain",
	2: "four broad lobes on the axes, rimmed, round the statocyst drawn on the plain",
	3: "the theca's lens-shaped rim, cut across by the cingulum and to the south by the sulcus",
	4: "the frustule's rim, rings of areola pits, four raphe slits along the axes",
	5: "four stepped chambers, each plateau turned 11° from the last",
	6: "a lattice of low walls with two helical struts on the diagonals",
	7: "the bell's rounded-square rim, a rhopalium with its statolith knob on each diagonal",
	8: "sixteen radial needles, long and short, round the capsule drawn on the plain",
	9: "a colony of sixteen flat cells (the inner four drawn on the plain)",
	10: "the tunic's rim, two siphon ridges to the north, four ampullary domes",
	11: "the test's rim and four rows of paired pores along the axes",
	12: "the zooid's square wall, its sunken frontal membrane, a snap-valve plateau in each corner",
	13: "the armour plate's rim, four curved lateral-line grooves, the nuchal knob",
	14: "the conceptacle's arch and base, four pore canals cut through it",
	15: "the spore's lens-shaped rim; its four polar capsules drawn on the plain",
	16: "four curving conduit ridges crossing the land",
	17: "the bell's rim, four radial canals, the jet nozzle's ring to the south",
	18: "the dome's rim, eight comb rows of small knobs, the statolith drawn on the plain",
}


static func smooth(e0: float, e1: float, x: float) -> float:
	var t := (x - e0) / (e1 - e0)
	t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
	return t * t * (3.0 - 2.0 * t)


static func terrace(h: float, step: float, riser: float) -> float:
	var k := floorf(h / step)
	var f := h / step - k
	return step * (k + smooth(1.0 - riser, 1.0, f))


# --- Builder ---------------------------------------------------------------------------

## Adds primitives in a frame: her die drawing's units, or a quarter's (u outward, v lateral). `lvl` is the pin level
## of the unit being drawn (−1 for the organism); it lights the unit's ink.
class Builder:
	var out := PackedFloat64Array()
	var src := 0
	var lvl := -1
	var _die := true
	var _mode := 0  ## 0 her die · 1 a quarter's axis · 2 a range's diagonal (u out, v across) · 3 metres
	var _s := 1.0
	var _ax := 0.0
	var _az := 0.0
	var _px := 0.0
	var _pz := 0.0

	func set_die() -> void:
		_die = true
		_mode = 0
		_s = DIE_M
		src = SRC_ORGANISM
		lvl = -1

	func set_side(side: String, level: int) -> void:
		var S: Array = SIDES[side]
		_die = false
		_mode = 1
		_s = 1.0
		_ax = S[0]
		_az = S[1]
		_px = S[2]
		_pz = S[3]
		src = SRC_SEGMENT
		lvl = level

	## A range's frame: u out along the diagonal (ax, az), v across it (metres; the site's ranges()).
	func set_range(ax: float, az: float) -> void:
		_die = false
		_mode = 2
		_s = 1.0
		_ax = ax
		_az = az
		src = SRC_RANGE
		lvl = -1

	## Plain metres, Core-relative (the foothills).
	func set_metres() -> void:
		_die = false
		_mode = 3
		_s = 1.0
		src = SRC_RANGE
		lvl = -1

	## The x and z of a world point, as doubles (a Vector2 holds 32-bit floats).
	func ptx(u: float, v: float) -> float:
		match _mode:
			0:
				return (u - DIE_CX) * DIE_M
			2:
				return _ax * u - _az * v
			3:
				return u
		return _ax * u + _px * v

	func ptz(u: float, v: float) -> float:
		match _mode:
			0:
				return (v - DIE_CY) * DIE_M
			2:
				return _az * u + _ax * v
			3:
				return v
		return _az * u + _pz * v

	func dirx(th: float) -> float:
		return cos(th) if _die else cos(th) * _ax + sin(th) * _px

	func dirz(th: float) -> float:
		return sin(th) if _die else cos(th) * _az + sin(th) * _pz

	func add(type: int, geo: Array, o: Dictionary) -> void:
		var ch: int = o.ch
		var stroke := type == T_RING or type == T_SEG
		var mesa := ch == CH_MESA or ((ch == CH_CUT or ch == CH_MOUNT_CUT) and bool(o.get("mesa", false)))
		var a: float = float(o.get("a", 0.0))
		var b: float = float(o.get("b", 8.0))
		var amp: float = float(o.get("amp", 0.0))
		if ch != CH_INK:
			var cap := SLOPE_MESA * (b - a) / 1.5 if mesa else (SLOPE_MOUNT if ch == CH_MOUNT or ch == CH_MOUNT_CUT else SLOPE_DOME) * b / 1.54
			if amp > cap:
				amp = cap
		var reach := -1e9 if ch == CH_INK else (b if mesa else (b if stroke else 0.0))
		var row := [float(type), float(ch), 1.0 if mesa else 0.0, 1.0 if stroke else 0.0, amp, a, b,
			1.0 if o.get("ink", true) else 0.0, float(src), float(lvl), reach]
		for i in 7:
			row.append(float(geo[i]) if i < geo.size() else 0.0)
		out.append_array(PackedFloat64Array(row))

	func ring(u: float, v: float, r: float, o: Dictionary) -> void:
		add(T_RING, [ptx(u, v), ptz(u, v), r * _s], o)

	func disc(u: float, v: float, r: float, o: Dictionary) -> void:
		add(T_DISC, [ptx(u, v), ptz(u, v), r * _s], o)

	func seg(u1: float, v1: float, u2: float, v2: float, o: Dictionary) -> void:
		add(T_SEG, [ptx(u1, v1), ptz(u1, v1), ptx(u2, v2), ptz(u2, v2)], o)

	## A box with half-extents hu (along its own axis, at angle th from u) and hv, corner radius rr.
	func box(u: float, v: float, hu: float, hv: float, rr: float, th: float, o: Dictionary) -> void:
		add(T_BOX, [ptx(u, v), ptz(u, v), hu * _s, hv * _s, minf(minf(rr, hu), hv) * _s, dirx(th), dirz(th)], o)

	func ell(u: float, v: float, ru: float, rv: float, th: float, o: Dictionary) -> void:
		add(T_ELL, [ptx(u, v), ptz(u, v), ru * _s, rv * _s, dirx(th), dirz(th)], o)

	func tri(u1: float, v1: float, u2: float, v2: float, u3: float, v3: float, o: Dictionary) -> void:
		add(T_TRI, [ptx(u1, v1), ptz(u1, v1), ptx(u2, v2), ptz(u2, v2), ptx(u3, v3), ptz(u3, v3)], o)

	## pts: [[u, v], …] as strokes, closed or not.
	func poly(pts: Array, closed: bool, o: Dictionary) -> void:
		var n := pts.size()
		var m := n if closed else n - 1
		for i in m:
			var a: Array = pts[i]
			var b: Array = pts[(i + 1) % n]
			seg(a[0], a[1], b[0], b[1], o)

	## A quadratic Bézier as n strokes.
	func quad(p0: Array, p1: Array, p2: Array, n: int, o: Dictionary) -> void:
		var pts := []
		for i in n + 1:
			var t := float(i) / n
			var s := 1.0 - t
			pts.append([s * s * p0[0] + 2.0 * s * t * p1[0] + t * t * p2[0], s * s * p0[1] + 2.0 * s * t * p1[1] + t * t * p2[1]])
		poly(pts, false, o)

	## An arc of radius r round (u, v) from a0 to a1 (0 = +u, π/2 = +v), as n strokes.
	func arc(u: float, v: float, r: float, a0: float, a1: float, n: int, o: Dictionary) -> void:
		var pts := []
		for i in n + 1:
			var a := a0 + (a1 - a0) * i / n
			pts.append([u + r * cos(a), v + r * sin(a)])
		poly(pts, false, o)

	## An ellipse's outline as n strokes.
	func oval(u: float, v: float, ru: float, rv: float, n: int, o: Dictionary) -> void:
		var pts := []
		for i in n:
			var a := 2.0 * PI * i / n
			pts.append([u + ru * cos(a), v + rv * sin(a)])
		poly(pts, true, o)


# --- Option helpers (as the site's) ------------------------------------------------------

static func _with(base: Dictionary, o: Dictionary) -> Dictionary:
	var r := base.duplicate()
	for k in o:
		r[k] = o[k]
	return r


static func crest(o: Dictionary = {}) -> Dictionary:
	return _with({"ch": CH_DOME, "amp": 5.5, "b": 22.0}, o)


static func cut(amp: float, b: float, o: Dictionary = {}) -> Dictionary:
	return _with({"ch": CH_CUT, "amp": amp, "b": b}, o)


static func M(amp: float, a: float, b: float, o: Dictionary = {}) -> Dictionary:
	return _with({"ch": CH_MESA, "amp": amp, "a": a, "b": b}, o)


static func D(amp: float, b: float, o: Dictionary = {}) -> Dictionary:
	return _with({"ch": CH_DOME, "amp": amp, "b": b}, o)


static func C(amp: float, b: float, o: Dictionary = {}) -> Dictionary:
	return _with({"ch": CH_CUT, "amp": amp, "b": b}, o)


const INK := {"ch": CH_INK}


# --- The organism's die, at territory scale -------------------------------------------------
# Coordinates are her drawing's (lib/qfn.js die(), centre 100, 95). Rims and walls are raised; siphons, canals,
# grooves and pores are cut; areas she fills are plateaus. Inside the Core plain her inner marks show as ink only.

static func _organism(k: int, B: Builder) -> void:
	var cx := DIE_CX
	var cy := DIE_CY
	match k:
		0:  # ORIGO: the bare slug, its edge one ring round the plain
			B.ring(cx, cy, 12, crest({"amp": 5.0, "b": 18.0}))
			B.disc(cx, cy, 2.5, INK)
		1:  # Velella: concentric float rings, four siphon canals on the diagonals, a central drain
			B.ring(cx, cy, 8, INK)
			B.ring(cx, cy, 15, crest({"amp": 5.0, "b": 18.0}))
			B.ring(cx, cy, 22, crest())
			for i in 4:
				var a := i * PI / 2 + PI / 4
				B.seg(cx + 4 * cos(a), cy + 4 * sin(a), cx + 22 * cos(a), cy + 22 * sin(a), cut(3.5, 12))
			B.disc(cx, cy, 3, INK)
		2:  # Cranchiid: four lobes round a statocyst
			for i in 4:
				var a := i * PI / 2
				var lx := cx + 11 * cos(a)
				var ly := cy + 11 * sin(a)
				B.disc(lx, ly, 8, {"ch": CH_MESA, "amp": 3.5, "a": -12.0, "b": 4.0})
				B.ring(lx, ly, 8, crest({"amp": 3.5, "b": 12.0}))
			B.disc(cx, cy, 4, INK)
		3:  # Peridinium: the armoured theca, cut by the cingulum (across) and the sulcus (south)
			B.quad([cx - 20, cy], [cx, cy - 34], [cx + 20, cy], 14, crest())
			B.quad([cx + 20, cy], [cx, cy + 34], [cx - 20, cy], 14, crest())
			B.seg(cx - 20, cy, cx + 20, cy, cut(3.5, 13))
			B.seg(cx, cy, cx, cy + 16, cut(3, 10))
		4:  # Coscinodiscus: the frustule's rim, rings of areolae (pits), four raphe slits
			B.ring(cx, cy, 22, crest())
			var r := 6
			while r <= 18:
				var i := 0
				while i < r * 1.4:
					var a := i / (r * 1.4) * 2 * PI
					B.disc(cx + r * cos(a), cy + r * sin(a), 0.9, cut(2.4, 11.52))
					i += 1
				r += 6
			for j in 4:
				var b := j * PI / 2
				B.seg(cx + 3 * cos(b), cy + 3 * sin(b), cx + 20 * cos(b), cy + 20 * sin(b), cut(2, 6))
		5:  # Bathysiphon: four stepped chambers, each turned 11°
			for i in 4:
				var h := 20 - i * 4.5
				B.box(cx, cy, h, h, 0.4, i * 11 * PI / 180, {"ch": CH_MESA, "amp": 2.5 + 2 * i, "a": -22.0, "b": 4.0})
			B.disc(cx, cy, 2.5, INK)
		6:  # Euplectella: the hexactine lattice, two helical struts
			for i in range(-2, 3):
				B.seg(cx + i * 8, cy - 20, cx + i * 8, cy + 20, crest({"amp": 2.8, "b": 9.0}))
				B.seg(cx - 20, cy + i * 8, cx + 20, cy + i * 8, crest({"amp": 2.8, "b": 9.0}))
			B.seg(cx - 20, cy - 20, cx + 20, cy + 20, crest({"amp": 4.5, "b": 14.0}))
			B.seg(cx + 20, cy - 20, cx - 20, cy + 20, crest({"amp": 4.5, "b": 14.0}))
		7:  # Chironex: the tetraradial bell, four rhopalia with statoliths, the gastric sink
			B.box(cx, cy, 19, 19, 12, 0, INK)
			B.box(cx, cy, 19, 19, 12, 0, {"ch": CH_MESA, "amp": 3.0, "a": -18.0, "b": 3.0, "ink": false})
			for p in [[-14, -14], [14, -14], [14, 14], [-14, 14]]:
				B.ring(cx + p[0], cy + p[1], 3.2, crest({"amp": 4.0, "b": 10.0}))
				B.disc(cx + p[0], cy + p[1], 1.1, {"ch": CH_DOME, "amp": 5.0, "b": 14.0})
			B.ring(cx, cy, 5, INK)
		8:  # Aulacantha: the central capsule and sixteen radial silica needles
			B.ring(cx, cy, 7, INK)
			for i in 16:
				var a := i * PI / 8
				var r1 := 17.0 if i % 2 else 23.0
				B.seg(cx + 8 * cos(a), cy + 8 * sin(a), cx + r1 * cos(a), cy + r1 * sin(a), crest({"amp": 4.0, "b": 11.0}))
		9:  # Gonium: a flat sixteen-cell colony
			for i in 16:
				B.disc(cx - 15 + (i % 4) * 10, cy - 15 + floorf(i / 4.0) * 10, 3.6, {"ch": CH_MESA, "amp": 4.5, "a": -10.0, "b": 6.0})
		10:  # Ciona: the tunic, two siphons to the north, four ampullary bulbs
			B.poly([[cx + 14, cy - 6], [cx + 14, cy + 18], [cx - 14, cy + 18], [cx - 14, cy - 6]], false, crest())
			B.quad([cx - 14, cy - 6], [cx, cy - 26], [cx + 14, cy - 6], 12, crest())
			B.seg(cx - 6, cy - 14, cx - 9, cy - 24, crest({"amp": 6.0, "b": 16.0}))
			B.seg(cx + 6, cy - 14, cx + 9, cy - 24, crest({"amp": 6.0, "b": 16.0}))
			B.seg(cx - 6, cy - 14, cx - 9, cy - 24, cut(2.5, 5, {"ink": false}))
			B.seg(cx + 6, cy - 14, cx + 9, cy - 24, cut(2.5, 5, {"ink": false}))
			for p in [[-19, 6], [19, 6], [-19, 16], [19, 16]]:
				B.disc(cx + p[0], cy + p[1], 2.6, {"ch": CH_DOME, "amp": 6.0, "b": 33.0})
		11:  # Strongylocentrotus: the test plate, four paired pore rows
			B.ring(cx, cy, 22, crest())
			for i in 4:
				var a := i * PI / 2
				for j in range(1, 5):
					var rr := 4 + j * 4
					var px := -sin(a) * 2.2
					var py := cos(a) * 2.2
					B.disc(cx + rr * cos(a) + px, cy + rr * sin(a) + py, 1, cut(2.4, 12.8))
					B.disc(cx + rr * cos(a) - px, cy + rr * sin(a) - py, 1, cut(2.4, 12.8))
		12:  # Bugula: the zooid box, its frontal membrane, four corner snap-valves
			B.box(cx, cy, 17, 17, 0.5, 0, INK)
			B.poly([[cx - 17, cy - 17], [cx + 17, cy - 17], [cx + 17, cy + 17], [cx - 17, cy + 17]], true, crest({"ink": false}))
			B.ell(cx, cy, 10, 13, 0, cut(2.2, 30, {"mesa": true, "a": -12.0, "b": 2.0}))
			for p in [[-17, -17, 1, 1], [17, -17, -1, 1], [17, 17, -1, -1], [-17, 17, 1, -1]]:
				B.tri(cx + p[0], cy + p[1], cx + p[0] + p[2] * 7, cy + p[1], cx + p[0], cy + p[1] + p[3] * 7, {"ch": CH_MESA, "amp": 5.0, "a": -10.0, "b": 6.0})
		13:  # Dunkleosteus: the armour plate, four lateral-line grooves, the nuchal pivot
			B.poly([[cx - 20, cy - 10], [cx, cy - 21], [cx + 20, cy - 10], [cx + 16, cy + 18], [cx - 16, cy + 18]], true, crest({"amp": 5.0, "b": 17.0}))
			for i in 4:
				B.quad([cx - 14, cy - 6 + i * 6], [cx, cy - 12 + i * 6], [cx + 14, cy - 6 + i * 6], 10, cut(2.5, 9))
			B.disc(cx, cy - 13, 2.4, {"ch": CH_DOME, "amp": 6.0, "b": 30.0})
		14:  # Lithothamnion: the domed conceptacle, four pore canals
			B.quad([cx - 22, cy + 14], [cx, cy - 30], [cx + 22, cy + 14], 16, crest({"amp": 5.0, "b": 17.0}))
			B.seg(cx - 22, cy + 14, cx + 22, cy + 14, crest({"amp": 3.0, "b": 11.0}))
			for i in 4:
				var px := cx - 12 + i * 8
				B.seg(px, cy - 4 + absf(i - 1.5) * 4, px, cy + 12, cut(3, 9))
				B.disc(px, cy - 6 + absf(i - 1.5) * 4, 1.4, cut(2.5, 17.92))
		15:  # Myxobolus: the lenticular spore, four polar capsules
			B.quad([cx - 22, cy], [cx, cy - 26], [cx + 22, cy], 14, crest())
			B.quad([cx + 22, cy], [cx, cy + 26], [cx - 22, cy], 14, crest())
			for p in [[-9, -5], [9, -5], [-9, 5], [9, 5]]:
				B.ring(cx + p[0], cy + p[1], 4, INK)
				B.ring(cx + p[0], cy + p[1], 2, INK)
		16:  # Syringammina: four anastomosing stercome conduits
			for i in 4:
				var a := i * PI / 2
				B.quad([cx + 22 * cos(a), cy + 22 * sin(a)], [cx + 8 * cos(a + 1), cy + 8 * sin(a + 1)],
					[cx + 22 * cos(a + PI), cy + 22 * sin(a + PI)], 14, crest({"amp": 5.0, "b": 15.0}))
			B.disc(cx, cy, 3, INK)
		17:  # Nanomia: the nectophore bell, four radial canals, the jet nozzle
			B.quad([cx - 20, cy + 12], [cx - 20, cy - 22], [cx, cy - 22], 10, crest())
			B.quad([cx, cy - 22], [cx + 20, cy - 22], [cx + 20, cy + 12], 10, crest())
			B.seg(cx + 20, cy + 12, cx - 20, cy + 12, crest({"amp": 3.0, "b": 11.0}))
			for i in 4:
				B.seg(cx - 12 + i * 8, cy - 16 + absf(i - 1.5) * 2, cx - 6 + i * 4, cy + 10, cut(3, 9))
			B.ring(cx, cy + 15, 3.5, crest({"amp": 4.0, "b": 11.0}))
		18:  # Mnemiopsis: the apical dome, statolith on four balancers, eight comb rows
			B.ring(cx, cy, 19, crest())
			B.disc(cx, cy - 2, 3, INK)
			for i in 4:
				var a := i * PI / 2 + PI / 4
				B.seg(cx, cy - 2, cx + 7 * cos(a), cy - 2 + 7 * sin(a), INK)
			for j in 8:
				var b := j * PI / 4
				B.arc(cx, cy, 13, b - 0.2, b + 0.2, 4, INK)
				for c in range(-1, 2):
					B.disc(cx + 13 * cos(b + c * 0.15), cy + 13 * sin(b + c * 0.15), 0.7, {"ch": CH_DOME, "amp": 4.0, "b": 9.0, "ink": false})


# --- The quarters' forms -----------------------------------------------------------------
# Each form lays four units along its quarter's axis. A unit: {i, L (pin level 0–3), u0, u1, uc, hl (half-length),
# hw (half-width), A (height)}; `c0`/`c1` the whole chain's run.

## The chain of one quarter: four units along the axis, each as long as 2 + its level (of the run), as wide and as high
## as its level.
static func chain_units(levels: Array) -> Array:
	var w := []
	var sw := 0
	for l in levels:
		w.append(2 + int(l))
		sw += 2 + int(l)
	var avail := CHAIN_U1 - CHAIN_U0 - 3 * GAP
	var u := CHAIN_U0
	var units := []
	for i in 4:
		var len: float = avail * float(w[i]) / sw
		var L := int(levels[i])
		units.append({"i": i, "L": L, "u0": u, "u1": u + len, "uc": u + len / 2, "hl": len / 2,
			"hw": minf(HW[L], 0.62 * u), "A": AMP[L]})
		u += len + GAP
	return units


static func _hypha(B: Builder, c0: float, c1: float) -> void:
	B.seg(c0, 0, c1, 0, M(4, 5, 18))
	B.seg(c0, 0, c1, 0, D(2.5, 10, {"ink": false}))


static func _form(id: String, B: Builder, units: Array) -> void:
	var c0: float = units[0].u0
	var c1: float = units[3].u1
	match id:
		"SEG-01":  # Equisetum: a hollow ribbed stem, a nodal collar with teeth on each unit
			B.seg(c0, 0, c1, 0, M(4, 6, 20))
			B.seg(c0, 0, c1, 0, C(1.5, 4))
			for U in units:
				B.lvl = U.L
				var uN: float = U.u1 - 0.18 * 2 * U.hl
				var cb := maxf(10, minf(18, 0.4 * 2 * U.hl))
				B.seg(uN, -U.hw, uN, U.hw, D(U.A, cb))
				var n: int = 4 + 2 * U.L
				for k in n:
					B.disc(uN + cb * 0.7, -U.hw + (k + 0.5) * 2 * U.hw / n, 5, D(2.4, 5))
				for s in range(-1, 2, 2):
					B.seg(U.u0 + 3, s * 0.45 * U.hw, uN - cb * 0.5, s * 0.45 * U.hw, D(1.8, 5))
		"SEG-02":  # Chara: a streaming causeway, the cyclosis loop on its back, a node between cells
			for U in units:
				B.lvl = U.L
				var cw := maxf(10, U.hw * 0.45)
				B.box(U.uc, 0, U.hl + GAP * 0.5, cw, 8, 0, M(U.A * 0.7, -10, 6))
				B.seg(U.u0 + 4, 0, U.u1 - 4, 0, D(U.A * 0.5, cw * 0.9, {"ink": false}))
				B.oval(U.uc, 0, U.hl * 0.62, cw * 0.55, 20, C(1.2, 3))
				if U.i < 3:
					B.disc(U.u1 + GAP * 0.5, 0, 7, D(3, 7))
		"SEG-03":  # Lemna: flat oval fronds, each budding a daughter frond on alternate sides
			for U in units:
				B.lvl = U.L
				var s := 1.0 if U.i % 2 else -1.0
				B.ell(U.uc, 0, U.hl + 2, U.hw * 0.62, 0, M(U.A * 0.6, -10, 5))
				B.ell(U.uc + U.hl * 0.35, s * U.hw * 0.75, U.hl * 0.5, U.hw * 0.32, s * 0.6, M(U.A * 0.4, -6, 4))
				B.disc(U.uc - U.hl * 0.55, 0, 5, C(1.2, 5))
		"SEG-04":  # Marchantia: a thallus plate of hexagonal air chambers, a pore in each
			B.seg(c0, 0, c1, 0, M(3, 12, 28, {"ink": false}))
			for U in units:
				B.lvl = U.L
				var R := minf(U.hl * 1.05, U.hw)
				var pts := []
				for k in 6:
					var a := PI / 6 + k * PI / 3
					pts.append([U.uc + R * cos(a), R * sin(a)])
				B.poly(pts, true, D(U.A * 0.6, 6))
				B.ring(U.uc, 0, maxf(4, R * 0.18), D(U.A * 0.5, 3.5))
				B.disc(U.uc, 0, R * 0.12, C(2.5, 4, {"ink": false}))
		"SEG-05":  # Salicornia: succulent barrels, a collar at each joint
			for U in units:
				B.lvl = U.L
				B.ell(U.uc, 0, U.hl + GAP * 0.6, U.hw * 0.55, 0, M(U.A * 0.35, -8, 6))
				B.ell(U.uc, 0, U.hl + GAP * 0.6, U.hw * 0.55, 0, D(U.A, minf(U.hl + GAP * 0.6, U.hw * 0.55), {"ink": false}))
				if U.i < 3:
					B.seg(U.u1 + GAP * 0.5, -U.hw * 0.45, U.u1 + GAP * 0.5, U.hw * 0.45, D(2, 4))
		"SEG-06":  # Utricularia: bladders off a stolon, each a rimmed basin with trigger hairs
			B.seg(c0, 0, c1, 0, D(2.5, 7))
			for U in units:
				B.lvl = U.L
				var s := 1.0 if U.i % 2 else -1.0
				var v: float = s * U.hw * 0.35
				var ru: float = U.hl * 0.85
				var rv: float = U.hw * 0.55
				B.ell(U.uc, v, ru, rv, 0, M(U.A * 0.55, -7, 6))
				B.ell(U.uc, v, maxf(4, ru - 9), maxf(4, rv - 9), 0, C(U.A * 0.55 + 2.5, 14, {"mesa": true, "a": -14.0, "b": 0.0, "ink": false}))
				var k := -1.5
				while k <= 1.5:
					B.disc(U.uc + ru + 2, v + k * 4, 2.2, D(1.8, 3.5))
					k += 1
		"SEG-07":  # Chaetopterus: the parchment tube, a pair of round paddle fans on each unit
			B.seg(c0, 0, c1, 0, M(3.5, 5, 17))
			B.seg(c0, 0, c1, 0, C(1.5, 3.5, {"ink": false}))
			for U in units:
				B.lvl = U.L
				var R := minf(U.hl * 0.95, U.hw * 0.45)
				for s in range(-1, 2, 2):
					var v: float = s * U.hw * 0.62
					B.disc(U.uc, v, R, D(U.A, R))
					for k in range(-2, 3):
						var a := s * PI / 2 + k * 0.42
						B.seg(U.uc, s * U.hw * 0.2, U.uc + R * 1.05 * cos(a), v + R * 0.8 * sin(a) - s * R * 0.2, D(1.5, 3))
		"SEG-08":  # Tomopteris: the glowing canal down the body, a pair of flappers on each unit
			B.seg(c0, 0, c1, 0, M(3, 8, 22, {"ink": false}))
			B.seg(c0, 0, c1, 0, C(2.2, 5.5))
			for U in units:
				B.lvl = U.L
				for s in range(-1, 2, 2):
					B.ell(U.uc, s * U.hw * 0.6, U.hl * 0.55, U.hw * 0.45, s * -0.35, D(U.A, minf(U.hl * 0.55, U.hw * 0.45)))
					B.disc(U.uc - U.hl * 0.2, s * U.hw * 1.0, 5, D(2, 5))
		"SEG-09":  # Milnesium: somite barrels, a pair of clawed lobopod legs each
			for U in units:
				B.lvl = U.L
				B.ell(U.uc, 0, U.hl + GAP * 0.5, U.hw * 0.62, 0, M(U.A * 0.45, -8, 6))
				B.ell(U.uc, 0, U.hl, U.hw * 0.5, 0, D(U.A * 0.7, minf(U.hl, U.hw * 0.5), {"ink": false}))
				var r := maxf(7, U.hw * 0.2)
				for s in range(-1, 2, 2):
					B.disc(U.uc + U.hl * 0.1, s * U.hw * 0.88, r, D(U.A * 0.5, r))
					B.disc(U.uc + U.hl * 0.1 - 4, s * (U.hw * 0.88 + r + 2), 2.5, D(1.2, 2.5))
					B.disc(U.uc + U.hl * 0.1 + 4, s * (U.hw * 0.88 + r + 2), 2.5, D(1.2, 2.5))
				if U.i < 3:
					B.seg(U.u1 + GAP * 0.5, -U.hw * 0.6, U.u1 + GAP * 0.5, U.hw * 0.6, C(1.5, 4))
		"SEG-10":  # Colossendeis: a thin trunk, a node and a pair of long jointed legs per unit
			B.seg(c0, 0, c1, 0, D(3, 8))
			for U in units:
				B.lvl = U.L
				B.ell(U.uc, 0, U.hl * 0.6, maxf(8, U.hw * 0.22), 0, D(U.A * 0.8, minf(U.hl * 0.6, maxf(8, U.hw * 0.22))))
				for s in range(-1, 2, 2):
					var leg := [[U.uc, s * U.hw * 0.2], [U.uc + U.hl * 0.25, s * U.hw * 0.62], [U.uc - U.hl * 0.15, s * U.hw * 1.0], [U.uc - U.hl * 0.55, s * U.hw * 1.25]]
					B.poly(leg, false, D(U.A * 0.4, 4.5))
					B.disc(leg[1][0], leg[1][1], 4, D(U.A * 0.5, 4))
					B.disc(leg[2][0], leg[2][1], 4, D(U.A * 0.5, 4))
					B.disc(leg[3][0], leg[3][1], 2.5, D(1.2, 2.5))
		"SEG-11":  # Acanthopleura: eight overlapping shell plates (two per unit) in a girdle
			var hw_max := 0.0
			for U in units:
				hw_max = maxf(hw_max, U.hw)
			B.oval((c0 + c1) / 2, 0, (c1 - c0) / 2 + 6, hw_max * 1.05, 28, D(2.5, 6))
			for U in units:
				B.lvl = U.L
				for j in 2:
					var u: float = U.u0 + (j + 0.5) * U.hl
					var hp: float = U.hl / 2 + 2
					var hv: float = U.hw * 0.92
					B.box(u, 0, hp, hv, minf(hp, 6), 0, M(U.A * 0.55 * (0.85 + 0.15 * j), -6, 6))
					B.seg(u + hp * 0.7, -hv * 0.8, u + hp * 0.7, hv * 0.8, D(U.A * 0.35, 6, {"ink": false}))
		"SEG-12":  # Membranipora: calcified box zooids, two abreast, each a sunk membrane and an orifice
			for U in units:
				B.lvl = U.L
				for s in range(-1, 2, 2):
					var v: float = s * U.hw * 0.5
					var hu: float = U.hl * 0.92
					var hv: float = U.hw * 0.46
					B.box(U.uc, v, hu, hv, 3, 0, M(U.A * 0.5, -5, 5))
					B.box(U.uc, v, maxf(2, hu - 6), maxf(2, hv - 6), 4, 0, C(2.5, 8, {"mesa": true, "a": -8.0, "b": 0.0}))
					B.disc(U.uc + hu * 0.65, v, 3.5, C(1.5, 3.5))
		"SEG-13":  # Neurospora: a septate hypha, a septum with its pore and Woronin plug per unit
			_hypha(B, c0, c1)
			for U in units:
				B.lvl = U.L
				B.ell(U.uc, 0, U.hl * 0.9, maxf(9, U.hw * 0.3), 0, D(U.A * 0.5, minf(U.hl * 0.9, maxf(9, U.hw * 0.3)), {"ink": false}))
				var us: float = U.u1 + GAP * 0.5 if U.i < 3 else U.u1 - 4
				B.seg(us, -U.hw * 0.42, us, U.hw * 0.42, D(U.A * 0.6, 6))
				B.disc(us, 0, 3.5, C(2, 3.5))
				var hex := []
				for k in 6:
					var a := k * PI / 3
					hex.append([us - 7 + 3.5 * cos(a), U.hw * 0.12 + 3.5 * sin(a)])
				B.poly(hex, true, INK)
				B.disc(us - 7, U.hw * 0.12, 3.5, D(U.A * 0.4, 3.5, {"ink": false}))
		"SEG-14":  # Rhizoctonia: a hypha, a barrel-swollen dolipore on each unit between two caps
			_hypha(B, c0, c1)
			for U in units:
				B.lvl = U.L
				var ru := maxf(8, U.hl * 0.35)
				var rv: float = U.hw * 0.55
				B.ell(U.uc, 0, ru, rv, 0, D(U.A, minf(ru, rv)))
				B.disc(U.uc, 0, 3.5, C(2.5, 3.5))
				B.arc(U.uc, 0, ru + 8, -0.9, 0.9, 8, D(U.A * 0.35, 4.5))
				B.arc(U.uc, 0, ru + 8, PI - 0.9, PI + 0.9, 8, D(U.A * 0.35, 4.5))
		"SEG-15":  # Coprinopsis: a hypha, a septum and its lateral clamp arch on each unit
			_hypha(B, c0, c1)
			for U in units:
				B.lvl = U.L
				B.seg(U.uc, -U.hw * 0.35, U.uc, U.hw * 0.35, D(U.A * 0.45, 5))
				var pts := []
				for k in 11:
					var t := PI * k / 10
					pts.append([U.uc + U.hl * 0.55 * cos(t), U.hw * 0.75 * sin(t)])
				B.poly(pts, false, D(U.A * 0.6, 7))
				B.disc(U.uc - U.hl * 0.55, U.hw * 0.12, 5, D(U.A * 0.4, 5))
		"SEG-16":  # Geotrichum: arthroconidia, rectangular blocks breaking apart along the chain
			for U in units:
				B.lvl = U.L
				var nb := 2 if U.L < 2 else 3
				var bl: float = (2 * U.hl - (nb - 1) * 3) / nb
				for j in nb:
					var u: float = U.u0 + bl / 2 + j * (bl + 3)
					var th: float = (((U.i * 3 + j) % 5) - 2) * 0.05
					var voff: float = (((U.i + 2 * j) % 3) - 1) * 2.5
					B.box(u, voff, bl / 2, U.hw * 0.5, 2, th, M(U.A * 0.6, -8, 6))
		"SEG-17":  # Cladonia: a podetium stalk crowned by scyphus cups, squamules round each
			B.seg(c0, 0, c1, 0, D(2.5, 7))
			for U in units:
				B.lvl = U.L
				var Rc := minf(U.hl * 0.95, U.hw * 0.7)
				B.ring(U.uc, 0, Rc, M(U.A * 0.35, 3, maxf(8, Rc * 0.6), {"ink": false}))
				B.ring(U.uc, 0, Rc, D(U.A * 0.7, maxf(6, Rc * 0.35)))
				B.disc(U.uc, 0, Rc * 0.8, C(2.5 + U.A * 0.4, Rc * 0.8, {"ink": false}))
				for s in range(-1, 2, 2):
					for t in range(-1, 2, 2):
						B.disc(U.uc + t * U.hl * 0.6, s * (Rc + 6), 5, D(1.5, 5))
		"SEG-18":  # Pilobolus: a stalk swelling into a discharge bulb, its black cap aimed outward
			for U in units:
				B.lvl = U.L
				B.seg(U.u0, 0, U.uc, 0, D(U.A * 0.35, 6))
				var bu: float = U.uc + U.hl * 0.2
				var ru: float = U.hl * 0.7
				var rv := minf(U.hw * 0.55, U.hl * 0.9)
				B.ell(bu, 0, ru, rv, 0, D(U.A, minf(ru, rv)))
				B.ring(bu - ru * 0.55, 0, maxf(4, rv * 0.45), INK)
				B.disc(bu + ru - 3, 0, maxf(5, U.hl * 0.22), M(U.A * 0.4, -3, 4))
		"M-1":  # MONIAC: tanks joined by a pipe, each a walled basin with a weir in its outer wall
			B.seg(c0, 0, c1, 0, D(2, 5))
			for U in units:
				B.lvl = U.L
				var hu: float = U.hl * 0.92
				var hv: float = U.hw * 0.6
				B.box(U.uc, 0, hu, hv, 3, 0, M(U.A * 0.55, -6, 6))
				B.box(U.uc, 0, maxf(2, hu - 7), maxf(2, hv - 7), 3, 0, C(U.A * 0.55 + 1.5, 7, {"mesa": true, "a": -7.0, "b": 0.0}))
				B.box(U.uc + hu, 0, 4, maxf(4, U.hw * 0.12), 1, 0, C(U.A * 0.3, 6, {"mesa": true, "a": -3.0, "b": 3.0}))
		"M-2":  # Whirlwind: a substrate plate under a grid of solder balls (her LFBGA core)
			for U in units:
				B.lvl = U.L
				var hu: float = U.hl * 0.95
				var hv: float = U.hw * 0.7
				B.box(U.uc, 0, hu, hv, 4, 0, M(2.5 + U.A * 0.15, -6, 6))
				var nu := maxi(1, int(_js_round(2 * hu / 16)))
				var nv := maxi(2, int(_js_round(2 * hv / 16)))
				var su := 2 * hu / nu
				var sv := 2 * hv / nv
				var rb := minf(su, sv) * 0.38
				for a in nu:
					for b in nv:
						B.disc(U.uc - hu + (a + 0.5) * su, -hv + (b + 0.5) * sv, rb, D(U.A * 0.55, rb))
		"M-3":  # VSEn CTC: a crossbar switch, three bars along, two across, contacts where they cross
			for U in units:
				B.lvl = U.L
				var vs := [-U.hw * 0.55, 0.0, U.hw * 0.55]
				var us := [U.uc - U.hl * 0.45, U.uc + U.hl * 0.45]
				for v in vs:
					B.seg(U.u0 + 2, v, U.u1 - 2, v, M(U.A * 0.35, 2, 9))
				for u in us:
					B.seg(u, -U.hw * 0.8, u, U.hw * 0.8, D(U.A * 0.6, 6))
				for u in us:
					for v in vs:
						B.disc(u, v, 3.5, D(U.A * 0.25 + 1, 3.5))


## JavaScript's Math.round (halves round up, toward +∞), not GDScript's (halves away from zero).
static func _js_round(x: float) -> float:
	return floorf(x + 0.5)


# --- The plan --------------------------------------------------------------------------------

## q: a territory record {entropy, waat, address, creator} (Qingdom reads it), or a Qingdom.of() result.
## → {version, k, id, organism, quarters: [{side, kingdom, form, name, by, levels}], prims: PackedFloat64Array, count}
static func plan(q: Dictionary) -> Dictionary:
	var k: Dictionary = q if q.has("quarters") else Qingdom.of(q)
	var kk := int(k.pkg.get("k", 0))
	var B := Builder.new()
	B.set_die()
	_organism(kk, B)
	var quarters := []
	for side in SIDE_ORDER:
		var x: Dictionary = {}
		for r in k.quarters:
			if r.side == side:
				x = r
		var f = x.get("form")
		var lv = x.get("levels")
		quarters.append({"side": side, "kingdom": x.get("kingdom", ""), "form": f.id if f != null else null,
			"name": f.name if f != null else null, "by": x.get("by"), "levels": lv})
		if f != null and lv != null:
			var top := 0
			for l in lv:
				top = maxi(top, int(l))
			B.set_side(side, top)
			_form(String(f.id), B, chain_units(lv))
	# Her trigrams' ranges, from the record's Entropy (a Qingdom.of() result alone carries none: no ranges).
	var yi = null
	var tg = null
	var ent = q.get("entropy") if not q.has("quarters") else null
	if ent != null and String(ent) != "":
		var e := BigInt.from_decimal(String(ent))
		yi = BigInt.mod_int(e, 64)
		tg = _ranges(B, int(yi), BigInt.mod_int(e, 2147483646) + 1)
	return {"version": VERSION, "k": kk, "id": k.id, "organism": k.pkg.name, "quarters": quarters,
		"prims": B.out, "count": B.out.size() / STRIDE, "yi": yi, "trigrams": tg}


# --- Her trigrams' ranges (2026-12-06, the owner: "make the qings more mountainous") ------------------------------
# Her card fields give every territory a YI hexagram, # = Entropy mod 64 (QfnPackage); her FET cards name its two
# trigrams the same way all 5,790 times: upper = TRIGRAMS[# >> 3], lower = TRIGRAMS[# & 7]. The landform each trigram
# raises is ours, after its name (RANGE_RELIEF). The four wedges between the quarters hold the ranges (NE and SW the
# upper trigram's, SE and NW the lower's), kept off the axes; low foothills ring the outer land. Placement is drawn from
# Entropy by MINSTD (exact in ints and in the site's doubles), in the site's order (lib/qingdom-land.js ranges()).

const TRIGRAMS := ["Qian:Heaven", "Dui:Lake", "Li:Flame", "Zhen:Thunder", "Xun:Wind", "Kan:Water", "Gen:Mountain", "Kun:Earth"]
const RANGE_RELIEF := {
	"Qian:Heaven": "a broad high tableland, flat on top",
	"Dui:Lake": "a low rim of hills round a wide frozen lake bed",
	"Li:Flame": "volcanic cones, each with a crater at its top",
	"Zhen:Thunder": "a field of steep spires on a raised swell",
	"Xun:Wind": "long parallel ridges, combed by a wind that never blew",
	"Kan:Water": "a ring of peaks round a deep frozen basin",
	"Gen:Mountain": "a true range: tall peaks joined by ridgelines, with rocky shoulders",
	"Kun:Earth": "broad rolling massifs",
}
const TAU_JS := 6.283185307179586


static func trigrams(yi) -> Dictionary:
	if yi == null:
		return {}
	return {"upper": TRIGRAMS[int(yi) >> 3], "lower": TRIGRAMS[int(yi) & 7]}


class Minstd:
	var s := 1

	func _init(seed: int) -> void:
		s = seed % 2147483647
		if s <= 0:
			s += 2147483646

	func next() -> float:
		s = (s * 48271) % 2147483647
		return float(s) / 2147483647.0


static func MT(amp: float, b: float) -> Dictionary:
	return {"ch": CH_MOUNT, "amp": amp, "b": b, "ink": false}


static func MC(amp: float, b: float) -> Dictionary:
	return {"ch": CH_MOUNT_CUT, "amp": amp, "b": b, "ink": false}


static func _ranges(B: Builder, yi: int, seed: int):
	var t := trigrams(yi)
	var R := Minstd.new(seed)
	var h := sqrt(0.5)
	for d in [[1, -1, "upper"], [1, 1, "lower"], [-1, 1, "upper"], [-1, -1, "lower"]]:
		B.set_range(float(d[0]) * h, float(d[1]) * h)
		_wedge(B, String(t[d[2]]), R)
	B.set_metres()
	for f in 12:
		var a := R.next() * TAU_JS
		var r := 190.0 + 135.0 * R.next()
		var x := cos(a) * r
		var z := sin(a) * r
		var rad := 26.0 + 22.0 * R.next()
		var amp := 6.0 + 9.0 * R.next()
		var b := 26.0 + 22.0 * R.next()
		B.disc(x, z, rad, MT(amp, b))
	return t


static func _hill(B: Builder, u: float, v: float, r: float, amp: float) -> void:
	B.disc(u, v, r, MT(amp, r))


static func _spurs(B: Builder, R: Minstd, u: float, v: float, n: int, length: float, amp: float) -> void:
	for k in n:
		var a := R.next() * TAU_JS
		var l := length * (0.7 + 0.6 * R.next())
		B.seg(u, v, u + cos(a) * l, v + sin(a) * l, MT(amp, 16.0))


## One wedge's landform (the site's wedge(); the draws in its order, one by one).
static func _wedge(B: Builder, tri: String, R: Minstd) -> void:
	var rc := 238.0 + 40.0 * R.next()
	match tri:
		"Gen:Mountain":
			_hill(B, rc, 0.0, 100.0, 14.0)
			for v in [-64.0, -32.0, 0.0, 32.0, 64.0]:
				var u: float = rc + (R.next() * 2.0 - 1.0) * 22.0
				var vv: float = v + (R.next() * 2.0 - 1.0) * 10.0
				var r: float = 42.0 + 14.0 * R.next()
				_hill(B, u, vv, r, 16.0 + 10.0 * R.next())
				var su: float = u + (R.next() * 2.0 - 1.0) * 6.0
				var sv: float = vv + (R.next() * 2.0 - 1.0) * 6.0
				var sr: float = 20.0 + 6.0 * R.next()
				_hill(B, su, sv, sr, 5.0 + 3.0 * R.next())
				_spurs(B, R, u, vv, 3, 44.0, 4.0 + 1.5 * R.next())
		"Qian:Heaven":
			B.disc(rc, 0.0, 92.0, MT(20.0, 46.0))
			var qu := rc + (R.next() * 2.0 - 1.0) * 14.0
			var qv := (R.next() * 2.0 - 1.0) * 14.0
			B.disc(qu, qv, 52.0, MT(10.0, 30.0))
			_spurs(B, R, rc, 0.0, 4, 70.0, 4.0)
		"Li:Flame":
			for v in [-50.0, 50.0]:
				var u: float = rc + (R.next() * 2.0 - 1.0) * 28.0
				var vv: float = v + (R.next() * 2.0 - 1.0) * 14.0
				_hill(B, u, vv, 72.0, 22.0 + 6.0 * R.next())
				_hill(B, u, vv, 32.0, 10.0)
				B.disc(u, vv, 10.0 + 3.0 * R.next(), MC(9.0, 12.0))
				B.ring(u, vv, 12.0, MT(3.0, 6.0))
		"Zhen:Thunder":
			_hill(B, rc, 0.0, 100.0, 14.0)
			var n := 8 + int(floor(R.next() * 4.0))
			for j in n:
				var a2 := R.next() * TAU_JS
				var d2 := 62.0 * sqrt(R.next())
				var cu := rc + cos(a2) * d2
				var cv := sin(a2) * d2
				var r1 := 26.0 + 8.0 * R.next()
				_hill(B, cu, cv, r1, 10.0 + 4.0 * R.next())
				var r2 := 14.0 + 4.0 * R.next()
				_hill(B, cu, cv, r2, 4.0 + 2.0 * R.next())
		"Xun:Wind":
			_hill(B, rc, 0.0, 100.0, 10.0)
			var th := (R.next() * 2.0 - 1.0) * 0.6
			for w in range(-2, 3):
				var cu2 := rc + w * 30 * sin(th)
				var cv2 := w * 30 * cos(th)
				var hl := 60.0 + 25.0 * R.next()
				B.seg(cu2 - hl * cos(th), cv2 + hl * sin(th), cu2 + hl * cos(th), cv2 - hl * sin(th), MT(11.0 + 3.0 * R.next(), 24.0))
		"Kan:Water":
			var rr := 50.0 + 8.0 * R.next()
			B.ring(rc, 0.0, rr, MT(12.0, 40.0))
			for k1 in 8:
				var a3 := k1 * TAU_JS / 8 + (R.next() * 2.0 - 1.0) * 0.2
				var hr := 26.0 + 8.0 * R.next()
				_hill(B, rc + cos(a3) * rr, sin(a3) * rr, hr, 14.0 + 8.0 * R.next())
			B.disc(rc, 0.0, 34.0, MC(10.0, 22.0))
		"Dui:Lake":
			var r2 := 60.0 + 8.0 * R.next()
			B.ring(rc, 0.0, r2, MT(6.0, 30.0))
			for k2 in 10:
				var a4 := k2 * TAU_JS / 10 + (R.next() * 2.0 - 1.0) * 0.2
				var hr2 := 20.0 + 6.0 * R.next()
				_hill(B, rc + cos(a4) * r2, sin(a4) * r2, hr2, 7.0 + 5.0 * R.next())
			B.disc(rc, 0.0, 58.0, MC(6.0, 34.0))
		_:  # Kun:Earth
			for m in 3:
				var ku := rc + (R.next() * 2.0 - 1.0) * 40.0
				var kv := (m - 1) * 46 + (R.next() * 2.0 - 1.0) * 12.0
				var kr := 72.0 + 24.0 * R.next()
				_hill(B, ku, kv, kr, 16.0 + 10.0 * R.next())


static func quarter_of(x: float, z: float) -> String:
	if x == 0.0 and z == 0.0:
		return ""
	if absf(z) >= absf(x):
		return "north" if z < 0.0 else "south"
	return "east" if x > 0.0 else "west"


# --- Evaluation --------------------------------------------------------------------------------

## The distance a primitive's profile reads: unsigned for strokes, signed for fills (negative inside).
static func dist(P: PackedFloat64Array, o: int, x: float, z: float) -> float:
	var g := o + F_G
	var t := int(P[o + F_T])
	var dx := x - P[g]
	var dz := z - P[g + 1]
	if t == T_RING:
		return absf(sqrt(dx * dx + dz * dz) - P[g + 2])
	if t == T_SEG:
		var ex := P[g + 2] - P[g]
		var ez := P[g + 3] - P[g + 1]
		var l2 := ex * ex + ez * ez
		var tt := (dx * ex + dz * ez) / l2 if l2 > 0.0 else 0.0
		tt = 0.0 if tt < 0.0 else (1.0 if tt > 1.0 else tt)
		dx -= ex * tt
		dz -= ez * tt
		return sqrt(dx * dx + dz * dz)
	if t == T_DISC:
		return sqrt(dx * dx + dz * dz) - P[g + 2]
	if t == T_BOX:
		var lx := absf(dx * P[g + 5] + dz * P[g + 6]) - P[g + 2] + P[g + 4]
		var lz := absf(-dx * P[g + 6] + dz * P[g + 5]) - P[g + 3] + P[g + 4]
		var mx := lx if lx > 0.0 else 0.0
		var mz := lz if lz > 0.0 else 0.0
		var inner := lx if lx > lz else lz
		return sqrt(mx * mx + mz * mz) + (inner if inner < 0.0 else 0.0) - P[g + 4]
	if t == T_ELL:
		var eu := (dx * P[g + 4] + dz * P[g + 5]) / P[g + 2]
		var ev := (-dx * P[g + 5] + dz * P[g + 4]) / P[g + 3]
		return (sqrt(eu * eu + ev * ev) - 1.0) * (P[g + 2] if P[g + 2] < P[g + 3] else P[g + 3])
	return _tri(P, g, x, z)


## Exact signed distance to a triangle (negative inside).
static func _tri(P: PackedFloat64Array, g: int, x: float, z: float) -> float:
	var e0x := P[g + 2] - P[g]
	var e0z := P[g + 3] - P[g + 1]
	var e1x := P[g + 4] - P[g + 2]
	var e1z := P[g + 5] - P[g + 3]
	var e2x := P[g] - P[g + 4]
	var e2z := P[g + 1] - P[g + 5]
	var v0x := x - P[g]
	var v0z := z - P[g + 1]
	var v1x := x - P[g + 2]
	var v1z := z - P[g + 3]
	var v2x := x - P[g + 4]
	var v2z := z - P[g + 5]
	var t0 := clampf((v0x * e0x + v0z * e0z) / (e0x * e0x + e0z * e0z), 0.0, 1.0)
	var t1 := clampf((v1x * e1x + v1z * e1z) / (e1x * e1x + e1z * e1z), 0.0, 1.0)
	var t2 := clampf((v2x * e2x + v2z * e2z) / (e2x * e2x + e2z * e2z), 0.0, 1.0)
	var q0x := v0x - e0x * t0
	var q0z := v0z - e0z * t0
	var q1x := v1x - e1x * t1
	var q1z := v1z - e1z * t1
	var q2x := v2x - e2x * t2
	var q2z := v2z - e2z * t2
	var cr := e0x * e2z - e0z * e2x
	var s := 1.0 if cr > 0.0 else (-1.0 if cr < 0.0 else 0.0)
	var d0 := q0x * q0x + q0z * q0z
	var d1 := q1x * q1x + q1z * q1z
	var d2 := q2x * q2x + q2z * q2z
	var c0 := s * (v0x * e0z - v0z * e0x)
	var c1 := s * (v1x * e1z - v1z * e1x)
	var c2 := s * (v2x * e2z - v2z * e2x)
	var dd := d0 if d0 < d1 else d1
	if d2 < dd:
		dd = d2
	var cc := c0 if c0 < c1 else c1
	if c2 < cc:
		cc = c2
	return -sqrt(dd) * (1.0 if cc > 0.0 else (-1.0 if cc < 0.0 else 0.0))


## A primitive's height at distance d (0 outside its support).
static func profile(P: PackedFloat64Array, o: int, d: float) -> float:
	if d >= P[o + F_REACH]:
		return 0.0
	if P[o + F_MESA] > 0.0:
		return P[o + F_AMP] * (1.0 - smooth(P[o + F_A], P[o + F_B], d))
	var s := d / P[o + F_B] if P[o + F_STROKE] > 0.0 else 1.0 + d / P[o + F_B]
	if s < 0.0:
		s = 0.0
	var w := 1.0 - s * s
	return P[o + F_AMP] * w * w


## The forms at (x, z) from the primitives listed in `items[i0, i1)` (all of them: i0 = 0, items empty → every
## primitive): [relief, raised, inkO, inkS, inkL].
static func forms_in(P: PackedFloat64Array, items: PackedInt32Array, i0: int, i1: int, x: float, z: float, want_ink: bool = true) -> Array:
	var rm := 0.0
	var rd := 0.0
	var sk := 0.0
	var mt := 0.0
	var mk := 0.0
	var ink_o := INK_M
	var ink_s := INK_M
	var ink_l := -1
	var all := items.is_empty()
	var n := P.size() / STRIDE if all else i1
	var i := 0 if all else i0
	while i < n:
		var o := (i if all else items[i]) * STRIDE
		i += 1
		var d := dist(P, o, x, z)
		if want_ink and P[o + F_INK] > 0.0:
			var od := d if P[o + F_STROKE] > 0.0 else absf(d)
			if P[o + F_SRC] == SRC_ORGANISM:
				if od < ink_o:
					ink_o = od
			elif od < ink_s:
				ink_s = od
				ink_l = int(P[o + F_LVL])
		var ch := int(P[o + F_CH])
		if ch == CH_INK or d >= P[o + F_REACH]:
			continue
		var c := profile(P, o, d)
		if ch == CH_MESA:
			if c > rm:
				rm = c
		elif ch == CH_DOME:
			if c > rd:
				rd = c
		elif ch == CH_MOUNT:
			mt += c
		elif ch == CH_MOUNT_CUT:
			if c > mk:
				mk = c
		elif c > sk:
			sk = c
	var raised := terrace(rm, TERRACE, RISER) + rd
	if mt > 0.0 or mk > 0.0:  # her trigrams' ranges: kept off the quarters' axes; the range or the forms, the higher
		var ax := absf(x) if absf(x) < absf(z) else absf(z)
		var mask := smooth(AXIS_IN, AXIS_OUT, ax)
		if mask * mt > raised:
			raised = mask * mt
		if mask * mk > sk:
			sk = mask * mk
	return [raised - sk, raised, ink_o, ink_s, ink_l]


## The body (the Core plain, the edge's bevel) plus the forms' relief under their envelope: [h, env].
static func compose(x: float, z: float, relief: float) -> Array:
	var r := sqrt(x * x + z * z)
	var de := HALF - maxf(absf(x), absf(z))
	var env := smooth(PLAIN_IN_M, PLAIN_OUT_M, r) * smooth(ENV_IN, ENV_OUT, de)
	return [CORE_H * smooth(0.0, BEVEL_M, de) + env * relief, env]


static func sample(pl: Dictionary, x: float, z: float) -> Dictionary:
	var f := forms_in(pl.prims, PackedInt32Array(), 0, 0, x, z)
	var c := compose(x, z, f[0])
	return {"h": c[0], "raised": float(c[1]) * float(f[1]), "inkO": f[2], "inkS": f[3], "inkL": f[4], "quarter": quarter_of(x, z)}


static func height(pl: Dictionary, x: float, z: float) -> float:
	return compose(x, z, forms_in(pl.prims, PackedInt32Array(), 0, 0, x, z, false)[0])[0]


# --- Bins: which primitives can touch each cell (for fast grids) ----------------------------------

## Primitives that can reach each `cell` m cell, in plan order: {cell, cells (per side), start: PackedInt32Array
## (cells² + 1), items: PackedInt32Array}. `ink` = for the ink field (support |outline| < INK_M), else for the relief.
## Conservative: every distance is 1-Lipschitz, so a primitive whose distance at the cell's centre exceeds its reach
## by more than the half-diagonal cannot touch the cell, and a grid read through the bins equals sample().
static func bins(pl: Dictionary, cell: float, ink: bool) -> Dictionary:
	var P: PackedFloat64Array = pl.prims
	var nc := ceili(SIZE_M / cell)
	var hd := cell * 0.7071067811865476 + 1e-6
	var lists := []
	lists.resize(nc * nc)
	for k in nc * nc:
		lists[k] = PackedInt32Array()
	var count := P.size() / STRIDE
	for i in count:
		var o := i * STRIDE
		var reach: float
		if ink:
			if P[o + F_INK] <= 0.0:
				continue
			reach = INK_M
		else:
			if int(P[o + F_CH]) == CH_INK:
				continue
			reach = P[o + F_REACH]
		var bb := _bbox(P, o, reach)
		var c0 := clampi(int(floorf((bb[0] + HALF) / cell)), 0, nc - 1)
		var c1 := clampi(int(floorf((bb[2] + HALF) / cell)), 0, nc - 1)
		var r0 := clampi(int(floorf((bb[1] + HALF) / cell)), 0, nc - 1)
		var r1 := clampi(int(floorf((bb[3] + HALF) / cell)), 0, nc - 1)
		var stroke := P[o + F_STROKE] > 0.0
		for r in range(r0, r1 + 1):
			var zc := -HALF + (r + 0.5) * cell
			for c in range(c0, c1 + 1):
				var xc := -HALF + (c + 0.5) * cell
				var d := dist(P, o, xc, zc)
				if ink and not stroke:
					d = absf(d)
				if d - hd < reach:
					var l: PackedInt32Array = lists[r * nc + c]
					l.append(i)
					lists[r * nc + c] = l
	var start := PackedInt32Array()
	start.resize(nc * nc + 1)
	var items := PackedInt32Array()
	for k in nc * nc:
		start[k] = items.size()
		items.append_array(lists[k])
	start[nc * nc] = items.size()
	return {"cell": cell, "cells": nc, "start": start, "items": items}


## A box (x0, z0, x1, z1) holding everything a primitive reaches within `reach` of its geometry.
static func _bbox(P: PackedFloat64Array, o: int, reach: float) -> Array:
	var g := o + F_G
	var t := int(P[o + F_T])
	var R := maxf(reach, 0.0) + 1.0
	if t == T_RING or t == T_DISC:
		var e := P[g + 2] + R
		return [P[g] - e, P[g + 1] - e, P[g] + e, P[g + 1] + e]
	if t == T_SEG:
		return [minf(P[g], P[g + 2]) - R, minf(P[g + 1], P[g + 3]) - R, maxf(P[g], P[g + 2]) + R, maxf(P[g + 1], P[g + 3]) + R]
	if t == T_BOX:
		var e := sqrt(P[g + 2] * P[g + 2] + P[g + 3] * P[g + 3]) + R
		return [P[g] - e, P[g + 1] - e, P[g] + e, P[g + 1] + e]
	if t == T_ELL:
		var e := maxf(P[g + 2], P[g + 3]) * (1.0 + R / minf(P[g + 2], P[g + 3])) + R
		return [P[g] - e, P[g + 1] - e, P[g] + e, P[g + 1] + e]
	return [minf(minf(P[g], P[g + 2]), P[g + 4]) - R, minf(minf(P[g + 1], P[g + 3]), P[g + 5]) - R,
		maxf(maxf(P[g], P[g + 2]), P[g + 4]) + R, maxf(maxf(P[g + 1], P[g + 3]), P[g + 5]) + R]


## The cell of a point in `b` (bins()).
static func cell_of(b: Dictionary, x: float, z: float) -> int:
	var nc: int = b.cells
	var cell: float = b.cell
	var c := clampi(int(floorf((x + HALF) / cell)), 0, nc - 1)
	var r := clampi(int(floorf((z + HALF) / cell)), 0, nc - 1)
	return r * nc + c


## Heights (and the raised-forms mask: > 0.75 m) of grid rows [r0, r1) of a samples² grid over the territory,
## through relief bins (bins(pl, cell, false)). Exactly height() at each grid point: the same functions in the same
## order, only the primitives that cannot reach a sample are skipped. → [PackedFloat32Array, PackedByteArray]
static func grid_rows(P: PackedFloat64Array, b: Dictionary, samples: int, r0: int, r1: int) -> Array:
	var sp := SIZE_M / (samples - 1)
	var start: PackedInt32Array = b.start
	var items: PackedInt32Array = b.items
	var nc: int = b.cells
	var cell: float = b.cell
	var hs := PackedFloat32Array()
	var ins := PackedByteArray()
	hs.resize((r1 - r0) * samples)
	ins.resize((r1 - r0) * samples)
	var k := 0
	for row in range(r0, r1):
		var z := -HALF + row * sp
		var crow := clampi(int(floorf((z + HALF) / cell)), 0, nc - 1) * nc
		for col in samples:
			var x := -HALF + col * sp
			var ci := crow + clampi(int(floorf((x + HALF) / cell)), 0, nc - 1)
			var rm := 0.0
			var rd := 0.0
			var sk := 0.0
			var mt := 0.0
			var mk := 0.0
			for j in range(start[ci], start[ci + 1]):
				var o := items[j] * STRIDE
				var d := dist(P, o, x, z)
				if d >= P[o + F_REACH]:
					continue
				var c := profile(P, o, d)
				var ch := int(P[o + F_CH])
				if ch == CH_MESA:
					if c > rm:
						rm = c
				elif ch == CH_DOME:
					if c > rd:
						rd = c
				elif ch == CH_MOUNT:
					mt += c
				elif ch == CH_MOUNT_CUT:
					if c > mk:
						mk = c
				elif c > sk:
					sk = c
			var raised := terrace(rm, TERRACE, RISER) + rd
			if mt > 0.0 or mk > 0.0:  # her trigrams' ranges, as forms_in()
				var axd := absf(x) if absf(x) < absf(z) else absf(z)
				var mask := smooth(AXIS_IN, AXIS_OUT, axd)
				if mask * mt > raised:
					raised = mask * mt
				if mask * mk > sk:
					sk = mask * mk
			var r := sqrt(x * x + z * z)
			var de := HALF - maxf(absf(x), absf(z))
			var env := smooth(PLAIN_IN_M, PLAIN_OUT_M, r) * smooth(ENV_IN, ENV_OUT, de)
			hs[k] = CORE_H * smooth(0.0, BEVEL_M, de) + env * (raised - sk)
			ins[k] = 1 if env * raised > 0.75 else 0
			k += 1
	return [hs, ins]


## The ink field's texel rows [r0, r1) of a tn² field (texel centres, as the road field), through ink bins
## (bins(pl, cell, true)): RGB per texel = organism outline distance, segment outline distance (0..INK_M → 0..255),
## and the segment unit's pin level as (L + 1) × 64 − 1 (0: no segment near).
static func ink_rows(P: PackedFloat64Array, b: Dictionary, tn: int, r0: int, r1: int) -> PackedByteArray:
	var tx := SIZE_M / tn
	var start: PackedInt32Array = b.start
	var items: PackedInt32Array = b.items
	var nc: int = b.cells
	var cell: float = b.cell
	var out := PackedByteArray()
	out.resize((r1 - r0) * tn * 3)
	var k := 0
	for row in range(r0, r1):
		var z := -HALF + (row + 0.5) * tx
		var crow := clampi(int(floorf((z + HALF) / cell)), 0, nc - 1) * nc
		for col in tn:
			var x := -HALF + (col + 0.5) * tx
			var ci := crow + clampi(int(floorf((x + HALF) / cell)), 0, nc - 1)
			var ink_o := INK_M
			var ink_s := INK_M
			var ink_l := -1
			for j in range(start[ci], start[ci + 1]):
				var o := items[j] * STRIDE
				var d := dist(P, o, x, z)
				var od := d if P[o + F_STROKE] > 0.0 else absf(d)
				if P[o + F_SRC] == SRC_ORGANISM:
					if od < ink_o:
						ink_o = od
				elif od < ink_s:
					ink_s = od
					ink_l = int(P[o + F_LVL])
			out[k] = int(roundf(clampf(ink_o / INK_M, 0.0, 1.0) * 255.0))
			out[k + 1] = int(roundf(clampf(ink_s / INK_M, 0.0, 1.0) * 255.0))
			out[k + 2] = 0 if ink_l < 0 else (ink_l + 1) * 64 - 1
			k += 3
	return out


## One line for the Inspector and the cards: the organism and the four quarters' forms with their levels.
static func describe(pl: Dictionary) -> String:
	var parts := PackedStringArray()
	for x in pl.quarters:
		var lv = x.levels
		parts.append("%s %s%s" % [String(x.side), String(x.name) if x.form != null else "—",
			(" [%s]" % "".join(PackedStringArray((lv as Array).map(func(l): return str(l))))) if x.form != null and lv != null else ""])
	return "%s %s: %s · %s" % [pl.id, pl.organism, ORGANISM_RELIEF.get(pl.k, ""), "; ".join(parts)]
