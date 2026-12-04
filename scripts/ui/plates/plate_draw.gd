class_name PlateDraw
extends RefCounted
## Phase 11 (plates): her specimen plate as a display list. A faithful port of the site's lib/qfn.js `svg()` and
## `die()` (entropy-ai-pulse), op for op, in her 200 × 200 viewBox units; `SpecimenPlate` replays the list with
## Godot draw calls, `PlateTextures` renders it for 3-D. Pure: the same package and options always give the same list.
##
## Hers (lib/qfn.js draws after her body proof, her HASP proof and the Basel 1578 atlas plates): the rounded QFN-16
## body with the woodcut grain, bevel and rim; sixteen equal square pads straddling the edge in her four bank colours
## and her pin order (north 1–4 left→right, east 5–8 top→bottom, south 9–12 right→left, west 13–16 bottom→top); the
## gold bond wires bent by her Rule 10 FET Verlet discharge; the diagonal tie-bars; the pin-1 dot; the exposed slug
## PACKAGE YU (Pin 0, 유, 2,150 mg) on the die paddle; her foil sweeps and RED FOIL rim; her colours in both themes
## (neon = her night book, ink = the lithographic body proof); the 18 organisms and the dies she describes (vol. I
## pp. 9–10; `Qingdom.ORGANISMS`); her labels.
## The site's (lib/qfn.js says so) and kept here: which number feeds which bank, each pad's level from its number's two
## low bits lighting it (fill 0.22 + 0.26·level; an outline where a bank has no number; the north bank dashed while
## QING.GWAT() is false), the wire's swing, the laminate rule built from her parts, and the die motifs (`die()`: the
## site's drawings of the dies she describes).
##
## Ours, and said so (OURS): the four kingdom sigils on the banks (Qingdom: which kingdom sits on which bank is
## ours); the die motif on the paddle in place of the slug's text when that text would fall under
## DeepFieldTheme.FS_MIN (`motif` "auto"); the 유 drawn as strokes (no Hangul face ships with the game); the page
## under a 3-D plate (`ground`); the die banner (`banner_ops`). Text is never shrunk under FS_MIN: it is left out.

const OURS := "the kingdom sigils on the banks, the die motif standing in for unreadable slug text, and the banner are ours"
const S := 200.0
const B0 := 34.0
const B1 := 166.0
const RX := 9.0
const PS := 12.0
const OUT := 4.4
const P0 := 68.0
const P1 := 132.0
const RICH_PX := 110.0  ## her svg: rich = size ≥ 110
const LABEL_PX := 220.0  ## her svg: labels only from size 220

## Her two themes (lib/qfn.js THEMES), colour for colour.
const THEMES := {
	"neon": {"body0": Color("#2e1065"), "body1": Color("#0e0520"), "edge": Color("#0adbfa"), "bevel": Color("#ffffff"),
		"bevelA": 0.10, "grain": Color("#bb97d8"), "grainA": 0.16, "pinDim": Color("#73668f"), "ink": Color("#242438"),
		"dim": Color("#bb97d8"), "gold": Color("#edc44c"), "pin1": Color("#f2c733"), "foil": Color("#db2e5c"),
		"foilText": Color("#db2e5c"), "paddleEdge": Color("#edc44c"), "platEdge": Color("#fafcff"), "wire": Color("#edc44c"),
		"tie": Color("#c28f29"), "halo": true, "shadow": Color("#000000"), "shadowA": 0.45, "die": Color("#242438"),
		"padBase": null, "paper": false},
	"ink": {"body0": Color("#e6f0fc"), "body1": Color("#e0f2fc"), "edge": Color("#295794"), "bevel": Color("#ffffff"),
		"bevelA": 0.6, "grain": Color("#736659"), "grainA": 0.2, "pinDim": Color("#73668f"), "ink": Color("#1a2438"),
		"dim": Color("#3d4c75"), "gold": Color("#6b1f1f"), "pin1": Color("#d9a829"), "foil": Color("#c72438"),
		"foilText": Color("#c72438"), "paddleEdge": Color("#a66b1a"), "platEdge": Color("#7a8aad"), "wire": Color("#a66b1a"),
		"tie": Color("#a66b1a"), "halo": false, "shadow": Color("#1a2438"), "shadowA": 0.16, "die": Color("#1a2438"),
		"padBase": Color("#e0f5eb"), "paper": true},
}
## Her foil sweeps for the die (lib/qfn.js): on paper the gold and copper open on her body proof's paddle cream.
const FOIL_GOLD_PAPER := [Color("#fae8b8"), Color("#fcf2a6"), Color("#f7de7a"), Color("#c9962b")]
const FOIL_COPPER_PAPER := [Color("#fce0d1"), Color("#f0b868"), Color("#f09c8b"), Color("#fce0d1")]
const COPPER_EDGE := Color("#f09c8b")
const PLAT_HALO := Color("#bde6fc")
## Her RED FOIL holo (the rim of a foil package and its own bank's pads) and the prismatic sheen over platinum.
const RUBY_SWEEP := [[0.0, Color("#db2e5c")], [0.18, Color("#fcd6f0")], [0.34, Color("#fff5c2")], [0.5, Color("#ccfceb")],
	[0.66, Color("#d1edff")], [0.82, Color("#edd9ff")], [1.0, Color("#db2e5c")]]
const HOLO := [[0.0, Color("#dbf5ff", 0.9)], [0.5, Color("#ffffff", 0.0)], [1.0, Color("#fce3fa", 0.9)]]
const SIDES := ["north", "east", "south", "west"]


## Her theme by name (neon when unknown).
static func theme(name: String) -> Dictionary:
	return THEMES.get(name, THEMES.neon)


## The package to draw from a Qingdom result ({d, quarters}), a QfnPackage result or a QfnReactor result ({banks}).
## → {d, quarters} ({} for anything else).
static func normalize(k) -> Dictionary:
	if not (k is Dictionary) or (k as Dictionary).is_empty():
		return {}
	if k.has("d") and k.d is Dictionary and k.d.has("banks"):
		return {"d": k.d, "quarters": k.get("quarters", []), "pair": k.get("pair")}
	if k.has("banks"):
		return {"d": k, "quarters": k.get("quarters", [])}
	return {}


## Text in units at `px` reads at ≥ FS_MIN on screen (or in the texture).
static func readable(fs_units: float, px: float, floor_px: float = DeepFieldTheme.FS_MIN) -> bool:
	return fs_units * px / S >= floor_px


## A bank's sixteen-pad geometry in her svg(): the pad box and the wire's two ends (pad side, die side).
## i = 0…3 along the bank in her pin order. → {rect, w: Vector2, b: Vector2, t: float}
static func pad_geometry(side: String, i: int) -> Dictionary:
	var t := 100.0 + 25.3 * (i - 1.5)
	var s := 100.0 + 12.0 * (i - 1.5)
	var x := 0.0
	var y := 0.0
	var wv := Vector2.ZERO
	var bv := Vector2.ZERO
	match side:
		"north":
			x = t - PS / 2.0
			y = B0 - OUT
			wv = Vector2(t, y + PS)
			bv = Vector2(s, P0 + 3.0)
		"east":
			x = B1 + OUT - PS
			y = t - PS / 2.0
			wv = Vector2(x, t)
			bv = Vector2(P1 - 3.0, s)
		"south":
			x = (S - t) - PS / 2.0
			y = B1 + OUT - PS
			wv = Vector2(S - t, y)
			bv = Vector2(S - s, P1 - 3.0)
		_:
			x = B0 - OUT
			y = (S - t) - PS / 2.0
			wv = Vector2(x + PS, S - t)
			bv = Vector2(P0 + 3.0, S - s)
	return {"rect": Rect2(x, y, PS, PS), "w": wv, "b": bv, "t": t}


## Her Rule 10 FET Verlet discharge (the HASP/GASP IV proof, H10), as lib/qfn.js `wire()`:
##   vel += (−1.6·pos − 0.35·vel)·dt;  pos += vel·dt;  offset = nx·pos·sin(π·u)
static func wire(a: Vector2, b: Vector2, nx: float) -> PackedVector2Array:
	var n := 14
	var dt := 0.45
	var pos := 1.0
	var vel := 0.0
	var d := b - a
	var len := d.length()
	if len == 0.0:
		len = 1.0
	var perp := Vector2(-d.y / len, d.x / len)
	var out := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		var off := nx * pos * sin(PI * u)
		out.append(a + d * u + perp * off)
		vel += (-1.6 * pos - 0.35 * vel) * dt
		pos += vel * dt
	return out


## A rounded rectangle's outline (clockwise from the top edge), `seg` points per corner.
static func rrect(r: Rect2, rx: float, seg: int = 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	rx = minf(rx, minf(r.size.x, r.size.y) * 0.5)
	if rx <= 0.0:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var cs := [Vector2(r.end.x - rx, r.position.y + rx), Vector2(r.end.x - rx, r.end.y - rx),
		Vector2(r.position.x + rx, r.end.y - rx), Vector2(r.position.x + rx, r.position.y + rx)]
	var a0 := [-PI / 2.0, 0.0, PI / 2.0, PI]
	for c in 4:
		for j in seg + 1:
			var a: float = a0[c] + (PI / 2.0) * float(j) / seg
			out.append(cs[c] + Vector2(cos(a), sin(a)) * rx)
	return out


## A quadratic Bézier from p0 (excluded) through control p1 to p2, `n` steps.
static func quad(p0: Vector2, p1: Vector2, p2: Vector2, n: int = 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(1, n + 1):
		var u := float(i) / n
		out.append(p0 * (1.0 - u) * (1.0 - u) + p1 * 2.0 * u * (1.0 - u) + p2 * u * u)
	return out


static func _stops(cols: Array) -> Array:
	var out := []
	for i in cols.size():
		out.append([float(i) / float(cols.size() - 1), cols[i]])
	return out


## A linear gradient in a box's own units (SVG objectBoundingBox): from/to in 0…1.
static func grad(stops: Array, from: Vector2, to: Vector2) -> Dictionary:
	return {"stops": stops, "from": from, "to": to}


## The colour a gradient gives at `p` inside `box`.
static func grad_at(g: Dictionary, box: Rect2, p: Vector2) -> Color:
	var uv := (p - box.position) / Vector2(maxf(box.size.x, 1e-6), maxf(box.size.y, 1e-6))
	var d: Vector2 = g.to - g.from
	var t := clampf((uv - g.from).dot(d) / maxf(d.length_squared(), 1e-9), 0.0, 1.0)
	var st: Array = g.stops
	for i in range(1, st.size()):
		if t <= float(st[i][0]):
			var a: Array = st[i - 1]
			var b: Array = st[i]
			var span := float(b[0]) - float(a[0])
			return (a[1] as Color).lerp(b[1], 0.0 if span <= 0.0 else (t - float(a[0])) / span)
	return st[st.size() - 1][1]


# --- op constructors ------------------------------------------------------------------------------

static func _poly(pts: PackedVector2Array, closed: bool, tag: String) -> Dictionary:
	return {"k": "poly", "pts": pts, "closed": closed, "tag": tag}


static func _circle(c: Vector2, r: float, tag: String) -> Dictionary:
	return {"k": "circle", "c": c, "r": r, "tag": tag}


static func _text(at: Vector2, text: String, fs: float, col: Color, tag: String, bold: bool = false, rot: float = 0.0) -> Dictionary:
	return {"k": "text", "at": at, "text": text, "fs": fs, "color": col, "bold": bold, "rot": rot, "tag": tag}


static func _line(a: Vector2, b: Vector2, col: Color, w: float, tag: String) -> Dictionary:
	var op := _poly(PackedVector2Array([a, b]), false, tag)
	op.stroke = col
	op.w = w
	op.cap = true
	return op


# --- the plate --------------------------------------------------------------------------------------

## The plate for `k` (see normalize) at `px` pixels square. opts:
##   theme "neon" | "ink"; labels (true: her labels where they fit and read); motif true | false | "auto";
##   sigils (true); floor_px (DeepFieldTheme.FS_MIN): the smallest text drawn, in pixels.
## A package that was not read ({} / null): the empty plate ("—").
static func build(k, px: float, opts: Dictionary = {}) -> Array:
	var n := normalize(k)
	var th := theme(String(opts.get("theme", "neon")))
	if n.is_empty():
		return empty_ops(th)
	var d: Dictionary = n.d
	var quarters: Array = n.quarters
	var floor_px := float(opts.get("floor_px", DeepFieldTheme.FS_MIN))
	var rich := px >= RICH_PX
	var labels: bool = opts.get("labels", true) and px >= LABEL_PX
	var pkg: Dictionary = d.get("pkg", QfnPackage.BARE)
	var kk := int(pkg.get("k", 0))
	var foil: bool = pkg.get("foil", false)
	var material := String(d.get("material", "copper"))
	var measured: bool = d.get("measured", true)
	var paper: bool = th.paper
	var o: Array = ground_ops(th) if opts.get("ground", false) else []
	var body := Rect2(B0, B0, B1 - B0, B1 - B0)
	# body: shadow, moulded body, woodcut grain, bevel, rim
	var sh := _poly(rrect(Rect2(B0 + 2.5, B0 + 3.5, B1 - B0, B1 - B0), RX), true, "shadow")
	sh.fill = Color(th.shadow, th.shadowA)
	o.append(sh)
	var bd := _poly(rrect(body, RX), true, "body")
	bd.fill_grad = grad([[0.0, th.body0], [1.0, th.body1]], Vector2.ZERO, Vector2(0.35, 1.0))
	bd.box = body
	o.append(bd)
	if rich:
		for j in 8:
			var yy := B0 + 9.0 + j * 16.5
			var pts := PackedVector2Array()
			var x := B0
			while x <= B1:
				var p := Vector2(x, yy + 1.7 * sin(x / 21.0 + j * 1.3 + kk))
				if _inside_rrect(p, body, RX):
					pts.append(p)
				x += 6.0
			var g := _poly(pts, false, "grain")
			g.stroke = Color(th.grain, th.grainA)
			g.w = 0.6
			g.hair = true
			o.append(g)
	var bev := _poly(rrect(Rect2(B0 + 2.2, B0 + 2.2, B1 - B0 - 4.4, B1 - B0 - 4.4), RX - 2.0), true, "bevel")
	bev.stroke = Color(th.bevel, th.bevelA)
	bev.w = 1.0
	bev.hair = true
	o.append(bev)
	var rim := _poly(rrect(body, RX, 8), true, "rim")
	if foil:
		rim.stroke_grad = grad(RUBY_SWEEP, Vector2.ZERO, Vector2.ONE)
		rim.box = body
		rim.stroke = RUBY_SWEEP[0][1]
		rim.w = 2.4
	else:
		rim.stroke = th.edge
		rim.w = 1.3
	o.append(rim)
	# tie-bars, paddle corner → body corner (the north-west one stops short of the pin-1 dot)
	for t in [[B0 + 12, B0 + 12, P0 + 1, P0 + 1], [B1 - 7, B0 + 7, P1 - 1, P0 + 1], [B1 - 7, B1 - 7, P1 - 1, P1 - 1], [B0 + 7, B1 - 7, P0 + 1, P1 - 1]]:
		o.append(_line(Vector2(t[0], t[1]), Vector2(t[2], t[3]), Color(th.tie, 0.5), 2.0 if rich else 2.6, "tie"))
	var dot := _circle(Vector2(B0 + 7.5, B0 + 7.5), 2.4, "pin1")
	dot.fill = th.pin1
	o.append(dot)
	# pads and their wires
	var wires: Array = []
	var gwat: bool = d.get("gwat", false)
	var bank_cols: Dictionary = QfnPackage.BANK_INK if paper else QfnPackage.BANK_NEON
	for b in d.banks:
		var side: String = b.side
		var col: Color = bank_cols[side]
		var hollow: bool = side == "north" and not gwat
		var mine: bool = foil and String(pkg.get("side", "")) == side
		var levels = b.get("levels")
		for i in 4:
			var lvl = levels[i] if levels != null else null
			var pg := pad_geometry(side, i)
			var r: Rect2 = pg.rect
			var meta := {"side": side, "i": i, "pin": int(b.pins[i]), "level": lvl}
			if lvl == null:
				var ol := _poly(rrect(r.grow(-0.6), 1.5, 2), true, "pad_outline")
				ol.stroke = th.pinDim
				ol.w = 0.9
				ol.merge(meta)
				o.append(ol)
				continue
			if hollow:
				var hl := _poly(rrect(r.grow(-0.6), 1.5, 2), true, "pad_hollow")
				hl.stroke = Color(col, 0.75)
				hl.w = 0.9
				hl.dash = Vector2(2.0, 1.5)
				hl.merge(meta)
				o.append(hl)
				if rich:
					var hw := _poly(wire(pg.w, pg.b, 0.0), false, "wire_hollow")
					hw.stroke = Color(th.wire, 0.45)
					hw.w = 0.7
					hw.dash = Vector2(1.6, 1.4)
					hw.merge(meta)
					wires.append(hw)
				continue
			if th.padBase != null:
				var pb := _poly(rrect(r, 1.5, 2), true, "pad_base")
				pb.fill = th.padBase
				o.append(pb)
			var pad := _poly(rrect(r, 1.5, 2), true, "pad")
			pad.fill = Color(col, 0.22 + 0.26 * int(lvl))
			if mine:
				pad.stroke_grad = grad(RUBY_SWEEP, Vector2.ZERO, Vector2.ONE)
				pad.box = r
				pad.stroke = RUBY_SWEEP[0][1]
				pad.w = 1.6
			else:
				pad.stroke = col
				pad.w = 0.9
			pad.merge(meta)
			pad.foil = mine
			o.append(pad)
			if rich:
				var hi := _poly(rrect(Rect2(r.position.x + 1.8, r.position.y + 1.6, PS - 3.6, 2.0), 1.0, 2), true, "pad_shine")
				hi.fill = Color(1, 1, 1, 0.12 + 0.08 * int(lvl))
				o.append(hi)
				var wl := _poly(wire(pg.w, pg.b, (0.9 + 0.6 * int(lvl)) * (-1.0 if i % 2 else 1.0)), false, "wire")
				wl.stroke = th.wire
				wl.w = 0.75
				wl.merge(meta)
				wires.append(wl)
				var e1 := _circle(pg.b, 1.25, "wire_end")
				e1.fill = th.wire
				wires.append(e1)
				var e2 := _circle(pg.w, 0.8, "wire_end")
				e2.fill = th.wire
				wires.append(e2)
	# the exposed die paddle, Pin 0: gold or copper-rose for stock, platinum for foil, a seal ring etched inside
	var paddle := Rect2(P0, P0, P1 - P0, P1 - P0)
	if not measured:
		var pe := _poly(rrect(paddle, 4.0), true, "paddle_unread")
		pe.stroke = Color(th.pinDim, 0.8)
		pe.w = 0.9
		pe.dash = Vector2(2.0, 1.5)
		o.append(pe)
		o.append_array(wires)
		o.append(_line(Vector2(92, 100), Vector2(108, 100), th.pinDim, 2.4, "unread"))
		o.append_array(_sigils(quarters, th))
		o.append_array(_labels(d, th, px, floor_px, labels, foil))
		return o
	if th.halo:
		var ha := _poly(rrect(Rect2(P0 - 3, P0 - 3, P1 - P0 + 6, P1 - P0 + 6), 7.0), true, "halo")
		ha.fill = Color(PLAT_HALO if foil else (COPPER_EDGE if material == "copper" else th.gold), 0.16)
		o.append(ha)
	var sweep: Array
	if foil:
		sweep = QfnPackage.FOIL.platinum
	elif material == "copper":
		sweep = FOIL_COPPER_PAPER if paper else QfnPackage.FOIL.copper
	else:
		sweep = FOIL_GOLD_PAPER if paper else QfnPackage.FOIL.gold
	var pd := _poly(rrect(paddle, 4.0), true, "paddle")
	pd.fill_grad = grad(_stops(sweep), Vector2.ZERO, Vector2.ONE)
	pd.box = paddle
	pd.stroke = th.platEdge if foil else (COPPER_EDGE if material == "copper" else th.paddleEdge)
	pd.w = 0.9
	pd.material = "platinum" if foil else material
	o.append(pd)
	if foil:
		var hv := _poly(rrect(paddle, 4.0), true, "holo")
		hv.fill_grad = grad(HOLO, Vector2(0, 1), Vector2(1, 0))
		hv.box = paddle
		hv.alpha = 0.55
		o.append(hv)
	if rich:
		var seal := _poly(rrect(Rect2(P0 + 4.5, P0 + 4.5, P1 - P0 - 9, P1 - P0 - 9), 2.0), true, "seal")
		seal.stroke = Color(th.ink, 0.28)
		seal.w = 0.6
		seal.hair = true
		o.append(seal)
	o.append_array(wires)
	# The slug: her 유 and its text, or (ours) the die motif where that text would not read.
	var nm := String(pkg.get("name", "ORIGO")) if kk else "ORIGO"
	var nfs := minf(6.4, 6.4 * 15.0 / maxf(15.0, nm.length()))
	var mopt = opts.get("motif", "auto")
	var use_motif := not (rich and readable(nfs, px, floor_px))
	if mopt is bool:
		use_motif = mopt
	if use_motif:
		o.append_array(die(kk, th.die, Vector2(100, 100), 1.12))
	else:
		o.append_array(yu(Vector2(100, 95 if rich else 111), 17.0 if rich else 32.0, th.ink))
		if rich:
			if readable(4.8, px, floor_px):
				o.append(_text(Vector2(100, 106), "PACKAGE YU · PIN 0", 4.8, Color(th.ink, 0.8), "slug_text"))
				o.append(_text(Vector2(100, 113.5), "2,150 mg", 4.8, Color(th.ink, 0.8), "slug_text"))
			if readable(nfs, px, floor_px):
				o.append(_text(Vector2(100, 124.5), nm, nfs, th.foilText if foil else th.ink, "slug_name", true))
	o.append_array(_sigils(quarters, th))
	o.append_array(_labels(d, th, px, floor_px, labels, foil))
	return o


## Her labels (pin numbers, the four bank lines, the title) where the plate is labelled (≥ 220 px) and the text
## reads at the floor; our one line for the sigils.
static func _labels(d: Dictionary, th: Dictionary, px: float, floor_px: float, labels: bool, foil: bool) -> Array:
	var o: Array = []
	if not labels:
		return o
	var paper: bool = th.paper
	var bank_cols: Dictionary = QfnPackage.BANK_INK if paper else QfnPackage.BANK_NEON
	if readable(6.2, px, floor_px):
		for b in d.banks:
			for i in 4:
				var t := 100.0 + 25.3 * (i - 1.5)
				var at := Vector2.ZERO
				match String(b.side):
					"north": at = Vector2(t, B0 - OUT - 3.0)
					"east": at = Vector2(B1 + OUT + 5.5, t + 2.3)
					"south": at = Vector2(S - t, B1 + OUT + 8.0)
					_: at = Vector2(B0 - OUT - 5.5, S - t + 2.3)
				var pn := _text(at, str(int(b.pins[i])), 6.2, bank_cols[b.side], "pin_number")
				pn.side = String(b.side)
				o.append(pn)
		o.append(_text(Vector2(100, B0 - 15.5), "NORTH · GWAT · ACTIO & VIS MOTRIX", 6.2, Color(bank_cols.north, 0.85), "bank_label"))
		o.append(_text(Vector2(100, B1 + 22.0), "SOUTH · QING · PONDUS & RESISTENTIA", 6.2, Color(bank_cols.south, 0.85), "bank_label"))
		o.append(_text(Vector2(B1 + 18.5, 100), "EAST · YUE · SPATIUM & MASSA", 6.2, Color(bank_cols.east, 0.85), "bank_label", false, PI / 2.0))
		o.append(_text(Vector2(B0 - 18.5, 100), "WEST · LAU · CELERITAS & QUANTITAS", 6.2, Color(bank_cols.west, 0.85), "bank_label", false, -PI / 2.0))
	if readable(8.5, px, floor_px):
		var pkg: Dictionary = d.get("pkg", QfnPackage.BARE)
		var title := "ORIGO · the bare die"
		if int(pkg.get("k", 0)):
			title = "%s · %s%s" % [d.get("id", ""), pkg.name, (" · p=%d" % int(pkg.p)) if pkg.get("p") != null else ""]
		o.append(_text(Vector2(100, 9.5), title, 8.5, th.foil if foil else th.gold, "title", true))
	if readable(4.8, px, floor_px):
		o.append(_text(Vector2(100, 197.5), "THE KINGDOM SIGILS ON THE BANKS ARE OURS", 4.8, Color(th.dim, 0.85), "sigil_note"))
	return o


## The page under a plate that is shown on its own (3-D): her night ground, or her paper (folio 193's first
## EDO-22 step, the paper end of her paper-to-copper ramp).
static func ground_ops(th: Dictionary) -> Array:
	var g := _poly(PackedVector2Array([Vector2.ZERO, Vector2(S, 0), Vector2(S, S), Vector2(0, S)]), true, "ground")
	g.fill = QfnPackage.EDO22[0].lightened(0.55) if th.paper else QfnPackage.BODY[1].darkened(0.35)
	return [g]


## The empty plate: the body's outline and a dash where the die would be. Nothing is drawn from a number not read.
static func empty_ops(th: Dictionary) -> Array:
	var o: Array = []
	var bd := _poly(rrect(Rect2(B0, B0, B1 - B0, B1 - B0), RX), true, "empty")
	bd.stroke = Color(th.pinDim, 0.8)
	bd.w = 1.3
	bd.dash = Vector2(3.0, 2.5)
	o.append(bd)
	o.append(_line(Vector2(90, 100), Vector2(110, 100), th.pinDim, 3.0, "unread"))
	return o


static func _inside_rrect(p: Vector2, r: Rect2, rx: float) -> bool:
	if not r.has_point(p) and not (p.x == r.end.x or p.y == r.end.y):
		return false
	var cx := clampf(p.x, r.position.x + rx, r.end.x - rx)
	var cy := clampf(p.y, r.position.y + rx, r.end.y - rx)
	return Vector2(cx, cy).distance_to(p) <= rx + 0.01


## 유, the slug's mark (PACKAGE YU, Pin 0), drawn as strokes in a bold weight: ㅇ over ㅠ. `base` is the text's
## baseline centre and `fs` its font size, as in her svg; the strokes are ours (no Hangul face ships).
static func yu(base: Vector2, fs: float, col: Color) -> Array:
	var w := fs * 0.085
	var o: Array = []
	var ring := _circle(base + Vector2(0, -0.62 * fs), 0.2 * fs, "yu")
	ring.stroke = col
	ring.w = w
	ring.bold = true
	o.append(ring)
	var bar := _line(base + Vector2(-0.4 * fs, -0.33 * fs), base + Vector2(0.4 * fs, -0.33 * fs), col, w, "yu")
	bar.bold = true
	o.append(bar)
	for x in [-0.17, 0.17]:
		var leg := _line(base + Vector2(x * fs, -0.33 * fs), base + Vector2(x * fs, 0.02 * fs), col, w, "yu")
		leg.bold = true
		o.append(leg)
	return o


# --- the four kingdom sigils (ours) ----------------------------------------------------------------

## Where a bank's sigil sits: the middle of its edge, in the gap between its pads 2 and 3.
static func sigil_at(side: String) -> Vector2:
	match side:
		"north": return Vector2(100, B0)
		"east": return Vector2(B1, 100)
		"south": return Vector2(100, B1)
	return Vector2(B0, 100)


static func _sigils(quarters: Array, th: Dictionary) -> Array:
	var o: Array = []
	var by_side := {}
	for q in quarters:
		by_side[String(q.side)] = String(q.kingdom)
	for side in SIDES:
		var kd: String = by_side.get(side, Qingdom.BANK_KINGDOM[side])
		var col: Color = Qingdom.KINGDOMS[kd].ink if th.paper else Qingdom.KINGDOMS[kd].night
		var back := _circle(sigil_at(side), 5.6, "sigil_back")
		back.fill = th.body0 if th.paper else th.body1
		back.stroke = Color(col, 0.55)
		back.w = 0.6
		o.append(back)
		for op in sigil(kd, sigil_at(side), 4.2, col):
			op.side = side
			op.kingdom = kd
			o.append(op)
	return o


## A kingdom's sigil as geometry (Qingdom.KINGDOMS: ❖ plant, ◈ machine, ▲ animal, ✦ fungal), radius r.
static func sigil(kingdom: String, c: Vector2, r: float, col: Color) -> Array:
	var o: Array = []
	match kingdom:
		"plant":  # ❖ four diamonds
			for v in [Vector2(0, -0.52), Vector2(0.52, 0), Vector2(0, 0.52), Vector2(-0.52, 0)]:
				var m: Vector2 = c + v * r
				var h := 0.4 * r
				var p := _poly(PackedVector2Array([m + Vector2(0, -h), m + Vector2(h, 0), m + Vector2(0, h), m + Vector2(-h, 0)]), true, "sigil")
				p.fill = col
				o.append(p)
		"machine":  # ◈ a diamond round a diamond
			var outer := _poly(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), true, "sigil")
			outer.stroke = col
			outer.w = 0.22 * r
			o.append(outer)
			var h2 := 0.42 * r
			var inner := _poly(PackedVector2Array([c + Vector2(0, -h2), c + Vector2(h2, 0), c + Vector2(0, h2), c + Vector2(-h2, 0)]), true, "sigil")
			inner.fill = col
			o.append(inner)
		"animal":  # ▲
			var tri := _poly(PackedVector2Array([c + Vector2(0, -r), c + Vector2(0.92 * r, 0.7 * r), c + Vector2(-0.92 * r, 0.7 * r)]), true, "sigil")
			tri.fill = col
			o.append(tri)
		_:  # ✦ a four-pointed star
			var pts := PackedVector2Array()
			for j in 8:
				var a := -PI / 2.0 + j * PI / 4.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r if j % 2 == 0 else 0.3 * r))
			var st := _poly(pts, true, "sigil")
			st.fill = col
			o.append(st)
	return o


# --- her dies -----------------------------------------------------------------------------------------

## The organic die for package k (0 = ORIGO, 1…18 her organisms), lib/qfn.js `die()` drawn about (100, 95) and
## moved to `centre` at `scale`. Every op is tagged "motif".
static func die(k: int, col: Color, centre: Vector2 = Vector2(100, 95), scale: float = 1.0) -> Array:
	var o: Array = []
	var cx := 100.0
	var cy := 95.0
	var r_ := 22.0
	match k:
		1:  # Velella: concentric float, four radial siphons, central drain
			for r: float in [8.0, 15.0, 22.0]:
				o.append(_mc(cx, cy, r, false, 1.0, col))
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				o.append(_ml(cx + 4 * cos(a), cy + 4 * sin(a), cx + r_ * cos(a), cy + r_ * sin(a), 1.4, col))
			o.append(_mc(cx, cy, 3, true, 1.0, col))
		2:  # Cranchiid: four lobes round a statocyst pocket
			for i in 4:
				var a := i * PI / 2.0
				o.append(_mc(cx + 11 * cos(a), cy + 11 * sin(a), 8, false, 1.0, col))
			o.append(_mc(cx, cy, 4, true, 1.0, col))
		3:  # Peridinium: armoured theca, transverse cingulum, longitudinal sulcus
			var p0 := Vector2(cx - 20, cy)
			var pts := PackedVector2Array([p0])
			pts.append_array(quad(p0, Vector2(cx, cy - 34), Vector2(cx + 20, cy)))
			pts.append_array(quad(Vector2(cx + 20, cy), Vector2(cx, cy + 34), p0))
			o.append(_mp(pts, true, 1.2, false, col))
			o.append(_ml(cx - 20, cy, cx + 20, cy, 2.2, col))
			o.append(_ml(cx, cy, cx, cy + 16, 1.6, col))
		4:  # Coscinodiscus: centric frustule, radial areolae, four raphe slits
			o.append(_mc(cx, cy, r_, false, 1.0, col))
			for r: float in [6.0, 12.0, 18.0]:
				var n: float = r * 1.4
				var i := 0
				while i < n:
					var a: float = i / n * TAU
					o.append(_mc(cx + r * cos(a), cy + r * sin(a), 0.9, true, 1.0, col))
					i += 1
			for i in 4:
				var a := i * PI / 2.0
				o.append(_ml(cx + 3 * cos(a), cy + 3 * sin(a), cx + 20 * cos(a), cy + 20 * sin(a), 0.8, col))
		5:  # Bathysiphon: four stepped chambers
			for i in 4:
				var h := 20.0 - i * 4.5
				var rot := deg_to_rad(i * 11.0)
				var pts := PackedVector2Array()
				for v in [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]:
					pts.append(Vector2(cx, cy) + (v as Vector2).rotated(rot))
				o.append(_mp(pts, true, 1.0, false, col))
			o.append(_mc(cx, cy, 2.5, true, 1.0, col))
		6:  # Euplectella: hexactine lattice cage with four helical struts
			for i in range(-2, 3):
				o.append(_ml(cx + i * 8, cy - 20, cx + i * 8, cy + 20, 0.7, col))
				o.append(_ml(cx - 20, cy + i * 8, cx + 20, cy + i * 8, 0.7, col))
			o.append(_ml(cx - 20, cy - 20, cx + 20, cy + 20, 1.3, col))
			o.append(_ml(cx + 20, cy - 20, cx - 20, cy + 20, 1.3, col))
		7:  # Chironex: tetraradial bell, four rhopalial niches, gastric sink
			o.append(_mp(rrect(Rect2(cx - 19, cy - 19, 38, 38), 12.0), true, 1.3, false, col))
			for p in [[-14, -14], [14, -14], [14, 14], [-14, 14]]:
				o.append(_mc(cx + p[0], cy + p[1], 3.2, false, 1.0, col))
				o.append(_mc(cx + p[0], cy + p[1], 1.1, true, 1.0, col))
			o.append(_mc(cx, cy, 5, false, 1.0, col))
		8:  # Aulacantha: central capsule with radial hollow needles
			o.append(_mc(cx, cy, 7, false, 1.0, col))
			for i in 16:
				var a := i * PI / 8.0
				var rr := 17.0 if i % 2 else 23.0
				o.append(_ml(cx + 8 * cos(a), cy + 8 * sin(a), cx + rr * cos(a), cy + rr * sin(a), 0.9, col))
		9:  # Gonium: a planar 16-cell coenobium
			for i in 16:
				o.append(_mc(cx - 15 + (i % 4) * 10, cy - 15 + floorf(i / 4.0) * 10, 3.6, false, 1.0, col))
		10:  # Ciona: two siphons over a mantle, four ampullary bulbs
			var pts := PackedVector2Array([Vector2(cx - 14, cy + 18), Vector2(cx - 14, cy - 6)])
			pts.append_array(quad(Vector2(cx - 14, cy - 6), Vector2(cx, cy - 26), Vector2(cx + 14, cy - 6)))
			pts.append(Vector2(cx + 14, cy + 18))
			o.append(_mp(pts, true, 1.2, false, col))
			o.append(_ml(cx - 6, cy - 14, cx - 9, cy - 24, 2.0, col))
			o.append(_ml(cx + 6, cy - 14, cx + 9, cy - 24, 2.0, col))
			for p in [[-19, 6], [19, 6], [-19, 16], [19, 16]]:
				o.append(_mc(cx + p[0], cy + p[1], 2.6, false, 1.0, col))
		11:  # Strongylocentrotus: test plate, four paired pore rows
			o.append(_mc(cx, cy, r_, false, 1.0, col))
			for i in 4:
				var a := i * PI / 2.0
				for j in range(1, 5):
					var rr := 4.0 + j * 4.0
					var px := -sin(a) * 2.2
					var py := cos(a) * 2.2
					o.append(_mc(cx + rr * cos(a) + px, cy + rr * sin(a) + py, 1.0, true, 1.0, col))
					o.append(_mc(cx + rr * cos(a) - px, cy + rr * sin(a) - py, 1.0, true, 1.0, col))
		12:  # Bugula: zooid box, frontal membrane, four corner snap-valves
			o.append(_mp(PackedVector2Array([Vector2(cx - 17, cy - 17), Vector2(cx + 17, cy - 17), Vector2(cx + 17, cy + 17), Vector2(cx - 17, cy + 17)]), true, 1.2, false, col))
			var el := PackedVector2Array()
			for j in 40:
				var a := j * TAU / 40.0
				el.append(Vector2(cx + 10 * cos(a), cy + 13 * sin(a)))
			o.append(_mp(el, true, 0.9, false, col))
			for p in [[-17, -17, 1, 1], [17, -17, -1, 1], [17, 17, -1, -1], [-17, 17, 1, -1]]:
				var a0 := Vector2(cx + p[0], cy + p[1])
				o.append(_mp(PackedVector2Array([a0, a0 + Vector2(p[2] * 7, 0), a0 + Vector2(0, p[3] * 7)]), true, 0.8, true, col))
		13:  # Dunkleosteus: armour plates, four lateral-line grooves, nuchal pivot
			o.append(_mp(PackedVector2Array([Vector2(cx - 20, cy - 10), Vector2(cx, cy - 21), Vector2(cx + 20, cy - 10), Vector2(cx + 16, cy + 18), Vector2(cx - 16, cy + 18)]), true, 1.3, false, col))
			for i in 4:
				var a0 := Vector2(cx - 14, cy - 6 + i * 6)
				var pts := PackedVector2Array([a0])
				pts.append_array(quad(a0, Vector2(cx, cy - 12 + i * 6), Vector2(cx + 14, cy - 6 + i * 6)))
				o.append(_mp(pts, false, 0.8, false, col))
			o.append(_mc(cx, cy - 13, 2.4, true, 1.0, col))
		14:  # Lithothamnion: domed conceptacle, four pore canals
			var a0 := Vector2(cx - 22, cy + 14)
			var pts := PackedVector2Array([a0])
			pts.append_array(quad(a0, Vector2(cx, cy - 30), Vector2(cx + 22, cy + 14)))
			o.append(_mp(pts, true, 1.3, false, col))
			for i in 4:
				var x := cx - 12 + i * 8
				o.append(_ml(x, cy - 4 + absf(i - 1.5) * 4, x, cy + 12, 1.0, col))
				o.append(_mc(x, cy - 6 + absf(i - 1.5) * 4, 1.4, true, 1.0, col))
		15:  # Myxobolus: lenticular spore, four polar capsules with coiled filaments
			var p0 := Vector2(cx - 22, cy)
			var pts := PackedVector2Array([p0])
			pts.append_array(quad(p0, Vector2(cx, cy - 26), Vector2(cx + 22, cy)))
			pts.append_array(quad(Vector2(cx + 22, cy), Vector2(cx, cy + 26), p0))
			o.append(_mp(pts, true, 1.3, false, col))
			for p in [[-9, -5], [9, -5], [-9, 5], [9, 5]]:
				o.append(_mc(cx + p[0], cy + p[1], 4, false, 1.0, col))
				o.append(_mc(cx + p[0], cy + p[1], 2, false, 1.0, col))
		16:  # Syringammina: four anastomosing conduits
			for i in 4:
				var a := i * PI / 2.0
				var a0 := Vector2(cx + 22 * cos(a), cy + 22 * sin(a))
				var pts := PackedVector2Array([a0])
				pts.append_array(quad(a0, Vector2(cx + 8 * cos(a + 1), cy + 8 * sin(a + 1)), Vector2(cx + 22 * cos(a + PI), cy + 22 * sin(a + PI))))
				o.append(_mp(pts, false, 1.4, false, col))
			o.append(_mc(cx, cy, 3, true, 1.0, col))
		17:  # Nanomia: nectophore bell, four radial canals, velar nozzle
			var a0 := Vector2(cx - 20, cy + 12)
			var pts := PackedVector2Array([a0])
			pts.append_array(quad(a0, Vector2(cx - 20, cy - 22), Vector2(cx, cy - 22)))
			pts.append_array(quad(Vector2(cx, cy - 22), Vector2(cx + 20, cy - 22), Vector2(cx + 20, cy + 12)))
			o.append(_mp(pts, true, 1.3, false, col))
			for i in 4:
				o.append(_ml(cx - 12 + i * 8, cy - 16 + absf(i - 1.5) * 2, cx - 6 + i * 4, cy + 10, 0.9, col))
			o.append(_mc(cx, cy + 15, 3.5, false, 1.0, col))
		18:  # Mnemiopsis: apical dome, statolith on four balancer tufts, eight comb rows
			o.append(_mc(cx, cy, 19, false, 1.0, col))
			o.append(_mc(cx, cy - 2, 3, true, 1.0, col))
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				o.append(_ml(cx, cy - 2, cx + 7 * cos(a), cy - 2 + 7 * sin(a), 1.0, col))
			for i in 8:
				var a := i * PI / 4.0
				var arc := PackedVector2Array()
				for j in 7:
					var aa := a - 0.2 + 0.4 * j / 6.0
					arc.append(Vector2(cx + 13 * cos(aa), cy + 13 * sin(aa)))
				var comb := _mp(arc, false, 2.2, false, col)
				comb.dash = Vector2(1.0, 1.2)
				o.append(comb)
		_:  # the bare ORIGO slug
			o.append(_mc(cx, cy, 12, false, 1.0, col))
			o.append(_mc(cx, cy, 2.5, true, 1.0, col))
	return transform_ops(o, Vector2(cx, cy), centre, scale)


static func _mc(x: float, y: float, r: float, fill: bool, w: float, col: Color) -> Dictionary:
	var c := _circle(Vector2(x, y), r, "motif")
	if fill:
		c.fill = col
	else:
		c.stroke = col
		c.w = w
	c.bold = true
	return c


static func _ml(x1: float, y1: float, x2: float, y2: float, w: float, col: Color) -> Dictionary:
	var l := _line(Vector2(x1, y1), Vector2(x2, y2), col, w, "motif")
	l.bold = true
	return l


static func _mp(pts: PackedVector2Array, closed: bool, w: float, fill: bool, col: Color) -> Dictionary:
	var p := _poly(pts, closed, "motif")
	p.stroke = col
	p.w = w
	if fill:
		p.fill = Color(col, 0.35)
	p.bold = true
	return p


## Moves ops drawn about `from` to `to`, scaled by `s` (points, radii, widths, dashes, text sizes).
static func transform_ops(ops: Array, from: Vector2, to: Vector2, s: float) -> Array:
	if from == to and s == 1.0:
		return ops
	for op in ops:
		if op.has("pts"):
			var pts := PackedVector2Array()
			for p in op.pts:
				pts.append(to + (p - from) * s)
			op.pts = pts
		if op.has("c"):
			op.c = to + (op.c - from) * s
			op.r = float(op.r) * s
		if op.has("at"):
			op.at = to + (op.at - from) * s
			op.fs = float(op.fs) * s
		if op.has("w"):
			op.w = float(op.w) * s
		if op.has("dash"):
			op.dash = op.dash * s
		if op.has("box"):
			op.box = Rect2(to + (op.box.position - from) * s, op.box.size * s)
	return ops


# --- the die banner (ours) ------------------------------------------------------------------------------

## A banner of the organism's die (ours, from her parts): her laminate paddle with the die motif large, the
## package's id and name, her description of the organism and its die (vol. I pp. 9–10), and the four quarters'
## sigils with their forms (Qingdom). On her paper (ink) or night (neon) ground. Text only where it reads.
static func banner_ops(k, px: float, opts: Dictionary = {}) -> Array:
	var n := normalize(k)
	var th := theme(String(opts.get("theme", "ink")))
	var floor_px := float(opts.get("floor_px", DeepFieldTheme.FS_MIN))
	var o: Array = ground_ops(th) if opts.get("ground", true) else []
	var card := Rect2(8, 8, 184, 184)
	var bg := _poly(rrect(card, 8.0), true, "banner_ground")
	bg.fill_grad = grad([[0.0, th.body0], [1.0, th.body1]], Vector2.ZERO, Vector2(0.35, 1.0))
	bg.box = card
	bg.stroke = th.edge
	bg.w = 1.3
	o.append(bg)
	if n.is_empty():
		o.append(_line(Vector2(88, 100), Vector2(112, 100), th.pinDim, 3.0, "unread"))
		return o
	var d: Dictionary = n.d
	var pkg: Dictionary = d.get("pkg", QfnPackage.BARE)
	var kk := int(pkg.get("k", 0))
	var foil: bool = pkg.get("foil", false)
	var material := String(d.get("material", "copper"))
	var sweep: Array
	if foil:
		sweep = QfnPackage.FOIL.platinum
	elif material == "copper":
		sweep = FOIL_COPPER_PAPER if th.paper else QfnPackage.FOIL.copper
	else:
		sweep = FOIL_GOLD_PAPER if th.paper else QfnPackage.FOIL.gold
	var paddle := Rect2(57, 30, 86, 86)
	var pd := _poly(rrect(paddle, 6.0), true, "paddle")
	pd.fill_grad = grad(_stops(sweep), Vector2.ZERO, Vector2.ONE)
	pd.box = paddle
	pd.stroke = RUBY_SWEEP[0][1] if foil else (COPPER_EDGE if material == "copper" else th.paddleEdge)
	pd.w = 2.2 if foil else 1.2
	o.append(pd)
	o.append_array(die(kk, th.die, paddle.get_center(), 1.6))
	var title := ("%s · %s" % [d.get("id", ""), String(pkg.name).to_upper()]) if kk else "ORIGO · THE BARE DIE"
	if readable(10.0, px, floor_px):
		o.append(_text(Vector2(100, 23), title, 10.0, th.foil if foil else th.gold, "banner_title", true))
	var org: Array = Qingdom.ORGANISMS[kk]
	var lines := [[String(pkg.get("what", "")).to_upper(), 6.4, th.ink, true, 9.6], [String(org[0]), 6.0, th.dim, false, 9.0]]
	for l in _wrap(String(org[1]), 44):
		lines.append([l, 5.6, th.ink, false, 8.0])
	var y := 130.0
	for l in lines:
		if readable(float(l[1]), px, floor_px):
			o.append(_text(Vector2(100, y), String(l[0]), float(l[1]), Color(l[2], 0.9), "banner_line", bool(l[3])))
		y += float(l[4])
	# the four quarters, two by two: sigil and form (ours: which kingdom on which bank, the form by its number; the
	# forms are hers)
	var fs := 5.6
	for j in SIDES.size():
		var side: String = SIDES[j]
		var q := {}
		for qq in n.quarters:
			if String(qq.side) == side:
				q = qq
		var kd: String = q.get("kingdom", Qingdom.BANK_KINGDOM[side])
		var col: Color = Qingdom.KINGDOMS[kd].ink if th.paper else Qingdom.KINGDOMS[kd].night
		var f = q.get("form")
		var fname := ("%s %s" % [f.id, String(f.name).to_upper()]) if f is Dictionary else "—"
		var cx := 56.0 if j % 2 == 0 else 144.0
		var cy := 176.0 if j < 2 else 187.0
		var half := fname.length() * 0.6 * fs * 0.5  # her mono face: 0.6 em a character
		o.append_array(sigil(kd, Vector2(cx - half - 5.5, cy - 1.9), 3.2, col))
		if readable(fs, px, floor_px):
			o.append(_text(Vector2(cx, cy), fname, fs, col, "banner_form"))
	return o


## Greedy word wrap at `n` characters.
static func _wrap(s: String, n: int) -> Array:
	var out := []
	var cur := ""
	for w in s.split(" ", false):
		if cur != "" and cur.length() + 1 + w.length() > n:
			out.append(cur)
			cur = w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		out.append(cur)
	return out
