class_name BogCase
extends RefCounted
## Her combined case at the Bog (WP 17.9, LEARNINGS §101): her GASP IV loop (her Auncient Ecosystem, "An approach to
## simulation modeling": PERFORMANCE MEASURES → SYSTEM DESCRIPTION → DESIGN ALTERNATIVES → ASSESSMENT) played on her
## Cedar Bog Lake. A design alternative is a time event (STOCK: +0.30 to the plants every DT years; DT is yours) and a
## state event (SPRAY: plants × 0.90 and herbivores × 0.85 when the herbivores rise through a threshold that is yours,
## the crossing located by KROSS bisection to her tolerance 0.01). The real `Gasp4` runs her model one year (her GPLOT's
## TNOW axis) and the run's measures are read as her COLCT/TIMST would: each level's time-weighted mean (TIMST), its
## least and most, the events' counts, the bisections, the RKF45 steps, and her GPLOT trace at a fixed DTPLT
## (25 points, as her panel 9 shows). Her model, her events, her loop; the assessment's aim is ours, labelled ours.
## Pure; deterministic; no chain.

const HORIZON := 1.0                         ## TNOW 0 → 1 year (her GPLOT's axis; her STOCK = 10 at DT 0.10)
const GPLOT_PTS := 25                        ## her panel 9's GPLOT_PTS
const STOCK_ADD := 0.30                      ## her STOCK: plants + 0.30
const SPRAY_PLANTS := 0.90                   ## her SPRAY: plants × 0.90
const SPRAY_HERBS := 0.85                    ##            herbivores × 0.85
const KROSS_TOL := 0.01                      ## her tolerance on the crossing
const HERS := {"period": 0.10, "threshold": 0.60}
const PERIODS := [0.0, 0.05, 0.10, 0.15, 0.20, 0.25, 0.33, 0.50]   ## STOCK every DT years (0: no STOCK)
const THRESHOLDS := [0.0, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80, 0.90, 1.00]  ## SPRAY at (0: no SPRAY)
## Her proof's panel 9 ("Live event counts"), shown beside a run for comparison; never as this run's.
const HER_SLIDE := {"STOCK": 10, "REPLEN": 3, "SPRAY": 2, "KROSS": 3, "GPLOT_PTS": 25, "RKF45_STEPS": 54}
## Ours: the assessment. Her balance for the herbivores is ≈ 0.64 cal/cm² (BogKeeper); the aim is to hold them within
## ±0.10 of it for as much of the year as you can, each SPRAY costing 10 of the 1,000.
const BALANCE := 0.64
const BAND := [0.54, 0.74]
const SPRAY_COST := 10


static func label(alt: Dictionary) -> String:
	var p := float(alt.get("period", 0.0))
	var th := float(alt.get("threshold", 0.0))
	return "%s · %s" % ["STOCK every %.2f yr" % p if p > 0.0 else "no STOCK",
		"SPRAY at herbivores ↑ %.2f" % th if th > 0.0 else "no SPRAY"]


static func is_hers(alt: Dictionary) -> bool:
	return is_equal_approx(float(alt.get("period", -1.0)), float(HERS["period"])) \
		and is_equal_approx(float(alt.get("threshold", -1.0)), float(HERS["threshold"]))


## The alternative's events for Gasp4.run (fresh each call: the engine keeps its timed events' next times in them).
static func events(alt: Dictionary) -> Dictionary:
	var every: Array = []
	var when: Array = []
	var p := float(alt.get("period", 0.0))
	var th := float(alt.get("threshold", 0.0))
	if p > 0.0:
		every.append({"name": "STOCK", "period": p, "act": func(_t: float, y: Array) -> Array:
			y[0] += STOCK_ADD
			return y})
	if th > 0.0:
		when.append({"name": "SPRAY", "dir": 1, "tol": KROSS_TOL, "g": func(_t: float, y: Array) -> float: return float(y[1]) - th,
			"act": func(_t: float, y: Array) -> Array:
				y[0] *= SPRAY_PLANTS
				y[1] *= SPRAY_HERBS
				return y})
	return {"every": every, "when": when}


## One run of an alternative: {alt, samples, events, stats, gplot, measures, score}.
static func run(alt: Dictionary) -> Dictionary:
	var ev := events(alt)
	var r := Gasp4.run({"t1": HORIZON, "every": ev["every"], "when": ev["when"]})
	var m := measure(r)
	return {"alt": alt.duplicate(), "samples": r["samples"], "events": r["events"], "stats": r["stats"],
		"gplot": gplot(r["samples"], GPLOT_PTS), "measures": m, "score": assess(m)}


## Her COLCT/TIMST over a run: per level (plants, herbivores, carnivores) the time-weighted mean, least and most; the
## fraction of the year the herbivores spend in BAND; the counts.
static func measure(r: Dictionary) -> Dictionary:
	var s: Array = r["samples"]
	var mean := [0.0, 0.0, 0.0]
	var lo := [INF, INF, INF]
	var hi := [-INF, -INF, -INF]
	var in_band := 0.0
	var span := 0.0
	for i in s.size():
		for j in 3:
			var v := float(s[i]["y"][j])
			lo[j] = minf(lo[j], v)
			hi[j] = maxf(hi[j], v)
		if i == 0:
			continue
		var dt := float(s[i]["t"]) - float(s[i - 1]["t"])
		if dt <= 0.0:
			continue  # an event's jump: no time passes
		span += dt
		for j in 3:
			mean[j] += dt * 0.5 * (float(s[i]["y"][j]) + float(s[i - 1]["y"][j]))
		in_band += _time_in(float(s[i - 1]["y"][1]), float(s[i]["y"][1]), dt)
	for j in 3:
		mean[j] = mean[j] / span if span > 0.0 else float(s[0]["y"][j])
	var st: Dictionary = r["stats"]
	var counts: Dictionary = st["counts"]
	return {"mean": mean, "min": lo, "max": hi, "end": (r["y"] as Array).duplicate(),
		"in_band": in_band / span if span > 0.0 else 0.0,
		"STOCK": int(counts.get("STOCK", 0)), "SPRAY": int(counts.get("SPRAY", 0)),
		"KROSS": int(counts.get("SPRAY", 0)),  # each crossing the engine located (and filed: SPRAY fires on every one)
		"BISECT": int(st["bisections"]), "RKF45_STEPS": int(st["steps"]), "SHRINKS": int(st["shrinks"]),
		"GPLOT_PTS": GPLOT_PTS}


## How long, of a step of length dt from a to b (the herbivores, linear between samples), is spent inside BAND.
static func _time_in(a: float, b: float, dt: float) -> float:
	var lo: float = BAND[0]
	var hi: float = BAND[1]
	if is_equal_approx(a, b):
		return dt if a >= lo and a <= hi else 0.0
	var u0 := clampf((lo - a) / (b - a), 0.0, 1.0)
	var u1 := clampf((hi - a) / (b - a), 0.0, 1.0)
	return absf(u1 - u0) * dt


## Ours: per mille of the year the herbivores held her balance ±0.10, less SPRAY_COST a spray (never below 0).
static func assess(m: Dictionary) -> int:
	return maxi(0, int(round(1000.0 * float(m["in_band"]))) - SPRAY_COST * int(m["SPRAY"]))


## Her GPLOT: the levels at a fixed plot interval (DTPLT = HORIZON / (n − 1)), read from the run (linear between the
## engine's samples; at an event's instant, the value after it). [{t, y}].
static func gplot(samples: Array, n: int) -> Array:
	var out: Array = []
	var k := 0
	for i in n:
		var t := HORIZON * i / float(n - 1)
		while k + 1 < samples.size() and float(samples[k + 1]["t"]) <= t + 1e-12:
			k += 1
		var a: Dictionary = samples[k]
		var y: Array = (a["y"] as Array).duplicate()
		if k + 1 < samples.size() and float(samples[k + 1]["t"]) > float(a["t"]):
			var b: Dictionary = samples[k + 1]
			var u := (t - float(a["t"])) / (float(b["t"]) - float(a["t"]))
			for j in y.size():
				y[j] = lerpf(float(a["y"][j]), float(b["y"][j]), clampf(u, 0.0, 1.0))
		out.append({"t": t, "y": y})
	return out


## The next value of a knob's list from `v` (step ±1, clamped).
static func step(list: Array, v: float, by: int) -> float:
	var i := 0
	for k in list.size():
		if is_equal_approx(float(list[k]), v):
			i = k
	return float(list[clampi(i + by, 0, list.size() - 1)])
