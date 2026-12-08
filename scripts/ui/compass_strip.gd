class_name CompassStrip
extends Control
## A compass strip (2026-11-29): the cardinal points and the territory's places
## (the Core, the Void, the arcade, the pad, the fair, the exchanges…) laid out by
## their bearing from the camera's heading, each with its distance, so a newcomer
## always knows where things are. Drawn with `_draw`; redrawn a few times a
## second, only when the heading or the position moved.
##
## Bearings: 0 = north = -Z, 90 = east = +X (world axes; Neighbours uses the same).

const SPAN_DEG := 180.0           ## the strip shows this much of the horizon
const REFRESH_S := 0.1
const CARDINALS := [["N", 0.0], ["NE", 45.0], ["E", 90.0], ["SE", 135.0], ["S", 180.0], ["SW", 225.0], ["W", 270.0], ["NW", 315.0]]

signal place_clicked(name: String, at: Vector2)  ## a place's label clicked (the mouse must be free: the Esc menu)

var places: Array = []           ## [{name, at: Vector2 (world x, z)}]
var _drawn: Array = []           ## [{name, at, x0, x1}] the labels as last drawn, for clicks
var _heading := 0.0
var _eye := Vector3.ZERO
var _t := 0.0
var _font: Font
var _hidden_by_user := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click on a place's label walks there
	tooltip_text = "With the mouse free (Esc), click a place to walk there."
	_font = DeepFieldTheme.mono_font()
	custom_minimum_size = Vector2(HudLayout.COMPASS_W, HudLayout.COMPASS_H)


## The places to show: [{name, at: Vector2}] in world x, z.
func set_places(list: Array) -> void:
	places = list.duplicate()
	queue_redraw()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = REFRESH_S
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var f := -cam.global_transform.basis.z
	var h := heading_of(Vector2(f.x, f.z))
	if absf(angle_difference(deg_to_rad(h), deg_to_rad(_heading))) > deg_to_rad(0.5) or _eye.distance_to(cam.global_position) > 0.5:
		_heading = h
		_eye = cam.global_position
		queue_redraw()


## Pure: a compass heading (degrees, 0 = north = -Z, clockwise) of a horizontal direction (x, z).
static func heading_of(dir: Vector2) -> float:
	if dir.length() < 1e-6:
		return 0.0
	return fposmod(rad_to_deg(atan2(dir.x, -dir.y)), 360.0)


## Pure: the bearing from `from` to `to` (world x, z).
static func bearing(from: Vector2, to: Vector2) -> float:
	return heading_of(to - from)


## Pure: where on a strip `width` px wide a bearing sits for a heading; -1 when outside the span.
static func x_of(bearing_deg: float, heading_deg: float, width: float) -> float:
	var off := rad_to_deg(angle_difference(deg_to_rad(heading_deg), deg_to_rad(bearing_deg)))
	if absf(off) > SPAN_DEG * 0.5:
		return -1.0
	return width * 0.5 + off / SPAN_DEG * width


## Pure: which drawn label a click at `x` hits ([{name, at, x0, x1}]); {} for none.
static func hit(drawn: Array, x: float) -> Dictionary:
	for d in drawn:
		if x >= float(d["x0"]) and x <= float(d["x1"]):
			return d
	return {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := hit(_drawn, event.position.x)
		if not h.is_empty():
			accept_event()
			place_clicked.emit(String(h["name"]), h["at"])


## Pure: the labels to draw for places from an eye and heading: [{text, x, dist}], nearest first,
## overlapping ones dropped. `width` px, labels about `label_px` wide.
static func layout(list: Array, eye: Vector2, heading_deg: float, width: float, label_px: float) -> Array:
	var rows: Array = []
	for p in list:
		var at: Vector2 = p["at"]
		var d := eye.distance_to(at)
		var x := x_of(bearing(eye, at), heading_deg, width)
		if x < 0.0:
			continue
		var t := "%s %s" % [String(p["name"]), fmt_m(d)]
		if String(p.get("far_hint", "")) != "" and d > float(p.get("far_m", 0.0)):
			t += " · " + String(p["far_hint"])  # WP 15.3: "CORE 340 m · T post": the room's bar works from anywhere
		rows.append({"text": t, "x": x, "dist": d, "name": String(p["name"]), "at": at})
	rows.sort_custom(func(a, b): return a["dist"] < b["dist"])
	var out: Array = []
	for r in rows:
		var clash := false
		for o in out:
			if absf(float(o["x"]) - float(r["x"])) < label_px:
				clash = true
				break
		if not clash:
			out.append(r)
	return out


static func fmt_m(d: float) -> String:
	return "%d m" % int(round(d)) if d < 1000.0 else "%.1f km" % (d / 1000.0)


func _draw() -> void:
	var w := size.x
	var fs := DeepFieldTheme.FS_CAPTION
	var row1 := 16.0
	var row2 := row1 + fs + 4.0
	# The baseline with its centre mark (where you look).
	draw_line(Vector2(0, row1 + 4), Vector2(w, row1 + 4), DeepFieldTheme.HAIRLINE_STRONG, 1.0)
	draw_line(Vector2(w * 0.5, row1 - 2), Vector2(w * 0.5, row1 + 10), DeepFieldTheme.ICE, 2.0)
	for c in CARDINALS:
		var x := x_of(float(c[1]), _heading, w)
		if x < 0.0:
			continue
		var t := String(c[0])
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var major := t.length() == 1
		draw_string_outline(_font, Vector2(x - tw * 0.5, row1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
		draw_string(_font, Vector2(x - tw * 0.5, row1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DeepFieldTheme.INK if major else DeepFieldTheme.DIM)
	_drawn.clear()
	for r in layout(places, Vector2(_eye.x, _eye.z), _heading, w, 150.0):
		var t := String(r["text"])
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := clampf(float(r["x"]) - tw * 0.5, 0.0, w - tw)
		_drawn.append({"name": String(r["name"]), "at": r["at"], "x0": x, "x1": x + tw})
		draw_line(Vector2(float(r["x"]), row1 + 4), Vector2(float(r["x"]), row1 + 9), DeepFieldTheme.ICE, 1.0)
		draw_string_outline(_font, Vector2(x, row2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
		draw_string(_font, Vector2(x, row2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DeepFieldTheme.ICE)
