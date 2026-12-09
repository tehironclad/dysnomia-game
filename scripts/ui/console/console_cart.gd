class_name ConsoleCart
extends Control
## One cartridge in its slot, the console's row mark (WP 17.5): the library drawn as cartridges in slots, from Maria's
## Biomimetic video (her cartridge platform). The shell is the game's group colour on its label; the lamp on its
## spine is lit when the game is in the QING you would play in, hollow when it is elsewhere, a dash when unmeasured.
## Drawn, no texture; it never says more than the row's status.

const SIZE := Vector2(40, 48)

## Each group's label colour (GameLibrary.GROUPS order): ours, to tell the shelves apart.
const LABEL := {
	"today": Color("#ffd27a"), "arcade": Color("#7dd3fc"), "tables": Color("#86efac"), "fair": Color("#f9a8d4"),
	"sky": Color("#c4b5fd"), "pad": Color("#fdba74"), "hers": Color("#5eead4"), "site": Color("#cbd5e1"),
}

var group := ""
var state := "unknown"   ## here | elsewhere | unknown
var lit := Color("#64e3a8")
var away := Color("#f9a8d4")


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := SIZE.x
	var h := SIZE.y
	# the slot it sits in: a dark mouth, the cartridge's lower part down in it
	draw_rect(Rect2(1, h - 14, w - 2, 13), Color(0, 0, 0, 0.55))
	draw_line(Vector2(1, h - 14), Vector2(w - 1, h - 14), Color(1, 1, 1, 0.18), 1.0)
	# the shell: notched top corners, ridges for the grip
	var shell := PackedVector2Array([Vector2(7, 2), Vector2(w - 7, 2), Vector2(w - 3, 6), Vector2(w - 3, h - 8),
		Vector2(3, h - 8), Vector2(3, 6)])
	var body := Color("#1b2433") if state != "elsewhere" else Color("#161b24")
	draw_colored_polygon(shell, body)
	var edge := PackedVector2Array(shell)
	edge.append(shell[0])
	draw_polyline(edge, Color(1, 1, 1, 0.22), 1.0, true)
	for k in 3:
		draw_line(Vector2(8, 6 + k * 3), Vector2(w - 8, 6 + k * 3), Color(1, 1, 1, 0.10), 1.0)
	# the label in the group's colour (dimmed when the game is elsewhere)
	var c: Color = LABEL.get(group, Color("#cbd5e1"))
	if state == "elsewhere":
		c = c.darkened(0.55)
	draw_rect(Rect2(7, 16, w - 14, h - 30), c.darkened(0.15))
	draw_rect(Rect2(7, 16, w - 14, 3), c.lightened(0.25))
	# the lamp: lit here, a hollow ring elsewhere, a dash unmeasured
	var at := Vector2(w * 0.5, h - 4)
	match state:
		"here":
			draw_circle(at, 4.5, Color(lit, 0.25))
			draw_circle(at, 2.5, lit)
		"elsewhere":
			draw_arc(at, 2.6, 0.0, TAU, 16, away, 1.2, true)
		_:
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), DeepFieldTheme.MUTED, 1.5)
