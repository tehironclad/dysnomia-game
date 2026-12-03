class_name EdoStrip
extends Control
## WP 10.6: her EDO-22 lookup table (folio 193: 22 samples, paper #beb2a9 → copper #b2661a) as a strip of 22 cells,
## with a territory's detent (her card field, QING.Waat() mod 22) framed. No Waat read: hidden. Territory state only.

var detent = null  ## 0–21, or null


func _init() -> void:
	custom_minimum_size = Vector2(0, 12)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_detent(d) -> void:
	detent = d
	visible = d != null
	tooltip_text = "" if d == null else ("EDO-22 detent %d of 22 = QING.Waat() mod 22 (her card field). " +
		"The strip is her folio 193 lookup table, 22 steps from paper to copper; the plateau's contour lines take this step.") % int(d)
	queue_redraw()


func _draw() -> void:
	if detent == null:
		return
	var w := size.x / 22.0
	for i in 22:
		draw_rect(Rect2(i * w, 2.0, w + 0.5, size.y - 4.0), QfnPackage.EDO22[i])
	var k := int(detent)
	draw_rect(Rect2(k * w - 1.0, 0.0, w + 2.0, size.y), QfnPackage.EDGE, false, 2.0)
