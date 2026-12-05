extends BasinGame
## Basin 6 · EQUILIBRIUM: her "Tower of Hanoi 4-Gate H-Bridge" (TRAIN), Ogham Ailm, the bipedal H-bridge stride.
## Ours: move the stack from the left rod to the right one, one disc at a time, never a bigger disc on a smaller.
## Level 1 has three discs, each level one more. Left/right picks a rod, fire lifts or sets down. A wrong drop or the
## clock running out costs one of three lives. A level scores 100 a disc, a bonus for moves under the optimum's
## (2ⁿ − 1) slack, and the time left.

const RODS := 3
const RESULT_S := 1.2

var pegs: Array = []  # three arrays of disc sizes, bottom to top
var n_discs := 3
var level := 1
var cursor := 0
var lifted := -1  # the lifted disc's size, or -1
var lift_from := -1
var moves := 0
var limit := 0.0
var left_t := 0.0
var flash := 0.0
var msg := ""
var result_t := 0.0
var _plan: Array = []  # the demo's optimal moves [[from, to], …]
var _ai_t := 0


func title() -> String:
	return "Basin 6 · Equilibrium"


func blurb() -> String:
	return "Move the stack to the right rod; never big on small."


func mark() -> int:
	return 1200  # three levels cleared well


func controls() -> Array:
	return [["%s / %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")], "choose a rod"],
		[ControlsHelp.key_of("jump"), "lift / set down"]]


func _init() -> void:
	basin = 6


func _reset() -> void:
	level = 1
	_level(level)


func _level(lv: int) -> void:
	n_discs = 2 + lv
	pegs = [[], [], []]
	for s in range(n_discs, 0, -1):
		pegs[0].append(s)
	cursor = 0
	lifted = -1
	lift_from = -1
	moves = 0
	limit = float(optimal(n_discs)) * 2.2 + 6.0
	left_t = limit
	result_t = 0.0
	msg = ""
	_plan = solve(n_discs, 0, 2, 1)
	_ai_t = 0


## Pure: the fewest moves for n discs, 2ⁿ − 1.
static func optimal(n: int) -> int:
	return (1 << n) - 1


## Pure: the optimal moves for n discs from rod a to rod b by way of c.
static func solve(n: int, a: int, b: int, c: int) -> Array:
	if n <= 0:
		return []
	var out := solve(n - 1, a, c, b)
	out.append([a, b])
	out.append_array(solve(n - 1, c, b, a))
	return out


## Pure: may `disc` be set on `peg`?
static func may_drop(peg: Array, disc: int) -> bool:
	return peg.is_empty() or int(peg[peg.size() - 1]) > disc


## The level's score: 100 a disc, the moves' slack bonus, the time left.
static func level_score(n: int, used: int, time_left: float) -> int:
	return 100 * n + maxi(0, 50 * n - 10 * (used - optimal(n))) + int(time_left * 5.0)


func _tick(dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	if result_t > 0.0:
		result_t -= dt
		if result_t <= 0.0:
			level += 1
			_level(level)
		return
	left_t -= dt
	if left_t <= 0.0:
		msg = "OUT OF TIME"
		flash = 0.6
		if not lose_life():
			_level(level)
		return
	if pressed & IN_LEFT:
		cursor = posmod(cursor - 1, RODS)
	if pressed & IN_RIGHT:
		cursor = posmod(cursor + 1, RODS)
	if pressed & (IN_FIRE | IN_UP | IN_DOWN):
		if lifted < 0:
			var p: Array = pegs[cursor]
			if not p.is_empty():
				lifted = int(p.pop_back())
				lift_from = cursor
		else:
			if cursor == lift_from:
				pegs[cursor].append(lifted)  # set back where it came from: no move
				lifted = -1
			elif may_drop(pegs[cursor], lifted):
				pegs[cursor].append(lifted)
				lifted = -1
				moves += 1
				if pegs[2].size() == n_discs:
					var gained := level_score(n_discs, moves, left_t)
					score += gained
					msg = "BALANCED +%d" % gained
					result_t = RESULT_S
			else:
				msg = "A BIGGER DISC ON A SMALLER"
				flash = 0.6
				pegs[lift_from].append(lifted)
				lifted = -1
				lose_life()


## The demo: follows the optimal solution.
func _demo_input() -> int:
	_ai_t += 1
	if _ai_t % 2 == 1 or result_t > 0.0 or _plan.is_empty():
		return 0
	var mv: Array = _plan[0]
	var target: int = mv[0] if lifted < 0 else mv[1]
	if cursor < target:
		return IN_RIGHT
	if cursor > target:
		return IN_LEFT
	if lifted >= 0:
		_plan.pop_front()
	return IN_FIRE


func _draw_game() -> void:
	var cols := [WEST, NORTH, EAST, SOUTH]
	var base_y := 200.0
	for r in RODS:
		var x := 60.0 + r * 100.0
		glow_line(Vector2(x, 70), Vector2(x, base_y), Color(ICE, 0.5), 2.0)
		draw_rect(Rect2(x - 44, base_y, 88, 4), Color(ICE, 0.35))
		var p: Array = pegs[r]
		for i in p.size():
			var s: int = p[i]
			var w := 14.0 + s * 10.0
			var c: Color = cols[s % cols.size()]
			draw_rect(Rect2(x - w * 0.5, base_y - 9.0 * (i + 1), w, 8.0), Color(c, 0.85))
		if r == cursor:
			_diamond(Vector2(x, base_y + 14), 4.0, GOLD)
	if lifted >= 0:
		var hx := 60.0 + cursor * 100.0
		var hw := 14.0 + lifted * 10.0
		draw_rect(Rect2(hx - hw * 0.5, 52.0, hw, 8.0), Color(cols[lifted % cols.size()], 1.0))
	var frac := clampf(left_t / maxf(limit, 0.001), 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(GOLD if frac > 0.25 else MAGENTA, 0.8))
	text(Vector2(20, 40), "LEVEL %d · %d DISCS · MOVES %d (FEWEST %d)" % [level, n_discs, moves, optimal(n_discs)], 8, MUTED)
	if msg != "" and (result_t > 0.0 or flash > 0.0):
		text_centered(226, msg, 9, GOLD if result_t > 0.0 else MAGENTA)
