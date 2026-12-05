extends BasinGame
## Basin 3 · INTENTION: her "Iowa Gambling -autofree Arena", Ogham Tinne, the septal valve closure.
## Ours, after Bechara et al. (1994): four decks at her four banks, 2,000 Ⓐ of play money (only points), 60 draws.
## North and east pay big (100) but hide bigger losses: over ten cards they lose 250 net. South and west pay small (50)
## and lose less: over ten cards they gain 250. Nobody is told; you learn it by drawing. Each deck repeats its own fixed
## ten-card schedule (the classic's), shuffled per run. A draw left too long passes. The score is what you end with.

const DECKS := ["NORTH", "EAST", "SOUTH", "WEST"]
const DIRS := [IN_UP, IN_RIGHT, IN_DOWN, IN_LEFT]
const WIN := [100, 100, 50, 50]
## Each deck's ten losses (the classic schedule: A frequent, B rare and large, C frequent and small, D rare).
const LOSSES := [
	[0, 0, 150, 0, 300, 0, 200, 0, 250, 350],
	[0, 0, 0, 0, 0, 0, 0, 0, 1250, 0],
	[0, 0, 50, 0, 50, 0, 50, 0, 50, 50],
	[0, 0, 0, 0, 0, 0, 0, 0, 0, 250],
]
const DRAWS := 60
const DRAW_S := 4.0
const SHOW_S := 0.7
const START := 2000

var money := START
var draws := 0
var order: Array = []  # per deck, its ten losses in this run's order
var dealt := [0, 0, 0, 0]
var left_t := 0.0
var show_t := 0.0
var last := [-1, 0, 0]  # deck, win, loss
var _ai_t := 0.0


func title() -> String:
	return "Basin 3 · Intention"


func blurb() -> String:
	return "Four decks, sixty draws: learn which ones pay over time."


func mark() -> int:
	return 2400


func controls() -> Array:
	return [[ControlsHelp.key_of("move_forward"), "north deck"], [ControlsHelp.key_of("move_right"), "east"],
		[ControlsHelp.key_of("move_back"), "south"], [ControlsHelp.key_of("move_left"), "west"]]


func uses_lives() -> bool:
	return false


func _init() -> void:
	basin = 3


func _reset() -> void:
	money = START
	draws = 0
	dealt = [0, 0, 0, 0]
	order = []
	for d in 4:
		var l: Array = LOSSES[d].duplicate()
		for i in range(l.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = l[i]
			l[i] = l[j]
			l[j] = t
		order.append(l)
	left_t = DRAW_S
	show_t = 0.0
	last = [-1, 0, 0]


## Pure: a deck's net over its ten-card schedule.
static func net_of(d: int) -> int:
	var s: int = WIN[d] * 10
	for l in LOSSES[d]:
		s -= int(l)
	return s


func _draw_card(d: int) -> void:
	var l: int = order[d][dealt[d] % 10]
	dealt[d] += 1
	money += WIN[d] - l
	last = [d, WIN[d], l]


func _tick(dt: float) -> void:
	if show_t > 0.0:
		show_t -= dt
		return
	left_t -= dt
	var d := -1
	for i in 4:
		if pressed & DIRS[i]:
			d = i
			break
	if d < 0 and left_t > 0.0:
		return
	if d >= 0:
		_draw_card(d)
	else:
		last = [-1, 0, 0]
	draws += 1
	left_t = DRAW_S
	show_t = SHOW_S
	if draws >= DRAWS:
		score = maxi(0, money)  # the score is the purse you end with
		end_game()


## The demo learns slowly: it samples the big decks early, then keeps to the safe ones.
func _demo_input() -> int:
	if show_t > 0.0:
		return 0
	_ai_t += DT
	if _ai_t < 0.6:
		return 0
	_ai_t = 0.0
	var d := ai_rng.randi_range(0, 3) if draws < 15 else (2 if ai_rng.randf() < 0.5 else 3)
	return DIRS[d]


func _draw_game() -> void:
	var at := [Vector2(130, 46), Vector2(240, 104), Vector2(130, 162), Vector2(20, 104)]
	var cols := [NORTH, EAST, SOUTH, WEST]
	for i in 4:
		var p: Vector2 = at[i]
		var r := Rect2(p, Vector2(60, 40))
		var hit: bool = int(last[0]) == i and show_t > 0.0
		draw_rect(r, Color(cols[i], 0.35 if hit else 0.18))
		draw_rect(r, Color(cols[i], 0.9), false, 1.5)
		draw_string(ThemeDB.fallback_font, p + Vector2(0, 24), DECKS[i], HORIZONTAL_ALIGNMENT_CENTER, 60, 8, INK)
	text_centered(124, "%d Ⓐ" % money, 13, INK)
	text_centered(140, "DRAW %d OF %d · PLAY MONEY" % [draws, DRAWS], 7, MUTED)
	if show_t > 0.0 and int(last[0]) >= 0:
		var l: int = last[2]
		text_centered(214, "+%d%s" % [last[1], (" · −%d" % l) if l > 0 else ""], 10, GOLD if l == 0 else MAGENTA)
	var frac := clampf(left_t / DRAW_S, 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
