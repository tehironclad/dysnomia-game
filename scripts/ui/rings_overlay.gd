class_name RingsOverlay
extends Control
## The Field's Rings I–V overlay (WP 9.9): VOID at the centre, five rings outward, every contract
## named on its ring. Deployed names are lit; latent ones (WORLD, WAR, VITUS, H2O, GWAT) are drawn
## unlit with "not deployed" until their verified addresses exist (DysnomiaRings.state).

const LIT := Color("#a8e6ff")
const GOLD := Color("#ffd36b")
const DARK := Color("#5d6578")

var _t := 0.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func toggle() -> void:
	visible = not visible
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var c := size * 0.5
	var step := minf(size.x, size.y) * 0.085
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.02, 0.55))
	# The Kronecker point.
	draw_circle(c, 5.0 + sin(_t * 2.0), GOLD)
	draw_string(font, c + Vector2(-110, -14), "VOID · K⁰ = [1]", HORIZONTAL_ALIGNMENT_CENTER, 220, DeepFieldTheme.FS_CAPTION, GOLD)
	var rings: Array = DysnomiaRings.RINGS
	for k in rings.size():
		var ring: Dictionary = rings[k]
		var r := step * (k + 1.3)
		var dark := DysnomiaRings.ring_latent(ring)
		var col := DARK if dark else LIT
		if dark:
			for s in 48:  # unlit: a dashed ring
				if s % 2 == 0:
					draw_arc(c, r, TAU * s / 48.0, TAU * (s + 1) / 48.0, 4, Color(DARK, 0.7), 1.0, true)
		else:
			draw_arc(c, r, 0, TAU, 96, Color(col, 0.45), 1.2, true)
		var names: Array = ring["names"]
		# The ring's own label sits on its line, in the gap before its first name (near the top,
		# clear of the Field's list on the left); it turns with the names.
		var spin := _t * 0.02 * (1 if k % 2 == 0 else -1)
		var la := -PI * 0.5 + TAU * (0.5 * (k % 2) - 0.5) / maxi(names.size(), 1) + spin
		var lp := c + Vector2(cos(la), sin(la)) * r
		draw_rect(Rect2(lp - Vector2(40, 13), Vector2(80, 24)), Color(0.0, 0.0, 0.02, 0.85))
		draw_string(font, lp + Vector2(-40, 6), "RING %s" % ring["n"], HORIZONTAL_ALIGNMENT_CENTER, 80, DeepFieldTheme.FS_MIN, col)
		for i in names.size():
			var nm: String = names[i]
			if nm == "VOID":
				continue  # drawn at the centre
			var a := -PI * 0.5 + TAU * (i + 0.5 * (k % 2)) / names.size() + spin
			var p := c + Vector2(cos(a), sin(a)) * r
			var live := DysnomiaRings.state(nm) == "live"
			draw_circle(p, 3.0, LIT if live else Color(0, 0, 0))
			if not live:
				draw_arc(p, 3.0, 0, TAU, 12, DARK, 1.0, true)
			draw_string(font, p + Vector2(-90, -8), nm, HORIZONTAL_ALIGNMENT_CENTER, 180, DeepFieldTheme.FS_MIN, LIT if live else DARK)
			if not live:
				draw_string(font, p + Vector2(-90, 22), "not deployed", HORIZONTAL_ALIGNMENT_CENTER, 180, DeepFieldTheme.FS_MIN, DARK)
	draw_string(font, Vector2(24, size.y - 96), "RINGS I–V · " + DysnomiaRings.SOURCE, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 48, DeepFieldTheme.FS_MIN, DeepFieldTheme.MUTED)
	var key := ControlsHelp.key_of("field_rings")
	draw_string(font, Vector2(24, size.y - 70), "lit = deployed · dark = not deployed (lights when its address is verified) · %s close" % key, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 48, DeepFieldTheme.FS_MIN, DeepFieldTheme.MUTED)
