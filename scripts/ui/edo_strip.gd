class_name EdoStrip
extends Control
## WP 10.6: her EDO-22 lookup table (folio 193: 22 samples, paper #beb2a9 → copper #b2661a) as a strip of 22 cells,
## with a territory's detent (her card field, QING.Waat() mod 22) framed. No Waat read: hidden. Territory state only.
## WP 20.12: her shruti for the detent and its Ogham notch written under the strip (Edo22.SHRUTI, her Vol. 6 §39.1).

const STRIP_H := 12.0

var detent = null  ## 0–21, or null


func _init() -> void:
	custom_minimum_size = Vector2(0, STRIP_H + DeepFieldTheme.FS_CAPTION * 1.35)
	mouse_filter = Control.MOUSE_FILTER_PASS


func set_detent(d) -> void:
	detent = d
	visible = d != null
	tooltip_text = "" if d == null else ("EDO-22 detent %d of 22 = QING.Waat() mod 22 (her card field). " +
		"The strip is her folio 193 lookup table, 22 steps from paper to copper; the plateau's contour lines take this step. " +
		"Her shruti at this detent: %s (her Vol. 6 §39.1, Tivra at 0 … Kshobhini at 21).") % [int(d), Edo22.shruti(d)]
	queue_redraw()


func _draw() -> void:
	if detent == null:
		return
	var w := size.x / 22.0
	for i in 22:
		draw_rect(Rect2(i * w, 2.0, w + 0.5, STRIP_H - 4.0), QfnPackage.EDO22[i])
	var k := int(detent)
	draw_rect(Rect2(k * w - 1.0, 0.0, w + 2.0, STRIP_H), QfnPackage.EDGE, false, 2.0)
	var f := get_theme_default_font()
	var fs := DeepFieldTheme.FS_CAPTION
	var t := ""
	var tw := 0.0
	for c in ["EDO-22 · %d · her shruti %s" % [k, Edo22.shruti(k)], "%d · her shruti %s" % [k, Edo22.shruti(k)], Edo22.shruti(k)]:
		t = c  # the longest wording that fits the card (the tooltip has it all)
		tw = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw <= size.x:
			break
	var x := clampf(k * w + w * 0.5 - tw * 0.5, 0.0, maxf(0.0, size.x - tw))  # under the framed cell, kept inside
	draw_string(f, Vector2(x, STRIP_H + fs * 1.05), t, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, DeepFieldTheme.MUTED)
