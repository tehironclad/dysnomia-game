extends BasinGame
## Basin 2 · PERCEPTION: her "SCOUT, Framing Immutable Struct", Ogham hUatha, the saccadic head sweep.
## Ours: two statements about the same count, framed differently (kept or lost, a number or a share). Are they the
## SAME fact or a DIFFERENT one? Framing makes the same fact feel different (Tversky and Kahneman); the answer is the
## arithmetic. Left = the same, right = different. A wrong call or the clock costs one of three lives.

const THINGS := ["TOWERS", "ROOMS", "PLAYERS", "BARS", "SEATS"]
const ROUND_S := 6.0
const SHOW_S := 1.0

var total := 600
var kept := 200
var other_kept := 200
var thing := 0
var frame_a := 0
var frame_b := 0
var same := true
var left_t := 0.0
var show_t := 0.0
var verdict := ""
var rounds := 0
var _ai_wait := 0.0


func title() -> String:
	return "Basin 2 · Perception"


func blurb() -> String:
	return "Same fact or different? Kept or lost, the arithmetic decides."


func mark() -> int:
	return 300


func controls() -> Array:
	return [[ControlsHelp.key_of("move_left"), "the same fact"], [ControlsHelp.key_of("move_right"), "a different fact"]]


func _init() -> void:
	basin = 2


func _reset() -> void:
	rounds = 0
	_ask()


func _ask() -> void:
	rounds += 1
	total = [100, 200, 400, 600, 800, 1000][rng.randi_range(0, 5)]
	kept = total * rng.randi_range(1, 9) / 10
	same = rng.randf() < 0.5
	other_kept = kept if same else clampi(kept + (total / 10) * (1 if rng.randf() < 0.5 else -1), 0, total)
	if not same and other_kept == kept:
		other_kept = kept + total / 10 if kept + total / 10 <= total else kept - total / 10
	thing = rng.randi_range(0, THINGS.size() - 1)
	frame_a = rng.randi_range(0, 3)
	frame_b = posmod(frame_a + rng.randi_range(1, 3), 4)
	left_t = maxf(2.5, ROUND_S - rounds * 0.15)
	show_t = 0.0
	_ai_wait = 0.8 + ai_rng.randf() * 1.2


## Pure: one framing of `k` kept out of `n` `what`: 0 kept as a count, 1 lost as a count, 2 kept as a share, 3 lost as a
## share (percent, exact for the totals used).
static func framed(k: int, n: int, what: String, f: int) -> String:
	match f:
		0:
			return "%d OF %d %s KEPT" % [k, n, what]
		1:
			return "%d OF %d %s LOST" % [n - k, n, what]
		2:
			return "%d%% OF THE %s KEPT" % [k * 100 / n, what]
		_:
			return "%d%% OF THE %s LOST" % [(n - k) * 100 / n, what]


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
	if pick != 0 and (pick == 1) == same:
		score += 25 + int(left_t * 6.0)
		verdict = "RIGHT: " + ("THE SAME FACT" if same else "A DIFFERENT FACT")
	else:
		verdict = "THE SAME FACT, FRAMED TWICE" if same else "A DIFFERENT FACT"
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
	return IN_LEFT if same else IN_RIGHT


func _draw_game() -> void:
	var what: String = THINGS[thing]
	text_centered(56, "SAME FACT, OR DIFFERENT?", 9, INK)
	for i in 2:
		var y := 92.0 + i * 46.0
		draw_rect(Rect2(20, y - 18, 280, 30), Color(ICE, 0.1))
		text_centered(y, framed(kept if i == 0 else other_kept, total, what, frame_a if i == 0 else frame_b), 9, ICE if i == 0 else GOLD)
	text(Vector2(30, 190), "%s SAME" % ControlsHelp.key_of("move_left"), 8, MUTED)
	text(Vector2(220, 190), "%s DIFFERENT" % ControlsHelp.key_of("move_right"), 8, MUTED)
	var frac := clampf(left_t / ROUND_S, 0.0, 1.0)
	draw_rect(Rect2(20, 24, 280.0 * frac, 3), Color(ICE, 0.7))
	if show_t > 0.0:
		text_centered(212, verdict, 8, GOLD if verdict.begins_with("RIGHT") else MAGENTA)
