extends BasinGame
## Basin 7 · SEAL: her "Prisoner's Dilemma … + YUE OPT-IN" (the bilateral PACT), Ogham Iodhadh, the bilateral pact
## anchor. Ours: an iterated Prisoner's Dilemma against six of her automata in turn, each round OPT IN (cooperate: a
## channel opened, as CHAN.OptIn opens one) or OPT OUT (defect). Both in: 3 each. You out, they in: 5 to you, 0 to
## them, and the other way round. Both out: 1 each. How many rounds a match lasts is hidden (8–12), as it must be. The
## automata are the classic strategies, named in her words; who you face is told only after the match. A round left
## unanswered opts in. The score is your total; the run ends after the sixth match.

const PAYOFF := {"cc": [3, 3], "cd": [0, 5], "dc": [5, 0], "dd": [1, 1]}  ## [you, them] by (you, them), c = opt in
const AUTOMATA := [
	{"id": "mirror", "name": "MIRROR", "what": "does what you did last (tit for tat)"},
	{"id": "seal", "name": "SEAL", "what": "opts in until you opt out once, then never again (grudger)"},
	{"id": "void", "name": "VOID", "what": "always opts out"},
	{"id": "dove", "name": "DOVE", "what": "always opts in"},
	{"id": "pavlov", "name": "PAVLOV", "what": "keeps its choice after a good round, switches after a bad one"},
	{"id": "patient", "name": "PATIENT", "what": "opts out only after you opt out twice running"},
	{"id": "dice", "name": "DICE", "what": "opts in or out at random"},
]
const MATCHES := 6
const ROUND_S := 4.0
const REVEAL_S := 1.6

var order: Array = []  # automaton indices for this run
var match_i := 0
var rounds := 0
var round_n := 0
var mine: Array = []  # my choices this match (true = in)
var theirs: Array = []
var my_points := 0
var their_points := 0
var left_t := 0.0
var reveal_t := 0.0
var last_pay := []
var _ai_hold := 0.0


func title() -> String:
	return "Basin 7 · Seal"


func blurb() -> String:
	return "Opt in or out against six automata; both in pays 3."


func mark() -> int:
	return 150


func controls() -> Array:
	return [["%s / %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("jump")], "opt in (cooperate)"],
		[ControlsHelp.key_of("move_back"), "opt out (defect)"]]


func uses_lives() -> bool:
	return false


func _init() -> void:
	basin = 7


func _reset() -> void:
	var pool := range(AUTOMATA.size())
	order = []
	for i in MATCHES:
		order.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	match_i = 0
	_match()


func _match() -> void:
	rounds = 8 + rng.randi_range(0, 4)
	round_n = 0
	mine = []
	theirs = []
	my_points = 0
	their_points = 0
	left_t = ROUND_S
	reveal_t = 0.0
	last_pay = []


## Pure: an automaton's choice (true = in) from the history so far; `roll` is its die for this round (0..1).
static func choose(id: String, me: Array, them: Array, roll: float) -> bool:
	var n := me.size()
	match id:
		"mirror":
			return true if n == 0 else bool(me[n - 1])
		"seal":
			return not me.has(false)
		"void":
			return false
		"dove":
			return true
		"pavlov":
			if n == 0:
				return true
			var last_them: bool = them[n - 1]
			# win-stay, lose-shift: it keeps its move after 3 or 5 points, switches after 0 or 1
			var pts: int = PAYOFF[_key(last_them, bool(me[n - 1]))][0]
			return last_them if pts >= 3 else not last_them
		"patient":
			return not (n >= 2 and not bool(me[n - 1]) and not bool(me[n - 2]))
		_:
			return roll < 0.5


static func _key(a: bool, b: bool) -> String:
	return ("c" if a else "d") + ("c" if b else "d")


func _play(choice: bool) -> void:
	var a: Dictionary = AUTOMATA[order[match_i]]
	var them := choose(String(a.id), mine, theirs, rng.randf())
	var pay: Array = PAYOFF[_key(choice, them)]
	mine.append(choice)
	theirs.append(them)
	my_points += int(pay[0])
	their_points += int(pay[1])
	score += int(pay[0])
	last_pay = pay
	round_n += 1
	left_t = ROUND_S
	if round_n >= rounds:
		reveal_t = REVEAL_S


func _tick(dt: float) -> void:
	if reveal_t > 0.0:
		reveal_t -= dt
		if reveal_t <= 0.0:
			match_i += 1
			if match_i >= MATCHES:
				end_game()
				if attract_mode:
					return
				return
			_match()
		return
	left_t -= dt
	if pressed & (IN_UP | IN_FIRE):
		_play(true)
	elif pressed & IN_DOWN:
		_play(false)
	elif left_t <= 0.0:
		_play(true)  # unanswered: opts in


## The demo plays tit for tat.
func _demo_input() -> int:
	_ai_hold += DT
	if reveal_t > 0.0 or _ai_hold < 0.5:
		return 0
	_ai_hold = 0.0
	var want := true if theirs.is_empty() else bool(theirs[theirs.size() - 1])
	return IN_UP if want else IN_DOWN


func _draw_game() -> void:
	var a: Dictionary = AUTOMATA[order[match_i]] if match_i < order.size() else AUTOMATA[0]
	text(Vector2(20, 40), ("MATCH %d OF %d · %d ROUNDS" % [match_i + 1, MATCHES, rounds]) if reveal_t > 0.0
		else ("MATCH %d OF %d · ROUND %d · HOW MANY: HIDDEN" % [match_i + 1, MATCHES, round_n + 1]), 8, MUTED)
	# the rounds so far: my choice over theirs, gold in, magenta out
	for i in mine.size():
		var x := 24.0 + i * 22.0
		draw_rect(Rect2(x, 70, 16, 16), Color(GOLD if mine[i] else MAGENTA, 0.85))
		draw_rect(Rect2(x, 92, 16, 16), Color(GOLD if theirs[i] else MAGENTA, 0.85))
	text(Vector2(24, 66), "YOU", 7, MUTED)
	text(Vector2(24, 122), "THEM", 7, MUTED)
	text(Vector2(24, 146), "THIS MATCH  YOU %d · THEM %d" % [my_points, their_points], 9, INK)
	if reveal_t > 0.0:
		text_centered(176, "THEY WERE %s" % a.name, 12, GOLD)
		text_centered(192, String(a.what), 7, MUTED)
	else:
		var frac := clampf(left_t / ROUND_S, 0.0, 1.0)
		draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
		text_centered(180, "OPT IN (%s)  ·  OPT OUT (%s)" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_back")], 9, ICE)
		if not last_pay.is_empty():
			text_centered(198, "LAST ROUND  +%d YOU · +%d THEM" % [last_pay[0], last_pay[1]], 8, MUTED)
