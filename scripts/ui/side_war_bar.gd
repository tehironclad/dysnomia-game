class_name SideWarBar
extends Control
## Raven against Eagle as a tug of war (WP 32.1): one bar, ■ Raven's cells from the left in its colour, ◆ Eagle's from the
## right in its own, the even and the unread between them in grey, the centre line marked. Drawn from SideWar.tally only;
## with no tally (unread) it draws an empty frame and "—". Its colours are the land tiles' (LandTiles.SIDE).

var tally: Dictionary = {}
var _shown := 0.0  ## Raven's share as drawn, eased toward the read one
var _want := 0.5


func _init() -> void:
	custom_minimum_size = Vector2(260, 30)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_tally(t: Dictionary) -> void:
	tally = t
	var r := float(t.get("raven", {}).get("cells", 0))
	var e := float(t.get("eagle", {}).get("cells", 0))
	_want = r / (r + e) if r + e > 0.0 else 0.5
	if _shown == 0.0:
		_shown = 0.5
	tooltip_text = SideWar.headline(t) if not t.is_empty() else "—"
	queue_redraw()


func _process(delta: float) -> void:
	if absf(_shown - _want) > 0.001:
		_shown = lerpf(_shown, _want, minf(1.0, delta * 3.0))
		queue_redraw()


func _draw() -> void:
	var font := DeepFieldTheme.mono_font()
	var fs := DeepFieldTheme.FS_CAPTION
	var h := 12.0
	var y := size.y - h - 2.0
	var w := size.x
	draw_rect(Rect2(0, y, w, h), Color(0.08, 0.09, 0.12, 0.9))
	if tally.is_empty() or int(tally.get("cells", 0)) == 0:
		draw_rect(Rect2(0, y, w, h), Color(0.5, 0.55, 0.65, 0.5), false, 1.0)
		draw_string(font, Vector2(4, y - 3), "■ RAVEN   —   ◆ EAGLE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.7, 0.74, 0.8))
		return
	var r := float(tally["raven"]["cells"])
	var e := float(tally["eagle"]["cells"])
	var grey := float(tally["even"]["cells"]) + float(tally["unread"]["cells"])
	var total := r + e + grey
	var rw := w * (r / total) if total > 0 else 0.0
	var ew := w * (e / total) if total > 0 else 0.0
	# ease only the split between the two sides; the grey keeps its share
	var both := rw + ew
	rw = both * _shown
	ew = both - rw
	draw_rect(Rect2(0, y, rw, h), LandTiles.SIDE["raven"])
	draw_rect(Rect2(w - ew, y, ew, h), LandTiles.SIDE["eagle"])
	if w - ew - rw > 0.5:
		draw_rect(Rect2(rw, y, w - ew - rw, h), Color(0.45, 0.48, 0.55, 0.6))
	draw_line(Vector2(w * 0.5, y - 3), Vector2(w * 0.5, y + h + 2), Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(0, y, w, h), Color(1, 1, 1, 0.25), false, 1.0)
	var left := "■ RAVEN %d" % int(r)
	var right := "%d EAGLE ◆" % int(e)
	draw_string(font, Vector2(0, y - 3), left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LandTiles.SIDE["raven"].lightened(0.2))
	var rsz := font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font, Vector2(w - rsz.x, y - 3), right, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LandTiles.SIDE["eagle"].lightened(0.2))
