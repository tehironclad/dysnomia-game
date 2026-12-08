class_name RoomReact
extends RefCounted
## Pure (WP 15.4): how the hall answers a new line. Only chain lines that ARRIVE while you are there (ChatController's
## `fresh`, never the history on entry, never a game-server "say") make the room move:
##   - the board ripples out from above the speaker's echo (u along the board, near its foot);
##   - the other echoes turn to the speaker for TURN_S, then back to the board;
##   - the floor plate (her specimen of this territory) pulses once.
## A Beat leaves no log (LEARNINGS §80), so the hall cannot see other players' Beats; it answers lines only.

const RIPPLE_S := 2.4        ## how long one ripple runs across the board
const TURN_S := 4.0          ## the echoes look at the speaker this long
const PULSE_S := 1.6         ## the floor plate's one pulse
const BOARD_W := 13.6        ## the board quad's width (m), centred on x = 0
const RIPPLE_V := 0.86       ## where on the board (0 top … 1 foot) a ripple starts: just over the echoes' heads


## The fresh lines that move the room.
static func triggers(fresh: Array) -> Array:
	return fresh.filter(func(l): return String(l.get("source", "chain")) != "say" and int(l.get("block", -1)) > 0)


## Where on the board a ripple starts for an echo standing at world x (null speaker → the board's middle).
static func board_uv(echo_x) -> Vector2:
	if echo_x == null:
		return Vector2(0.5, RIPPLE_V)
	return Vector2(clampf((float(echo_x) + BOARD_W * 0.5) / BOARD_W, 0.0, 1.0), RIPPLE_V)


## The plate's emission multiplier `t` seconds into a pulse (base → up → base; base outside it).
static func pulse_energy(t: float, base: float = 0.7, peak: float = 2.2) -> float:
	if t < 0.0 or t >= PULSE_S:
		return base
	var k := t / PULSE_S
	return base + (peak - base) * sin(PI * k) * (1.0 - k * 0.35)

