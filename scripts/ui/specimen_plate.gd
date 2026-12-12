class_name SpecimenPlate
extends Control
## Phase 11 (plates): her specimen plate, drawn with Godot draw calls. Every picture that was a Deep Field (Julia)
## picture is now this: a territory's plate (`Qingdom.of`), a player's (`Qingdom.player`), an artifact's
## (`Qingdom.contract`), or a reactor pair read live (`QfnReactor.build`). PlateDraw builds the display list (a
## faithful port of lib/qfn.js `svg()` and `die()`); this replays it at the Control's size, square and centred.
##
##   var p := SpecimenPlate.new()
##   p.apply(Qingdom.of(q), {"theme": "neon"})       # neon (night) or ink (paper); labels; motif true|false|"auto"
##   p.apply(null)                                     # not read: the empty plate ("—")
##   p.mode = "banner"                                 # the die banner (ours, PlateDraw.banner_ops)
##
## Text inside the plate is never drawn under DeepFieldTheme.FS_MIN: a small plate leaves it out (the names go in
## the labels beside it). For 3-D, PlateTextures renders the same Control into a cached texture.

var k = null  ## a Qingdom / QfnPackage / QfnReactor result, or null (not read)
var opts: Dictionary = {}
var mode := "plate"  ## "plate" | "banner"
var _ops: Array = []
var _ops_px := -1.0

static var _grad_cache := {}
static var _fonts := {}


func _init() -> void:
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_PASS


func apply(p_k, p_opts: Dictionary = {}) -> void:
	k = p_k
	opts = p_opts
	_ops_px = -1.0
	queue_redraw()


## The display list at `px` (rebuilt only when the size or the package changes).
func ops_at(px: float) -> Array:
	if px != _ops_px:
		_ops = PlateDraw.banner_ops(k, px, opts) if mode == "banner" else PlateDraw.build(k, px, opts)
		_ops_px = px
	return _ops


func _draw() -> void:
	var px := minf(size.x, size.y)
	if px <= 2.0:
		return
	var origin := (size - Vector2(px, px)) * 0.5
	paint(self, ops_at(px), origin, px / PlateDraw.S)


# --- painting -------------------------------------------------------------------------------------------

## Replays a display list (viewBox units) on `ci` (a CanvasItem inside its _draw, or anything with the same
## draw_* methods: the tests pass a recorder) at `origin`, `k` pixels per unit.
static func paint(ci, ops: Array, origin: Vector2, k: float) -> void:
	for op in ops:
		match String(op.k):
			"poly":
				_poly(ci, op, origin, k)
			"circle":
				_circle(ci, op, origin, k)
			"text":
				_text(ci, op, origin, k)


## A stroke's width in pixels and its alpha factor: under one pixel a line is drawn one pixel wide and fainter
## (a hairline fades with its width; ordinary lines keep 60 %; the die and the 유 stay solid).
static func _stroke_px(op: Dictionary, k: float) -> Vector2:
	var w := float(op.get("w", 1.0)) * k
	if w >= 1.0:
		return Vector2(w, 1.0)
	var fl := 1.0 if op.get("bold", false) else (0.0 if op.get("hair", false) else 0.6)
	return Vector2(1.0, maxf(w, fl))


static func _poly(ci, op: Dictionary, origin: Vector2, k: float) -> void:
	var pts: PackedVector2Array = op.pts
	if pts.size() < 2:
		return
	var px := PackedVector2Array()
	for p in pts:
		px.append(origin + p * k)
	var alpha := float(op.get("alpha", 1.0))
	if pts.size() >= 3 and op.has("fill_grad"):
		var box: Rect2 = op.box
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append((p - box.position) / box.size)
		ci.draw_polygon(px, PackedColorArray([Color(1, 1, 1, alpha)]), uvs, grad_texture(op.fill_grad))
	elif pts.size() >= 3 and op.has("fill"):
		var c: Color = op.fill
		c.a *= alpha
		ci.draw_colored_polygon(px, c)
	if not (op.has("stroke") or op.has("stroke_grad")):
		return
	var wa := _stroke_px(op, k)
	var line := px.duplicate()
	var units := pts.duplicate()
	if op.get("closed", false):
		line.append(px[0])
		units.append(pts[0])
	if op.has("dash"):
		var dash: Vector2 = op.dash * k
		var col: Color = op.stroke
		col.a *= wa.y * alpha
		for seg in dashes(line, maxf(dash.x, 1.0), maxf(dash.y, 1.0)):
			ci.draw_polyline(seg, col, wa.x, true)
		return
	if op.has("stroke_grad"):
		var cols := PackedColorArray()
		for p in units:
			var c := PlateDraw.grad_at(op.stroke_grad, op.box, p)
			c.a *= wa.y * alpha
			cols.append(c)
		ci.draw_polyline_colors(line, cols, wa.x, true)
		return
	var sc: Color = op.stroke
	sc.a *= wa.y * alpha
	ci.draw_polyline(line, sc, wa.x, true)
	if op.get("cap", false) and wa.x >= 1.5:
		ci.draw_circle(line[0], wa.x * 0.5, sc, true, -1.0, true)
		ci.draw_circle(line[line.size() - 1], wa.x * 0.5, sc, true, -1.0, true)


static func _circle(ci, op: Dictionary, origin: Vector2, k: float) -> void:
	var c: Vector2 = origin + (op.c as Vector2) * k
	var r := float(op.r) * k
	if op.has("fill"):
		ci.draw_circle(c, maxf(r, 0.5), op.fill, true, -1.0, true)
	if op.has("stroke"):
		var wa := _stroke_px(op, k)
		var col: Color = op.stroke
		col.a *= wa.y
		ci.draw_arc(c, maxf(r, 0.5), 0.0, TAU, clampi(int(r * 1.5), 12, 96), col, wa.x, true)


static func _text(ci, op: Dictionary, origin: Vector2, k: float) -> void:
	var font := mono(bool(op.get("bold", false)))
	var fs := maxi(int(round(float(op.fs) * k)), 1)
	var text := String(op.text)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at: Vector2 = origin + (op.at as Vector2) * k
	var rot := float(op.get("rot", 0.0))
	if rot == 0.0:
		ci.draw_string(font, Vector2(at.x - w * 0.5, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, op.color)
		return
	ci.draw_set_transform(at, rot, Vector2.ONE)
	ci.draw_string(font, Vector2(-w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, op.color)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Splits a polyline into dashes (`on` drawn, `off` skipped), in its own units.
static func dashes(line: PackedVector2Array, on: float, off: float) -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	var drawing := true
	var left := on
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var seg := a.distance_to(b)
		var t := 0.0
		if drawing and cur.is_empty():
			cur.append(a)
		while seg - t > left:
			t += left
			var p := a.lerp(b, t / seg)
			if drawing:
				cur.append(p)
				out.append(cur)
				cur = PackedVector2Array()
			else:
				cur = PackedVector2Array([p])
			drawing = not drawing
			left = on if drawing else off
		left -= seg - t
		if drawing:
			cur.append(b)
	if drawing and cur.size() >= 2:
		out.append(cur)
	return out


## A linear gradient as a texture (cached): her sweeps along the box's own axes.
static func grad_texture(g: Dictionary) -> Texture2D:
	var key := var_to_str([g.stops, g.from, g.to])
	if _grad_cache.has(key):
		return _grad_cache[key]
	var gr := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in g.stops:
		offs.append(float(s[0]))
		cols.append(s[1])
	gr.offsets = offs
	gr.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = gr
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = g.from
	t.fill_to = g.to
	t.width = 128
	t.height = 128
	_grad_cache[key] = t
	return t


## Her plates' type (DejaVu Sans Mono there; JetBrains Mono here), regular or bold.
static func mono(bold: bool) -> Font:
	var key := "b" if bold else "r"
	if not _fonts.has(key):
		_fonts[key] = DeepFieldTheme._font(DeepFieldTheme.FONT_MONO_PATH, 700 if bold else 400)
	return _fonts[key]


# --- the words beside a plate (for the Inspector) -------------------------------------------------------

## One line: "QFN-01 Velella · gold" (or "—"); without the laminate, "QFN-01 Velella".
static func short_line(k, laminate: bool = true) -> String:
	var n := PlateDraw.normalize(k)
	if n.is_empty():
		return "—"
	var d: Dictionary = n.d
	var lam := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}.get(String(d.get("material", "")), "—") as String
	if not d.get("measured", true):
		lam = "—"
	var kk := int(d.pkg.get("k", 0))
	var nm := ("%s %s" % [d.id, d.pkg.name]) if kk else "ORIGO, the bare die"
	return ("%s · %s" % [nm, lam]) if laminate else nm


## The quarters as one line: "❖ Chara · ◈ MONIAC · ▲ Milnesium · ✦ Cladonia" ("—" for a quarter with no number).
static func quarters_line(k) -> String:
	var n := PlateDraw.normalize(k)
	if n.is_empty() or n.quarters.is_empty():
		return "—"
	var parts: PackedStringArray = []
	for q in n.quarters:
		parts.append("%s %s%s" % [q.sigil, String(q.form.name) if q.form is Dictionary else "—", " (the pair)" if q.get("by") == "pair" else ""])
	return " · ".join(parts)


## How a plate is drawn, hers and ours, for the Inspector. `subject` names what it is ("This territory",
## "Your LAU", "Fornax (the contract)"); `number` says which number picked the organism.
static func how(k, subject: String, number: String) -> String:
	var n := PlateDraw.normalize(k)
	if n.is_empty():
		return "%s: — (not read; nothing is drawn from a number that was not read)." % subject
	var d: Dictionary = n.d
	var pkg: Dictionary = d.pkg
	var kk := int(pkg.get("k", 0))
	var org := ("%s %s, %s (the organism: %s; the first of the 18 tally-stick primes to divide %s is p = %d%s)" % [
		d.id, pkg.name, pkg.what, Qingdom.ORGANISMS[kk][0], number, int(pkg.p), ", a RED FOIL prime" if pkg.get("foil", false) else ""]) if kk \
		else "ORIGO, the bare die (none of the 18 primes 2…61 divides %s)" % number
	var lam := "—" if not d.get("measured", true) else String(QfnPackage.LAMINATE.get(String(d.material), "—"))
	var qs: PackedStringArray = []
	for q in n.quarters:
		var f = q.form
		qs.append("%s %s %s · %s%s" % [String(q.side).capitalize(), q.sigil, Qingdom.KINGDOMS[q.kingdom].name,
			("%s %s" % [f.id, f.name]) if f is Dictionary else "—", " (the pair)" if q.get("by") == "pair" else ""])
	var pr = n.get("pair")
	var pair_line := ("From Maria's work: the pair. Maria pairs %s %s with the segment %s %s (the QFN-44 canon: organism QFN-k, segment QFN-SEG-k; guardian %s, Ogham %s, tier %d), so the %s quarter takes it.\n" % [
		pr.organism, pkg.name, pr.segment.id, pr.segment.name, pr.guardian, pr.ogham_name, int(pr.tier), String(pr.side)]) if pr is Dictionary else ""
	return ("%s as the specimen plate: %s. Laminate: %s.\n" +
		"Hers (ported from the site's lib/qfn.js svg(), drawn after the body proof, HASP proof and Basel atlas): the QFN-16 body, the " +
		"sixteen pads in the bank colours and pin order, the gold bond wires bent by the FET Verlet discharge, the tie-bars, the pin-1 dot, " +
		"the slug PACKAGE YU on the die paddle in the foil sweep, the RED FOIL rim, the colours (night book or paper proof), the organisms " +
		"and the dies Maria describes (vol. I pp. 9–10).\n" +
		"The site's, kept: which number feeds which bank (%s), each pad lit by its number's two low bits (fill 0.22 + 0.26·level; an outline " +
		"where a bank has no number; the north bank dashed while QING.GWAT() is false), the wires' swing, the laminate rule, and the die " +
		"motifs drawn after the descriptions.\n" +
		"%s" +
		"Ours: which kingdom sits on which bank and each other quarter's form by its number (%s)%s; the kingdom sigils on the banks; the die motif " +
		"on the paddle where the slug's text would be too small to read (text is never drawn under the type floor).") % [
		subject, org, lam, QfnPackage.OURS, pair_line, Qingdom.OURS, (": " + "; ".join(qs)) if not qs.is_empty() else ""]
