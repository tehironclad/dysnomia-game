class_name WagonView
extends VBoxContainer
## Your wagon, drawn (Phase 13.2, LEARNINGS §68): the four Beat holdings as its four wheels (Wagon, pure). A sound wheel
## turns in its token's colour; a cracked one is amber with a split; a wheel that is off is an empty dashed ring; an
## unread one is grey, never off. Under it, one line per wheel and its fix: "buy" opens the Swap Hall's panel (PulseX)
## preset to the token, "place" opens "Where to keep it" preset wallet → LAU (ReactorMoves). Nothing here writes: those
## panels keep the write rule. The look (a wagon, the colours) is ours.

signal fix(key: String, kind: String)

## The wheels' colours (ours), and where each stands: near rear, near front, far rear, far front.
const TINT := {"fomalhaute": Color("#7dd3fc"), "fornax": Color("#fb923c"), "tethys": Color("#a78bfa"), "qzu": Color("#64e3a8")}
const AMBER := Color("#ffd27a")
const RED := Color("#ff6b6b")
const GREY := Color("#5d6578")

var wagon := {}
var _head: Label
var _canvas: Control
var _rows: VBoxContainer
var _spin := 0.0


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "YOUR WAGON · THE FOUR WHEELS BEAT NEEDS"
	add_child(title)
	_head = Label.new()
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.custom_minimum_size = Vector2(540, 0)
	add_child(_head)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(540, 150)
	_canvas.draw.connect(_draw_wagon)
	add_child(_canvas)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	add_child(_rows)


func _process(delta: float) -> void:
	if bool(wagon.get("rolls", false)) and is_visible_in_tree():
		_spin += delta * 1.6
		_canvas.queue_redraw()


## Show a wagon (Wagon.of). Rebuilds the rows; the drawing follows.
func show_wagon(w: Dictionary) -> void:
	wagon = w
	_head.text = String(w.get("headline", ""))
	var st := String(w.get("state", ""))
	_head.add_theme_color_override("font_color", Color("#7dffb0") if st == "ready" else (AMBER if st in ["fragile", "stuck", "blocked"]
		else DeepFieldTheme.INK))
	for c in _rows.get_children():
		c.queue_free()
	# All four sound: the drawing says it; the rows would only repeat it.
	_rows.visible = Wagon.count(w.get("wheels", []))["sound"] < 4
	for wh in w.get("wheels", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var l := Label.new()
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(340, 0)
		var mark: String = {"sound": "✓", "cracked": "~", "off": "✗", "grey": "—"}.get(String(wh["state"]), "—")
		l.text = "%s %s · %s%s" % [mark, wh["name"], wh["where"], "" if wh["state"] == "sound" else " · " + String(wh["detail"])]
		l.add_theme_color_override("font_color", _col(wh).lightened(0.25) if wh["state"] != "grey" else DeepFieldTheme.MUTED)
		row.add_child(l)
		var kind := String(wh["fix"])
		if kind != "":
			var b := Button.new()
			b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			b.text = ("Buy %s" % wh["name"]) if kind == "buy" else ("Put %s on your LAU" % wh["name"])
			b.tooltip_text = "PLS → %s on PulseX (the Swap Hall's panel): quoted, simulated, signed by you, the receipt read." % wh["name"] \
				if kind == "buy" else "Wallet → LAU through the token's own transfer; the Transfer log is checked, then re-read."
			b.pressed.connect(func(): fix.emit(String(wh["key"]), kind))
			row.add_child(b)
		_rows.add_child(row)
	var fixable := 0
	for wh in w.get("wheels", []):
		if String(wh["fix"]) != "":
			fixable += 1
	if fixable > 0:  # WP 16.1: one panel with every wheel's exact steps (WagonShopPanel)
		var all_b := Button.new()
		all_b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		all_b.text = "Fix the wagon… (%d wheel%s, exact amounts)" % [fixable, "" if fixable == 1 else "s"]
		all_b.tooltip_text = "Every off wheel's steps in one panel: buy the shortfall on PulseX, put it on your LAU; each its own transaction."
		all_b.pressed.connect(func(): fix.emit("", "all"))
		_rows.add_child(all_b)
	_canvas.queue_redraw()


func _col(wh: Dictionary) -> Color:
	match String(wh["state"]):
		"sound": return TINT.get(wh["key"], DeepFieldTheme.ICE)
		"cracked": return AMBER
		"off": return RED
	return GREY


## Where each wheel stands on the canvas: [centre, radius, far].
func _spots(sz: Vector2) -> Array:
	var r := minf(sz.y * 0.23, 34.0)
	var base := sz.y - r - DeepFieldTheme.FS_CAPTION - 6.0
	var x0 := sz.x * 0.5 - 190.0
	return [[Vector2(x0, base), r, false], [Vector2(x0 + 300.0, base), r, false],
		[Vector2(x0 + 78.0, base - 22.0), r * 0.8, true], [Vector2(x0 + 378.0, base - 22.0), r * 0.8, true]]


func _draw_wagon() -> void:
	var sz := _canvas.size
	var ws: Array = wagon.get("wheels", [])
	if ws.size() != 4:
		return
	var spots := _spots(sz)
	var font := get_theme_default_font()
	var fs := DeepFieldTheme.FS_CAPTION
	# Far wheels first, then the bed, then the near wheels in front of it.
	for i in [2, 3]:
		_wheel(spots[i][0], spots[i][1], ws[i], true)
	var bed_l: float = spots[0][0].x - 34.0
	var bed_r: float = spots[3][0].x + 10.0
	var bed_y: float = spots[0][0].y - spots[0][1] - 30.0
	var bed := Rect2(Vector2(bed_l, bed_y), Vector2(bed_r - bed_l, 30.0))
	var ink := DeepFieldTheme.ICE if bool(wagon.get("rolls", false)) else DeepFieldTheme.MUTED
	_canvas.draw_rect(bed, Color(0.06, 0.08, 0.13, 0.95))
	_canvas.draw_rect(bed, ink, false, 1.5)
	for k in range(1, 6):
		var x := bed_l + bed.size.x * k / 6.0
		_canvas.draw_line(Vector2(x, bed_y + 4), Vector2(x, bed_y + 26), DeepFieldTheme.HAIRLINE_STRONG, 1.0)
	# The tongue, out front.
	_canvas.draw_line(Vector2(bed_r, bed_y + 22), Vector2(minf(bed_r + 60.0, sz.x - 4.0), bed_y + 40), ink, 2.0)
	for i in [0, 1]:
		_canvas.draw_line(spots[i][0], Vector2(spots[i][0].x, bed_y + 30), ink, 2.0)
		_wheel(spots[i][0], spots[i][1], ws[i], false)
	# Names: near wheels below the bed's line, far wheels above the bed.
	for i in 4:
		var c: Vector2 = spots[i][0]
		var txt := String(ws[i]["name"])
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y: float = (bed_y - 6.0) if spots[i][2] else (c.y + spots[i][1] + fs)
		var x: float = c.x - tw * 0.5
		_canvas.draw_string(font, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _col(ws[i]).lightened(0.2))


func _wheel(c: Vector2, r: float, wh: Dictionary, far: bool) -> void:
	var col := _col(wh)
	if far:
		col = col.darkened(0.35)
	match String(wh["state"]):
		"off":
			# An empty place: a dashed ring where the wheel should be.
			var n := 20
			for k in n:
				if k % 2 == 0:
					var a0 := TAU * k / n
					_canvas.draw_arc(c, r, a0, a0 + TAU / n, 4, col, 2.0)
			return
		"grey":
			_canvas.draw_circle(c, r, Color(col, 0.18))
			_canvas.draw_arc(c, r, 0, TAU, 48, col, 2.0)
			return
	_canvas.draw_circle(c, r, Color(0.04, 0.05, 0.09, 1.0))
	_canvas.draw_arc(c, r, 0, TAU, 48, col, 4.0)
	_canvas.draw_arc(c, r * 0.18, 0, TAU, 16, col, 2.0)
	var spokes := 8
	for k in spokes:
		var a := _spin + TAU * k / spokes
		_canvas.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.18, c + Vector2(cos(a), sin(a)) * r * 0.94, col, 1.5)
	if wh["state"] == "cracked":
		# A split through the rim.
		var p := c + Vector2(r * 0.6, -r * 0.8)
		_canvas.draw_polyline(PackedVector2Array([p, p + Vector2(-6, 9), p + Vector2(2, 16), p + Vector2(-5, 26)]), Color("#030407"), 3.0)
