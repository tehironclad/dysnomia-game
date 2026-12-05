extends BasinGame
## Basin 1 · DECISION: her "Linda Sum-Type Qing|Gwat", Ogham Saille, the peristaltic grapple pull.
## Ours: a player is described, then two claims about them. Pick the MORE PROBABLE one. The rules of chance are the
## answer, not the story: "A and B" is never more probable than "A" alone (Tversky and Kahneman's conjunction), and
## "A or B" is never less probable than "A". Left or right picks. A wrong pick or the clock costs one of three lives.

const NAMES := ["BUNBUN", "PRISM", "PULSEPUNK", "SOVEREIGN", "NOUMENON", "PUFFY"]
const STORIES := ["makes a Su every day and talks in three rooms", "leads a board and fuels its QING",
	"plays the fair each night and never misses a Beat", "built a LAU last week and woke a YUE"]
const A := ["holds a YUE", "has a bar at this QING", "has made a Su", "owns a LAU"]
const B := ["leads a board", "wins at pool", "holds a crown", "owns a vehicle"]
const ROUND_S := 7.0
const SHOW_S := 1.2

var who := 0
var story := 0
var a := 0
var b := 0
var form := "and"  ## "and": A vs A and B · "or": A vs A or B
var right_on_left := true
var left_t := 0.0
var show_t := 0.0
var verdict := ""
var rounds := 0
var _ai_wait := 0.0


func title() -> String:
	return "Basin 1 · Decision"


func blurb() -> String:
	return "Pick the more probable claim: the rules, not the story."


func mark() -> int:
	return 300


func controls() -> Array:
	return [[ControlsHelp.key_of("move_left"), "the left claim"], [ControlsHelp.key_of("move_right"), "the right claim"]]


func _init() -> void:
	basin = 1


func _reset() -> void:
	rounds = 0
	_ask()


func _ask() -> void:
	rounds += 1
	who = rng.randi_range(0, NAMES.size() - 1)
	story = rng.randi_range(0, STORIES.size() - 1)
	a = rng.randi_range(0, A.size() - 1)
	b = rng.randi_range(0, B.size() - 1)
	form = "and" if rng.randf() < 0.65 else "or"
	right_on_left = rng.randf() < 0.5
	left_t = maxf(3.0, ROUND_S - rounds * 0.2)
	show_t = 0.0
	_ai_wait = 1.0 + ai_rng.randf() * 1.5


## Pure: the claims, [the more probable, the other], for a form ("and": A beats A∧B; "or": A∨B beats A).
static func claims(p_a: String, p_b: String, p_form: String) -> Array:
	if p_form == "and":
		return [p_a, "%s and %s" % [p_a, p_b]]
	return ["%s or %s" % [p_a, p_b], p_a]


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
	var good := pick != 0 and ((pick == 1) == right_on_left)
	if good:
		score += 30 + int(left_t * 6.0)
		verdict = "RIGHT: " + ("A AND B IS NEVER MORE LIKELY THAN A" if form == "and" else "A OR B IS NEVER LESS LIKELY THAN A")
	else:
		verdict = "A AND B IS NEVER MORE LIKELY THAN A" if form == "and" else "A OR B IS NEVER LESS LIKELY THAN A"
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
	return IN_LEFT if right_on_left else IN_RIGHT


func _draw_game() -> void:
	text_centered(48, "%s %s." % [NAMES[who], STORIES[story]], 7, MUTED)
	text_centered(66, "WHICH IS MORE PROBABLE?", 9, INK)
	var c := claims(A[a], B[b], form)
	var left_s: String = c[0] if right_on_left else c[1]
	var right_s: String = c[1] if right_on_left else c[0]
	for side in 2:
		var x := 14.0 + side * 152.0
		var r := Rect2(x, 90, 140, 70)
		draw_rect(r, Color(ICE, 0.1))
		draw_rect(r, Color(ICE, 0.6), false, 1.0)
		var t: String = (left_s if side == 0 else right_s).to_upper()
		var words := t.split(" ")
		var line := ""
		var y := 108.0
		for w in words:
			if (line + " " + w).length() > 18:
				draw_string(ThemeDB.fallback_font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_CENTER, 140, 8, INK)
				y += 12.0
				line = w
			else:
				line = w if line == "" else line + " " + w
		draw_string(ThemeDB.fallback_font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_CENTER, 140, 8, INK)
	var frac := clampf(left_t / ROUND_S, 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
	if show_t > 0.0:
		text_centered(190, verdict, 7, GOLD if verdict.begins_with("RIGHT") else MAGENTA)
