class_name MoniacNetRun
extends RefCounted
## One machine's side of the MONIAC for two over the game server (WP 26.4, LEARNINGS §157): one MoniacPuzzle, two pairs of
## hands. Player 0 holds the valves out of income (the savings rate and the tax rate), player 1 the two that return it (the
## interest throttle and the spending tap). SsangLockstep carries each player's turn a step (0 none, 1…8 = 1 + valve·2 + 0
## open / 1 shut, a digit of SsangLockstep.DIGITS) at 60 steps a second; the puzzle steps every SUB-th (its own 10 a
## second), its levels snapped (`quantised`). A turn of the other player's valve is ignored on both machines alike. When the
## run ends, `final_args` is the "final" move: [score, steps, input digest, stars]; [0, 0, −1, 0] = drifted apart.
## The two hold the balance, or lose it, together.

const DT := 1.0 / 60.0
const SUB := 6
const MAX_STEPS_A_TICK := 8
const STALL_S := 0.5
const ROLE_VALVES := [[0, 1], [2, 3]]
const ROLES := ["income (savings and tax)", "return (interest and spending)"]

var sim: MoniacPuzzle
var ls: SsangLockstep
var match_id := ""
var me := -1
var finished := false
var final_args: Array = []
var stalled_s := 0.0
var _acc := 0.0


func _init(id: String, player: int) -> void:
	match_id = id
	me = player
	sim = MoniacPuzzle.new(seed_of(id))
	sim.quantised = true
	ls = SsangLockstep.new(player)


static func seed_of(id: String) -> int:
	return ("moniac2:" + id).hash() & 0x7fffffff


## The code for turning valve `i` one notch open (+1) or shut (−1).
static func code_of(i: int, d: int) -> int:
	return 1 + i * 2 + (0 if d > 0 else 1)


static func valve_of(code: int) -> int:
	return (code - 1) / 2 if code >= 1 and code <= 8 else -1


## True when the valve `code` turns is this player's.
static func allowed(player: int, code: int) -> bool:
	return player >= 0 and player <= 1 and valve_of(code) in ROLE_VALVES[player]


## 0–3 stars at 20 / 40 / 60 s held at the balance.
static func stars_of(held_ticks: int) -> int:
	return 3 if held_ticks >= 600 else (2 if held_ticks >= 400 else (1 if held_ticks >= 200 else 0))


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
		final_args = [0, 0, -1, 0]
	stalled_s = 0.0 if played > 0 else stalled_s + delta
	return played


func _play_one() -> void:
	var p := ls.pair()
	for who in 2:
		var c := int(p[who])
		if allowed(who, c):
			sim.turn(valve_of(c), 1 if (c - 1) % 2 == 0 else -1)
	var k := ls.step + 1
	if k % SUB == 0:
		sim.step()
	ls.advanced(sim.state_hash())
	if sim.done():
		finished = true
		final_args = [clampi(sim.score(), 0, 99999), ls.step % 100000, ls.input_digest(), stars_of(sim.held)]


func receive(body: Dictionary) -> bool:
	if String(body.get("match", "")) != match_id:
		return false
	return ls.incoming(int(body.get("by", -1)), int(body.get("from", -1)), String(body.get("bits", "")), body.get("h", []))


func stalled() -> bool:
	return not finished and stalled_s >= STALL_S


## A demo pair of hands for this player's valves (the bot, the tests, tools): MoniacPuzzle.steady_want, one turn at most
## every half second.
func demo_code() -> int:
	if ls.bits[maxi(me, 0)].size() % 30 != 0:
		return 0
	for i in ROLE_VALVES[maxi(me, 0)]:
		var want := sim.steady_want(i)
		var v := int(sim.valve[i])
		if v != want:
			return code_of(i, 1 if v < want else -1)
	return 0
