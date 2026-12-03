class_name SpecimenMotif
extends RefCounted
## The organism's die motif (one per package k, 0–18) as a small baked mask, for what avatars wear (the chest plate,
## the back print, the jetpack's panel). The shapes are `PlateDraw.die(k)`, the game's one port of the site's
## `lib/qfn.js` `die()` (the site's drawings of the dies she describes, Qingdom.ORGANISMS, vol. I pp. 9–10), painted
## here on the CPU with the strokes made bolder so a motif a few centimetres wide still reads on cloth (ours).
##
## The atlas: COLS × ROWS tiles of TILE px, tile k at (k % COLS, k / COLS), white strokes on black (L8). Each tile
## shows her drawing's window DIE_C ± HALF (units of her 200-unit drawing). Baked once by `tools/bake_motifs.gd` into
## ATLAS_PATH (imported lossless with mipmaps); `atlas()` loads it, or paints it if the file is missing. A test checks
## the file is what `paint` paints: re-bake after a change to PlateDraw.die.

const TILE := 128
## Her die is drawn round this point of her 200-unit drawing (lib/qfn.js die(): cx 100, cy 95).
const DIE_C := Vector2(100.0, 95.0)
const COLS := 5
const ROWS := 4
const HALF := 27.0
const ATLAS_PATH := "res://assets/textures/qfn/motif_atlas.png"
## Bolder than her 0.7–2.2 unit strokes (ours).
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
	for op in PlateDraw.die(k, Color.WHITE):
		_raster(cov, op)
	var data := PackedByteArray()
	data.resize(TILE * TILE)
	for i in cov.size():
		data[i] = int(round(clampf(cov[i], 0.0, 1.0) * 255.0))
	return Image.create_from_data(TILE, TILE, false, Image.FORMAT_L8, data)


# --- raster ------------------------------------------------------------------------------------------

static func _px_per_unit() -> float:
	return TILE / (2.0 * HALF)


static func _to_px(p: Vector2) -> Vector2:
	return (p - (DIE_C - Vector2(HALF, HALF))) * _px_per_unit()


## Distance from p to segment a–b; with `butt`, INF beyond the segment's ends (a dash's square ends).
static func _seg_d(p: Vector2, a: Vector2, b: Vector2, butt: bool = false) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 <= 0.0 else (p - a).dot(ab) / l2
	if butt and (t < 0.0 or t > 1.0):
		return INF
	return p.distance_to(a + ab * clampf(t, 0.0, 1.0))


## A polyline cut into its dashes (on, off in her units): each dash a polyline of its own.
static func _dashes(pts: PackedVector2Array, on: float, off: float) -> Array:
	var out := []
	var cur := PackedVector2Array()
	var phase := 0.0  # where along the pattern (on + off) the walk is
	for j in pts.size() - 1:
		var a := pts[j]
		var b := pts[j + 1]
		var seg := a.distance_to(b)
		var s := 0.0
		while s < seg:
			var drawing := phase < on
			var left := (on - phase) if drawing else (on + off - phase)
			var step := minf(left, seg - s)
			var p0 := a.lerp(b, s / seg)
			var p1 := a.lerp(b, (s + step) / seg)
			if drawing:
				if cur.is_empty():
					cur.append(p0)
				cur.append(p1)
			s += step
			phase += step
			if phase >= on and drawing:
				out.append(cur)
				cur = PackedVector2Array()
			if phase >= on + off:
				phase = 0.0
	if cur.size() >= 2:
		out.append(cur)
	return out


## One PlateDraw op: {k: "circle", c, r, fill | stroke + w} or {k: "poly", pts, closed, stroke + w, fill, dash}.
static func _raster(cov: PackedFloat32Array, op: Dictionary) -> void:
	var k := _px_per_unit()
	var hw := (float(op.get("w", 1.0)) * STROKE_MUL + STROKE_ADD) * k * 0.5  # half the stroke, in px
	match String(op.get("k", "")):
		"circle":
			var c := _to_px(op.c)
			var r: float = float(op.r) * k
			var fill := op.has("fill")
			if fill:
				r += STROKE_ADD * k * 0.5  # a dot grows as the strokes do
			var reach := r + hw + 1.0
			for y in range(maxi(0, int(c.y - reach)), mini(TILE, int(c.y + reach) + 1)):
				for x in range(maxi(0, int(c.x - reach)), mini(TILE, int(c.x + reach) + 1)):
					var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
					var v := clampf(r + 0.5 - d, 0.0, 1.0) if fill else clampf(hw + 0.5 - absf(d - r), 0.0, 1.0)
					var i := y * TILE + x
					cov[i] = maxf(cov[i], v)
		"poly":
			var pts := PackedVector2Array(op.pts)
			if op.get("closed", false) and pts.size() > 2:
				pts.append(pts[0])
			var fill: float = (op.fill as Color).a if op.has("fill") else 0.0
			if fill > 0.0:
				_fill_poly(cov, pts, fill)
			if not op.has("stroke"):
				return
			var pieces: Array = [pts]
			var butt := false
			if op.has("dash"):
				var dash: Vector2 = op.dash
				pieces = _dashes(pts, dash.x, dash.y)
				butt = true
			for piece in pieces:
				_stroke(cov, piece, hw, butt)


static func _stroke(cov: PackedFloat32Array, pts_units: PackedVector2Array, hw: float, butt: bool) -> void:
	var pts := PackedVector2Array()
	for p in pts_units:
		pts.append(_to_px(p))
	if pts.size() < 2:
		return
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	lo -= Vector2.ONE * (hw + 1.0)
	hi += Vector2.ONE * (hw + 1.0)
	for y in range(maxi(0, int(lo.y)), mini(TILE, int(hi.y) + 1)):
		for x in range(maxi(0, int(lo.x)), mini(TILE, int(hi.x) + 1)):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := INF
			for j in pts.size() - 1:
				d = minf(d, _seg_d(p, pts[j], pts[j + 1], butt))
			var v := clampf(hw + 0.5 - d, 0.0, 1.0)
			var i := y * TILE + x
			cov[i] = maxf(cov[i], v)


static func _fill_poly(cov: PackedFloat32Array, pts_units: PackedVector2Array, alpha: float) -> void:
	var pts := PackedVector2Array()
	for p in pts_units:
		pts.append(_to_px(p))
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for y in range(maxi(0, int(lo.y)), mini(TILE, int(hi.y) + 1)):
		for x in range(maxi(0, int(lo.x)), mini(TILE, int(hi.x) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				var i := y * TILE + x
				cov[i] = maxf(cov[i], alpha)
