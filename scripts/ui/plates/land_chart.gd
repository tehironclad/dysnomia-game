class_name LandChart
extends Control
## A territory's land seen from above as her plate, drawn as vectors (2026-12-04): the warp opens on it, so every
## dive shows where it is going before it falls to the die. The same map as the ground and the site's Land tab
## (lib/qingdom-chart.js), from QingdomLand.plan(q):
##   · her night body, each quarter faintly in its kingdom's night tint (which kingdom sits on which bank is ours);
##   · the organism's outlines in the die's laminate (her gold, copper-rose or platinum);
##   · each quarter's segment units in its kingdom's colour, brighter by the unit's pin level;
##   · the QFN-16 body round the Core (Dysnomia cyan, its edge at 76 m) and the Core plain (120 m);
##   · while the whole land is in view: each quarter's sigil and form ("her pair" where she pairs it), the organism.
## Territory state only: everyone diving to the same QING sees the same land. Nothing is drawn from a number that
## was not read (a quarter with no number is plain).

const BODY_M := 76.0  ## the QFN-16 body's half-width at the Core (QfnBody's rim)
const PLAIN_M := 120.0
const CYAN := Color("#0adbfa")
const NIGHT := [Color("#0e0520"), Color("#180736")]  ## her book's night ground
const LAMINATE := {"gold": Color("#edc44c"), "platinum": Color("#d6e0f0"), "copper": Color("#f09c8b")}
const AXIS := {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}

var plan: Dictionary = {}
var kq: Dictionary = {}
var zoom := 1.0  ## 1: the whole land in 72 % of the short side
var angle := 0.0
var _ink := Color("#edc44c")
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## k: a Qingdom.of() result (or a territory record, which Qingdom reads). {} or null draws nothing but the night.
func apply(k) -> void:
	plan = {}
	kq = {}
	if k is Dictionary and not (k as Dictionary).is_empty():
		kq = k if k.has("quarters") else Qingdom.of(k)
		plan = QingdomLand.plan(kq)
		_ink = LAMINATE.get(String(kq.get("material", "")), LAMINATE["gold"])
	queue_redraw()


func set_view(p_zoom: float, p_angle: float) -> void:
	zoom = p_zoom
	angle = p_angle
	queue_redraw()


## Where a land point (x east, z south, metres from the Core) falls on screen.
func to_screen(x: float, z: float) -> Vector2:
	return size * 0.5 + Vector2(x, z).rotated(angle) * _m()


func _m() -> float:
	return minf(size.x, size.y) * 0.72 * maxf(zoom, 0.05) / QingdomLand.SIZE_M


func _draw() -> void:
	if _font == null:
		_font = DeepFieldTheme.get_theme().default_font
	var m := _m()
	draw_set_transform(size * 0.5, angle, Vector2(m, m))
	var h := QingdomLand.HALF
	draw_rect(Rect2(-h, -h, 2.0 * h, 2.0 * h), NIGHT[0])
	if plan.is_empty():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var tint := {}
	for x in kq.quarters:
		tint[String(x.side)] = (Qingdom.KINGDOMS[String(x.kingdom)].night as Color)
	var corners := {"north": [Vector2(-h, -h), Vector2(h, -h)], "east": [Vector2(h, -h), Vector2(h, h)],
		"south": [Vector2(h, h), Vector2(-h, h)], "west": [Vector2(-h, h), Vector2(-h, -h)]}
	for side in corners:
		var c: Color = tint.get(side, Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, corners[side][0], corners[side][1]]), Color(c, 0.07))
	var px := 1.0 / m  # one screen pixel in metres
	var P: PackedFloat64Array = plan.prims
	for i in int(plan.count):
		var o := i * QingdomLand.STRIDE
		if P[o + QingdomLand.F_INK] <= 0.0:
			continue
		var col: Color
		if P[o + QingdomLand.F_SRC] == QingdomLand.SRC_ORGANISM:
			col = _ink
		else:
			var g := o + QingdomLand.F_G
			col = tint.get(_side_of(P[g], P[g + 1]), Color.WHITE)
			col.a = 0.45 + 0.18 * clampf(P[o + QingdomLand.F_LVL], 0.0, 3.0)
		_shape(P, o, Color(col, col.a * 0.22), px * 5.0)  # a soft halo
		_shape(P, o, col, px * 1.6)
	# the QFN-16 body round the Core and the Core plain
	draw_rect(Rect2(-BODY_M, -BODY_M, 2.0 * BODY_M, 2.0 * BODY_M), Color(CYAN, 0.8), false, px * 1.6, true)
	draw_arc(Vector2.ZERO, PLAIN_M, 0.0, TAU, 96, Color(CYAN, 0.28), px * 1.2, true)
	draw_rect(Rect2(-h, -h, 2.0 * h, 2.0 * h), Color(_ink, 0.55), false, px * 1.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_labels()


static func _side_of(x: float, z: float) -> String:
	if absf(z) >= absf(x):
		return "north" if z < 0.0 else "south"
	return "east" if x > 0.0 else "west"


func _shape(P: PackedFloat64Array, o: int, col: Color, w: float) -> void:
	var g := o + QingdomLand.F_G
	var t := int(P[o + QingdomLand.F_T])
	var c := Vector2(P[g], P[g + 1])
	match t:
		QingdomLand.T_RING, QingdomLand.T_DISC:
			draw_arc(c, P[g + 2], 0.0, TAU, maxi(24, int(P[g + 2] * 0.6)), col, w, true)
		QingdomLand.T_SEG:
			draw_line(c, Vector2(P[g + 2], P[g + 3]), col, w, true)
		QingdomLand.T_BOX:
			var u := Vector2(P[g + 5], P[g + 6])
			var v := Vector2(-P[g + 6], P[g + 5])
			var hx := P[g + 2]
			var hz := P[g + 3]
			draw_polyline(PackedVector2Array([c + u * hx + v * hz, c - u * hx + v * hz, c - u * hx - v * hz,
				c + u * hx - v * hz, c + u * hx + v * hz]), col, w, true)
		QingdomLand.T_ELL:
			var u := Vector2(P[g + 4], P[g + 5])
			var v := Vector2(-P[g + 5], P[g + 4])
			var pts := PackedVector2Array()
			for j in 49:
				var a := TAU * j / 48.0
				pts.append(c + u * (P[g + 2] * cos(a)) + v * (P[g + 3] * sin(a)))
			draw_polyline(pts, col, w, true)
		QingdomLand.T_TRI:
			draw_polyline(PackedVector2Array([c, Vector2(P[g + 2], P[g + 3]), Vector2(P[g + 4], P[g + 5]), c]), col, w, true)


## Each quarter's sigil and form, and the organism at the Core, while the whole land is in view (they fade as the dive
## closes in; never under the type floor).
func _labels() -> void:
	var fade := 1.0 - smoothstep(1.35, 1.9, zoom)
	if fade <= 0.0 or _font == null:
		return
	var fs := DeepFieldTheme.FS_SMALL
	for x in kq.quarters:
		var kg: Dictionary = Qingdom.KINGDOMS[String(x.kingdom)]
		var f = x.get("form")
		var text := "%s %s%s" % [kg.sigil, String(f.name) if f is Dictionary else "—", "  (her pair)" if x.get("by") == "pair" else ""]
		var at := to_screen(AXIS[String(x.side)].x * 300.0, AXIS[String(x.side)].y * 300.0)
		_label(text, at, Color(kg.night as Color, fade), fs)
	var org := ("%s %s" % [kq.id, String(kq.pkg.name)]) if int(kq.pkg.get("k", 0)) else "ORIGO · the bare die"
	_label(org, to_screen(0.0, 0.0) + Vector2(0, -BODY_M * _m() - fs), Color(_ink, fade), fs)


func _label(text: String, at: Vector2, col: Color, fs: int) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(clampf(at.x - w * 0.5, 8.0, size.x - w - 8.0), clampf(at.y, fs + 6.0, size.y - 8.0))
	draw_rect(Rect2(p.x - 6.0, p.y - fs - 2.0, w + 12.0, fs + 10.0), Color(NIGHT[0], 0.72 * col.a))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
