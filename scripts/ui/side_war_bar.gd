class_name SideWarBar
extends Control
## The war as one bar (WP 32.1; houses WP 33.1): a segment per side in its colour, most cells first (Raven and Eagle, then
## the standing houses), the even and the unread at the end in grey. Two sides: a tug of war, the leader's name on the left,
## the runner-up's on the right. Drawn from SideWar.tally only; with no tally (unread) it draws an empty frame and "—".

var tally: Dictionary = {}
var _shown: Array = []  ## each side's width as drawn (0…1), eased toward the read ones
var _want: Array = []
var _keys: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(260, 30)
	mouse_filter = Control.MOUSE_FILTER_PASS


## Pure: the segments [{key, share}] from a tally: sides with cells, most first, then "grey" for the even and unread.
static func segments(t: Dictionary) -> Array:
	var total := float(t.get("cells", 0))
	if total <= 0.0:
		return []
	var out: Array = []
	for k in t.get("order", []):
		var n := float(t["sides"][k]["cells"])
		if n > 0.0:
			out.append({"key": String(k), "share": n / total})
	var grey := float(t["even"]["cells"]) + float(t["unread"]["cells"])
	if grey > 0.0:
		out.append({"key": "grey", "share": grey / total})
	return out


func set_tally(t: Dictionary) -> void:
	tally = t
	var segs := segments(t)
	_keys = segs.map(func(s): return s["key"])
	_want = segs.map(func(s): return float(s["share"]))
	if _shown.size() != _want.size():
		_shown = _want.map(func(_x): return 1.0 / maxf(1.0, float(_want.size())))
	tooltip_text = SideWar.headline(t) if not t.is_empty() else "—"
	queue_redraw()


func _process(delta: float) -> void:
	var moving := false
	for i in _shown.size():
		if absf(_shown[i] - _want[i]) > 0.001:
			_shown[i] = lerpf(_shown[i], _want[i], minf(1.0, delta * 3.0))
			moving = true
	if moving:
		queue_redraw()


func _draw() -> void:
	var font := DeepFieldTheme.mono_font()
	var fs := DeepFieldTheme.FS_CAPTION
	var h := 12.0
	var y := size.y - h - 2.0
	var w := size.x
	draw_rect(Rect2(0, y, w, h), Color(0.08, 0.09, 0.12, 0.9))
	if _keys.is_empty():
		draw_rect(Rect2(0, y, w, h), Color(0.5, 0.55, 0.65, 0.5), false, 1.0)
		draw_string(font, Vector2(4, y - 3), "■ RAVEN   —   ◆ EAGLE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.7, 0.74, 0.8))
		return
	var x := 0.0
	var sum := 0.0
	for v in _shown:
		sum += float(v)
	for i in _keys.size():
		var sw := w * float(_shown[i]) / maxf(sum, 0.0001)
		var col: Color = Color(0.45, 0.48, 0.55, 0.6) if _keys[i] == "grey" else SideWar.color_of(String(_keys[i]))
		draw_rect(Rect2(x, y, sw, h), col)
		if i > 0:
			draw_line(Vector2(x, y), Vector2(x, y + h), Color(0, 0, 0, 0.6), 1.0)
		x += sw
	draw_line(Vector2(w * 0.5, y - 3), Vector2(w * 0.5, y + h + 2), Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(0, y, w, h), Color(1, 1, 1, 0.25), false, 1.0)
	var sides: Array = _keys.filter(func(k): return k != "grey")
	if sides.is_empty():
		return
	var a := String(sides[0])
	var left := "%s %s %d" % [SideWar.glyph_of(a), SideWar.title_of(a).to_upper(), int(tally["sides"][a]["cells"])]
	draw_string(font, Vector2(0, y - 3), left, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5 - 6, fs, SideWar.color_of(a).lightened(0.2))
	if sides.size() > 1:
		var b := String(sides[1])
		var more := sides.size() - 2
		var right := "%d %s %s%s" % [int(tally["sides"][b]["cells"]), SideWar.title_of(b).to_upper(), SideWar.glyph_of(b),
			(" +%d" % more) if more > 0 else ""]
		var rsz := font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, Vector2(maxf(w * 0.5 + 6, w - rsz.x), y - 3), right, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5 - 6, fs, SideWar.color_of(b).lightened(0.2))
