class_name LauSigilView
extends Control
## Draws a LAU's YI sigil (LauSigil): the Shio as the large ice figure, the Rod in gold and the Cone,
## its mirror, in magenta, with a legend naming each and its address, so the owner can pick out
## their Shio and both Sha. Before a read, or after a failed one, it shows "—" and draws nothing.

var data: Dictionary = {}  ## LauSigil.read's result
var _curves: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(96, 120)
	mouse_filter = Control.MOUSE_FILTER_PASS


func apply(p_data: Dictionary) -> void:
	data = p_data
	_curves = LauSigil.params(String(data.get("shio", "")), String(data.get("rod", "")), String(data.get("cone", ""))) if bool(data.get("ok", false)) else {}
	tooltip_text = _tooltip()
	queue_redraw()


func _tooltip() -> String:
	if not bool(data.get("ok", false)):
		return "Your LAU's sigil: — (%s)" % String(data.get("error", "not read yet"))
	var t := "Your LAU's YI sigil, block %d. Each stroke comes from one address:\n" % int(data["block"])
	for k in ["shio", "rod", "cone"]:
		var c: Dictionary = _curves[k]
		t += "%s  %s  (R %d, r %d, d %d)\n" % [k.to_upper(), data[k], c["R"], c["r"], c["d"]]
	return t + "Shio = LAU.On().Shio · Rod, Cone = SHIO.Rho() (the Cone drawn as the Rod's mirror)."


func _draw() -> void:
	var box := Vector2(size.x, size.x)
	draw_rect(Rect2(Vector2.ZERO, box), Color(0.02, 0.025, 0.04, 0.9))
	var font := ThemeDB.fallback_font
	if _curves.is_empty():
		draw_string(font, Vector2(0, box.y * 0.5 + 6), "—", HORIZONTAL_ALIGNMENT_CENTER, box.x, 18, Color("#5d6578"))
		return
	var colors := {"shio": LauSigil.SHIO_COLOR, "rod": LauSigil.ROD_COLOR, "cone": LauSigil.CONE_COLOR}
	var st := LauSigil.strokes(_curves, box.x, 60)
	for k in ["shio", "rod", "cone"]:
		draw_polyline(st[k], Color(colors[k], 0.22), 2.6, true)
		draw_polyline(st[k], colors[k], 1.0, true)
	# The legend: the three names spread across the width, under the picture.
	var names := [["SHIO", LauSigil.SHIO_COLOR], ["ROD", LauSigil.ROD_COLOR], ["CONE", LauSigil.CONE_COLOR]]
	var w := box.x / names.size()
	for i in names.size():
		draw_string(font, Vector2(w * i, box.y + 12), names[i][0], HORIZONTAL_ALIGNMENT_CENTER, w, 9, names[i][1])
