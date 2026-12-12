class_name EngineNetRun
extends RefCounted
## One machine's side of the engine house for two over the game server (WP 26.3b, LEARNINGS §156): one EngineSim, two
## pairs of hands. Player 0 is the DRIVER (the throttle: T/t), player 1 the STOKER (the inflow valve I/i and the bypass B).
## SsangLockstep carries each player's control a step (0 none, 1…5 = T t I i B, a digit of SsangLockstep.DIGITS) at 60
## steps a second; the engine steps every SUB-th (its own 10 a second). A control outside your role is ignored (on both
## machines alike). No ledger limit (`free_ledger`: nothing is posted). When the run ends, `final_args` is the "final" move:
## [the work in mJ, steps, input digest, stars]; [0, 0, −1, 0] = drifted apart (no result). The two win or lose together.

const DT := 1.0 / 60.0
const SUB := 6
const MAX_STEPS_A_TICK := 8
const STALL_S := 0.5
const OPS := ["", "T", "t", "I", "i", "B"]
const ROLE_OPS := [["T", "t"], ["I", "i", "B"]]
const ROLES := ["driver", "stoker"]

var sim: EngineSim
var ls: SsangLockstep
var match_id := ""
var me := -1
var finished := false
var final_args: Array = []
var stalled_s := 0.0
var _acc := 0.0


func _init(id: String, player: int, engine_i: int) -> void:
	match_id = id
	me = player
	sim = EngineSim.new(engine_i, seed_of(id))
	sim.free_ledger = true
	ls = SsangLockstep.new(player)


static func seed_of(id: String) -> int:
	return ("engine2:" + id).hash() & 0x7fffffff


static func code_of(op: String) -> int:
	return maxi(0, OPS.find(op))


## True when `op` is this player's to make.
static func allowed(player: int, op: String) -> bool:
	return player >= 0 and player <= 1 and op in ROLE_OPS[player]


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
		if c > 0 and c < OPS.size() and allowed(who, OPS[c]):
			sim.apply(OPS[c])
	var k := ls.step + 1
	if k % SUB == 0:
		sim.step()
	ls.advanced(sim.state_hash())
	if sim.done():
		finished = true
		final_args = [clampi(sim.score_mj(), 0, 99999), ls.step % 100000, ls.input_digest(), sim.stars()]


func receive(body: Dictionary) -> bool:
	if String(body.get("match", "")) != match_id:
		return false
	return ls.incoming(int(body.get("by", -1)), int(body.get("from", -1)), String(body.get("bits", "")), body.get("h", []))


func stalled() -> bool:
	return not finished and stalled_s >= STALL_S


## A demo pair of hands for this player's role (the bot, the tests, tools): the steady hand's choices, its own half only,
## one control at most every half second.
func demo_code() -> int:
	if ls.bits[maxi(me, 0)].size() % 30 != 0:
		return 0
	var e := sim
	if me == 0:
		var want_thr := 10 if e.pressure > 10500 else (7 if e.pressure > 6000 else (5 if e.pressure > 3000 else 3))
		if absi(e.throttle - want_thr) >= 1:
			return code_of("T" if e.throttle < want_thr else "t")
		return 0
	var want_byp := e.bypass
	if e.condensate > 1500:
		want_byp = true
	elif e.condensate < 200:
		want_byp = false
	if e.bypass != want_byp:
		return code_of("B")
	var want_in := clampi(5 + (700 - e.head) / 60, 0, 10)
	if absi(e.inflow - want_in) >= 1:
		return code_of("I" if e.inflow < want_in else "i")
	return 0
