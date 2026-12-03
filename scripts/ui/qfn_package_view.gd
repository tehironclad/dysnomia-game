class_name QfnPackageView
extends Control
## WP 10.5: a reactor package (QfnReactor.build's result) drawn small, after her body proof: the night body with
## its cyan edge, sixteen pads in her pin order (north 1–4 west→east, east 5–8 north→south, south 9–12 east→west,
## west 13–16 south→north) lit by each pad's own level, the pin-1 dot north-west, and the die paddle in its laminate.
## Before a read, or after a failed one: dim outlines and "—". Nothing is drawn from a number that was not read.
## Text goes in the labels beside it (IdentityCard), never under DeepFieldTheme.FS_MIN.

var d: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_PASS


func apply(p_d: Dictionary) -> void:
	d = p_d
	queue_redraw()


## Where pad `i` (0–3) of `side` sits in a box of side `s` (her layout), as a Rect2.
static func pad_rect(side: String, i: int, s: float) -> Rect2:
	var ps := s * 0.12
	var t := s * (0.5 + 0.1265 * (i - 1.5))  # her 25.3 / 200 pitch
	var lo := s * 0.17 - ps * 0.5
	var hi := s * 0.83 - ps * 0.5
	match side:
		"north":
			return Rect2(t - ps * 0.5, lo, ps, ps)
		"east":
			return Rect2(hi, t - ps * 0.5, ps, ps)
		"south":
			return Rect2(s - t - ps * 0.5, hi, ps, ps)
		_:
			return Rect2(lo, s - t - ps * 0.5, ps, ps)


func _draw() -> void:
	var s := size.x
	var font := ThemeDB.fallback_font
	var body := Rect2(Vector2(s * 0.17, s * 0.17), Vector2(s * 0.66, s * 0.66))
	draw_rect(body, QfnPackage.BODY[1])
	draw_rect(body.grow(-s * 0.02), QfnPackage.BODY[0])
	draw_rect(body, QfnPackage.EDGE, false, 1.0)
	var levels := {}
	for p in d.get("pins", []):
		levels[int(p.pin)] = p.level
	for b in QfnPackage.BANKS:
		var side: String = b.side
		for i in 4:
			var r := pad_rect(side, i, s)
			var lvl = levels.get(int(b.pins[i]))
			if lvl == null:
				draw_rect(r, QfnBody.PIN_DIM, false, 1.0)
				continue
			var c: Color = QfnPackage.BANK_NEON[side]
			draw_rect(r, Color(c, 0.22 + 0.26 * int(lvl)))
			draw_rect(r, c, false, 1.0)
	draw_circle(Vector2(s * 0.21, s * 0.21), s * 0.018, QfnPackage.PIN1)
	var die := Rect2(Vector2(s * 0.34, s * 0.34), Vector2(s * 0.32, s * 0.32))
	if bool(d.get("measured", false)):
		var f: Array = QfnPackage.FOIL[String(d.material)]
		draw_rect(die, f[0])
		draw_rect(die.grow(-s * 0.025), f[2])
		draw_rect(die, f[1], false, 1.0)
	else:
		draw_rect(die, Color(QfnBody.PIN_DIM, 0.35), false, 1.0)
		draw_string(font, Vector2(die.position.x, die.get_center().y + 6), "—", HORIZONTAL_ALIGNMENT_CENTER, die.size.x, DeepFieldTheme.FS_MIN, QfnBody.PIN_DIM)
