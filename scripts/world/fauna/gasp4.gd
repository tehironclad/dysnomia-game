class_name Gasp4
extends RefCounted
## Her Cedar Bog Lake on a small GASP IV-style engine: a port of the site's lib/gasp4.js (golden:
## tests/golden/gasp4.json, `node tools/golden/gasp4.js <entropy-ai-pulse>`). Pure; deterministic.
##
## The model is the one her HASP / GASP IV reproduction proof prints (page 7, after Pritsker's GASP IV tutorial, 1976):
##     SS(6) = 95.9 (1 + 0.635 sin 2πt)                       solar input, t in years
##     DD(1) = SS(6) − 4.03 SS(1)                             plants
##     DD(2) = 0.48 SS(1) − 17.87 SS(2)                       herbivores
##     DD(3) = 4.85 SS(2) − 4.65 SS(3)                        carnivores
##     DD(4) = 2.55 SS(1) + 6.12 SS(2) + 1.95 SS(3)           organic matter
##     DD(5) = 1.00 SS(1) + 6.90 SS(2) + 2.70 SS(3)           ooze (sediment)
## Her start: plants 15.0, herbivores 0.8, carnivores 0.4, organic 10.0 (cal/cm²); the ooze starts at 0 (she gives none).
## The engine (the site's, ported line for line): Runge–Kutta–Fehlberg 4(5) under GASP IV's step rule (AAERR, RRERR,
## DTMIN, DTFUL), timed events the step lands on exactly, state events located by bisection before they fire.

const START := [15.0, 0.8, 0.4, 10.0, 0.0]
const NAMES := ["Plants", "Herbivores", "Carnivores", "Organic matter", "Ooze"]


static func sun(t: float) -> float:
	return 95.9 * (1.0 + 0.635 * sin(TAU * t))


static func cedar_bog(t: float, s: Array) -> Array:
	return [
		sun(t) - 4.03 * s[0],
		0.48 * s[0] - 17.87 * s[1],
		4.85 * s[1] - 4.65 * s[2],
		2.55 * s[0] + 6.12 * s[1] + 1.95 * s[2],
		1.00 * s[0] + 6.90 * s[1] + 2.70 * s[2],
	]


## y + h Σ c_i k_i (the site's order of operations, so the floats agree).
static func _axpy(y: Array, h: float, ks: Array, cs: Array) -> Array:
	var out := y.duplicate()
	for j in y.size():
		var acc := 0.0
		for i in ks.size():
			if cs[i] != 0.0:
				acc += cs[i] * ks[i][j]
		out[j] += h * acc
	return out


## One RKF45 step: {y: the 4th-order result, d: |y5 − y4| per state, err}.
static func rkf45(f: Callable, t: float, y: Array, h: float) -> Dictionary:
	var k1: Array = f.call(t, y)
	var k2: Array = f.call(t + h / 4.0, _axpy(y, h, [k1], [1.0 / 4.0]))
	var k3: Array = f.call(t + 3.0 * h / 8.0, _axpy(y, h, [k1, k2], [3.0 / 32.0, 9.0 / 32.0]))
	var k4: Array = f.call(t + 12.0 * h / 13.0, _axpy(y, h, [k1, k2, k3], [1932.0 / 2197.0, -7200.0 / 2197.0, 7296.0 / 2197.0]))
	var k5: Array = f.call(t + h, _axpy(y, h, [k1, k2, k3, k4], [439.0 / 216.0, -8.0, 3680.0 / 513.0, -845.0 / 4104.0]))
	var k6: Array = f.call(t + h / 2.0, _axpy(y, h, [k1, k2, k3, k4, k5], [-8.0 / 27.0, 2.0, -3544.0 / 2565.0, 1859.0 / 4104.0, -11.0 / 40.0]))
	var ks := [k1, k2, k3, k4, k5, k6]
	var y4 := _axpy(y, h, ks, [25.0 / 216.0, 0.0, 1408.0 / 2565.0, 2197.0 / 4104.0, -1.0 / 5.0, 0.0])
	var y5 := _axpy(y, h, ks, [16.0 / 135.0, 0.0, 6656.0 / 12825.0, 28561.0 / 56430.0, -9.0 / 50.0, 2.0 / 55.0])
	var err := 0.0
	var d: Array = []
	for j in y.size():
		d.append(absf(y5[j] - y4[j]))
		err = maxf(err, d[j] / (1.0 + absf(y4[j])))
	return {"y": y4, "err": err, "d": d}


## opts: f, y0, t0, t1, tol (AAERR), rrerr, dtmin, dtmax (DTFUL),
##       every: [{name, at0?, period, act(t, y) -> y}], when: [{name, g(t, y) -> float, dir, act(t, y) -> y, tol}]
## → {samples: [{t, y, event?}], events: [{t, name, y}], stats: {steps, shrinks, grows, bisections, counts}, y, t}
static func run(opts: Dictionary = {}) -> Dictionary:
	var f: Callable = opts.get("f", cedar_bog)
	var t: float = float(opts.get("t0", 0.0))
	var t1: float = 2.0 if opts.get("t1") == null else float(opts["t1"])
	var y: Array = (opts.get("y0", START) as Array).duplicate()
	var tol: float = float(opts["aaerr"]) if opts.get("aaerr") else (float(opts["tol"]) if opts.get("tol") else 1e-6)
	var rr: float = tol if opts.get("rrerr") == null else float(opts["rrerr"])
	var dtmin: float = float(opts["dtmin"]) if opts.get("dtmin") else 1e-6
	var dtmax: float = float(opts["dtful"]) if opts.get("dtful") else (float(opts["dtmax"]) if opts.get("dtmax") else 0.02)
	var h := minf(dtmax, 0.005)
	var every: Array = []
	for e in opts.get("every", []):
		every.append({"e": e, "next": float(e["period"]) if e.get("at0") == null else float(e["at0"])})
	var when: Array = opts.get("when", [])
	var samples: Array = [{"t": t, "y": y.duplicate()}]
	var events: Array = []
	var stats := {"steps": 0, "shrinks": 0, "grows": 0, "bisections": 0, "counts": {}}
	var guard := 0
	while t < t1 - 1e-12 and guard < 200000:
		guard += 1
		var next_timed := INF
		var which = null
		for x in every:
			if float(x["next"]) < next_timed:
				next_timed = float(x["next"])
				which = x
		var stop := minf(t1, next_timed)
		var hh := minf(h, stop - t)
		var r := rkf45(f, t, y, hh)
		var q := _ratio(r, tol, rr)
		if q > 1.0 and hh > dtmin:
			h = maxf(dtmin, minf(hh * 0.5, _next(hh, q, dtmin, dtmax)))
			stats["shrinks"] += 1
			continue
		# A state event inside this step? Locate it by bisection on the step length, then fire it.
		var crossed = null
		for w in when:
			var g0: float = w["g"].call(t, y)
			var g1: float = w["g"].call(t + hh, r["y"])
			var up := g0 < 0.0 and g1 >= 0.0
			var down := g0 > 0.0 and g1 <= 0.0
			var dir := int(w.get("dir", 0))
			if (dir > 0 and up) or (dir < 0 and down) or (dir == 0 and (up or down)):
				crossed = w
				break
		if crossed != null:
			var lo := 0.0
			var hi := hh
			var etol: float = float(crossed["tol"]) if crossed.get("tol") else 1e-4
			var g0c: float = crossed["g"].call(t, y)
			while hi - lo > etol * 1e-2:
				var mid := (lo + hi) / 2.0
				var ym: Array = rkf45(f, t, y, mid)["y"]
				if (float(crossed["g"].call(t + mid, ym)) >= 0.0) == (g0c >= 0.0):
					lo = mid
				else:
					hi = mid
				stats["bisections"] += 1
			y = rkf45(f, t, y, hi)["y"]
			t += hi
			stats["steps"] += 1
			samples.append({"t": t, "y": y.duplicate()})
			y = _fire(crossed["name"], crossed["act"], t, y, events, stats, samples)
			continue
		t += hh
		y = r["y"]
		stats["steps"] += 1
		samples.append({"t": t, "y": y.duplicate()})
		if which != null and absf(t - next_timed) < 1e-12:
			y = _fire(which["e"]["name"], which["e"]["act"], t, y, events, stats, samples)
			which["next"] = float(which["next"]) + float(which["e"]["period"])
		var nh := minf(_next(h, q, dtmin, dtmax), h * 4.0)  # the site's: from h, not hh
		if nh > h:
			stats["grows"] += 1
		h = nh
	return {"samples": samples, "events": events, "stats": stats, "y": y, "t": t}


static func _ratio(r: Dictionary, tol: float, rr: float) -> float:
	var q := 0.0
	for j in (r["d"] as Array).size():
		q = maxf(q, float(r["d"][j]) / (tol + rr * absf(float(r["y"][j]))))
	return q


static func _next(hh: float, q: float, dtmin: float, dtmax: float) -> float:
	return minf(dtmax, maxf(dtmin, hh * 0.9 * pow(1.0 / q if q > 0.0 else 1e5, 0.2)))


static func _fire(name: String, act: Callable, t: float, y: Array, events: Array, stats: Dictionary, samples: Array) -> Array:
	var ny: Array = act.call(t, y.duplicate())
	events.append({"t": t, "name": name, "y": ny.duplicate()})
	stats["counts"][name] = int(stats["counts"].get(name, 0)) + 1
	samples.append({"t": t, "y": ny.duplicate(), "event": name})
	return ny


## Her combined case, from her proof's SCOND / EVNTS listing: STOCK adds 0.30 to the plants every 0.10 yr; SPRAY
## scales plants by 0.90 and herbivores by 0.85 when "Akiko/4" crosses 0.60 (tolerance 0.01). Which variable crosses is
## the site's reading (the herbivores rising); her REPLEN gives no cap, so it is left out.
static func her_events() -> Dictionary:
	var stock := func(_t: float, y: Array) -> Array:
		y[0] += 0.30
		return y
	var spray := func(_t: float, y: Array) -> Array:
		y[0] *= 0.90
		y[1] *= 0.85
		return y
	return {
		"every": [{"name": "STOCK", "period": 0.1, "act": stock}],
		"when": [{"name": "SPRAY", "dir": 1, "tol": 0.01, "g": func(_t: float, y: Array) -> float: return y[1] - 0.60, "act": spray}],
	}
