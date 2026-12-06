class_name EngineSim
extends RefCounted
## Her engine house (2026-12-06, the owner: "build everything … refer to marias files"). Her QFNs Book (vol. I) names
## seven steam engines behind her FET cards, each with its material, and her MONIAC-FET safety interlock table (p. 37):
##     Siphon Overfill   Head > 1.1 m, Condensate > 2 g    clamps the inflow valve; opens the bypass
##     Pressure Surge    Pressure > 12 MPa                 trips the uniflow relief; clamps the throttle
##     Tare Breach       corrosion or arc rupture          clamps the gate valve; isolates the sump
## and each card a Work figure in μJ (≈ 6,500,000). You run one engine for 60 seconds: the throttle turns pressure into
## work, the inflow valve feeds the boiler, the bypass bleeds it; deliver her card's Work without tripping her
## interlocks. Which engine stands in a territory (YI # mod 7) and how each behaves are ours; her names, materials,
## limits and figures are hers. Pure and integer (kPa, mm, mg, μJ), ten steps a second: the same inputs, the same run.

const TICKS := 600                 ## 60 s
const SURGE_KPA := 12000           ## her 12 MPa
const OVERFILL_MM := 1100          ## her 1.1 m
const CONDENSATE_MG := 2000        ## her 2 g
const DRY_MM := 120                ## a boiler this low arcs: her Tare Breach (ours: the cause)
const CLAMP_TICKS := 30            ## an interlock holds for 3 s
const WORK_GOAL := 6500000         ## her cards' Work, μJ

## Her seven engines (vol. I), with what each is like to run (ours): heat (kPa a tick at full fire), flywheel (how
## much work a kPa of throttle makes, %), and boil (mm of water a tick at full throttle).
const ENGINES := [
	{"name": "Babbage-Saxton Rotary Dynamo", "material": "Bronze", "formula": "M_disc² + Φ_faraday² = Z_Saxton²", "heat": 240, "fly": 100, "boil": 7},
	{"name": "Stirling-Ruthven Regenerative", "material": "Nickel-Steel", "formula": "M_gauze² + Φ_stirling² = Z_Ruthven²", "heat": 200, "fly": 115, "boil": 5},
	{"name": "Appold-Bain Galvanic Sanctuary", "material": "Porcelain", "formula": "M_baryon² + Φ_muon² = Z_Jannah²", "heat": 260, "fly": 92, "boil": 8},
	{"name": "Cayley-Wheatstone Caloric EDO-22", "material": "Platinum", "formula": "M_caloric² + Φ_edo22² = Z_Wheatstone²", "heat": 220, "fly": 108, "boil": 6},
	{"name": "Gurney-Sturgeon Supersonic Eductor", "material": "Brass", "formula": "M_jet² + Φ_suction²", "heat": 300, "fly": 85, "boil": 9},
	{"name": "Armstrong-Snow Hydro-Electric", "material": ">150 kV Boxwood", "formula": "M_droplet² + …", "heat": 180, "fly": 125, "boil": 4},
	{"name": "Morey-Perkins Flash", "material": "10 MPa Chilled-Iron", "formula": "M_stator² + Φ_rotor²", "heat": 320, "fly": 80, "boil": 10},
]

var engine: Dictionary
var t := 0
var pressure := 2000     ## kPa
var head := 600          ## mm of water in the boiler's siphon
var condensate := 0      ## mg
var work := 0            ## μJ
var throttle := 3        ## 0–10
var inflow := 4          ## 0–10
var bypass := false
var clamp_inflow := 0    ## ticks left
var clamp_throttle := 0
var trips: Array = []    ## [{t, what}]
var breached := false
var _load: Array = []    ## the load each 10 s (a demand on the shaft, from the seed): 60–100 %


## Pure: which of her engines stands in a territory: its YI hexagram (Entropy mod 64) mod 7 (ours).
static func engine_for(yi) -> int:
	return int(yi) % ENGINES.size() if yi != null else 0


func _init(engine_i: int, seed: int) -> void:
	engine = ENGINES[clampi(engine_i, 0, ENGINES.size() - 1)]
	var s := seed % 2147483647
	if s <= 0:
		s += 2147483646
	for i in TICKS / 100:
		s = (s * 48271) % 2147483647
		_load.append(60 + s % 41)


func load_now() -> int:
	return int(_load[mini(t / 100, _load.size() - 1)])


## One tenth of a second.
func step() -> void:
	if done():
		return
	var thr := 0 if clamp_throttle > 0 else throttle
	var inf := 0 if clamp_inflow > 0 else inflow
	var byp := bypass or clamp_inflow > 0
	# The firebox heats; the throttle draws pressure into work; the bypass bleeds it.
	pressure += int(engine.heat) * (40 + head / 25) / 100
	var draw := thr * pressure / 55
	pressure -= draw + (pressure / 25 if byp else 0)
	pressure = maxi(pressure, 0)
	work += draw * int(engine.fly) * load_now() / 100
	# The siphon: the inflow feeds it, the throttle boils it away, the bypass drains it.
	head += inf * 11 - thr * int(engine.boil) - (14 if byp else 0)
	head = maxi(head, 0)
	condensate = maxi(0, condensate + thr * 3 - (18 if byp else 4))
	clamp_inflow = maxi(0, clamp_inflow - 1)
	clamp_throttle = maxi(0, clamp_throttle - 1)
	# Her interlocks.
	if head > OVERFILL_MM or condensate > CONDENSATE_MG:
		if clamp_inflow == 0:
			trips.append({"t": t, "what": "Siphon Overfill: inflow clamped, bypass open"})
		clamp_inflow = CLAMP_TICKS
	if pressure > SURGE_KPA:
		trips.append({"t": t, "what": "Pressure Surge: the relief trips, throttle clamped"})
		pressure = pressure * 55 / 100
		clamp_throttle = CLAMP_TICKS
	if head < DRY_MM and t > 20:
		trips.append({"t": t, "what": "Tare Breach: the dry boiler arcs, sump isolated"})
		breached = true
	t += 1


func done() -> bool:
	return breached or t >= TICKS


## Pure-ish: the run's score: the work delivered (μJ), halved by a Tare Breach.
func score() -> int:
	return work / 2 if breached else work


## How far to her card's Work: 0–3 stars at 50 / 75 / 100 %.
func stars() -> int:
	var w := score()
	return 3 if w >= WORK_GOAL else (2 if w >= WORK_GOAL * 3 / 4 else (1 if w >= WORK_GOAL / 2 else 0))
