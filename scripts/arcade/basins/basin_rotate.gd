extends BasinGame
## Basin 5 · REFLEX: her "Mental Rotation @[simd] Rotor", Ogham Straif, the trabecular vault.
## Ours, after Shepard and Metzler (1971), flat: two shapes of five cells. Is the right one the left one TURNED (a
## quarter, a half, three quarters), or its MIRROR turned? Left = turned, right = mirrored. Shapes are never their own
## mirror (that would make both answers true). A wrong call or the clock costs one of three lives.

const CELLS := 5
const ROUND_S := 6.0
const SHOW_S := 0.9

var shape: Array = []  # [Vector2i]
var other: Array = []
var mirrored := false
var turns := 0
var left_t := 0.0
var show_t := 0.0
var verdict := ""
var rounds := 0
var _ai_wait := 0.0


func title() -> String:
	return "Basin 5 · Reflex"


func blurb() -> String:
	return "Turned, or mirrored? Turn the shape in your head."


func mark() -> int:
	return 300


func controls() -> Array:
	return [[ControlsHelp.key_of("move_left"), "the same shape, turned"], [ControlsHelp.key_of("move_right"), "its mirror"]]


func _init() -> void:
	basin = 5


func _reset() -> void:
	rounds = 0
	_ask()


## Pure: a shape's cells moved to start at (0, 0) and sorted (so equal shapes compare equal).
static func norm(cells: Array) -> Array:
	var mx := 999
	var my := 999
	for c in cells:
		mx = mini(mx, c.x)
		my = mini(my, c.y)
	var out: Array = []
	for c in cells:
		out.append(Vector2i(c.x - mx, c.y - my))
	out.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


static func turn(cells: Array, k: int) -> Array:
	var out := cells.duplicate()
	for t in posmod(k, 4):
		var r: Array = []
		for c in out:
			r.append(Vector2i(-c.y, c.x))
		out = r
	return norm(out)


static func mirror(cells: Array) -> Array:
	var r: Array = []
	for c in cells:
		r.append(Vector2i(-c.x, c.y))
	return norm(r)


## Pure: is a shape its own mirror under some turn (then "mirrored" would also be "turned")?
static func chiral(cells: Array) -> bool:
	var m := mirror(cells)
	for k in 4:
		if turn(cells, k) == m:
			return false
	return true


func _grow() -> Array:
	var cells: Array = [Vector2i(0, 0)]
	while cells.size() < CELLS:
		var c: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var n: Vector2i = c + [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][rng.randi_range(0, 3)]
		if not cells.has(n):
			cells.append(n)
	return norm(cells)


func _ask() -> void:
	rounds += 1
	shape = _grow()
	var tries := 0
	while not chiral(shape) and tries < 40:
		shape = _grow()
		tries += 1
	mirrored = rng.randf() < 0.5
	turns = rng.randi_range(1, 3)
	other = turn(mirror(shape) if mirrored else shape, turns)
	left_t = maxf(2.5, ROUND_S - rounds * 0.12)
	show_t = 0.0
	_ai_wait = 1.0 + ai_rng.randf() * 1.2


func _tick(dt: float) -> void:
	if show_t > 0.0:
		show_t -= dt
		if show_t <= 0.0:
			_ask()
		return
	left_t -= dt
	var pick := 0
	if pressed & IN_LEFT:
		pick = 1
	elif pressed & IN_RIGHT:
		pick = 2
	if pick == 0 and left_t > 0.0:
		return
	if pick != 0 and (pick == 2) == mirrored:
		score += 25 + int(left_t * 6.0)
		verdict = "RIGHT: " + ("MIRRORED" if mirrored else "TURNED")
	else:
		verdict = "IT WAS " + ("MIRRORED" if mirrored else "TURNED")
		if lose_life():
			return
	show_t = SHOW_S


func _demo_input() -> int:
	if show_t > 0.0:
		return 0
	_ai_wait -= DT
	if _ai_wait > 0.0:
		return 0
	_ai_wait = 9.0
	return IN_RIGHT if mirrored else IN_LEFT


func _draw_shape(cells: Array, origin: Vector2, col: Color) -> void:
	var s := 16.0
	for c in cells:
		var r := Rect2(origin + Vector2(c.x, c.y) * s, Vector2(s - 2, s - 2))
		draw_rect(r, Color(col, 0.75))
		draw_rect(r, col, false, 1.0)


func _draw_game() -> void:
	text_centered(50, "TURNED, OR MIRRORED?", 9, INK)
	_draw_shape(shape, Vector2(50, 80), ICE)
	_draw_shape(other, Vector2(200, 80), GOLD)
	text(Vector2(30, 200), "%s TURNED" % ControlsHelp.key_of("move_left"), 8, MUTED)
	text(Vector2(220, 200), "%s MIRRORED" % ControlsHelp.key_of("move_right"), 8, MUTED)
	var frac := clampf(left_t / ROUND_S, 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
	if show_t > 0.0:
		text_centered(220, verdict, 8, GOLD if verdict.begins_with("RIGHT") else MAGENTA)
