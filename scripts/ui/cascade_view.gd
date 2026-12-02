class_name CascadeView
extends Control
## The cascade drawn (WP 9.1): the nine hops left to right, QI → … → RING. A hop that returned a
## value is lit; one that didn't is dim with "—". A spark of charge runs outward from QI only as far
## as the chain answered (Cascade.reach): nothing moves without a read behind it.

const LIT := Color("#7fe9ff")
const SPARK := Color("#ffd36b")
const DIMC := Color("#5d6578")
const BAD := Color("#ffd27a")

var res: Dictionary = {}
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(500, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func apply(p_res: Dictionary) -> void:
	res = p_res
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if reach() > 0:
		queue_redraw()


func reach() -> int:
	return Cascade.reach(res.get("hops", [])) if res.get("ok", false) else 0


func node_pos(i: int) -> Vector2:
	var n := Cascade.HOPS.size()
	var x := 24.0 + (size.x - 48.0) * i / (n - 1)
	return Vector2(x, 40.0 - 14.0 * sin(PI * i / (n - 1)))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var n := Cascade.HOPS.size()
	var hops: Array = res.get("hops", [])
	var got := reach()
	for i in n - 1:
		var lit := i + 1 < got
		draw_line(node_pos(i), node_pos(i + 1), Color(LIT, 0.55) if lit else Color(DIMC, 0.5), 2.0 if lit else 1.0, true)
	for i in n:
		var h: Dictionary = Cascade.HOPS[i]
		var p := node_pos(i)
		var ok: bool = i < hops.size() and hops[i]["ok"]
		var col := LIT if ok else (BAD if i < hops.size() else DIMC)
		draw_circle(p, 7.0, Color(0.02, 0.025, 0.04))
		draw_arc(p, 7.0, 0, TAU, 24, col, 2.0 if ok else 1.0, true)
		if ok:
			draw_circle(p, 3.0, col)
		draw_string(font, p + Vector2(-30, 24), h["contract"], HORIZONTAL_ALIGNMENT_CENTER, 60, 10, col)
		var v := "—"
		if ok and not hops[i]["values"].is_empty():
			v = TokenFormat.group(String(hops[i]["values"][0][1]))
			if v.length() > 9:
				v = v.left(8) + "…"
		draw_string(font, p + Vector2(-34, 37), v, HORIZONTAL_ALIGNMENT_CENTER, 68, 9, col if ok else DIMC)
	# The spark: from QI along the hops that answered, then again.
	if got >= 2:
		var span := float(got - 1)
		var u := fmod(_t * 1.6, span + 0.6)
		if u <= span:
			var k := int(floor(u))
			var q := node_pos(k).lerp(node_pos(mini(k + 1, got - 1)), u - k)
			draw_circle(q, 6.0, Color(SPARK, 0.25))
			draw_circle(q, 3.0, SPARK)
	elif got == 1:
		draw_circle(node_pos(0), 5.0 + sin(_t * 6.0), Color(SPARK, 0.6))
