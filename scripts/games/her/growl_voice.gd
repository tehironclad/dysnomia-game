class_name GrowlVoice
extends RefCounted
## Her Growl Teacher's sound (WP 25.1; `growl_teacher.html` l.564–1205), rendered sample by sample for an
## AudioStreamGenerator. Pure: no nodes; `fill(n)` returns stereo frames. Her graph, as her Web Audio nodes build it:
##
##   growl: an oscillator (triangle | sawtooth | sine) at the pitch, frequency-modulated by a sine LFO (its depth in Hz)
##     → lowpass at the cutoff → two band-passes in parallel (F1 at the cutoff, Q 8 + 24 Repetition; F2 at 2.2 × the cutoff,
##     Q 6 + 18 Repetition) → her RTL diode → her tunnel diode → her zener → her wavefolder sin(x·π·k) → out;
##     the wavefolder also feeds her BBD line (a delay of 0.08 s ± a wobble, a 1,200 Hz lowpass, feedback 0.35 × (1 − 0.7
##     Pleasure)); a sine an octave below (gain 0.35); all × 0.22 (her shimmer ± 0.015), × 0.6 out. Every 60 ms an 18 %
##     chance of a 4.5–6 kHz click (0.05, gone in 2 ms). Agitation jitters the pitch and drives the shapers harder.
##     Repel (her checkbox): rate × 4, depth × 1.8, cutoff × 0.5, zener × 2, RTL 2.5, tunnel 3.0.
##   target: the same oscillator and LFO → lowpass → 0.8 (her target voice is that simple), 2.5 s.
##   chirp: her echolocution, a sine sweeping 4,800 → 900 Hz in 0.12 s (into the lowpass while the growl sounds).
## Her Web Audio filters are the RBJ biquads (a lowpass's Q in dB, her default 1; a band-pass's Q plain). Her shaper curves
## are tables over x ∈ [−1, 1]; here the same formulas on the clamped sample. Ours: the sample rate, the per-sample render.

const RATE := 22050.0

var p := GrowlLessons.defaults()
var v := GrowlLessons.vaesen0()
var mode := ""            ## "" silent | "growl" | "target"
var rng := RandomNumberGenerator.new()

var _t := 0.0
var _gain := 0.0          ## synthGain (growl) or targetGain
var _gain_to := 0.0
var _gain_rate := 0.0     ## per second
var _jitter := 0.0
var _car := 0.0
var _lfo := 0.0
var _sub := 0.0
var _lp := Biquad.new()
var _f1 := Biquad.new()
var _f2 := Biquad.new()
var _bbd_lp := Biquad.new()
var _delay := PackedFloat32Array()
var _dw := 0
var _delay_s := 0.08
var _fb := 0.35
var _click_t := 0.0
var _click_left := 0
var _click_f := 0.0
var _click_ph := 0.0
var _click_n := 0
var _chirp_n := -1
var _chirp_ph := 0.0
var _left := -1           ## target: samples left before it fades


class Biquad:
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0

	## RBJ lowpass, `q_db` as Web Audio's lowpass Q (dB).
	func lowpass(f: float, q_db: float, rate: float) -> void:
		var w := TAU * clampf(f, 10.0, rate * 0.45) / rate
		var alpha := sin(w) / (2.0 * pow(10.0, q_db / 20.0))
		var c := cos(w)
		var a0 := 1.0 + alpha
		b0 = (1.0 - c) * 0.5 / a0
		b1 = (1.0 - c) / a0
		b2 = b0
		a1 = -2.0 * c / a0
		a2 = (1.0 - alpha) / a0

	## RBJ band-pass (0 dB peak), Web Audio's.
	func bandpass(f: float, q: float, rate: float) -> void:
		var w := TAU * clampf(f, 10.0, rate * 0.45) / rate
		var alpha := sin(w) / (2.0 * maxf(q, 0.0001))
		var c := cos(w)
		var a0 := 1.0 + alpha
		b0 = alpha / a0
		b1 = 0.0
		b2 = -alpha / a0
		a1 = -2.0 * c / a0
		a2 = (1.0 - alpha) / a0

	func run(x: float) -> float:
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		return y


func _init() -> void:
	_delay.resize(int(RATE * 0.2))
	_delay.fill(0.0)


# --- her shapers (l.564–636), on x clamped to [−1, 1] as her curve tables are ---------------------------------------------

static func fold(x: float, k: float) -> float:
	return sin(clampf(x, -1.0, 1.0) * PI * k)


static func zener(x: float, k: float) -> float:
	var b := clampf(x, -1.0, 1.0) * k + 0.15
	var s := b
	if b > 0.55:
		s = 0.55 + (b - 0.55) * 0.12
	elif b < -0.55:
		s = -0.55 + (b + 0.55) * 0.05
	return s - 0.15


static func rtl(x: float, k: float) -> float:
	var val := clampf(x, -1.0, 1.0) * k
	return 1.0 - exp(-val * 1.5) if val > 0.0 else maxf(-0.6, val * 0.4)


static func tunnel(x: float, k: float) -> float:
	var vv := clampf(x, -1.0, 1.0) * k
	var c := 0.0
	if vv >= 0.0:
		if vv < 0.15:
			c = vv / 0.15 * 0.8
		elif vv < 0.4:
			c = 0.8 - (vv - 0.15) / 0.25 * 0.6
		else:
			c = 0.2 + pow(vv - 0.4, 2.0) * 2.5
	else:
		c = vv * 3.0
	return clampf(c * 0.7, -1.0, 1.0)


static func wave(shape: int, ph: float) -> float:
	var f := ph - floorf(ph)
	match shape:
		0:
			return 4.0 * absf(f - 0.5) - 1.0  # triangle
		1:
			return 2.0 * f - 1.0  # sawtooth
	return sin(TAU * f)


# --- control -------------------------------------------------------------------------------------------------------------

## Starts her growl (her startGrowl: synthGain 0.001 → 0.22 in 0.1 s).
func start_growl() -> void:
	mode = "growl"
	_gain = 0.001
	_ramp(0.22, 0.1)
	_left = -1
	update(p, v)


## Her target for lesson `i`, 2.5 s (her playTargetLesson: 0.001 → 0.8 in 0.1 s).
func start_target(i: int) -> void:
	mode = "target"
	p = GrowlLessons.target(i)
	_gain = 0.001
	_ramp(0.8, 0.1)
	_left = int(RATE * 2.5)
	_lp.lowpass(float(p["cutoff"]), 1.0, RATE)


## Fades out in 0.1 s (her stop).
func stop() -> void:
	if mode != "":
		_ramp(0.0, 0.1)


func playing() -> bool:
	return mode != "" and (_gain > 0.0005 or _gain_to > 0.0)


## Her echolocution's chirp.
func chirp() -> void:
	_chirp_n = 0
	_chirp_ph = 0.0


func _ramp(to: float, secs: float) -> void:
	_gain_to = to
	_gain_rate = absf(to - _gain) / maxf(secs, 0.001)


## A slider moved (her updateParams' audio half): the new sliders and accumulators; her jitter and shimmer are thrown here.
func update(np: Dictionary, nv: Dictionary) -> void:
	p = np
	v = nv
	if mode != "growl":
		return
	var ag := float(v["ag"])
	_jitter = (rng.randf() - 0.5) * (2.8 + 12.0 * ag)
	if is_equal_approx(_gain_to, 0.22) and _gain >= 0.2:
		_gain = 0.22 + (rng.randf() - 0.5) * 0.03  # her shimmer
		_gain_to = _gain
	var repel := bool(p.get("repel", false))
	var cutoff := float(p["cutoff"])
	_lp.lowpass(cutoff * 0.5 if repel else cutoff, 1.0, RATE)
	_f1.bandpass(cutoff, 8.0 + 24.0 * float(v["rp"]), RATE)
	_f2.bandpass(cutoff * 2.2, 6.0 + 18.0 * float(v["rp"]), RATE)
	_bbd_lp.lowpass(1200.0, 1.0, RATE)
	_fb = 0.35 * (1.0 - 0.7 * float(v["pl"]))
	_delay_s = 0.08 + sin(_t * 3.5) * 0.015


## `n` stereo frames of her sound (silence when nothing plays).
func fill(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	if mode == "":
		return out
	var dt := 1.0 / RATE
	var shape := int(p["shape"])
	var repel := bool(p.get("repel", false))
	var lfo_hz := float(p["lfo"]) * (4.0 if repel and mode == "growl" else 1.0)
	var depth := float(p["depth"]) * (1.8 if repel and mode == "growl" else 1.0)
	var pitch := float(p["pitch"])
	var ag := float(v["ag"])
	var zk := (float(p["zener"]) * (2.0 if repel else 1.0)) * (1.0 + 1.2 * ag)
	var sk := float(p["shear"]) * (1.0 + ag)
	var rk := (2.5 if repel else 1.5) * (1.0 + 0.8 * ag)
	var tk := (3.0 if repel else 1.8) * (1.0 + 0.8 * ag)
	var dlen := _delay.size()
	var dsamp := clampi(int(_delay_s * RATE), 1, dlen - 1)
	for i in n:
		_t += dt
		if _gain < _gain_to:
			_gain = minf(_gain_to, _gain + _gain_rate * dt)
		elif _gain > _gain_to:
			_gain = maxf(_gain_to, _gain - _gain_rate * dt)
		var lfo := sin(TAU * _lfo)
		_lfo += lfo_hz * dt
		var f := pitch + (_jitter if mode == "growl" else 0.0) + depth * lfo
		_car += f * dt
		var x := _lp.run(wave(shape, _car) + _chirp_sample(dt))
		var s := 0.0
		if mode == "growl":
			var y := _f1.run(x) + _f2.run(x)
			y = fold(zener(tunnel(rtl(y, rk), tk), zk), sk)
			var rd := _dw - dsamp
			if rd < 0:
				rd += dlen
			var wet := _bbd_lp.run(_delay[rd])
			_delay[_dw] = y + wet * _fb
			_dw = (_dw + 1) % dlen
			_sub += (pitch * 0.5 + _jitter * 0.5) * dt
			s = _gain * (y + wet + 0.35 * sin(TAU * _sub)) + _click(dt)
		else:
			s = _gain * x
		var o := clampf(0.6 * s, -1.0, 1.0)
		out[i] = Vector2(o, o)
		if _left > 0:
			_left -= 1
			if _left == 0:
				_ramp(0.0, 0.1)
		if _gain_to <= 0.0 and _gain <= 0.0005:
			mode = ""
			for j in range(i + 1, n):
				out[j] = Vector2.ZERO
			break
	return out


## Her micro-clicks: every 60 ms, 18 %, a sine at 4.5–6 kHz, 0.05 falling to 0.001 in 2 ms, 3 ms long.
func _click(dt: float) -> float:
	_click_t += dt
	if _click_t >= 0.06:
		_click_t -= 0.06
		if rng.randf() < 0.18:
			_click_n = int(RATE * 0.003)
			_click_left = _click_n
			_click_f = 4500.0 + rng.randf() * 1500.0
			_click_ph = 0.0
	if _click_left <= 0:
		return 0.0
	var k := float(_click_n - _click_left) / RATE
	_click_left -= 1
	_click_ph += _click_f * dt
	return 0.05 * pow(0.001 / 0.05, minf(1.0, k / 0.002)) * sin(TAU * _click_ph)


## Her chirp's sample: 4,800 → 900 Hz (exponential) in 0.12 s; 0.4 at 10 ms, falling to 0.001 at 0.15 s.
func _chirp_sample(dt: float) -> float:
	if _chirp_n < 0:
		return 0.0
	var k := float(_chirp_n) / RATE
	_chirp_n += 1
	if k > 0.16:
		_chirp_n = -1
		return 0.0
	var hz := 4800.0 * pow(900.0 / 4800.0, minf(1.0, k / 0.12))
	_chirp_ph += hz * dt
	var g := (0.001 + (0.4 - 0.001) * k / 0.01) if k < 0.01 else 0.4 * pow(0.001 / 0.4, minf(1.0, (k - 0.01) / 0.14))
	return g * sin(TAU * _chirp_ph)
