class_name CrestView
extends Control
## A coat of arms drawn (WP 34.2): Crest's display list, the divisions clipped to the shield (Geometry2D), the charges over
## them, an edge of gold. Fits the control (the shield is 1 × 1.2). Empty arms draw nothing.

var arms: Dictionary = {}
var edge_px := 1.5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_arms(a: Dictionary) -> void:
	arms = a
	queue_redraw()


func show_side(side: String) -> void:
	show_arms(Crest.of_side(side))


func _draw() -> void:
	if arms.is_empty():
		return
	var s := minf(size.x / Crest.W, size.y / Crest.H)
	var off := Vector2((size.x - Crest.W * s) * 0.5, (size.y - Crest.H * s) * 0.5)
	var tf := func(p: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for v in p:
			out.append(off + v * s)
		return out
	var sh: PackedVector2Array = arms["shield"]
	draw_colored_polygon(tf.call(sh), arms["field"])
	for part in arms["parts"]:
		for clipped in Geometry2D.intersect_polygons(part["poly"], sh):
			draw_colored_polygon(tf.call(clipped), part["color"])
	for c in arms["charges"]:
		draw_colored_polygon(tf.call(c["poly"]), c["color"])
	var edge: PackedVector2Array = tf.call(sh)
	edge.append(edge[0])
	draw_polyline(edge, arms["edge"], edge_px, true)
