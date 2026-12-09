class_name ConsoleKiosk
extends Node3D
## The console as a cabinet in the arcade (WP 18.1, LEARNINGS §108): a lectern by the door whose slanted top is the
## library drawn as cartridges in slots (Maria's Biomimetic video: her cartridge platform), one row a shelf in the
## shelf's label colour (ConsoleCart.LABEL), as many cartridges as the shelf has games (GameLibrary.entries()). Use at
## it opens the console (ConsoleGo), the same panel as /games and the Esc menu's "Games". Nothing here pays.

const W := 1.7      ## m across the top
const D := 0.8      ## m deep
const H := 1.05     ## m to the top's front edge
const TILT := 22.0  ## degrees the top leans back toward you
const REACH := 1.6  ## m from its front at which Use opens it

var front := Vector3.ZERO  ## where you stand to use it (world)


## Builds it at `xf` (local −Z faces the room: you stand in front of it, at local +Z). `accent`: the room's lit edge.
func build(xf: Transform3D, accent: Color) -> void:
	transform = xf
	name = "ConsoleKiosk"
	var body := GamesPlace.mat(Color(0.11, 0.1, 0.16), 0.4, 0.45)
	GamesPlace.box(self, Vector3(W, H - 0.1, D), Vector3(0, (H - 0.1) * 0.5, 0), body, true)
	GamesPlace.box(self, Vector3(W + 0.06, 0.04, D + 0.06), Vector3(0, 0.02, 0), GamesPlace.glow(accent, 1.4))
	for sx in [-1.0, 1.0]:  # lit corner edges (hairlines), so it reads in the dark room
		GamesPlace.box(self, Vector3(0.02, H - 0.12, 0.02), Vector3(sx * (W * 0.5 + 0.005), (H - 0.1) * 0.5, D * 0.5 + 0.005), GamesPlace.glow(accent, 1.6))
	# the marquee at the back: the name you see from the door
	var mq := 0.42
	GamesPlace.box(self, Vector3(W, mq + 0.5, 0.08), Vector3(0, H + 0.25 + mq * 0.5, -D * 0.5 + 0.04), body)
	GamesPlace.box(self, Vector3(W - 0.1, mq - 0.06, 0.01), Vector3(0, H + 0.5 + mq * 0.5, -D * 0.5 + 0.085),
		GamesPlace.glow(accent.darkened(0.78), 1.0))
	GamesPlace.box(self, Vector3(W, 0.025, 0.02), Vector3(0, H + 0.5 + mq, -D * 0.5 + 0.09), GamesPlace.glow(accent, 2.0))
	# the slanted top: a dark deck leaning back, the shelves' rows of cartridges in their slots on it
	var top := Node3D.new()
	top.position = Vector3(0, H, 0)
	top.rotation_degrees.x = TILT
	add_child(top)
	GamesPlace.box(top, Vector3(W, 0.06, D), Vector3(0, -0.03, 0), GamesPlace.mat(Color(0.02, 0.02, 0.03), 0.35, 0.5))
	GamesPlace.box(top, Vector3(W - 0.06, 0.004, D - 0.06), Vector3(0, 0.001, 0), GamesPlace.glow(accent.darkened(0.85), 1.0))  # a faint bed
	var counts := shelf_counts()
	var rows: Array = counts.keys()
	var pitch := (D - 0.16) / maxf(1.0, rows.size())
	for r in rows.size():
		var g := String(rows[r])
		var n := int(counts[g])
		var z := -D * 0.5 + 0.1 + pitch * (r + 0.5)
		var c: Color = ConsoleCart.LABEL.get(g, Color(0.8, 0.82, 0.86))
		GamesPlace.box(top, Vector3(W - 0.12, 0.008, pitch * 0.82), Vector3(0, 0.004, z), GamesPlace.mat(Color(0, 0, 0), 0.9))  # the slot
		var cols := mini(n, 16)
		var cw := (W - 0.2) / 16.0
		for k in cols:
			var x := -W * 0.5 + 0.1 + cw * (k + 0.5)
			GamesPlace.box(top, Vector3(cw * 0.8, 0.04, pitch * 0.7), Vector3(x, 0.024, z), GamesPlace.mat(Color(0.2, 0.23, 0.3), 0.45, 0.25))
			GamesPlace.box(top, Vector3(cw * 0.64, 0.002, pitch * 0.36), Vector3(x, 0.045, z - pitch * 0.08), GamesPlace.glow(c, 1.3))
	# the front's lamp strip and its sign
	GamesPlace.box(self, Vector3(W - 0.1, 0.03, 0.02), Vector3(0, H - 0.2, D * 0.5 + 0.01), GamesPlace.glow(accent, 2.0))
	var sign := Label3D.new()
	sign.text = "THE CONSOLE"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 48
	sign.pixel_size = 0.0034
	sign.modulate = accent.lerp(Color.WHITE, 0.55)
	sign.outline_size = 8
	sign.outline_modulate = Color(0, 0, 0, 0.8)
	sign.position = Vector3(0, H + 0.5 + mq * 0.5, -D * 0.5 + 0.1)
	add_child(sign)
	var sub := Label3D.new()
	sub.text = "EVERY GAME IN TOWN\nGo walks you there"
	sub.font = DeepFieldTheme.mono_font()
	sub.font_size = 20
	sub.pixel_size = 0.0045
	sub.line_spacing = 6.0
	sub.modulate = Color(0.78, 0.8, 0.86)
	sub.outline_size = 6
	sub.outline_modulate = Color(0, 0, 0, 0.8)
	sub.position = Vector3(0, H - 0.4, D * 0.5 + 0.02)
	add_child(sub)
	front = xf * Vector3(0, 0, D * 0.5 + 0.7)


## How many games each shelf holds, in the shelves' order (GameLibrary.GROUPS).
static func shelf_counts() -> Dictionary:
	var out := {}
	for g in GameLibrary.GROUPS:
		out[String(g["id"])] = 0
	for e in GameLibrary.entries():
		var g := String(e["group"])
		out[g] = int(out.get(g, 0)) + 1
	for g in out.keys():
		if int(out[g]) == 0:
			out.erase(g)
	return out
