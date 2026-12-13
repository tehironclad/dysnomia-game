extends "res://scripts/arcade/ssang.gd"
## Ssang for two (WP 23.3; the match's rules in SsangMatch). Her physics unchanged (ssang.gd): one player jets the
## Turtle (D or →, W, fire), the other holds the Zorse's trap open (A or ←, S). Two legs over the same three throats,
## the roles swapped; the pilot scores the water kept, the keeper scores a late, safe opening. The board keeps the pair's
## points; the match's verdict names the winner. Hot-seat: both at this keyboard (or two pads). Nothing on chain.

var match_: SsangMatch = SsangMatch.new()
var open_steps := 0      ## steps the trap was held open this level (the keeper's measure)
var _was_caught := false
var _leg_wait := 0.0     ## a pause between legs, the next leg's line on screen
var _ending := false


func title() -> String:
	return "Ssang for two"


func blurb() -> String:
	return "Two at one keyboard: one jets the Turtle, one keeps the Zorse's trap. Swap; the most points wins."


func controls() -> Array:
	return [[ControlsHelp.key_of("move_right") + " / →", "pilot: jet the Turtle (the key 32). You score the water kept"],
		[ControlsHelp.key_of("move_left") + " / ←", "keeper: hold the trap open (the key 30). Open late but in time; shut costs %d" % SsangMatch.SHUT_COST]]


func _reset() -> void:
	match_ = SsangMatch.new()
	_leg_wait = 0.0
	_ending = false
	super._reset()
	msg = match_.leg_line()
	msg_t = 3.6


func _level(n: int) -> void:
	super._level(n)
	open_steps = 0
	_was_caught = false


func _tick(dt: float) -> void:
	if _leg_wait > 0.0:
		_leg_wait -= dt
		if msg_t > 0.0:
			msg_t -= dt
		if _leg_wait <= 0.0:
			total = 0
			_level(1)  # the same three throats again, the roles swapped
			msg = match_.leg_line()
			msg_t = 3.6
		return
	if not caught and (held & (IN_LEFT | IN_DOWN)) != 0:
		open_steps += 1
	var level_before := level
	super._tick(dt)
	if caught and not _was_caught:
		_was_caught = true
		var e := match_.catch(level, mg, open_steps)
		score = maxi(0, match_.total())
		msg = "Caught · %s +%d (water) · %s +%d (trap)" % [SsangMatch.NAMES[e["pilot"]], e["pilot_pts"], SsangMatch.NAMES[e["keeper"]], e["keeper_pts"]]
		msg_t = NEXT_S
	if level != level_before and match_.leg_done():
		_end_leg()


## A leg is over (its third catch, or the water spent): the next leg, or the match's verdict.
func _end_leg() -> void:
	if match_.next_leg():
		_leg_wait = 2.4
		msg = "LEG %d DONE · %d to %d · swap seats" % [match_.leg, match_.pts[0], match_.pts[1]]
		msg_t = 2.4
		return
	score = maxi(0, match_.total())
	msg = match_.verdict()
	msg_t = 99.0
	_ending = true
	super.end_game()


func _lose(amount: int, why: String) -> void:
	if why.begins_with("The trap was shut"):
		match_.shut()
		score = maxi(0, match_.total())
	if mg - amount > 0 or attract_mode:
		super._lose(amount, why)
		return
	# The water spent ends this leg, not the match.
	mg = 0
	shock = 0.6
	_end_leg()
	if not _ending:
		msg = "The water is spent · " + msg


func end_game() -> void:
	if attract_mode:
		super.end_game()
		return
	if _ending:
		super.end_game()


func _draw_hud() -> void:
	text(Vector2(6, 12), "P1 %d" % match_.pts[0], 11, INK if match_.pilot() == 0 or match_.over() else MUTED)
	text(Vector2(80, 12), "P2 %d" % match_.pts[1], 11, INK if match_.pilot() == 1 or match_.over() else MUTED)
	if not match_.over():
		text(Vector2(160, 12), "LEG %d · CATCH %d/%d" % [match_.leg + 1, match_.catches, SsangMatch.LEVELS], 9, MUTED)


## For the dive's HUD (ssang_world): the match in a few lines.
func duo_stats() -> PackedStringArray:
	var out := PackedStringArray(["P1 %d · P2 %d" % [match_.pts[0], match_.pts[1]]])
	if not match_.over():
		out.append("LEG %d · P%d PILOTS · %d/%d" % [match_.leg + 1, match_.pilot() + 1, match_.catches, SsangMatch.LEVELS])
	return out


## The match's state as one number (SsangLockstep's check between two machines): the snapped physics, the water, the
## level, the leg and both scores. Equal on two machines that ran the same inputs.
func state_hash() -> int:
	var q := func(v: float) -> int: return int(round(v * 1024.0))
	var parts := [q.call(x), q.call(y), q.call(vx), q.call(vy), q.call(trap_y), mg, level, int(caught), open_steps,
		match_.leg, match_.catches, match_.pts[0], match_.pts[1], int(_ending)]
	return hash(str(parts)) & 0x7fffffff
