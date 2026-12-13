class_name SsangLockstep
extends RefCounted
## Ssang over the game server (WP 23.4, LEARNINGS §146): two machines run the same game in lockstep. Pure: no nodes,
## no clock, no network (SsangNetRun drives it; the tests wire two of them together).
##
##   Each player has ONE key a step (held or not): as pilot it jets the Turtle, as keeper it holds the trap. A machine
##   reads its player's key DELAY steps ahead of the step it plays in, and sends the bits in batches (NetSsang). A step
##   runs only when both players' bits for it are known, so both machines feed the same game the same inputs; while the
##   other's bits are late the game waits (a stall), it never guesses them.
##   Every CHECK steps each machine sends a number for its game's state (SsangTwo.state_hash); two different numbers for
##   one step = the machines drifted apart (`drift`): the match stops with no result. Never one machine's word over the other's.
##   Steps 0 … DELAY − 1 are "no key" for both (nobody could have pressed anything for them).

const DELAY := 8         ## steps between reading a key and playing it (≈ 133 ms at 60 Hz)
const BATCH := 3         ## steps a message (20 a second)
const CHECK := 60        ## a state number every second
const MAX_BITS := 64     ## bits in one message
const KEEP_HASHES := 40  ## checks kept for comparing
## WP 26.2: a step's key is a number 0…31, one character of DIGITS (Ssang's 0/1 are "0"/"1", as before); the Dust
## Arena sends its five bits (DnaArena.drive) the same way.
const DIGITS := "0123456789abcdefghijklmnopqrstuv"

var me := -1             ## 0 / 1 (the record's players), -1 = only watching
var bits := [PackedByteArray(), PackedByteArray()]
var step := 0            ## the next step to play
var drift := -1          ## the first checked step where the two numbers differed; -1 = none
var hashes := [{}, {}]   ## step → number, each player's machine
var _sent := DELAY       ## the first of my steps not sent yet
var _hash_out: Array = []  ## [step, number] of mine not sent yet
var own := {}            ## watching (me = -1): step → this machine's number, compared with the players'
var watch_drift := -1    ## watching: the first checked step where this machine's game differs from the players'; -1 = none


func _init(player: int = -1) -> void:
	me = player
	for i in 2:
		bits[i].resize(DELAY)
		bits[i].fill(0)


## True when my key for the next step should be read now (no more than DELAY ahead of play).
func want_local() -> bool:
	return me >= 0 and bits[me].size() < step + DELAY


func add_local(down) -> void:
	if me >= 0:
		bits[me].append(clampi(int(down), 0, 31) if down is int else (1 if down else 0))


## The next message to send ({from, bits, h}), or {} while fewer than BATCH bits wait (`flush`: whatever waits).
func outgoing(flush: bool = false) -> Dictionary:
	if me < 0:
		return {}
	var n: int = bits[me].size() - _sent
	if n <= 0 and _hash_out.is_empty():
		return {}
	if n < BATCH and not flush:
		return {}
	n = mini(n, MAX_BITS)
	var s := ""
	for i in n:
		s += DIGITS[int(bits[me][_sent + i])]
	var out := {"from": _sent, "bits": s, "h": _hash_out.duplicate()}
	_sent += n
	_hash_out.clear()
	return out


## The other player's bits (and checks). False when they don't follow on from what is known (a gap or junk).
func incoming(who: int, from: int, s: String, h: Array = []) -> bool:
	if who != 0 and who != 1 or who == me or s.length() > MAX_BITS:
		return false
	for ch in s:
		if DIGITS.find(ch) < 0:
			return false
	var have: int = bits[who].size()
	if from > have or from < 0:
		return false  # a gap: the relay keeps order, so this is not a message of this match's
	for i in s.length():
		if from + i >= have:
			bits[who].append(DIGITS.find(s[i]))
	for e in h:
		if e is Array and e.size() == 2 and (e[0] is int or e[0] is float) and (e[1] is int or e[1] is float):
			var st := int(e[0])
			if st > 0 and st % CHECK == 0:
				hashes[who][st] = int(e[1])
				_compare(st)
				if me < 0:
					_compare_own(st)
	return true


## True when the next step can be played (both players' bits for it are known, no drift).
func ready() -> bool:
	return drift < 0 and step < bits[0].size() and step < bits[1].size()


## Steps known for both and not played yet.
func behind() -> int:
	return maxi(0, mini(bits[0].size(), bits[1].size()) - step)


## Both players' keys at the next step: [player 0, player 1].
func pair() -> Array:
	return [int(bits[0][step]), int(bits[1][step])]


## The game's IN_* bits for the next step: the pilot's key jets (right), the keeper's holds the trap (left).
func input_for(leg: int) -> int:
	var p := pair()
	var out := 0
	if p[SsangMatch.pilot_of(leg)]:
		out |= ArcadeGame.IN_RIGHT
	if p[SsangMatch.keeper_of(leg)]:
		out |= ArcadeGame.IN_LEFT
	return out


## The step was played; `state` is the game's number after it.
func advanced(state: int) -> void:
	step += 1
	if step % CHECK != 0:
		return
	if me >= 0:
		hashes[me][step] = state
		_hash_out.append([step, state])
		_compare(step)
	else:
		own[step] = state
		_compare_own(step)
	for k in own.keys():
		if int(k) < step - CHECK * KEEP_HASHES:
			own.erase(k)
	for i in 2:
		for k in (hashes[i] as Dictionary).keys():
			if int(k) < step - CHECK * KEEP_HASHES:
				(hashes[i] as Dictionary).erase(k)


## Watching: this machine's number against either player's for the same step (they agree with each other, or `drift`).
func _compare_own(st: int) -> void:
	if not own.has(st):
		return
	for i in 2:
		if hashes[i].has(st) and int(hashes[i][st]) != int(own[st]):
			if watch_drift < 0 or st < watch_drift:
				watch_drift = st
			return


func _compare(st: int) -> void:
	if hashes[0].has(st) and hashes[1].has(st) and int(hashes[0][st]) != int(hashes[1][st]):
		if drift < 0 or st < drift:
			drift = st


## A number for every key both players pressed so far (the "final" move carries 16 bits of it).
func input_digest(upto: int = -1) -> int:
	var n := step if upto < 0 else upto
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bits[0].slice(0, n))
	ctx.update(bits[1].slice(0, n))
	var d := ctx.finish()
	return (d[0] << 8) | d[1]
