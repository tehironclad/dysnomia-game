class_name HerInstruments
extends RefCounted
## Her instruments, voiced (WP 20.3, LEARNINGS §122). Pure: the grid, the rule, the voices as sample functions.
##
## Hers (verified in her files):
## - Her Doncamatic grid (TSVOS Vol. 4:193–204, "AuncientDoncamaticMatrix: 8 x 16 = 128"): TRACKS 0..7 are her eight
##   Srung-ma #244..#251 (the game's RimGuardians, in her order), STEPS 0..15 are "16 QFN Pins"; each row as she wrote it,
##   each with its tube: TUP/6L6GC (tracks 0–1), TUN/6550 (2–3), DUG/12AX7 (4–5), DUS/12AU7 (6–7). Her files disagree
##   on the banks: her litho plate proof writes "Rhab1:TUP/West … Rhab4:DUS/North", while her Doncamatic names track 0
##   "#244 Gzhi-rtsa" and her Srung-ma list stands Gzhi-rtsa at pins 1 & 2 (north). We follow the Doncamatic and the
##   Srung-ma list (each row at its daemon's own pads), so TUP sounds from the north (LEARNINGS §122, 2026-12-09).
## - Her four voices (QFN Vol. III:51645–51715, the Bionika Prophecy synthesizer / Organon): TUP a high-side windchest
##   source on the 16', 5-1/3' and 8' foundation registers; TUN a low-side siphon with a Vox Humana filter; DUG a
##   germanium ring modulator (Hypobar × Epibar); DUS the Plein Jeu full organ, 1V/Oct → EDO-22.
## - Her roots (auncient 21_bern1606_cantica…bessel_specimen, line 95, "Psalm CL Nodal Roots"): J0 = 0 at 2.4048,
##   5.5201, 8.6537; J1 = 0 at 3.8317, 7.0156, 10.1735.
## Ours: a step sounds only when its pad is lit (the pad's level, as the pads draw it; an unread bank is silent, the
## hollow north bank when GWAT() is 0 is silent), a sleeping or unread guardian is silent; the tempo; each track's
## pitch in her 22 above the land's tonic; how each voice is synthesised from her words; the kettle drum on the J0
## ratios and the cymbal on the J1 ratios (a struck circular membrane's own modes); the Plein Jeu's ranks.

const RATE := 22050
## Her grid, rows as written ("X" sounds, "." rests).
const GRID := [
	"X.X.X.X.X.X.X.X.",  # Track 0 #244 Gzhi-rtsa (TUP/6L6GC)
	".X.X.X.X.X.X.X.X",  # Track 1 #245 Chu-tshad (TUP/6L6GC)
	"XX..XX..XX..XX..",  # Track 2 #246 Rlangs (TUN/6550)
	"..XX..XX..XX..XX",  # Track 3 #247 Rtsa-thig (TUN/6550)
	"X..XX..XX..XX..X",  # Track 4 #248 Glog-'khyil (DUG/12AX7)
	".XX..XX..XX..XX.",  # Track 5 #249 Rang-'gul (DUG/12AX7)
	"XXX.XXX.XXX.XXX.",  # Track 6 #250 Thig-le (DUS/12AU7)
	"...X...X...X...X",  # Track 7 #251 Dus-'khor (DUS/12AU7)
]
const TRACK_NO := [244, 245, 246, 247, 248, 249, 250, 251]
const TUBES := ["TUP/6L6GC", "TUP/6L6GC", "TUN/6550", "TUN/6550", "DUG/12AX7", "DUG/12AX7", "DUS/12AU7", "DUS/12AU7"]
const VOICE_WORDS := {
	"TUP": "windchest, 16' · 5-1/3' · 8'",
	"TUN": "siphon, Vox Humana",
	"DUG": "ring modulator, Hypobar × Epibar",
	"DUS": "Plein Jeu, 1V/Oct → EDO-22",
}
## Ours: each track's pitch, steps of her 22 above the land's tonic (her just intervals: Sa, Pa, Ga, Ni, Ma, Dha, Re, Sa').
const PITCH := [22, 35, 29, 42, 31, 38, 26, 44]
const STEPS_PER_S := 2.0  ## ours: one turn of the 16 pads in 8 s
const J0 := [2.4048, 5.5201, 8.6537]
const J1 := [3.8317, 7.0156, 10.1735]


static func voice_of(track: int) -> String:
	return String(TUBES[track]).split("/")[0]


## Pure: does track k's row strike at step s? (her grid alone)
static func strikes(track: int, step: int) -> bool:
	return String(GRID[track])[posmod(step, 16)] == "X"


## Pure: pin p's (1..16) level in this package: 0..3, or -1 when unread (no package, its bank's number unread) or hollow
## (the north bank when GWAT() is 0: its pads are outlines, nothing lit).
static func pin_level(pkg: Dictionary, pin: int) -> int:
	var side := String(RimGuardians.SIDES[(pin - 1) / 4])
	for b in pkg.get("banks", []):
		if String(b["side"]) != side:
			continue
		if b["levels"] == null:
			return -1
		if side == "north" and not bool(pkg.get("gwat", false)):
			return -1
		return int(b["levels"][(pin - 1) % 4])
	return -1


## Pure: what guardian `k` plays at step `s`: {sound: bool, level, why}. Its row strikes, it is awake, and the step's pad
## (pin s + 1) is lit.
static func at_step(pkg: Dictionary, k: int, s: int) -> Dictionary:
	var w := RimGuardians.wake(pkg, k)
	if String(w["state"]) != "awake":
		return {"sound": false, "level": 0, "why": String(w["state"])}
	if not strikes(k, s):
		return {"sound": false, "level": 0, "why": "rest"}
	var lv := pin_level(pkg, posmod(s, 16) + 1)
	if lv <= 0:
		return {"sound": false, "level": 0, "why": "pad %d unlit" % (posmod(s, 16) + 1) if lv == 0 else "pad %d unread" % (posmod(s, 16) + 1)}
	return {"sound": true, "level": lv, "why": ""}


## Pure: the step at time `t` (seconds since the loop started).
static func step_at(t: float) -> int:
	return int(floor(t * STEPS_PER_S)) % 16


## Pure: her row as the plate shows it, with the pads that are lit marked: "X" strikes, "x" strikes an unlit pad,
## "." rests; "—" for every pad when the package is unread.
static func row_line(pkg: Dictionary, k: int) -> String:
	var out := ""
	for s in 16:
		var lv := pin_level(pkg, s + 1)
		if not strikes(k, s):
			out += "."
		elif lv > 0:
			out += "X"
		else:
			out += "x"
	return out


## Pure: the plate's lines for guardian k: her track and tube, the voice in her words, the row, how many steps sound.
static func plate_line(pkg: Dictionary, k: int) -> String:
	var v := voice_of(k)
	var w := RimGuardians.wake(pkg, k)
	var n := 0
	for s in 16:
		if bool(at_step(pkg, k, s)["sound"]):
			n += 1
	var tail := ""
	match String(w["state"]):
		"awake":
			tail = "plays %d of 16 steps" % n
		"unread":
			tail = "— (silent: unread)"
		_:
			tail = "silent (%s)" % String(w["state"])
	return "Track %d (#%d) · %s · %s\n[%s] %s" % [k, TRACK_NO[k], TUBES[k], VOICE_WORDS[v], row_line(pkg, k), tail]


## Pure: her Bessel ratios (each root over the first): J0 1 : 2.2954 : 3.5985, J1 1 : 1.8309 : 2.6551.
static func ratios(roots: Array) -> Array:
	var out: Array = []
	for r in roots:
		out.append(float(r) / float(roots[0]))
	return out


# --- Voices: f(t) sample functions (seconds → −1..1) -----------------------------------------------------

## TUP: the windchest's foundation registers on her 16', 5-1/3' and 8' (f/2, 3f/2, f), a breathy onset.
static func tup(f: float, t: float) -> float:
	var env := minf(1.0, t * 30.0) * exp(-2.4 * t)
	var chiff := exp(-60.0 * t) * sin(TAU * f * 4.02 * t) * 0.25
	return env * (0.45 * sin(TAU * f * 0.5 * t) + 0.6 * sin(TAU * f * t) + 0.3 * sin(TAU * f * 1.5 * t) + chiff)


## TUN: the siphon's reed (a pulse) through two vowel formants (Vox Humana: ≈ 600 and 1,000 Hz), with its tremulant.
static func tun(f: float, t: float) -> float:
	var env := minf(1.0, t * 18.0) * exp(-2.0 * t)
	var trem := 1.0 + 0.25 * sin(TAU * 5.5 * t)
	var s := 0.0
	for h in range(1, 12):
		var fh := f * h
		var formant := exp(-pow((fh - 600.0) / 220.0, 2.0)) + 0.7 * exp(-pow((fh - 1000.0) / 260.0, 2.0))
		s += (1.0 / h) * (0.25 + formant) * sin(TAU * fh * t)
	return env * trem * 0.45 * s


## DUG: her ring modulator: the carrier times a modulator a just major third (7 of her 22 steps) above it.
static func dug(f: float, t: float) -> float:
	var env := minf(1.0, t * 60.0) * exp(-4.5 * t)
	return env * 0.9 * sin(TAU * f * t) * sin(TAU * f * pow(2.0, 7.0 / 22.0) * t)


## DUS: the Plein Jeu, the full organ: 8', 4', 2-2/3', 2', 1-1/3', 1' ranks (1, 2, 3, 4, 6, 8 × f), a slow swell.
static func dus(f: float, t: float, seconds: float = 0.9) -> float:
	var env := minf(1.0, t * 8.0) * minf(1.0, maxf(0.0, (seconds - t) * 4.0))
	var s := 0.0
	for r in [[1.0, 0.5], [2.0, 0.4], [3.0, 0.25], [4.0, 0.22], [6.0, 0.12], [8.0, 0.1]]:
		s += float(r[1]) * sin(TAU * f * float(r[0]) * t)
	return env * 0.6 * s


## The kettle drum: her J0 roots as the membrane's modes (f × 1, 2.2954, 3.5985), each fading faster than the last.
static func kettle(f: float, t: float) -> float:
	var rs := ratios(J0)
	var s := 0.0
	var amp := [1.0, 0.45, 0.25]
	var decay := [3.0, 5.0, 8.0]
	for i in rs.size():
		s += float(amp[i]) * exp(-float(decay[i]) * t) * sin(TAU * f * float(rs[i]) * t)
	var thump := exp(-40.0 * t) * sin(TAU * f * 0.5 * t) * 0.6
	return 0.7 * (s + thump) * minf(1.0, t * 400.0)


## The cymbal: her J1 roots (f × 1, 1.8309, 2.6551) high up, each beating against a near twin, with a shimmer of noise
## (a fixed generator: the same cymbal every time).
static func cymbal(f: float, t: float, noise: float) -> float:
	var rs := ratios(J1)
	var s := 0.0
	for i in rs.size():
		s += sin(TAU * f * float(rs[i]) * t) + sin(TAU * f * float(rs[i]) * 1.013 * t)
	return exp(-3.2 * t) * (0.16 * s + 0.35 * noise * exp(-6.0 * t)) * minf(1.0, t * 800.0)


## The voice of track k at frequency f.
static func voice(k: int, f: float, t: float) -> float:
	match voice_of(k):
		"TUP":
			return tup(f, t)
		"TUN":
			return tun(f, t)
		"DUG":
			return dug(f, t)
		_:
			return dus(f, t)


# --- Rendering (cached by the caller; nothing is synthesised per frame) ---------------------------------------

## Renders f(t) and scales it to a peak of PEAK (each voice sums partials: never let one clip by itself).
const PEAK := 0.85


static func render(seconds: float, f: Callable) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		buf[i] = float(f.call(float(i) / RATE))
	return wav_of(buf)


## A buffer of samples at RATE as 16-bit, scaled to a peak of PEAK if it is louder.
static func wav_of(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n := buf.size()
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var g := PEAK / peak if peak > PEAK else 1.0
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		pcm.encode_s16(i * 2, int(clampf(buf[i] * g, -1.0, 1.0) * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = pcm
	return w


static func track_stream(k: int, tonic: float) -> AudioStreamWAV:
	var f := Edo22.hz(tonic, int(PITCH[k]))
	return render(1.0, func(t: float) -> float: return voice(k, f, t))


## A confirmed Beat: the kettle drum at the land's tonic and the cymbal five octaves up, together.
static func beat_stream(tonic: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xC7B1
	var noise := PackedFloat32Array()
	noise.resize(int(RATE * 2.2))
	for i in noise.size():
		noise[i] = rng.randf_range(-1.0, 1.0)
	var fc := Edo22.hz(tonic, 5 * Edo22.STEPS)
	return render(2.2, func(t: float) -> float:
		var i := mini(int(t * RATE), noise.size() - 1)
		return kettle(tonic, t) + cymbal(fc, t, noise[i]))


## Her Plein Jeu at the Heart on a confirmed Beat: the full organ on the tonic two octaves up, held and released.
static func plein_jeu_stream(tonic: float) -> AudioStreamWAV:
	var f := Edo22.hz(tonic, 2 * Edo22.STEPS)
	return render(3.0, func(t: float) -> float: return dus(f, t, 3.0) + 0.6 * dus(Edo22.hz(f, 13), t, 3.0))


## Pure (for tests): the energy of `stream` at frequency f (one Goertzel bin over its first `seconds`).
static func energy_at(stream: AudioStreamWAV, f: float, seconds: float = 0.5) -> float:
	var n := mini(int(RATE * seconds), stream.data.size() / 2)
	var w := TAU * f / RATE
	var c := 2.0 * cos(w)
	var s1 := 0.0
	var s2 := 0.0
	for i in n:
		var x := float(stream.data.decode_s16(i * 2)) / 28000.0
		var s0 := x + c * s1 - s2
		s2 = s1
		s1 = s0
	return s1 * s1 + s2 * s2 - c * s1 * s2
