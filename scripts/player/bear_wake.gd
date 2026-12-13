class_name BearWake
extends RefCounted
## Your bear wakes (WP 20.4, LEARNINGS §123). Pure: the figure its paw traces, its three notes and their voice, the
## room's echo, the curious tilt and the pat. BearFigure plays it on an avatar; the territory and RemotePlayer start it.
##
## Hers: her bear wakes and maps the room by sound, and tilts its head eight degrees when curious (her video "The Teddy
## Bear Is Mind", docs/RESEARCH_VIDEOS_2026-12-08.md #13; heard again at 6:07, "a listen envelope": most likely her YI
## Lissajous, LauEvolution's first stage, docs/RESEARCH_WHISPER_2026-12-09.md); "the synthesizer projects through your
## LAU as a lissajous" and her "Teddy Bear 303" (her emails, docs/DESIGN_GAPS_2026-12-09.md). The bear acts her lines; it
## never speaks her poetry.
## Ours: the paw traces the YI figure's face once, (sin(fx θ + phase), sin(fy θ)) over θ ∈ [0, 2π) (it closes: her fx,
## fy are whole numbers), in LOOP_S, on a small plane in front of the chest, and the same figure is projected larger in
## the air before the bear in step with the paw; three notes at θ = 0, 2π/3, 4π/3, each a step of her 22 from one of the
## curve's three registers (R, r, d mod 22: Foundation, Channel, Dynamo) over the land's tonic two octaves up, in a
## 303-like voice (a saw through a resonant low-pass whose cutoff falls); registers unread (TardigradeBook not "ok"): one
## plain sine at the tonic, no curve; no LAU: nothing (no bear). The echo: the town's unread things flash nearest first,
## delay = distance / ECHO_MS (capped at ECHO_FAR_M). The tilt: toward the side of the nearest unread thing within REACH_M.
## The pat: the paw on the head of the bear in front (≤ PAT_M, within PAT_DEG of the facing), else on its own sewn heart.

## Kept free of HerInstruments (which reaches RimGuardians and QfnBody, an autoload at a tool's parse time): HumanAvatar
## uses this class, and every `-s` tool that names an avatar compiles it.
const RATE := 22050
const PEAK := 0.85
const LOOP_S := 3.6
const TILT := 8.0 * PI / 180.0   ## hers: eight degrees
const REACH_M := 36.0            ## ours: how near an unread thing has to be to make it curious
const ECHO_MS := 90.0            ## ours: how fast the echo spreads (m/s)
const ECHO_FAR_M := 220.0        ## ours: the farthest echo's distance (later than that, all at once)
const FLASH_S := 0.45            ## ours: how long a mote flashes
const PAT_M := 1.9
const PAT_DEG := 50.0
const PAT_S := 1.6
const NOTE_S := 0.62
const TONE_S := 0.8
const PAW_IN_S := 0.35           ## the paw rising to the plane, and back down after the loop
## The anim names a pat sends to others (NetProto.ANIMS, appended): on a bear in front, or on its own heart.
const PAT_BEAR := "BearPat"
const PAT_HEART := "BearPatHeart"
## The paw's plane, from the right shoulder where the clip holds it (skeleton axes: +X the bear's left, +Y up, +Z
## forward; metres on her chibi bear): its centre and half size, within her short arm's reach (0.25 + 0.15 m).
const PLANE_C := Vector3(0.05, 0.08, 0.28)
const PLANE_H := Vector2(0.11, 0.1)
## The projection before the bear (avatar space: +Z forward): its centre and half size.
const SHOW_C := Vector3(0.0, 1.35, 1.25)
const SHOW_H := Vector2(0.62, 0.5)


## Pure: what this bear does on waking. state = TardigradeBook.state_of(wallet) ("ok", "none", "reading", "failed",
## ""): a design → {kind: "figure", notes, fx, fy, phase, block}; no LAU → {} (no bear); otherwise → {kind: "tone"}.
static func plan(des: Dictionary, state: String) -> Dictionary:
	if state == "none":
		return {}
	if state != "ok" or des.is_empty() or des.get("plain", false) or not des.has("fx"):
		return {"kind": "tone"}
	return {"kind": "figure", "notes": notes(des), "fx": int(des["fx"]), "fy": int(des["fy"]),
		"phase": float(des["phase"]), "block": int(des.get("block", -1))}


## Pure: the figure at u ∈ [0, 1] (once round): her YI Lissajous's face, each axis in [-1, 1].
static func figure(p: Dictionary, u: float) -> Vector2:
	var th := u * TAU
	return Vector2(sin(float(p["fx"]) * th + float(p["phase"])), sin(float(p["fy"]) * th))


static func figure_points(p: Dictionary, n: int = 240) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(figure(p, float(i) / n))
	return out


## Pure: the three notes, steps of her 22: the curve's registers R, r, d (Foundation, Channel, Dynamo), each mod 22.
static func notes(des: Dictionary) -> Array:
	return [posmod(int(des["R"]), 22), posmod(int(des["r"]), 22), posmod(int(des["d"]), 22)]


## Pure: which note (0..2) starts in (u0, u1] of the loop, -1 none.
static func note_between(u0: float, u1: float) -> int:
	for k in 3:
		var at := k / 3.0
		if (u0 < at and at <= u1) or (k == 0 and u0 < 0.0 and u1 >= 0.0):
			return k
	return -1


## Pure: the paw's target (from the shoulder) for a figure point: x across (+ = the bear's right, as you face it from
## the front: your left), y up.
static func paw_point(f: Vector2) -> Vector3:
	return PLANE_C + Vector3(-f.x * PLANE_H.x, f.y * PLANE_H.y, 0.0)


## Pure: where the projection draws a figure point (avatar space).
static func show_point(f: Vector2) -> Vector3:
	return SHOW_C + Vector3(-f.x * SHOW_H.x, f.y * SHOW_H.y, 0.0)


## Pure: the paw's weight at s seconds into a wake (up over PAW_IN_S, held through the loop, down after it).
static func paw_weight(s: float) -> float:
	if s < 0.0:
		return 0.0
	if s < PAW_IN_S:
		return smoothstep(0.0, 1.0, s / PAW_IN_S)
	if s < PAW_IN_S + LOOP_S:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (s - PAW_IN_S - LOOP_S) / PAW_IN_S)


## Pure: the loop's u at s seconds into a wake (-1 before it starts, > 1 after).
static func loop_u(s: float) -> float:
	return (s - PAW_IN_S) / LOOP_S if s >= PAW_IN_S else -1.0


## Pure: two-bone reach: from shoulder s toward target t with bone lengths l1, l2, the elbow bending toward `pole`.
## {elbow, end}: end = t when t is within reach, else the arm straight toward it.
static func two_bone(s: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Dictionary:
	var d := t - s
	var dist := d.length()
	if dist < 1e-6:
		return {"elbow": s + pole.normalized() * l1, "end": s}
	var dir := d / dist
	var reach := clampf(dist, absf(l1 - l2) + 1e-4, l1 + l2 - 1e-4)
	var a := (l1 * l1 + reach * reach - l2 * l2) / (2.0 * reach)  # along dir to the elbow's foot
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var side := pole - dir * pole.dot(dir)
	side = side.normalized() if side.length() > 1e-6 else dir.cross(Vector3.RIGHT).normalized()
	var elbow := s + dir * a + side * h
	return {"elbow": elbow, "end": elbow + (s + dir * reach - elbow).normalized() * l2}


## Pure: the town's unread things in the order the echo reaches them: [[index, delay_s]], nearest first. spots:
## TownSearch.spots ({id, at: Vector2}); seen: the record's looked-at ids; me: Core-relative.
static func echo(spots: Array, seen: Dictionary, me: Vector2) -> Array:
	var out: Array = []
	for i in spots.size():
		if seen.has(String(spots[i]["id"])):
			continue
		var d := (spots[i]["at"] as Vector2).distance_to(me)
		out.append([i, minf(d, ECHO_FAR_M) / ECHO_MS, d])
	out.sort_custom(func(a, b): return float(a[2]) < float(b[2]) or (float(a[2]) == float(b[2]) and int(a[0]) < int(b[0])))
	return out.map(func(e): return [e[0], e[1]])


## Pure: the nearest unread thing within reach, -1 none.
static func nearest_unread(spots: Array, seen: Dictionary, me: Vector2, reach: float = REACH_M) -> int:
	var best := -1
	var bd := reach
	for i in spots.size():
		if seen.has(String(spots[i]["id"])):
			continue
		var d := (spots[i]["at"] as Vector2).distance_to(me)
		if d <= bd:
			best = i
			bd = d
	return best


## Pure: the head's tilt toward `at` (xz plane): +TILT to the bear's left, -TILT to its right (straight ahead: right).
static func tilt(me: Vector2, facing: Vector2, at: Vector2) -> float:
	var right := Vector2(-facing.y, facing.x)
	return -TILT if (at - me).dot(right) >= 0.0 else TILT


## Pure: whom a pat is for: the nearest of `others` (xz) in front within PAT_M and PAT_DEG → {kind: PAT_BEAR, index},
## else {kind: PAT_HEART}.
static func pat_for(me: Vector2, facing: Vector2, others: Array) -> Dictionary:
	var f := facing.normalized() if facing.length() > 1e-6 else Vector2(0, -1)
	var best := -1
	var bd := PAT_M
	for i in others.size():
		var d: Vector2 = (others[i] as Vector2) - me
		var dl := d.length()
		if dl > bd or dl < 1e-6:
			continue
		if rad_to_deg(acos(clampf(d.normalized().dot(f), -1.0, 1.0))) > PAT_DEG:
			continue
		best = i
		bd = dl
	return {"kind": PAT_BEAR, "index": best} if best >= 0 else {"kind": PAT_HEART}


## Pure: the paw's target (from the shoulder) during a pat at s seconds: three pats, on a head in front (up and
## forward) or on its own sewn heart (across the chest to the left).
static func pat_point(kind: String, s: float) -> Vector3:
	var bob := absf(sin(s / PAT_S * 3.0 * PI))
	if kind == PAT_HEART:
		return Vector3(0.3, -0.05, 0.16 + 0.06 * bob)
	return Vector3(0.04, 0.24 + 0.08 * bob, 0.24)


static func pat_weight(s: float) -> float:
	return clampf(minf(s / 0.25, (PAT_S - s) / 0.3), 0.0, 1.0)


# --- The voice: her "Teddy Bear 303" (the synthesis ours) -----------------------------------------------------------

## Pure: one note at `step` of her 22 over `tonic` × 4: a saw through a resonant low-pass (a state-variable filter)
## whose cutoff falls from 2.4 kHz to 280 Hz; 16-bit, scaled to a peak of PEAK.
static func note_stream(tonic: float, step: int) -> AudioStreamWAV:
	var hz := Edo22.hz(tonic * 4.0, step)
	var n := int(RATE * NOTE_S)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var bp := 0.0
	var ph := 0.0
	var q := 0.12  # damping: low = a strong resonance
	for i in n:
		var t := float(i) / RATE
		ph = fmod(ph + hz / RATE, 1.0)
		var saw := 2.0 * ph - 1.0
		var fc := 280.0 + 2120.0 * exp(-t * 9.0)
		var f := 2.0 * sin(PI * minf(fc, 5000.0) / RATE)
		lp += f * bp
		var hp := saw - lp - q * bp
		bp += f * hp
		var env := minf(1.0, t / 0.004) * exp(-t * 5.5)
		buf[i] = clampf(lp, -4.0, 4.0) * env
	return _wav(buf)


## Pure: the plain tone for unread registers: a sine at the tonic × 4, nothing else.
static func tone_stream(tonic: float) -> AudioStreamWAV:
	var hz := tonic * 4.0
	var n := int(RATE * TONE_S)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		buf[i] = sin(TAU * hz * t) * minf(1.0, t / 0.01) * exp(-t * 3.2)
	return _wav(buf)


static func _wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for v in buf:
		peak = maxf(peak, absf(v))
	var g := PEAK / peak if peak > PEAK else 1.0
	var pcm := PackedByteArray()
	pcm.resize(buf.size() * 2)
	for i in buf.size():
		pcm.encode_s16(i * 2, int(clampf(buf[i] * g, -1.0, 1.0) * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = pcm
	return w
