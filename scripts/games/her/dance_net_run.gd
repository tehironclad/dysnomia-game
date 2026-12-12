class_name DanceNetRun
extends RefCounted
## One machine's side of the Court's dance for two over the game server (WP 26.5, LEARNINGS §159): one BearDance, four
## lanes, two dancers. Player 0 strikes the two left lanes (Juror 1, Witness A), player 1 the two right (Witness B,
## Juror 2). SsangLockstep carries each player's strikes a step as four lane bits (a digit 0…15) at 60 steps a second.
## A key read at step k − DELAY plays at step k, so a strike is judged at the time it was PRESSED: song time
## `t(k − DELAY)` on both machines, never the play step's (the lockstep's 133 ms never costs a PERFECT). The misses are
## swept on the same clock. Strikes on the other player's lanes are ignored on both machines alike. One song, one score,
## made together: `final_args` = [points, steps, input digest, stars]; [0, 0, −1, 0] = drifted apart (no result).

const DT := 1.0 / 60.0
const LEAD_S := 2.0          ## the Judge's bar before the song (as BearPanel)
const MAX_STEPS_A_TICK := 8
const STALL_S := 0.5
const ROLE_LANES := [[0, 1], [2, 3]]

var sim: BearDance
var ls: SsangLockstep
var match_id := ""
var me := -1
var finished := false
var final_args: Array = []
var stalled_s := 0.0
var struck: Array = []       ## [lane, word] since the last `take_struck` (for the floor and the bears)
var _acc := 0.0


func _init(id: String, player: int, edo = null) -> void:
	match_id = id
	me = player
	sim = BearDance.new(edo, seed_of(id))
	ls = SsangLockstep.new(player)


static func seed_of(id: String) -> int:
	return ("dance2:" + id).hash() & 0x7fffffff


## Pure: song time at lockstep step k.
static func t_at(k: int) -> float:
	return float(k) * DT - LEAD_S


## Pure: the lane bits a player's strikes may carry (the others are dropped).
static func mask_of(player: int) -> int:
	if player < 0 or player > 1:
		return 0
	var m := 0
	for l in ROLE_LANES[player]:
		m |= 1 << int(l)
	return m


## 0–3 stars at half, three quarters and nine tenths of the notes struck.
static func stars_of(counts: Dictionary, total: int) -> int:
	if total <= 0:
		return 0
	var hit := float(int(counts.get("perfect", 0)) + int(counts.get("good", 0))) / float(total)
	return 3 if hit >= 0.9 else (2 if hit >= 0.75 else (1 if hit >= 0.5 else 0))


## Song time the floor shows now (the play step's).
func now() -> float:
	return t_at(ls.step)


func tick(delta: float, local: Callable, send: Callable) -> int:
	if finished:
		return 0
	_acc = minf(_acc + delta, DT * MAX_STEPS_A_TICK)
	var played := 0
	while _acc >= DT and not finished:
		if ls.want_local():
			ls.add_local(int(local.call()) & mask_of(me))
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
	var pressed := t_at(ls.step - SsangLockstep.DELAY)
	for who in 2:
		var bits := int(p[who]) & mask_of(who)
		for lane in 4:
			if bits & (1 << lane):
				struck.append([lane, sim.strike(lane, pressed)])
	if sim.sweep(pressed) > 0:
		struck.append([-1, "miss"])
	ls.advanced(state_hash())
	if sim.done(pressed):
		finished = true
		final_args = [clampi(sim.score(), 0, 9999999), ls.step % 100000, ls.input_digest(), stars_of(sim.counts, sim.notes.size())]


func state_hash() -> int:
	var h := 2166136261
	for v in [ls.step, sim.points, sim.combo, int(sim.counts.perfect), int(sim.counts.good), int(sim.counts.miss)]:
		h = ((h ^ int(v)) * 16777619) & 0x7fffffff
	return h


func take_struck() -> Array:
	var out := struck
	struck = []
	return out


func receive(body: Dictionary) -> bool:
	if String(body.get("match", "")) != match_id:
		return false
	return ls.incoming(int(body.get("by", -1)), int(body.get("from", -1)), String(body.get("bits", "")), body.get("h", []))


func stalled() -> bool:
	return not finished and stalled_s >= STALL_S


## A demo pair of feet for this player's lanes (the bot, the tests, tools): it strikes a note when the key read now will
## be judged nearest that note's time (now + 0 after the delay: see the header), and lets one note in seven go by.
func demo_code() -> int:
	var k: int = ls.bits[maxi(me, 0)].size()  # this key plays at step k and is judged at t_at(k − DELAY)
	var at := t_at(k - SsangLockstep.DELAY)
	var out := 0
	for idx in sim.notes.size():
		var n: Dictionary = sim.notes[idx]
		if String(n.judged) != "" or not (int(n.lane) in ROLE_LANES[maxi(me, 0)]):
			continue
		if absf(float(n.t) - at) <= DT * 0.5 and idx % 7 != 3:
			out |= 1 << int(n.lane)
	return out
