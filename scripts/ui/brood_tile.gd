class_name BroodTile
extends Control
## Your brood and her mineral cabinet, drawn (WP 20.8, LEARNINGS §128; rules in Brood and MineralCabinet). Her eight
## specimens #28–#35 in two rows, each drawn in beads along curves as her plates are (cyan, magenta, a pale gold core),
## at her stage's share of the grown body (E0 180‰ … E5 1000‰); an unread member is a dashed ring and "—", the GWAT nymph a
## dim outline marked "not deployed", the crown dark until the six living members are all at E5. Under them, her four
## drawers: lit, shut, unread or dark. The drawings are ours, after her descriptions.

const CELL := Vector2(100, 96)
const CABINET_H := 56.0
const CYAN := Color("#5ee9f5")
const MAGENTA := Color("#ec4ed0")
const GOLD := Color("#ffe6a8")
const GREEN := Color("#7ddc8a")
const DIM := Color(1, 1, 1, 0.22)

var brood := {}
var drawers: Array = []
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(CELL.x * 4, CELL.y * 2 + CABINET_H)
	mouse_filter = Control.MOUSE_FILTER_PASS


func show_brood(b: Dictionary, d: Array) -> void:
	brood = b
	drawers = d
	var tips: PackedStringArray = []
	for e in b.get("members", []):
		tips.append(Brood.row_line(e))
	tooltip_text = "\n".join(tips)
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and not brood.is_empty():
		_t += delta
		queue_redraw()


func _draw() -> void:
	var ms: Array = brood.get("members", [])
	var font := get_theme_default_font()
	var fs := DeepFieldTheme.FS_CAPTION
	for i in ms.size():
		var e: Dictionary = ms[i]
		var o := Vector2((i % 4) * CELL.x, (i / 4) * CELL.y)
		var c := o + Vector2(CELL.x * 0.5, CELL.y * 0.44)
		draw_rect(Rect2(o + Vector2(2, 2), CELL - Vector2(4, 4)), Color(0.05, 0.06, 0.1, 0.9))
		draw_rect(Rect2(o + Vector2(2, 2), CELL - Vector2(4, 4)), DeepFieldTheme.HAIRLINE, false, 1.0)
		var stage := int(e.get("stage", -1))
		var dark := bool(e.get("dark", false))
		var s := 34.0 * float(e.get("permille", 0)) / 1000.0
		if dark or stage < 0:
			_dashed(c, 22.0, DIM if not dark else Color(0.35, 0.38, 0.45, 0.5))
			if dark or int(e["n"]) == 35:  # the nymph on GWAT, the crown not yet: dim outlines
				_specimen(int(e["n"]), c, 30.0, true)
		else:
			_specimen(int(e["n"]), c, maxf(s, 8.0), false)
		var tag := "#%d %s" % [int(e["n"]), ("E%d" % stage) if stage >= 0 and not dark else ("dark" if dark else "—")]
		var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, o + Vector2((CELL.x - tw) * 0.5, CELL.y - 8.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			GOLD if stage == 5 and not dark else (DeepFieldTheme.MUTED if stage < 0 or dark else DeepFieldTheme.INK))
	# Her cabinet: four drawers under the brood.
	var y0 := CELL.y * 2 + 6.0
	var dw := (size.x - 10.0) / 4.0
	for k in drawers.size():
		var d: Dictionary = drawers[k]
		var r := Rect2(Vector2(2 + k * (dw + 2.0), y0), Vector2(dw, CABINET_H - 10.0))
		var st := String(d.get("state", "unread"))
		var tint: Color = d.get("tint", Color.WHITE)
		draw_rect(r, Color(0.09, 0.07, 0.05, 0.95))
		draw_rect(r, Color("#a8884f") if st == "lit" else Color(0.4, 0.36, 0.3, 0.6), false, 1.5)
		var cc := r.position + Vector2(18, r.size.y * 0.5)
		if st == "lit":  # her crystal: a lit rhomb in the mineral's colour
			var pts := PackedVector2Array([cc + Vector2(0, -12), cc + Vector2(8, 0), cc + Vector2(0, 12), cc + Vector2(-8, 0)])
			draw_colored_polygon(pts, Color(tint, 0.75 + 0.2 * sin(_t * 2.0 + k)))
			draw_polyline(pts + PackedVector2Array([pts[0]]), tint.lightened(0.3), 1.2)
		elif st == "shut":
			draw_line(cc + Vector2(-8, 0), cc + Vector2(8, 0), Color(0.6, 0.55, 0.45), 2.0)
		else:
			_dashed(cc, 9.0, DIM)
		var nm := "%d %s" % [int(d["level"]), String(d["el"])]
		draw_string(font, r.position + Vector2(34, r.size.y * 0.5 - 2), nm, HORIZONTAL_ALIGNMENT_LEFT, dw - 36, fs,
			tint.lightened(0.2) if st == "lit" else DeepFieldTheme.MUTED)
		draw_string(font, r.position + Vector2(34, r.size.y * 0.5 + fs), String(d["contract"]) if st != "dark" else "not deployed",
			HORIZONTAL_ALIGNMENT_LEFT, dw - 36, fs, DeepFieldTheme.MUTED)


func _dashed(c: Vector2, r: float, col: Color) -> void:
	for k in 16:
		if k % 2 == 0:
			draw_arc(c, r, TAU * k / 16.0, TAU * (k + 1) / 16.0, 4, col, 1.2)


## Beads along a polyline (her plates' manner).
func _beads(pts: Array, col: Color, r: float) -> void:
	for p in pts:
		draw_circle(p, r, col)


func _specimen(n: int, c: Vector2, s: float, dark: bool) -> void:
	var a := DIM if dark else CYAN
	var b := DIM if dark else MAGENTA
	var g := DIM if dark else GOLD
	var w := sin(_t * 1.6) * 0.08
	var br := maxf(1.2, s * 0.06)
	match n:
		28:  # belladonna: four ascending shoots, a five-lobed bell, a berry
			for k in 4:
				var pts: Array = []
				for j in 7:
					var f := j / 6.0
					pts.append(c + Vector2((k - 1.5) * s * 0.28 + sin(f * 3.0 + k + w * 6.0) * s * 0.08, s * 0.8 - f * s * 1.4))
				_beads(pts, GREEN if not dark else DIM, br)
			var bell := c + Vector2(-s * 0.42, -s * 0.62)
			for k in 5:
				draw_circle(bell + Vector2(cos(TAU * k / 5.0), sin(TAU * k / 5.0)) * s * 0.12, br * 1.3, b)
			draw_circle(c + Vector2(s * 0.42, -s * 0.66), s * 0.1, Color(0.1, 0.08, 0.14) if not dark else DIM)
		29:  # mandrake and vine: a forked root, helical tendrils
			var root: Array = []
			for j in 6:
				root.append(c + Vector2(0, -s * 0.3 + j * s * 0.12))
			_beads(root, g, br * 1.4)
			for side in [-1.0, 1.0]:
				var leg: Array = []
				for j in 6:
					leg.append(c + Vector2(side * j * s * 0.1, s * 0.4 + j * s * 0.08))
				_beads(leg, g, br)
				var ten: Array = []
				for j in 12:
					var f := j / 11.0
					ten.append(c + Vector2(side * (s * 0.2 + f * s * 0.6), -s * 0.3 - f * s * 0.5) + Vector2(cos(f * 12.0 + w * 8.0), sin(f * 12.0)) * s * 0.07)
				_beads(ten, a, br * 0.8)
		30:  # silkworm: twelve somites undulating, legs below
			for j in 12:
				var f := j / 11.0
				var p := c + Vector2((f - 0.5) * s * 1.7, sin(f * TAU + _t * 2.0) * s * 0.12)
				draw_circle(p, s * (0.11 if j > 0 else 0.13), Color(a, 0.5))
				draw_arc(p, s * (0.11 if j > 0 else 0.13), 0, TAU, 12, a, 1.0)
				if j in [1, 2, 3, 6, 7, 8, 9, 11]:
					draw_line(p + Vector2(0, s * 0.1), p + Vector2(0, s * 0.2), b, 1.0)
		31:  # dragonfly nymph: a long abdomen, six legs, the labial mask
			var body: Array = []
			for j in 9:
				body.append(c + Vector2((j / 8.0 - 0.5) * s * 1.6, 0))
			_beads(body, a, br * 1.6)
			for k in 3:
				var x := c.x - s * 0.3 + k * s * 0.2
				draw_line(Vector2(x, c.y), Vector2(x - s * 0.1, c.y - s * 0.35), a, 1.0)
				draw_line(Vector2(x, c.y), Vector2(x - s * 0.1, c.y + s * 0.35), a, 1.0)
			draw_arc(c + Vector2(-s * 0.85, 0), s * 0.14, -1.2, 1.2, 8, b, 1.5)
		32:  # antlion: the pit's cone, the larva at its apex, two sickle jaws
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.9, -s * 0.4), c + Vector2(0, s * 0.55), c + Vector2(s * 0.9, -s * 0.4)]), Color(g, 0.6), 1.2)
			for k in 5:
				draw_circle(c + Vector2(0, s * 0.55) + Vector2((k - 2) * s * 0.18, -absf(k - 2) * s * 0.18 - s * 0.05), br, Color(g, 0.5))
			draw_circle(c + Vector2(0, s * 0.35), s * 0.16, Color(a, 0.6))
			draw_arc(c + Vector2(-s * 0.12, s * 0.12), s * 0.16, PI, PI * 1.8 + w, 8, b, 1.6)
			draw_arc(c + Vector2(s * 0.12, s * 0.12), s * 0.16, -PI * 0.8 - w, 0, 8, b, 1.6)
		33:  # ephyra: eight arms with bifid lappets round a gold core
			draw_circle(c, s * 0.16, Color(g, 0.9))
			for k in 8:
				var ang := TAU * k / 8.0 + _t * 0.4
				var arm: Array = []
				for j in 5:
					arm.append(c + Vector2(cos(ang), sin(ang)) * s * (0.22 + j * 0.13) * (1.0 + w))
				_beads(arm, a, br)
				var tip: Vector2 = arm[arm.size() - 1]
				draw_circle(tip + Vector2(cos(ang + 0.3), sin(ang + 0.3)) * s * 0.06, br, b)
				draw_circle(tip + Vector2(cos(ang - 0.3), sin(ang - 0.3)) * s * 0.06, br, b)
		34:  # trochophore agent: a top-shaped body, the equatorial ciliary ring, three limb pairs, a median eye
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.6), c + Vector2(s * 0.45, 0), c + Vector2(0, s * 0.55), c + Vector2(-s * 0.45, 0)]), Color(a, 0.22))
			for k in 18:
				var ang := TAU * k / 18.0 + _t * 3.0
				draw_circle(c + Vector2(cos(ang) * s * 0.5, sin(ang) * s * 0.1), br * 0.8, g)
			for k in 3:
				for side in [-1.0, 1.0]:
					draw_line(c + Vector2(side * s * 0.2, s * (0.12 + k * 0.12)), c + Vector2(side * s * 0.6, s * (0.2 + k * 0.14)), b, 1.0)
			draw_circle(c + Vector2(0, -s * 0.25), br * 1.5, b)
		35:  # the crown: six points over a band
			var col := GOLD if bool(brood.get("crown", false)) else DIM
			var pts := PackedVector2Array()
			for k in 13:
				var x := c.x - s * 0.8 + k * s * 1.6 / 12.0
				pts.append(Vector2(x, c.y - (s * 0.5 if k % 2 == 1 else 0.0)))
			draw_polyline(pts, col, 1.6)
			draw_line(c + Vector2(-s * 0.8, s * 0.2), c + Vector2(s * 0.8, s * 0.2), col, 2.0)
