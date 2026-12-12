class_name MoniacPuzzle
extends RefCounted
## Her MONIAC, by hand (2026-12-06, "build everything"): Phillips's hydraulic economy as her books rebuild it, her
## chambers on the Antikythera deck with her heads (Antikythera.WHEELS: Income Reservoir Y 600 mm, Consumption Flume C
## 450, Savings Siphon S 150, Investment Chamber I 150, Government Expenditure Flume G 100, Taxation Siphon T 100). All
## the water starts in Y; four valves (ours) set the flows: the savings rate and the tax rate out of Y, the interest
## throttle (her L/r) from S into I, and the spending tap from T into G; C, I and G flow back into Y. Bring every chamber
## to her head and hold it there through the shocks (a run on savings, a tax cut, a spending spree…, from the seed).
## The flows are ours, set so that her heads are the balance; the heads are hers. Pure, ten steps a second.

const TICKS := 1200         ## 120 s
const BAND := 0.12          ## within 12 % of her head
const HEADS := {"Y": 600.0, "C": 450.0, "S": 150.0, "I": 150.0, "G": 100.0, "T": 100.0}
const NAMES := {"Y": "Income Reservoir Y", "C": "Consumption Flume C", "S": "Savings Siphon S", "I": "Investment Chamber I",
	"G": "Government Expenditure Flume G", "T": "Taxation Siphon T"}
const ORDER := ["Y", "C", "S", "I", "G", "T"]
const VALVES := [["savings", 20], ["tax", 20], ["interest", 10], ["spend", 10]]  ## [name, top]
const SOLUTION := [3, 2, 3, 3]  ## the valves at which her heads balance (a test checks it)

var lv := {"Y": 1550.0, "C": 0.0, "S": 0.0, "I": 0.0, "G": 0.0, "T": 0.0}
var valve := [5, 5, 5, 5]
var t := 0
var held := 0
var shocks: Array = []      ## [{t, what}] from the seed
var last_shock := ""
var quantised := false      ## WP 26.4: two machines in lockstep: every level snapped to 1/1024 mm after a step


func _init(seed: int) -> void:
	var s := seed % 2147483647
	if s <= 0:
		s += 2147483646
	var kinds := ["a run on savings: S loses a third", "a tax cut: T empties into Y", "a spending spree: G draws 60 mm from Y",
		"a consumption boom: C takes 80 mm from Y", "an investment slump: I drains back into Y"]
	for k in range(200, TICKS, 250):
		s = (s * 48271) % 2147483647
		shocks.append({"t": k, "what": kinds[s % kinds.size()]})


func _shock(what: String) -> void:
	last_shock = what
	if what.begins_with("a run"):
		lv.Y += lv.S / 3.0
		lv.S -= lv.S / 3.0
	elif what.begins_with("a tax cut"):
		lv.Y += lv.T
		lv.T = 0.0
	elif what.begins_with("a spending"):
		var m := minf(60.0, lv.Y)
		lv.Y -= m
		lv.G += m
	elif what.begins_with("a consumption"):
		var m2 := minf(80.0, lv.Y)
		lv.Y -= m2
		lv.C += m2
	else:
		lv.Y += lv.I
		lv.I = 0.0


func step() -> void:
	if done():
		return
	for sh in shocks:
		if int(sh.t) == t:
			_shock(String(sh.what))
	var out_y: float = lv.Y * 0.01
	var to_s: float = out_y * valve[0] / 20.0
	var to_t: float = out_y * valve[1] / 20.0
	var to_c: float = maxf(0.0, out_y - to_s - to_t)
	var c_out: float = lv.C * 0.01
	var s_out: float = lv.S * valve[2] * 0.002
	var i_out: float = lv.I * 0.006
	var t_out: float = lv.T * valve[3] * 0.002
	var g_out: float = lv.G * 0.006
	lv.Y += c_out + i_out + g_out - (to_s + to_t + to_c)
	lv.C += to_c - c_out
	lv.S += to_s - s_out
	lv.I += s_out - i_out
	lv.T += to_t - t_out
	lv.G += t_out - g_out
	if quantised:
		for k in ORDER:
			lv[k] = roundf(float(lv[k]) * 1024.0) / 1024.0
	if balanced():
		held += 1
	t += 1


## Every chamber within BAND of her head.
func balanced() -> bool:
	for k in ORDER:
		if absf(float(lv[k]) - float(HEADS[k])) > float(HEADS[k]) * BAND:
			return false
	return true


func done() -> bool:
	return t >= TICKS


## Seconds held at her balance × 100.
func score() -> int:
	return held * 10


## A number for the run's state (two machines compare it: SsangLockstep's check).
func state_hash() -> int:
	var h := 2166136261
	var vals: Array = [t, held] + valve
	for k in ORDER:
		vals.append(int(roundf(float(lv[k]) * 1024.0)))
	for v in vals:
		h = ((h ^ int(v)) * 16777619) & 0x7fffffff
	return h


## A valve one notch open (+1) or shut (−1), within its range.
func turn(i: int, d: int) -> void:
	if i >= 0 and i < 4:
		valve[i] = clampi(int(valve[i]) + signi(d), 0, int(VALVES[i][1]))


## A steady hand for valve `i` (the bot, tests, previews): the setting at which the heads balance, a notch more or less
## while the chamber it feeds is 5 % off its head (savings → S, tax → T, interest → I, spending → G).
func steady_want(i: int) -> int:
	var k: String = ["S", "T", "I", "G"][i]
	var e := (float(lv[k]) - float(HEADS[k])) / float(HEADS[k])
	return clampi(int(SOLUTION[i]) + (1 if e < -0.05 else (-1 if e > 0.05 else 0)), 0, int(VALVES[i][1]))

