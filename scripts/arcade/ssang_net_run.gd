class_name SsangNetRun
extends RefCounted
## One machine's side of a Ssang match over the game server (WP 23.4, LEARNINGS §146): her game (ssang_two.gd, her
## physics, snapped to a grid each step) stepped by SsangLockstep instead of the clock. The overlay (SsangNetPanel) and
## the bot (tools/net_bot.gd) both drive it: `tick(real seconds, my key, send)`, `receive(other's keys)`. When the game
## ends (or the two machines drift apart) `finished` is set and `final_args` is the "final" move to post:
## [points 0, points 1, steps, input digest (0…65535)]; [0, 0, step, −1] = drifted apart (no result).

const GAME := "res://scripts/arcade/ssang_two.gd"
const DT := 1.0 / 60.0
const MAX_STEPS_A_TICK := 8  ## catching up after a stall: at most this many steps in one frame
const WATCH_CATCH_UP := 600  ## watching: steps a frame while far behind (a late arrival replays the match so far)
const STALL_S := 0.5         ## waiting this long for the other's keys is worth a line on screen

var game: Node2D
var ls: SsangLockstep
var match_id := ""
var me := -1
var finished := false
var final_args: Array = []
var stalled_s := 0.0         ## seconds since a step last played
var _acc := 0.0


func _init(id: String, player: int, game_node: Node2D = null) -> void:
	match_id = id
	me = player
	game = game_node if game_node != null else load(GAME).new()
	game.external_clock = true
	game.quantised = true
	game.scripted_input = 0
	game.start(seed_of(id))
	ls = SsangLockstep.new(player)


## The same seed on both machines (the rng only throws the spilt water's drops).
static func seed_of(id: String) -> int:
	return ("ssang:" + id).hash() & 0x7fffffff


## This player's role now: "pilot" or "keeper" ("" watching).
func role() -> String:
	if me < 0:
		return ""
	return "pilot" if SsangMatch.pilot_of(int(game.match_.leg)) == me else "keeper"


## True while a watcher replays the match so far (it is far behind the players).
func catching_up() -> bool:
	return me < 0 and ls.behind() > SsangLockstep.CHECK


## Real seconds passed; `local` () → bool reads my key (called once a step, DELAY ahead); `send` (body) passes my keys on.
## Returns the steps played.
func tick(delta: float, local: Callable, send: Callable) -> int:
	if finished:
		return 0
	_acc = minf(_acc + delta, DT * MAX_STEPS_A_TICK)
	var played := 0
	while _acc >= DT and not finished:
		if ls.want_local():
			ls.add_local(bool(local.call()))
		var o := ls.outgoing()
		if not o.is_empty():
			send.call(o)
		if not ls.ready():
			var f := ls.outgoing(true)  # whatever waits goes now: the other machine may be waiting for it
			if not f.is_empty():
				send.call(f)
			break
		_acc -= DT
		_play_one()
		played += 1
	# Behind the other machine (it ran on while this one stalled): catch up a little faster.
	var cap := WATCH_CATCH_UP if me < 0 and ls.behind() > SsangLockstep.CHECK else MAX_STEPS_A_TICK
	while not finished and played < cap and ls.ready() and ls.behind() > SsangLockstep.DELAY + 2:
		_play_one()
		played += 1
	if ls.drift >= 0 and not finished:
		finished = true
		final_args = [0, 0, ls.drift % 100000, -1]
	stalled_s = 0.0 if played > 0 else stalled_s + delta
	return played


func _play_one() -> void:
	game.scripted_input = ls.input_for(int(game.match_.leg))
	game.step(DT)
	ls.advanced(int(game.state_hash()))
	if not game.playing:
		finished = true
		var mt: SsangMatch = game.match_
		final_args = clamp_args([int(mt.pts[0]), int(mt.pts[1]), ls.step % 100000, ls.input_digest()])


## The other player's keys (a NetSsang body). False when they don't belong to this match or don't follow on.
func receive(body: Dictionary) -> bool:
	if String(body.get("match", "")) != match_id:
		return false
	return ls.incoming(int(body.get("by", -1)), int(body.get("from", -1)), String(body.get("bits", "")), body.get("h", []))


## True while the game waits on the other machine's keys long enough to say so.
func stalled() -> bool:
	return not finished and stalled_s >= STALL_S


## The "final" move's arguments inside the server's bound (|arg| ≤ 100,000; points can be below zero: shut traps).
static func clamp_args(a: Array) -> Array:
	var out: Array = []
	for v in a:
		out.append(clampi(int(v), -99999, 99999))
	return out


## The demo player's key for this machine's role (the bot, the tests): her demo's jet as pilot, its trap as keeper.
func demo_key() -> bool:
	var bits: int = game._demo_input()
	return (bits & (ArcadeGame.IN_RIGHT if role() == "pilot" else ArcadeGame.IN_LEFT)) != 0
