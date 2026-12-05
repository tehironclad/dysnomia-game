class_name LauEvolutionTile
extends Control
## Her YI → LAU → bear timeline drawn as her dashboard draws it (its last stage hers: "Tardigrade Photorealization", her
## gallery's "Perfect Tardibear"; the body is her plush teddy, TeddyBear) (LauEvolution: her formulas, her camera orbit and
## projection, her three layers d × 0.7 / 1 / 1.3, her line widths 1→2 and 2→4, her shadow and highlight once the morph
## starts, her dark ground #0c101c and the gallery's two faint rings). The colour goes from her colour for the LAU
## (getAddressColor) to the cuticle shaded by the line's normal (hers shades a photo texture; the cuticle is ours).
## Fed by TardigradeBook (as an avatar is: `lau_wallet` + `set_tardigrade`); "—" until the curve is read.

signal designed(des: Dictionary)

const BG := Color("#0c101c")
const CUTICLE := Color("#e9e1cf")
const N := 240

var lau_wallet := ""
var t_fixed := -1.0  ## previews: a fixed point on the timeline (0..1)
var _des := {}
var _note := "—"
var _secs := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(200, 124)
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true


## {} with a note ("reading your LAU's curve…", "no LAU yet", "—") or a Tardigrade design.
func apply(des: Dictionary, note: String = "—") -> void:
	_des = des
	_note = note
	tooltip_text = _tooltip()
	queue_redraw()


## TardigradeBook delivers here when this wallet's design lands.
func set_tardigrade(des: Dictionary) -> void:
	apply(des)
	designed.emit(des)


func stage_line() -> String:
	if _des.is_empty():
		return _note
	return "%s · block %d" % [LauEvolution.stage_name(_t()), int(_des.get("block", -1))]


func _t() -> float:
	return t_fixed if t_fixed >= 0.0 else fposmod(_secs, LauEvolution.SECONDS) / LauEvolution.SECONDS


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _des.is_empty() and t_fixed < 0.0:
		_secs += delta
		queue_redraw()


func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), BG)
	var c := sz * 0.5
	draw_arc(c, sz.y * 0.42, 0, TAU, 64, Color(1, 1, 1, 0.035), 1.0, true)
	draw_arc(c, sz.y * 0.22, 0, TAU, 48, Color(1, 1, 1, 0.035), 1.0, true)
	var font := get_theme_default_font()
	if _des.is_empty():
		var fs := DeepFieldTheme.FS_CAPTION
		draw_string(font, Vector2(0, c.y + fs * 0.35), _note, HORIZONTAL_ALIGNMENT_CENTER, sz.x, fs, Color(1, 1, 1, 0.5))
		return
	var t := _t()
	var m := LauEvolution.morph(t)
	var cam := LauEvolution.camera(t)
	var breathe := LauEvolution.breathe(_des, _secs) if LauEvolution.warp(t) > 0.0 else 1.0
	var layers: Array = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for layer in 3:
		var pts := PackedVector2Array()
		for p in LauEvolution.points(_des, t, layer, N):
			var q := LauEvolution.project(p * breathe, cam)
			pts.append(q)
			lo = lo.min(q)
			hi = hi.max(q)
		layers.append(pts)
	var box := hi - lo
	var k := minf(sz.x * 0.85 / maxf(box.x, 1.0), sz.y * 0.85 / maxf(box.y, 1.0))
	var her: Color = _des.get("color", Color.WHITE)
	for layer in 3:
		var raw: PackedVector2Array = layers[layer]
		var pts := PackedVector2Array()
		for q in raw:
			pts.append(c + q * k)
		pts.append(pts[0])
		var cols := PackedColorArray()
		var shade := PackedVector2Array()  # each point's normal, for her shadow and highlight
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var tv := (b - a)
			var nv := Vector2(-tv.y, tv.x).normalized() if tv.length() > 0.0001 else Vector2.ZERO
			shade.append(nv)
			var dotv := maxf(0.2, nv.x * 0.707 + nv.y * 0.707)
			cols.append(her.lerp(Color(CUTICLE.r * dotv, CUTICLE.g * dotv, CUTICLE.b * dotv), m))
		var wbase := 2.0 if layer == 1 else 1.0
		var wtarget := 4.0 if layer == 1 else 2.0
		var lw := lerpf(wbase, wtarget, m) * clampf(sz.y / 185.0, 0.5, 1.5)
		if m > 0.02:
			var sh := PackedVector2Array()
			var hl := PackedVector2Array()
			for i in pts.size():
				sh.append(pts[i] + shade[i] * 1.2)
				hl.append(pts[i] - shade[i] * 1.2)
			draw_polyline(sh, Color(0, 0, 0, 140.0 / 255.0 * m), lw, true)
			draw_polyline(hl, Color(1, 1, 1, 90.0 / 255.0 * m), lw, true)
		draw_polyline_colors(pts, cols, lw, true)
	var fs2 := DeepFieldTheme.FS_MIN
	draw_string(font, Vector2(6, sz.y - 6), LauEvolution.stage_name(t), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 12, fs2, Color(1, 1, 1, 0.55))


func _tooltip() -> String:
	if _des.is_empty():
		return "Your LAU's curve becoming your body: %s" % _note
	return ("Your LAU %s, read at block %d. Her timeline (yi_lau_evolution_dashboard.html): a YI Lissajous from your " +
		"registers (fx 1 + Channel %% 5 = %d, fy 1 + Dynamo %% 5 = %d, fz 1 + Foundation %% 5 = %d) morphs into your LAU's " +
		"hypotrochoid (R %d, r %d, d %d), aligns, and becomes the plush teddy bear you walk as (her Tardibear); her gallery's anatomy warp and " +
		"breathing at the end. Her formulas and camera; the cuticle shading is ours.") % [String(_des.get("lau", "")),
		int(_des.get("block", -1)), int(_des.get("fx", 1)), int(_des.get("fy", 1)), int(_des.get("fz", 1)), int(_des["R"]),
		int(_des["r"]), int(_des["d"])]
