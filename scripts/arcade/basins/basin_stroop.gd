extends BasinGame
## Basin 4 · ACTION: her "Stroop Strict Static Type", Ogham Muin, the Coriolis ballistic dash.
## Ours: a colour's name appears written in an ink; answer the INK, not the word, with the direction of its bank (her
## four bank colours round the package: north magenta, east green, south orange, west blue). Most words name another
## colour than their ink (the Stroop effect); some agree. Each right answer scores and quickens the next; a wrong one
## or a word left too long costs one of three lives.

const WORDS := ["MAGENTA", "GREEN", "ORANGE", "BLUE"]
const DIRS := [IN_UP, IN_RIGHT, IN_DOWN, IN_LEFT]  ## north east south west
const GAP_S := 0.25

var word := 0
var ink := 0
var limit := 2.4
var left_t := 0.0
var streak := 0
var trials := 0
var gap_t := 0.0
var last := ""  ## "right" | "wrong" | "late" | ""
var _ai_at := 0.0


func title() -> String:
	return "Basin 4 · Action"


func blurb() -> String:
	return "Stroop: answer the INK's colour, not the word, by its bank's direction."


func mark() -> int:
	return 400


func controls() -> Array:
	return [[ControlsHelp.key_of("move_forward"), "magenta ink (north)"], [ControlsHelp.key_of("move_right"), "green ink (east)"],
		[ControlsHelp.key_of("move_back"), "orange ink (south)"], [ControlsHelp.key_of("move_left"), "blue ink (west)"]]


func _init() -> void:
	basin = 4


func _reset() -> void:
	streak = 0
	trials = 0
	limit = 2.4
	last = ""
	_next()


func _next() -> void:
	trials += 1
	word = rng.randi_range(0, 3)
	ink = word if rng.randf() < 0.25 else posmod(word + rng.randi_range(1, 3), 4)
	left_t = limit
	gap_t = 0.0
	_ai_at = 0.55 + ai_rng.randf() * 0.5


## Pure: the bank colour of each direction, north east south west.
static func ink_color(i: int) -> Color:
	return [NORTH, EAST, SOUTH, WEST][i]


func _answered(bits: int) -> int:
	for i in 4:
		if bits & DIRS[i]:
			return i
	return -1


func _tick(dt: float) -> void:
	if gap_t > 0.0:
		gap_t -= dt
		if gap_t <= 0.0:
			_next()
		return
	left_t -= dt
	var a := _answered(pressed)
	if a >= 0:
		if a == ink:
			streak += 1
			score += 10 + 2 * mini(streak, 20) + int(left_t * 4.0)
			limit = maxf(0.9, limit * 0.96)
			last = "right"
		else:
			streak = 0
			last = "wrong"
			if lose_life():
				return
		gap_t = GAP_S
	elif left_t <= 0.0:
		streak = 0
		last = "late"
		if lose_life():
			return
		gap_t = GAP_S


## The demo answers after a reaction, now and then wrongly.
func _demo_input() -> int:
	if gap_t > 0.0 or (limit - left_t) < _ai_at:
		return 0
	var pick := ink if ai_rng.randf() > 0.08 else posmod(ink + 1, 4)
	return DIRS[pick]


func _draw_game() -> void:
	var c := Vector2(160, 122)
	if gap_t <= 0.0:
		var col := ink_color(ink)
		draw_string(ThemeDB.fallback_font, Vector2(0, c.y + 10), WORDS[word], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 30, col)
	# the four answers round the word, at their banks
	var at := [Vector2(160, 50), Vector2(276, 126), Vector2(160, 206), Vector2(44, 126)]
	var keys := ["N", "E", "S", "W"]
	for i in 4:
		var p: Vector2 = at[i]
		draw_circle(p, 9.0, Color(ink_color(i), 0.85))
		draw_string(ThemeDB.fallback_font, p + Vector2(-20, 22), keys[i], HORIZONTAL_ALIGNMENT_CENTER, 40, 8, MUTED)
	var frac := clampf(left_t / maxf(limit, 0.001), 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(GOLD if frac > 0.3 else MAGENTA, 0.8))
	text(Vector2(20, 40), "STREAK %d · INK, NOT WORD" % streak, 8, MUTED)
	if gap_t > 0.0 and last != "":
		text_centered(160, {"right": "RIGHT", "wrong": "THAT WAS THE WORD", "late": "TOO SLOW"}[last], 10, GOLD if last == "right" else MAGENTA)
