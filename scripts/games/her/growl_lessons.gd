class_name GrowlLessons
extends RefCounted
## Her Growl Teacher (WP 25.1, LEARNINGS §150; entropy-ai-pulse `atropa/frontend/growl_teacher.html`, the site's copy
## `apps/growl-teacher.html`). Pure: her nine lessons, her sliders, her score, her three "Vaesen" accumulators and her
## echolocution, ported as her code has them (line numbers in LEARNINGS §150). The sound is GrowlVoice's.
##
## Hers: the lessons and their numbers (pitch, LFO rate and depth, cutoff, carrier shape), the slider ranges, the score
## (each difference normalised by 100 / 15 / 30 / 400 Hz, a wrong shape 0.4, the five averaged; match = round((1 − error) × 100)),
## the pass at 92 %, the starting offsets (target ± 10 Hz pitch, ± 2 Hz rate, ± 3 Hz depth, ± 50 Hz cutoff, the shape one
## off), the accumulators (Agitation from how fast the sliders move, Pleasure from the match, Repetition from resting on
## a note or hitting the pitch, each 0.95 old + 0.05 new) and the echolocution's quality (1.5 Pleasure + Repetition) ÷
## (1 + 2 Agitation). Her quirks are kept and said: a perfect match with the wrong shape scores exactly 92 and passes, and
## the Cow's 1.5 Hz rate is below her rate slider's 2 Hz (still passable).
## Ours: a passed lesson is kept on this computer (her page kept it for the visit only) and your bear can growl it.

const PASS := 92
const SHAPES := ["triangle", "sawtooth", "sine"]
const DECAY := 0.95

## Her nine lessons, verbatim numbers (her LESSONS, l.480–562); the titles shortened, her instructions kept.
const LESSONS := [
	{"id": "purr", "title": "Auncient Purr", "pitch": 55.0, "lfo": 8.0, "depth": 12.0, "cutoff": 140.0, "shape": 0,
		"say": "Aligning LFO oscillation parameters to emulate a resting Auncient Wavelet purr. Keep the carrier filter cutoff below 150Hz."},
	{"id": "scsi", "title": "WinchesterMQ SCSI Handshake", "pitch": 66.0, "lfo": 4.0, "depth": 15.0, "cutoff": 200.0, "shape": 2,
		"say": "Modulating carriers to match the SCSI handshake pulse frequency of the WinchesterMQ. Keep LFO sweep restricted for cycle stability."},
	{"id": "snarl", "title": "Interceptor Snarl", "pitch": 88.0, "lfo": 14.0, "depth": 25.0, "cutoff": 400.0, "shape": 1,
		"say": "An aggressive warning snarl. Boost LFO frequency above 12Hz, use a Sawtooth shape, and open the lowpass filter cutoff to expose harmonics."},
	{"id": "zmm", "title": "ZMM Contract Resolution", "pitch": 110.0, "lfo": 10.0, "depth": 30.0, "cutoff": 350.0, "shape": 0,
		"say": "Calibrating ZMM virtual hardware registers for address lookup loops. Keep the carrier frequency near 110Hz to resolve phase mismatch."},
	{"id": "decapitation", "title": "Auncient Wavelet Decapitation", "pitch": 35.0, "lfo": 22.0, "depth": 45.0, "cutoff": 90.0, "shape": 1,
		"say": "A highly distorted sub-bass rumble mimicking wave-trace cutting sequences. Lower the carrier pitch to 35Hz and filter cutoff below 100Hz."},
	{"id": "cow", "title": "Auncient Moeuuuur Cow", "pitch": 42.0, "lfo": 1.5, "depth": 40.0, "cutoff": 120.0, "shape": 1,
		"say": "Low pitch slow sweeps emulating a deep Auncient cow sound. Set base pitch to 42Hz, slow LFO frequency to 1.5Hz, and use a sawtooth waveform shape."},
	{"id": "crow", "title": "Auncient Crow Hiss-Growl", "pitch": 85.0, "lfo": 14.0, "depth": 35.0, "cutoff": 280.0, "shape": 1,
		"say": "Calibrating raw Crow Hiss-Growl threat response. Maintain base pitch at 85Hz, LFO frequency at 14Hz, and open filter cutoff to 280Hz."},
	{"id": "verlet", "title": "Spring-Damped Verlet Composure", "pitch": 70.0, "lfo": 6.0, "depth": 10.0, "cutoff": 150.0, "shape": 0,
		"say": "Aligning spring-damped Verlet composure values. LFO depth of 10Hz and base pitch of 70Hz balances momentum."},
	{"id": "vm_core", "title": "Dysnomia VM Core Resonance", "pitch": 130.0, "lfo": 18.0, "depth": 20.0, "cutoff": 480.0, "shape": 2,
		"say": "Calibrating Core VM trace lookup cycles. Increase pitch to 130Hz and LFO frequency to 18Hz to match address phase."},
]

## Her sliders (l.384–437): [min, max, step, default].
const SLIDERS := {
	"pitch": [30.0, 220.0, 1.0, 70.0], "lfo": [2.0, 25.0, 1.0, 6.0], "depth": [0.0, 50.0, 1.0, 10.0],
	"cutoff": [80.0, 1000.0, 1.0, 150.0], "shape": [0.0, 2.0, 1.0, 0.0], "zener": [1.0, 25.0, 1.0, 10.0],
	"shear": [1.0, 8.0, 0.1, 1.0],
}


## A slider's value as her range input keeps it: clamped to its range, rounded to its step.
static func snap(key: String, v: float) -> float:
	var s: Array = SLIDERS[key]
	var stepped := float(s[0]) + roundf((v - float(s[0])) / float(s[2])) * float(s[2])
	return clampf(snappedf(stepped, float(s[2])), float(s[0]), float(s[1]))


## Her sliders' defaults ({pitch, lfo, depth, cutoff, shape, zener, shear, repel}).
static func defaults() -> Dictionary:
	var out := {"repel": false}
	for k in SLIDERS:
		out[k] = float(SLIDERS[k][3])
	out["shape"] = int(out["shape"])
	return out


## Her lesson start (l.1138–1156): the target, each slider moved by her offsets (`rng` throws them), the shape one off,
## her zener 10 ± 3, repel off; then kept as her sliders keep values.
static func start(i: int, rng: RandomNumberGenerator, shear: float = 1.0) -> Dictionary:
	var t: Dictionary = LESSONS[i]
	return {
		"pitch": snap("pitch", float(t["pitch"]) + (rng.randf() * 20.0 - 10.0)),
		"lfo": snap("lfo", float(t["lfo"]) + (rng.randf() * 4.0 - 2.0)),
		"depth": snap("depth", float(t["depth"]) + (rng.randf() * 6.0 - 3.0)),
		"cutoff": snap("cutoff", float(t["cutoff"]) + (rng.randf() * 100.0 - 50.0)),
		"shape": (int(t["shape"]) + 1) % 3,
		"zener": snap("zener", 10.0 + floorf(rng.randf() * 6.0 - 3.0)),
		"shear": shear, "repel": false,
	}


## Her error (l.1080–1100): the five normalised differences, averaged. Only pitch, rate, depth, cutoff and shape count.
static func error(p: Dictionary, i: int) -> float:
	var t: Dictionary = LESSONS[i]
	return (absf(float(p["pitch"]) - float(t["pitch"])) / 100.0 + absf(float(p["lfo"]) - float(t["lfo"])) / 15.0
		+ absf(float(p["depth"]) - float(t["depth"])) / 30.0 + absf(float(p["cutoff"]) - float(t["cutoff"])) / 400.0
		+ (0.0 if int(p["shape"]) == int(t["shape"]) else 0.4)) / 5.0


## Her match: round((1 − error) × 100), 0…100.
static func accuracy(p: Dictionary, i: int) -> int:
	return clampi(int(roundf((1.0 - error(p, i)) * 100.0)), 0, 100)


static func passes(p: Dictionary, i: int) -> bool:
	return accuracy(p, i) >= PASS


## Her Vaesen accumulators ({ag, pl, rp}), started as hers: Agitation 0.1, Pleasure 0.9, Repetition 0.
static func vaesen0() -> Dictionary:
	return {"ag": 0.1, "pl": 0.9, "rp": 0.0}


## One slider move (her updateParams, l.973–1011): `last` is the previous {pitch, lfo, depth, cutoff}; `playing` = her
## growl is sounding. Returns the new accumulators and her dynamicInput.
static func move(v: Dictionary, p: Dictionary, last: Dictionary, i: int, playing: bool) -> Dictionary:
	var dyn := minf(1.0, (absf(float(p["pitch"]) - float(last["pitch"])) / 100.0 + absf(float(p["lfo"]) - float(last["lfo"])) / 15.0
		+ absf(float(p["depth"]) - float(last["depth"])) / 30.0 + absf(float(p["cutoff"]) - float(last["cutoff"])) / 400.0) * 6.0)
	var ag := DECAY * float(v["ag"]) + (1.0 - DECAY) * dyn
	var pl := DECAY * float(v["pl"]) + (1.0 - DECAY) * (1.0 - error(p, i))
	var excite := 0.0
	if playing:
		if dyn < 0.08:
			excite += 0.3  # resting on a note
		if absf(float(p["pitch"]) - float(LESSONS[i]["pitch"])) < 1.5:
			excite += 0.7  # the target's pitch, locked in
	var rp := DECAY * float(v["rp"]) + (1.0 - DECAY) * excite
	return {"ag": clampf(ag, 0.01, 1.0), "pl": clampf(pl, 0.01, 1.0), "rp": clampf(rp, 0.0, 1.0), "dyn": dyn}


## Her echolocution (l.1217–1272): the reflection's quality and what it does to the accumulators.
## {q, verdict: "high" | "dissonant" | "balanced", v (the new accumulators)}.
static func echo(v: Dictionary) -> Dictionary:
	var q := (float(v["pl"]) * 1.5 + float(v["rp"])) / (1.0 + float(v["ag"]) * 2.0)
	var out := v.duplicate()
	var verdict := "balanced"
	if q > 1.2:
		verdict = "high"
		out["pl"] = minf(1.0, float(v["pl"]) + 0.08)
	elif q < 0.6:
		verdict = "dissonant"
		out["ag"] = minf(1.0, float(v["ag"]) + 0.12)
	return {"q": q, "verdict": verdict, "v": out}


## Her echolocution's words.
static func echo_line(e: Dictionary) -> String:
	match String(e["verdict"]):
		"high":
			return "Echolocution: high reflection quality (%.2f). Accumulators aligned." % float(e["q"])
		"dissonant":
			return "Echolocution: dissonant reflection quality (%.2f). Agitation detected." % float(e["q"])
	return "Echolocution: balanced reflection quality (%.2f)." % float(e["q"])


static func index_of(id: String) -> int:
	for i in LESSONS.size():
		if String(LESSONS[i]["id"]) == id:
			return i
	return -1


## The lesson's target as a voice's parameters (her target's sliders; zener and shear as her defaults).
static func target(i: int) -> Dictionary:
	var t: Dictionary = LESSONS[i]
	return {"pitch": t["pitch"], "lfo": t["lfo"], "depth": t["depth"], "cutoff": t["cutoff"], "shape": t["shape"],
		"zener": 10.0, "shear": 1.0, "repel": false}
