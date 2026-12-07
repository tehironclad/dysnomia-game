class_name BearDance
extends RefCounted
## Her clockwork bears' dance (2026-12-06, "build everything"): her Auncient Court's five bears, at her pitches
## (AuncientCourt.BEARS: Judge 220 Hz, Witness A 310, Witness B 440, Juror 1 180, Juror 2 290), in her seating. The Judge
## keeps time; the other four sing, one lane each, and you strike each note as it reaches the line. The tempo comes
## from the territory's EDO-22 detent (Waat mod 22, her folio 193: 90 + 2 × detent beats a minute); the notes from the
## seed. Timing windows, combo and score are ours. Pure: times in seconds.

const LANES := [3, 1, 2, 4]          ## AuncientCourt.BEARS indexes: Juror 1, Witness A, Witness B, Juror 2 (her seating)
const SONG_S := 60.0
const PERFECT := 0.07
const GOOD := 0.14
const MISS_AFTER := 0.2

var bpm := 100.0
var notes: Array = []                 ## [{t, lane, judged: "" | perfect | good | miss}]
var combo := 0
var best_combo := 0
var points := 0
var counts := {"perfect": 0, "good": 0, "miss": 0}
## Points a lane's strikes multiply by: 2 for a singer your Beat holding has wound (LEARNINGS §65, ReactorMoves.SINGERS;
## only a holding read as "ok"), else 1. Local scoring only.
var lane_mult := [1, 1, 1, 1]


func _init(edo, seed: int) -> void:
	bpm = 90.0 + 2.0 * float(edo if edo != null else 5)
	var beat := 60.0 / bpm
	var s := seed % 2147483647
	if s <= 0:
		s += 2147483646
	var tt := beat * 4.0  # a bar of the Judge first
	var last_lane := -1
	while tt < SONG_S - beat:
		s = (s * 48271) % 2147483647
		var r := s % 100
		var lane := int(s / 100) % 4
		if lane == last_lane and r < 50:
			lane = (lane + 1 + r % 3) % 4
		notes.append({"t": tt, "lane": lane, "judged": ""})
		last_lane = lane
		if r < 20 and tt > beat * 16.0:  # a chord now and then, later in the song
			notes.append({"t": tt, "lane": (lane + 2) % 4, "judged": ""})
		tt += beat * (0.5 if r % 7 == 0 and tt > beat * 24.0 else 1.0)


## A strike on `lane` at song time `now`: the nearest unjudged note in that lane within GOOD, judged. "" = nothing there.
func strike(lane: int, now: float) -> String:
	var best := -1
	var bd := GOOD + 0.001
	for i in notes.size():
		var n: Dictionary = notes[i]
		if n.judged != "" or int(n.lane) != lane:
			continue
		var d := absf(float(n.t) - now)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return ""
	var j := "perfect" if bd <= PERFECT else "good"
	notes[best].judged = j
	counts[j] += 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	points += (300 if j == "perfect" else 100) * (1 + mini(combo, 40) / 10) * int(lane_mult[clampi(lane, 0, 3)])
	return j


## Notes passed the line unstruck: missed.
func sweep(now: float) -> int:
	var n_miss := 0
	for n in notes:
		if n.judged == "" and now > float(n.t) + MISS_AFTER:
			n.judged = "miss"
			counts.miss += 1
			combo = 0
			n_miss += 1
	return n_miss


func done(now: float) -> bool:
	return now >= SONG_S


func score() -> int:
	return points
