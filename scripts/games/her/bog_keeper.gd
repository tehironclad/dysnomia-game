class_name BogKeeper
extends RefCounted
## Her Cedar Bog, kept (2026-12-06, "build everything"): her model (Gasp4.cedar_bog: her solar input, plants, herbivores,
## carnivores, her coefficients) run season by season, with three hands on it that are ours: the shade over the plants
## (the sun they take, ×0.7–1.3), the grazing (the herbivores' take of plants, ×0.6–1.4) and the hunt (the carnivores'
## take of herbivores, ×0.6–1.4). Each season brings what the seed brings (a drought, a bloom, a blight, a plague, a calm).
## Keep all three in health (her balance: plants ≈ 24, herbivores ≈ 0.64, carnivores ≈ 0.67 cal/cm²) for three years.
## Pure: a fixed-step RK4 (ours, not her GASP engine), a quarter year a season.

const SEASONS := 12
const DT := 0.01
const BANDS := [[12.0, 40.0], [0.3, 1.2], [0.25, 1.25]]   ## plants, herbivores, carnivores: health
const EVENTS := ["a calm season", "a drought: the sun's input × 0.6", "a bloom: the sun's input × 1.3",
	"a blight: a third of the plants die", "a plague: four herbivores in ten die"]

var s: Array = [Gasp4.START[0], Gasp4.START[1], Gasp4.START[2]]
var shade := 1.0
var graze := 1.0
var hunt := 1.0
var season := 0
var year_t := 0.0
var points := 0
var collapsed := false
var event := ""
var _events: Array = []


func _init(seed: int) -> void:
	var x := seed % 2147483647
	if x <= 0:
		x += 2147483646
	for i in SEASONS:
		x = (x * 48271) % 2147483647
		_events.append(EVENTS[0] if x % 5 == 0 or i == 0 else EVENTS[x % EVENTS.size()])


## Her equations with the three hands on them (and this season's weather).
func deriv(t: float, y: Array, sun_k: float) -> Array:
	var sun := Gasp4.sun(t) * sun_k * shade
	return [sun - 4.03 * y[0],
		0.48 * graze * y[0] - 17.87 * y[1],
		4.85 * hunt * y[1] - 4.65 * y[2]]


## Runs one season (a quarter year) and scores it.
func run_season() -> void:
	if done():
		return
	event = String(_events[season])
	var sun_k := 0.6 if event.begins_with("a drought") else (1.3 if event.begins_with("a bloom") else 1.0)
	if event.begins_with("a blight"):
		s[0] *= 0.67
	elif event.begins_with("a plague"):
		s[1] *= 0.6
	# Grazing takes plants as well as feeding herbivores; hunting thins herbivores as it feeds carnivores.
	for i in int(0.25 / DT):
		var y: Array = s
		var k1 := deriv(year_t, y, sun_k)
		var k2 := deriv(year_t + DT * 0.5, _add(y, k1, DT * 0.5), sun_k)
		var k3 := deriv(year_t + DT * 0.5, _add(y, k2, DT * 0.5), sun_k)
		var k4 := deriv(year_t + DT, _add(y, k3, DT), sun_k)
		for j in 3:
			s[j] = maxf(0.0, y[j] + DT / 6.0 * (k1[j] + 2.0 * k2[j] + 2.0 * k3[j] + k4[j]))
		s[0] = maxf(0.0, s[0] - DT * 0.48 * (graze - 1.0) * s[0] * 4.0)
		s[1] = maxf(0.0, s[1] - DT * 4.85 * (hunt - 1.0) * s[1] * 0.4)
		year_t += DT
	for j in 3:
		if s[j] >= BANDS[j][0] and s[j] <= BANDS[j][1]:
			points += 1
		if s[j] < BANDS[j][0] * 0.2:
			collapsed = true
	season += 1


static func _add(y: Array, k: Array, h: float) -> Array:
	return [y[0] + h * k[0], y[1] + h * k[1], y[2] + h * k[2]]


func healthy(j: int) -> bool:
	return s[j] >= BANDS[j][0] and s[j] <= BANDS[j][1]


func done() -> bool:
	return collapsed or season >= SEASONS


## 100 a level in health a season (3,600 for all three, all three years).
func score() -> int:
	return points * 100
