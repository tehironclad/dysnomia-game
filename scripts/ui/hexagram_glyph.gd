class_name HexagramGlyph
extends Control
## WP 19.1 (LEARNINGS §116): a territory's YI hexagram drawn as her six lines, bottom to top (HexagramLines): solid or
## broken, the lines its tier has reached lit in her paper-to-copper ink, the rest dim. Unread hexagram: hidden.

const INK := Color("#e8c58a")
const DIM := Color(0.55, 0.6, 0.7, 0.32)

var h: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(26, 24)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_hexagram(p_h: Dictionary) -> void:
	h = p_h
	visible = not h.is_empty()
	queue_redraw()


func _draw() -> void:
	if h.is_empty():
		return
	var ls: Array = h["lines"]
	var n := int(h["lit"])
	var gap := 2.0
	var bar := (size.y - gap * 5.0) / 6.0
	for i in ls.size():
		var y := size.y - (i + 1) * bar - i * gap  # line 1 at the bottom
		var c := INK if i < n else DIM
		if bool(ls[i]):
			draw_rect(Rect2(0.0, y, size.x, bar), c)
		else:
			var half := size.x * 0.4
			draw_rect(Rect2(0.0, y, half, bar), c)
			draw_rect(Rect2(size.x - half, y, half, bar), c)
