class_name SpecimenMotif
extends RefCounted
## The organism's die motif (one per package k, 0–18) as a small baked mask, for what avatars wear (the chest badge,
## the back print): the shapes the site's `lib/qfn.js` `die()` draws, read from her die descriptions (Qingdom.ORGANISMS,
## vol. I pp. 9–10). The descriptions are hers; the drawing is the site's mark (`svg({motif: true})`), ported shape for
## shape here, with the strokes made bolder so they read on cloth (ours).
##
## The atlas: COLS × ROWS tiles of TILE px, tile k at (k % COLS, k / COLS), white strokes on black (L8). Each tile
## shows her drawing's window DIE_C ± HALF (units of her 200-unit drawing). Baked once by `tools/bake_motifs.gd` into
## ATLAS_PATH (imported with mipmaps); `atlas()` loads it, or paints it if the file is missing.

const TILE := 128
## Her die is drawn round this point of her 200-unit drawing (lib/qfn.js die(): cx 100, cy 95).
const DIE_C := Vector2(100.0, 95.0)
const COLS := 5
const ROWS := 4
const HALF := 27.0
const ATLAS_PATH := "res://assets/textures/qfn/motif_atlas.png"
## Bolder than her 0.7–2.2 unit strokes, so a motif a few centimetres wide still reads on a shirt.
const STROKE_MUL := 1.35
const STROKE_ADD := 0.45

static var _atlas: Texture2D


## The atlas texture (shared by every avatar's materials).
static func atlas() -> Texture2D:
	if _atlas == null:
		if ResourceLoader.exists(ATLAS_PATH):
			_atlas = load(ATLAS_PATH)
		else:
			push_warning("SpecimenMotif: %s missing, painting it (run tools/bake_motifs.gd)" % ATLAS_PATH)
			var img := paint_atlas()
			img.generate_mipmaps()
			_atlas = ImageTexture.create_from_image(img)
	return _atlas


## The atlas tile of organism k (its top-left corner, 0–1 UV) and the tile's size in UV.
static func tile_uv(k: int) -> Rect2:
	var kk := clampi(k, 0, COLS * ROWS - 1)
	return Rect2(Vector2(float(kk % COLS) / COLS, float(kk / COLS) / ROWS), Vector2(1.0 / COLS, 1.0 / ROWS))


static func paint_atlas() -> Image:
	var img := Image.create(TILE * COLS, TILE * ROWS, false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	for k in 19:
		img.blit_rect(paint(k), Rect2i(0, 0, TILE, TILE), Vector2i((k % COLS) * TILE, (k / COLS) * TILE))
	return img


## Organism k's motif as a TILE × TILE L8 mask (pure: the same pixels on every machine).
static func paint(k: int) -> Image:
	var cov := PackedFloat32Array()
	cov.resize(TILE * TILE)
	cov.fill(0.0)
	for s in shapes(k):
		_raster(cov, s)
	var data := PackedByteArray()
	data.resize(TILE * TILE)
	for i in cov.size():
		data[i] = int(round(clampf(cov[i], 0.0, 1.0) * 255.0))
	return Image.create_from_data(TILE, TILE, false, Image.FORMAT_L8, data)


# --- her die, shape by shape (lib/qfn.js die(k, th): centre (100, 95), R = 22) -------------------------

## The shapes of organism k: {t: "circle", c, r, fill, w} | {t: "line", a, b, w} | {t: "poly", pts, closed, w, fill}.
static func shapes(k: int) -> Array:
	var cx := 100.0
	var cy := 95.0
	var c := Vector2(cx, cy)
	var o: Array = []
	var R := 22.0
	match k:
		1:  # Velella: concentric float, four radial siphons, central drain
			for r: float in [8.0, 15.0, 22.0]:
				o.append(_circ(c, r))
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				o.append(_line(c + _dir(a) * 4.0, c + _dir(a) * R, 1.4))
			o.append(_circ(c, 3.0, true))
		2:  # Cranchiid: four lobes round a statocyst pocket
			for i in 4:
				o.append(_circ(c + _dir(i * PI / 2.0) * 11.0, 8.0))
			o.append(_circ(c, 4.0, true))
		3:  # Peridinium: armoured theca, transverse cingulum, longitudinal sulcus
			o.append(_lens(c, 20.0, 34.0, 1.2))
			o.append(_line(Vector2(cx - 20, cy), Vector2(cx + 20, cy), 2.2))
			o.append(_line(c, Vector2(cx, cy + 16), 1.6))
		4:  # Coscinodiscus: centric frustule, radial areolae, four raphe slits
			o.append(_circ(c, R))
			for r: float in [6.0, 12.0, 18.0]:
				var n: float = r * 1.4
				var i := 0
				while i < n:
					var a: float = i / n * TAU
					o.append(_circ(c + _dir(a) * r, 0.9, true))
					i += 1
			for i in 4:
				var a := i * PI / 2.0
				o.append(_line(c + _dir(a) * 3.0, c + _dir(a) * 20.0, 0.8))
		5:  # Bathysiphon: four stepped chambers
			for i in 4:
				var h := 20.0 - i * 4.5
				o.append(_poly(_rect_pts(c, Vector2(h, h), deg_to_rad(i * 11.0)), true, 1.0))
			o.append(_circ(c, 2.5, true))
		6:  # Euplectella: hexactine lattice cage with four helical struts
			for i in range(-2, 3):
				o.append(_line(Vector2(cx + i * 8, cy - 20), Vector2(cx + i * 8, cy + 20), 0.7))
				o.append(_line(Vector2(cx - 20, cy + i * 8), Vector2(cx + 20, cy + i * 8), 0.7))
			o.append(_line(Vector2(cx - 20, cy - 20), Vector2(cx + 20, cy + 20), 1.3))
			o.append(_line(Vector2(cx + 20, cy - 20), Vector2(cx - 20, cy + 20), 1.3))
		7:  # Chironex: tetraradial bell, four rhopalial niches, gastric sink
			o.append(_poly(_rrect_pts(c, Vector2(19, 19), 12.0), true, 1.3))
			for p in [Vector2(-14, -14), Vector2(14, -14), Vector2(14, 14), Vector2(-14, 14)]:
				o.append(_circ(c + p, 3.2))
				o.append(_circ(c + p, 1.1, true))
			o.append(_circ(c, 5.0))
		8:  # Aulacantha: central capsule with radial hollow needles
			o.append(_circ(c, 7.0))
			for i in 16:
				var a := i * PI / 8.0
				o.append(_line(c + _dir(a) * 8.0, c + _dir(a) * (17.0 if i % 2 else 23.0), 0.9))
		9:  # Gonium: a planar 16-cell coenobium
			for i in 16:
				o.append(_circ(Vector2(cx - 15 + (i % 4) * 10, cy - 15 + (i / 4) * 10), 3.6))
		10:  # Ciona: two siphons over a mantle, four ampullary bulbs
			var pts := PackedVector2Array([Vector2(cx - 14, cy + 18), Vector2(cx - 14, cy - 6)])
			pts.append_array(_quad(Vector2(cx - 14, cy - 6), Vector2(cx, cy - 26), Vector2(cx + 14, cy - 6)))
			pts.append(Vector2(cx + 14, cy + 18))
			o.append(_poly(pts, true, 1.2))
			o.append(_line(Vector2(cx - 6, cy - 14), Vector2(cx - 9, cy - 24), 2.0))
			o.append(_line(Vector2(cx + 6, cy - 14), Vector2(cx + 9, cy - 24), 2.0))
			for p in [Vector2(-19, 6), Vector2(19, 6), Vector2(-19, 16), Vector2(19, 16)]:
				o.append(_circ(c + p, 2.6))
		11:  # Strongylocentrotus: test plate, four paired pore rows
			o.append(_circ(c, R))
			for i in 4:
				var a := i * PI / 2.0
				var perp := Vector2(-sin(a), cos(a)) * 2.2
				for j in range(1, 5):
					var at := c + _dir(a) * (4.0 + j * 4.0)
					o.append(_circ(at + perp, 1.0, true))
					o.append(_circ(at - perp, 1.0, true))
		12:  # Bugula: zooid box, frontal membrane, four corner snap-valves
			o.append(_poly(_rect_pts(c, Vector2(17, 17), 0.0), true, 1.2))
			o.append(_poly(_ellipse_pts(c, 10.0, 13.0), true, 0.9))
			for p in [[-17, -17, 1, 1], [17, -17, -1, 1], [17, 17, -1, -1], [-17, 17, 1, -1]]:
				var a := c + Vector2(p[0], p[1])
				var tri := PackedVector2Array([a, a + Vector2(p[2] * 7, 0), a + Vector2(0, p[3] * 7)])
				o.append(_poly(tri, true, 0.8, 0.35))
		13:  # Dunkleosteus: armour plates, four lateral-line grooves, nuchal pivot
			o.append(_poly(PackedVector2Array([Vector2(cx - 20, cy - 10), Vector2(cx, cy - 21), Vector2(cx + 20, cy - 10),
				Vector2(cx + 16, cy + 18), Vector2(cx - 16, cy + 18)]), true, 1.3))
			for i in 4:
				o.append(_poly(_quad(Vector2(cx - 14, cy - 6 + i * 6), Vector2(cx, cy - 12 + i * 6), Vector2(cx + 14, cy - 6 + i * 6)), false, 0.8))
			o.append(_circ(Vector2(cx, cy - 13), 2.4, true))
		14:  # Lithothamnion: domed conceptacle, four pore canals
			o.append(_poly(_quad(Vector2(cx - 22, cy + 14), Vector2(cx, cy - 30), Vector2(cx + 22, cy + 14)), true, 1.3))
			for i in 4:
				var px := cx - 12 + i * 8
				var dy := absf(i - 1.5) * 4.0
				o.append(_line(Vector2(px, cy - 4 + dy), Vector2(px, cy + 12), 1.0))
				o.append(_circ(Vector2(px, cy - 6 + dy), 1.4, true))
		15:  # Myxobolus: lenticular spore, four polar capsules with coiled filaments
			o.append(_lens(c, 22.0, 26.0, 1.3))
			for p in [Vector2(-9, -5), Vector2(9, -5), Vector2(-9, 5), Vector2(9, 5)]:
				o.append(_circ(c + p, 4.0))
				o.append(_circ(c + p, 2.0))
		16:  # Syringammina: four anastomosing conduits
			for i in 4:
				var a := i * PI / 2.0
				o.append(_poly(_quad(c + _dir(a) * 22.0, c + _dir(a + 1.0) * 8.0, c + _dir(a + PI) * 22.0), false, 1.4))
			o.append(_circ(c, 3.0, true))
		17:  # Nanomia: nectophore bell, four radial canals, velar nozzle
			var pts := _quad(Vector2(cx - 20, cy + 12), Vector2(cx - 20, cy - 22), Vector2(cx, cy - 22))
			pts.append_array(_quad(Vector2(cx, cy - 22), Vector2(cx + 20, cy - 22), Vector2(cx + 20, cy + 12)))
			o.append(_poly(pts, true, 1.3))
			for i in 4:
				o.append(_line(Vector2(cx - 12 + i * 8, cy - 16 + absf(i - 1.5) * 2.0), Vector2(cx - 6 + i * 4, cy + 10), 0.9))
			o.append(_circ(Vector2(cx, cy + 15), 3.5))
		18:  # Mnemiopsis: apical dome, statolith on four balancer tufts, eight comb rows
			o.append(_circ(c, 19.0))
			o.append(_circ(Vector2(cx, cy - 2), 3.0, true))
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				o.append(_line(Vector2(cx, cy - 2), Vector2(cx, cy - 2) + _dir(a) * 7.0, 1.0))
			for i in 8:  # her comb rows: arcs of r 13 over ±0.2 rad, dashed 1 on 1.2 off
				var a := i * PI / 4.0
				var arc := 13.0 * 0.4
				var s := 0.0
				while s < arc:
					var a0 := a - 0.2 + s / 13.0
					var a1 := a - 0.2 + minf(s + 1.0, arc) / 13.0
					o.append(_line(c + _dir(a0) * 13.0, c + _dir(a1) * 13.0, 2.2))
					s += 2.2
		_:  # ORIGO: the bare slug
			o.append(_circ(c, 12.0))
			o.append(_circ(c, 2.5, true))
	return o


static func _dir(a: float) -> Vector2:
	return Vector2(cos(a), sin(a))


static func _circ(c: Vector2, r: float, fill: bool = false, w: float = 1.0) -> Dictionary:
	return {"t": "circle", "c": c, "r": r, "fill": fill, "w": w}


static func _line(a: Vector2, b: Vector2, w: float = 1.0) -> Dictionary:
	return {"t": "line", "a": a, "b": b, "w": w}


static func _poly(pts: PackedVector2Array, closed: bool, w: float, fill: float = 0.0) -> Dictionary:
	return {"t": "poly", "pts": pts, "closed": closed, "w": w, "fill": fill}


## A quadratic Bézier from a over control q to b, flattened (a included).
static func _quad(a: Vector2, q: Vector2, b: Vector2, n: int = 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(q, t).lerp(q.lerp(b, t), t))
	return out


## Her lens (M c−w Q c−h c+w Q c+h c−w Z).
static func _lens(c: Vector2, w: float, h: float, sw: float) -> Dictionary:
	var pts := _quad(c + Vector2(-w, 0), c + Vector2(0, -h), c + Vector2(w, 0))
	pts.append_array(_quad(c + Vector2(w, 0), c + Vector2(0, h), c + Vector2(-w, 0)))
	return _poly(pts, true, sw)


static func _rect_pts(c: Vector2, h: Vector2, rot: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		out.append(c + (p as Vector2).rotated(rot))
	return out


static func _rrect_pts(c: Vector2, h: Vector2, rx: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners := [[Vector2(h.x - rx, -h.y + rx), -PI / 2.0], [Vector2(h.x - rx, h.y - rx), 0.0],
		[Vector2(-h.x + rx, h.y - rx), PI / 2.0], [Vector2(-h.x + rx, -h.y + rx), PI]]
	for k in corners:
		for j in 7:
			out.append(c + (k[0] as Vector2) + _dir(float(k[1]) + j / 6.0 * PI / 2.0) * rx)
	return out


static func _ellipse_pts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 48:
		var a := i / 48.0 * TAU
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


# --- raster ------------------------------------------------------------------------------------------

static func _px_per_unit() -> float:
	return TILE / (2.0 * HALF)


static func _to_px(p: Vector2) -> Vector2:
	return (p - (DIE_C - Vector2(HALF, HALF))) * _px_per_unit()


static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _raster(cov: PackedFloat32Array, s: Dictionary) -> void:
	var k := _px_per_unit()
	var hw := (float(s.w) * STROKE_MUL + STROKE_ADD) * k * 0.5  # half the stroke, in px
	var lo: Vector2
	var hi: Vector2
	match String(s.t):
		"circle":
			var c := _to_px(s.c)
			var r: float = float(s.r) * k
			if s.fill:
				r += STROKE_ADD * k * 0.5  # a dot grows as the strokes do
			lo = c - Vector2.ONE * (r + hw + 1.0)
			hi = c + Vector2.ONE * (r + hw + 1.0)
			for y in range(maxi(0, int(lo.y)), mini(TILE, int(hi.y) + 1)):
				for x in range(maxi(0, int(lo.x)), mini(TILE, int(hi.x) + 1)):
					var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
					var v := clampf(r + 0.5 - d, 0.0, 1.0) if s.fill else clampf(hw + 0.5 - absf(d - r), 0.0, 1.0)
					var i := y * TILE + x
					cov[i] = maxf(cov[i], v)
		"line":
			var a := _to_px(s.a)
			var b := _to_px(s.b)
			lo = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * (hw + 1.0)
			hi = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * (hw + 1.0)
			for y in range(maxi(0, int(lo.y)), mini(TILE, int(hi.y) + 1)):
				for x in range(maxi(0, int(lo.x)), mini(TILE, int(hi.x) + 1)):
					var v := clampf(hw + 0.5 - _seg_d(Vector2(x + 0.5, y + 0.5), a, b), 0.0, 1.0)
					var i := y * TILE + x
					cov[i] = maxf(cov[i], v)
		"poly":
			var pts := PackedVector2Array()
			for p in (s.pts as PackedVector2Array):
				pts.append(_to_px(p))
			lo = pts[0]
			hi = pts[0]
			for p in pts:
				lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
				hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
			lo -= Vector2.ONE * (hw + 1.0)
			hi += Vector2.ONE * (hw + 1.0)
			var n := pts.size()
			var segs := n if s.closed else n - 1
			var fill: float = float(s.get("fill", 0.0))
			for y in range(maxi(0, int(lo.y)), mini(TILE, int(hi.y) + 1)):
				for x in range(maxi(0, int(lo.x)), mini(TILE, int(hi.x) + 1)):
					var p := Vector2(x + 0.5, y + 0.5)
					var d := INF
					for j in segs:
						d = minf(d, _seg_d(p, pts[j], pts[(j + 1) % n]))
					var v := clampf(hw + 0.5 - d, 0.0, 1.0)
					if fill > 0.0 and Geometry2D.is_point_in_polygon(p, pts):
						v = maxf(v, fill)
					var i := y * TILE + x
					cov[i] = maxf(cov[i], v)
