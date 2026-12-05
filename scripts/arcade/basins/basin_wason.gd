extends BasinGame
## Basin 0 · MEMORY: her "Wason Selection !u64 Guard", Ogham Beithe, the capillary pedal cling step.
## Ours: four cards, each with something on both sides, and a rule "if P then Q". Turn exactly the cards that could
## break the rule: the P card and the not-Q card (the classic answer; the Q card proves nothing). Left/right moves,
## fire marks a card, up submits. A wrong set or the clock costs one of three lives. Rules are abstract (a letter and a
## number) or from Dysnomia's own ways (a cover and its payment, a LAU and its wallet).

const RULES := [
	{"rule": "IF A CARD SHOWS A VOWEL, ITS BACK IS EVEN", "p": ["A", "E", "U"], "np": ["K", "T", "R"], "q": ["4", "8", "2"], "nq": ["7", "3", "9"]},
	{"rule": "IF A ROOM HAS A COVER, THE VISITOR PAID IT", "p": ["COVER"], "np": ["NO COVER"], "q": ["PAID"], "nq": ["NOT PAID"]},
	{"rule": "IF A LAU IS BOUND, ITS WALLET IS SET", "p": ["BOUND"], "np": ["UNBOUND"], "q": ["WALLET SET"], "nq": ["NO WALLET"]},
	{"rule": "IF A SU IS MADE, A YUE IS MINTED", "p": ["SU MADE"], "np": ["NO SU"], "q": ["YUE MINTED"], "nq": ["NO MINT"]},
]
const ROUND_S := 12.0
const SHOW_S := 1.4

var rule := 0
var cards: Array = []  # [{face, kind: p|np|q|nq}]
var marked: Array = [false, false, false, false]
var cursor := 0
var left_t := 0.0
var show_t := 0.0
var verdict := ""
var rounds := 0
var _ai_t := 0


func title() -> String:
	return "Basin 0 · Memory"


func blurb() -> String:
	return "Turn only the cards that could break the rule."


func mark() -> int:
	return 300


func controls() -> Array:
	return [["%s / %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")], "move"],
		[ControlsHelp.key_of("jump"), "mark a card"], [ControlsHelp.key_of("move_forward"), "turn the marked"]]


func _init() -> void:
	basin = 0


func _reset() -> void:
	rounds = 0
	_deal()


func _deal() -> void:
	rounds += 1
	rule = rng.randi_range(0, RULES.size() - 1)
	var r: Dictionary = RULES[rule]
	cards = []
	for kind in ["p", "np", "q", "nq"]:
		var faces: Array = r[kind]
		cards.append({"face": faces[rng.randi_range(0, faces.size() - 1)], "kind": kind})
	for i in range(3, 0, -1):  # shuffle (seeded)
		var j := rng.randi_range(0, i)
		var t = cards[i]
		cards[i] = cards[j]
		cards[j] = t
	marked = [false, false, false, false]
	cursor = 0
	left_t = maxf(5.0, ROUND_S - rounds * 0.4)
	show_t = 0.0


## Pure: is this set of marked kinds the right one (exactly P and not-Q)?
static func is_right(kinds: Array) -> bool:
	return kinds.size() == 2 and kinds.has("p") and kinds.has("nq")


func _tick(dt: float) -> void:
	if show_t > 0.0:
		show_t -= dt
		if show_t <= 0.0:
			_deal()
		return
	left_t -= dt
	if pressed & IN_LEFT:
		cursor = posmod(cursor - 1, 4)
	if pressed & IN_RIGHT:
		cursor = posmod(cursor + 1, 4)
	if pressed & IN_FIRE:
		marked[cursor] = not marked[cursor]
	if pressed & IN_UP or left_t <= 0.0:
		var kinds: Array = []
		for i in 4:
			if marked[i]:
				kinds.append(cards[i].kind)
		if is_right(kinds):
			score += 50 + int(left_t * 5.0)
			verdict = "RIGHT: THE P CARD AND THE NOT-Q CARD"
		else:
			verdict = "THE P CARD AND THE NOT-Q CARD"
			if lose_life():
				return
		show_t = SHOW_S


## The demo knows the answer, and takes its time.
func _demo_input() -> int:
	_ai_t += 1
	if show_t > 0.0 or _ai_t % 20 != 0:
		return 0
	var want := -1
	for i in 4:
		var need: bool = cards[i].kind in ["p", "nq"]
		if need != bool(marked[i]):
			want = i
			break
	if want < 0:
		return IN_UP
	if cursor != want:
		return IN_RIGHT
	return IN_FIRE


func _draw_game() -> void:
	text_centered(44, String(RULES[rule].rule), 8, INK)
	for i in 4:
		var x := 22.0 + i * 72.0
		var r := Rect2(x, 70, 60, 84)
		var on: bool = marked[i]
		draw_rect(r, Color(GOLD if on else ICE, 0.16))
		draw_rect(r, Color(GOLD if on else ICE, 0.8), false, 1.5)
		var face: String = cards[i].face
		draw_string(ThemeDB.fallback_font, Vector2(x, 118), face, HORIZONTAL_ALIGNMENT_CENTER, 60, 14 if face.length() <= 2 else 7, INK)
		if show_t > 0.0 and cards[i].kind in ["p", "nq"]:
			_diamond(Vector2(x + 30, 164), 4.0, GOLD)
		if i == cursor and show_t <= 0.0:
			draw_line(Vector2(x, 160), Vector2(x + 60, 160), GOLD, 2.0)
	var frac := clampf(left_t / ROUND_S, 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
	if show_t > 0.0:
		text_centered(196, verdict, 8, GOLD if verdict.begins_with("RIGHT") else MAGENTA)
