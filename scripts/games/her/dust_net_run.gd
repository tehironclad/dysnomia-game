class_name DustNetRun
extends RefCounted
## One machine's side of a Dust Arena match over the game server (WP 26.2, LEARNINGS §153): DnaArena with two attractors
## (`split`: player 0 pulls the cyan dust, player 1 the magenta), `quantised`, the bell at BELL, stepped by SsangLockstep
## instead of the clock. Each step a player's key is their five bits (DnaArena.drive). DustPlay and the bot drive it:
## `tick(real seconds, my bits, send)`, `receive(other's keys)`. When the battle ends (or the machines drift apart)
## `finished` is set and `final_args` is the "final" move: [winner 0 / 1 / 2 draw, steps, input digest, parents digest];
## [0, 0, −1, digest] = drifted apart (no result).

const DT := 1.0 / 60.0
const MAX_STEPS_A_TICK := 8
const STALL_S := 0.5

var arena: DnaArena
var ls: SsangLockstep
var match_id := ""
var me := -1
var finished := false
var final_args: Array = []
var stalled_s := 0.0
var parents_digest := 0
var cyan := 0                ## the player who plays cyan (parent A, attractor 0): the match record's "cyan"
var team := 0                ## this machine's colour: 0 cyan, 1 magenta (−1 watching)
var _acc := 0.0


func _init(id: String, player: int, text_a: String, text_b: String, seed: int, cyan_player: int = 0) -> void:
	match_id = id
	me = player
	cyan = cyan_player
	team = -1 if player < 0 else (0 if player == cyan_player else 1)
	arena = DnaArena.new(DnaBreeder.dna_of(text_a), DnaBreeder.dna_of(text_b), seed)
	arena.split = true
	arena.quantised = true
	arena.limit = DnaArena.BELL
	arena.mx = DnaBreeder.W * 0.25
	arena.mx2 = DnaBreeder.W * 0.75
	ls = SsangLockstep.new(player)
	parents_digest = digest_of(text_a, text_b)


## 16 bits of the parents' texts: two machines that read different lines end with different finals (no result).
static func digest_of(text_a: String, text_b: String) -> int:
	var d := (text_a + "\n" + text_b).sha256_buffer()
	return (d[0] << 8) | d[1]


## A board line named by the "parents" move: its block mod 100,000 and log index, newest first. {} = not read here.
static func find_line(lines: Array, block_low: int, log_index: int) -> Dictionary:
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		if ChatLines.is_chain_shaped(l) and int(l["block"]) % 100000 == block_low and int(l.get("log_index", 0)) == log_index:
			return l
	return {}


## The "parents" move's arguments for two lines.
static func parents_args(a: Dictionary, b: Dictionary) -> Array:
	return [int(a["block"]) % 100000, int(a.get("log_index", 0)), int(b["block"]) % 100000, int(b.get("log_index", 0))]


func tick(delta: float, local: Callable, send: Callable) -> int:
	if finished:
		return 0
	_acc = minf(_acc + delta, DT * MAX_STEPS_A_TICK)
	var played := 0
	while _acc >= DT and not finished:
		if ls.want_local():
			ls.add_local(int(local.call()))
		var o := ls.outgoing()
		if not o.is_empty():
			send.call(o)
		if not ls.ready():
			var f := ls.outgoing(true)
			if not f.is_empty():
				send.call(f)
			break
		_acc -= DT
		_play_one()
		played += 1
	while not finished and played < MAX_STEPS_A_TICK and ls.ready() and ls.behind() > SsangLockstep.DELAY + 2:
		_play_one()
		played += 1
	if ls.drift >= 0 and not finished:
		finished = true
		final_args = [0, 0, -1, parents_digest]
	stalled_s = 0.0 if played > 0 else stalled_s + delta
	return played


func _play_one() -> void:
	var p := ls.pair()
	arena.drive(0, int(p[cyan]))      # the cyan player's keys walk attractor 0
	arena.drive(1, int(p[1 - cyan]))
	var ended := arena.step()
	ls.advanced(arena.state_hash())
	if ended:
		finished = true
		var w: int = {"A": cyan, "B": 1 - cyan}.get(arena.winner, 2)  # the winning PLAYER
		final_args = [w, ls.step % 100000, ls.input_digest(), parents_digest]


func receive(body: Dictionary) -> bool:
	if String(body.get("match", "")) != match_id:
		return false
	return ls.incoming(int(body.get("by", -1)), int(body.get("from", -1)), String(body.get("bits", "")), body.get("h", []))


func stalled() -> bool:
	return not finished and stalled_s >= STALL_S


## A demo player's bits (the bot, the tests, tools): walk toward the other colour's dust, pull now and then.
func demo_bits() -> int:
	var mine_x := arena.mx if team != 1 else arena.mx2
	var mine_y := arena.my if team != 1 else arena.my2
	var sx := 0.0
	var sy := 0.0
	var n := 0
	for d in arena.dust:
		if int(d["team"]) != maxi(team, 0):
			sx += float(d["x"])
			sy += float(d["y"])
			n += 1
	var tx := sx / n if n > 0 else DnaBreeder.W * 0.5
	var ty := sy / n if n > 0 else DnaBreeder.H * 0.5
	var out := 0
	if tx > mine_x + 4.0:
		out |= DnaArena.AX_PLUS
	elif tx < mine_x - 4.0:
		out |= DnaArena.AX_MINUS
	if ty > mine_y + 4.0:
		out |= DnaArena.AY_PLUS
	elif ty < mine_y - 4.0:
		out |= DnaArena.AY_MINUS
	return out | (DnaArena.HOLD if ls.bits[maxi(me, 0)].size() % 120 < 40 else 0)
