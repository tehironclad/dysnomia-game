class_name NameTurtleTile
extends Control
## Your name, drawn (WP 17.8, LEARNINGS §100): NameTurtle's S# turtle plate in her Rhabdology relief: each stroke a
## sapphire ridge inside one closed gold contour, cut into an obsidian plate. Her turtle walks the name: the strokes it
## has walked are raised, the rest wait as grooves; between strokes it leaps over the plate (faint gold), and it carries
## its Frenet–Serret frame (T gold, N sapphire, B pale). The plate is drawn from the stored κ/τ and the first frame
## (NameTurtle.redraw), never from the font directly. No model (an unread name, or none): nothing is drawn.

const OBSIDIAN := Color("#07080d")
const OBSIDIAN_HI := Color("#161a26")
const SAPPHIRE := Color("#1f4fd1")
const SAPPHIRE_HI := Color("#7aa7ff")
const GOLD := Color("#d4af37")
const GOLD_DIM := Color("#8a7232")
const WALK_S := 9.0      ## the walk, start to lift-off
const HOLD_S := 3.0      ## the finished plate rests
const TILT := 0.62       ## the plate tipped back (radians), so the leaps rise off it
const SWAY := 0.10       ## a slow yaw, for depth

var print_scale := 1.0    ## the printed plate (WP 17.6) draws it this many times larger: lines, relief and type
var show_state := true    ## the walk's state line (the printed plate leaves it off: it says the same under the tile)

var t_fixed := -1.0      ## previews: hold the walk at this fraction (0..1)
var _m := {}
var _v := PackedFloat64Array()
var _f := PackedFloat64Array()
var _runs: Array = []
var _note := ""
var _secs := 0.0
var _box := Rect2()  ## the strokes' extent, projected unscaled (fit to the tile)


func _init() -> void:
	custom_minimum_size = Vector2(396, 168)
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--name-walk="):  # screenshot previews: hold the walk at t (0..1)
			t_fixed = float(String(a).substr(12))


## A NameTurtle model ({} draws nothing) with a note for the tooltip.
func apply(model: Dictionary, note: String = "") -> void:
	_m = model
	_note = note
	_v = NameTurtle.redraw(model) if not model.is_empty() else PackedFloat64Array()
	_f = NameTurtle.frames(model) if not model.is_empty() else PackedFloat64Array()
	_runs = NameTurtle.runs(_v) if not model.is_empty() else []
	_secs = 0.0
	_box = Rect2()
	var first := true
	for run in _runs:
		for i in range(int(run[0]), int(run[1]) + 1):
			var q := _proj(i, Vector2.ZERO, 1.0, 0.0)
			if first:
				_box = Rect2(q, Vector2.ZERO)
				first = false
			else:
				_box = _box.expand(q)
	tooltip_text = _tooltip()
	queue_redraw()


func has_model() -> bool:
	return not _m.is_empty()


## The vertex the turtle is at (0..2351) and the walk's fraction.
func at() -> int:
	return clampi(int(round(_frac() * (NameTurtle.VERTICES - 1))), 0, NameTurtle.VERTICES - 1)


func _frac() -> float:
	if t_fixed >= 0.0:
		return clampf(t_fixed, 0.0, 1.0)
	return clampf(fposmod(_secs, WALK_S + HOLD_S) / WALK_S, 0.0, 1.0)


## "stalk V · vertex 1,204 of 2,352 · κ 3.1 · τ 0": the turtle's state now (her six LIVRPS stalks).
func state_line() -> String:
	if _m.is_empty():
		return "—"
	var i := at()
	var k: float = (_m["kappa"] as PackedFloat64Array)[i]
	var t: float = (_m["tau"] as PackedFloat64Array)[i]
	var ds: float = _m["ds"]
	return "stalk %s · vertex %s of 2,352 · κ %s · τ %s%s" % [NameTurtle.LIVRPS[NameTurtle.stalk_of(i)],
		TokenFormat.group(str(i + 1)), _num(k), _num(t if absf(t * ds) > 1e-9 else 0.0),
		"" if NameTurtle.pen_down(_v, i) else " · leaping"]


static func _num(x: float) -> String:
	if absf(x) < 0.005:
		return "0"
	return ("%.1f" % x) if absf(x) < 100.0 else ("%d" % int(round(x)))


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _m.is_empty() and t_fixed < 0.0:
		_secs += delta
		queue_redraw()


## Plate (x, y, z) → the tile: tipped back by TILT, a slow sway, a little perspective.
func _proj(i: int, c: Vector2, k: float, yaw: float) -> Vector2:
	return _proj_xyz(_v[i * 3], _v[i * 3 + 1], _v[i * 3 + 2], c, k, yaw)


func _proj_xyz(x: float, y: float, z: float, c: Vector2, k: float, yaw: float) -> Vector2:
	var up := y * cos(TILT) + z * sin(TILT)
	var depth := -y * sin(TILT) + z * cos(TILT)
	var sx := x * cos(yaw) + depth * sin(yaw)
	var sd := -x * sin(yaw) + depth * cos(yaw)
	var persp := 3.4 / (3.4 - sd)
	return c + Vector2(sx, -up) * k * persp


func _draw() -> void:
	var sz := size
	var r := Rect2(Vector2.ZERO, sz)
	if _m.is_empty():
		return  # an unread name, or none: nothing
	# the obsidian plate: a dark slab with a lit upper edge and a gold hairline rim
	draw_rect(r, OBSIDIAN)
	var bands := 6
	for b in bands:
		var a := float(b) / bands
		draw_rect(Rect2(0, sz.y * a * 0.5, sz.x, sz.y * 0.5 / bands), Color(OBSIDIAN_HI, 0.5 * (1.0 - a)))
	var ps := print_scale
	draw_rect(r.grow(-2 * ps), Color(GOLD, 0.45), false, 1.0 * ps)
	draw_rect(r.grow(-5 * ps), Color(GOLD_DIM, 0.25), false, 1.0 * ps)
	var fs := int(DeepFieldTheme.FS_MIN * ps)
	var top := (fs + 14.0 * ps) if show_state else 18.0 * ps
	var room := Rect2(18 * ps, top, sz.x - 36 * ps, sz.y - top - 14 * ps)
	var k := minf(room.size.x / maxf(_box.size.x, 0.01), room.size.y / maxf(_box.size.y, 0.01))
	var c := room.get_center() - _box.get_center() * k
	var yaw := 0.0 if t_fixed >= 0.0 else sin(_secs * 0.35) * SWAY
	var here := at()
	var fade := 1.0
	if t_fixed < 0.0:
		var into := fposmod(_secs, WALK_S + HOLD_S)
		if into > WALK_S + HOLD_S - 0.6:
			fade = (WALK_S + HOLD_S - into) / 0.6  # the raised name settles back into its grooves before the next walk
	var w := clampf(k * 0.018, 2.6 * ps, 6.0 * ps)
	# 1. the grooves: every stroke, cut into the plate
	for run in _runs:
		var pts := _run_pts(int(run[0]), int(run[1]), c, k, yaw)
		draw_polyline(pts, Color(0, 0, 0, 0.9), w + 1.5 * ps, true)
		draw_polyline(_shift(pts, Vector2(0, -0.8) * ps), Color(GOLD_DIM, 0.22), 1.0 * ps, true)
	# 2. the leaps the turtle has made: faint gold dots over the plate
	for i in range(0, mini(here, NameTurtle.VERTICES), 3):
		if not NameTurtle.pen_down(_v, i):
			draw_circle(_proj(i, c, k, yaw), 0.9 * ps, Color(GOLD, 0.35 * fade))
	# 3. the walked strokes in relief: shadow, one gold contour, the sapphire ridge, its lit edge
	for run in _runs:
		var a := int(run[0])
		var b := mini(int(run[1]), here)
		if b <= a:
			continue
		var pts := _run_pts(a, b, c, k, yaw)
		var al := fade
		draw_polyline(_shift(pts, Vector2(1.2, 1.8) * ps), Color(0, 0, 0, 0.75 * al), w + 2.4 * ps, true)
		draw_polyline(pts, Color(GOLD, al), w + 2.2 * ps, true)
		_caps(pts, (w + 2.2 * ps) * 0.5, Color(GOLD, al))
		draw_polyline_colors(pts, _shade(pts, al), w, true)
		_caps(pts, w * 0.5, Color(SAPPHIRE, al))
		draw_polyline(_shift(pts, Vector2(-0.4 * ps, -w * 0.28)), Color(SAPPHIRE_HI, 0.55 * al), 1.0 * ps, true)
	# 4. her turtle and its frame
	if here < NameTurtle.VERTICES - 1 or t_fixed >= 0.0:
		_turtle(here, c, k, yaw)
	var font := get_theme_default_font()
	if show_state:
		draw_string(font, Vector2(12 * ps, fs + 6 * ps), state_line(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 20 * ps, fs, Color(1, 1, 1, 0.55))


func _run_pts(a: int, b: int, c: Vector2, k: float, yaw: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(a, b + 1):
		var p := _proj(i, c, k, yaw)
		if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(p) > 0.25:
			pts.append(p)
	if pts.size() == 1:
		pts.append(pts[0] + Vector2(0.01, 0))
	return pts


static func _shift(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + d)
	return out


## Sapphire lit from the upper left: a stroke running across the light is brighter than one along it.
static func _shade(pts: PackedVector2Array, al: float) -> PackedColorArray:
	var cols := PackedColorArray()
	var light := Vector2(-0.6, -0.8)
	for i in pts.size():
		var d := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		var n := Vector2(-d.y, d.x).normalized() if d.length() > 0.001 else Vector2.UP
		var lit := absf(n.dot(light))
		cols.append(Color(SAPPHIRE.lerp(SAPPHIRE_HI, 0.15 + 0.4 * lit), al))
	return cols


func _caps(pts: PackedVector2Array, rad: float, col: Color) -> void:
	draw_circle(pts[0], rad, col)
	draw_circle(pts[pts.size() - 1], rad, col)


## Her turtle: a small gold die on its path, with its frame: T (gold, ahead), N (sapphire), B (pale).
func _turtle(i: int, c: Vector2, k: float, yaw: float) -> void:
	var p := _proj(i, c, k, yaw)
	var x := _v[i * 3]
	var y := _v[i * 3 + 1]
	var z := _v[i * 3 + 2]
	var arm := 0.05
	var ps := print_scale
	var ends := []
	for j in 3:
		var o := i * 9 + j * 3
		ends.append(_proj_xyz(x + _f[o] * arm, y + _f[o + 1] * arm, z + _f[o + 2] * arm, c, k, yaw))
	draw_line(p, ends[2], Color(0.9, 0.93, 1.0, 0.8), 1.5 * ps, true)
	draw_line(p, ends[1], Color(SAPPHIRE_HI, 0.9), 1.5 * ps, true)
	draw_line(p, ends[0], GOLD, 2.0 * ps, true)
	var dir: Vector2 = (ends[0] - p).normalized() if (ends[0] - p).length() > 0.01 else Vector2.RIGHT
	var s := 4.5 * ps
	var die := PackedVector2Array([p + dir * s, p + dir.orthogonal() * s, p - dir * s, p - dir.orthogonal() * s])
	draw_colored_polygon(die, GOLD)
	draw_polyline(PackedVector2Array([die[0], die[1], die[2], die[3], die[0]]), OBSIDIAN, 1.0 * ps, true)


func _tooltip() -> String:
	if _m.is_empty():
		return _note
	var tf: Dictionary = _m["transform"]
	return ("Your name, drawn: “%s”, %s at block %d. Her Organic QFN blueprint: the strokes are METAFONT paths at her " +
		"tension 22/10, placed by her six-parameter transform (t_x %.3f, t_y %.3f, t_xx %.4f, t_xy 0, t_yx 0, t_yy %.4f: " +
		"no shear). A Frenet–Serret turtle walks them in 2,352 equal steps (her 6 LIVRPS stalks × 392), leaping over the " +
		"plate between strokes; the walk is kept as its curvature κ and torsion τ at each vertex plus the first frame, and " +
		"this plate is redrawn from them. The relief (sapphire, obsidian, gold, one closed contour a stroke) is her " +
		"Rhabdology's look; the letters' skeletons are ours.%s") % [String(_m.get("text", "")), String(_m.get("source", "")),
		int(_m.get("block", -1)), float(tf["t_x"]), float(tf["t_y"]), float(tf["t_xx"]), float(tf["t_yy"]),
		("\n%d letter(s) not in the turtle's font: drawn as her die mark ◇." % int(_m["missing"])) if int(_m.get("missing", 0)) > 0 else ""]
