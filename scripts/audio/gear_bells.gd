class_name GearBells
extends RefCounted
## The Antikythera's sounds (Antikythera): a struck bronze bell per part (the partials of a tuned bell: hum, prime,
## tierce, quint, nominal; ours), pitched by her EDO-22 kink (Antikythera.hz), and the ratchet's click as the crank turns.
## `bell` renders a fresh stream and touches nothing shared, so the machine renders its nine on a worker thread (a bell
## is ~60k samples × 7 partials of GDScript); played as 3-D sound from the gear that rings. Silent in headless runs.

const RATE := 22050
const PARTIALS := [[0.5, 0.35, 1.2], [1.0, 1.0, 1.6], [1.19, 0.45, 2.2], [1.5, 0.3, 2.6], [2.0, 0.5, 3.0], [2.76, 0.22, 4.5], [5.4, 0.1, 7.0]]

static var _cache := {}


static func bell(hz: float) -> AudioStreamWAV:
	var dur := 2.6
	var n := int(RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for p in PARTIALS:
		var f := hz * float(p[0])
		if f > RATE * 0.45:
			continue
		var amp: float = p[1]
		# A rotating phasor and a multiplied decay: no sin()/exp() per sample.
		var c := cos(TAU * f / RATE)
		var s := sin(TAU * f / RATE)
		var x := 0.0
		var y := 1.0
		var env: float = amp
		var k := exp(-float(p[2]) / RATE)
		for i in n:
			var nx := x * c + y * s
			y = y * c - x * s
			x = nx
			buf[i] += env * x * (minf(1.0, float(i) / 44.0))
			env *= k
	# The strike: a short bright tick.
	var seed_v := 1
	for i in int(RATE * 0.012):
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		buf[i] += (float(seed_v) / 0x7fffffff - 0.5) * 0.6 * (1.0 - float(i) / (RATE * 0.012))
	return _wav(buf, 0.3)


static func click() -> AudioStreamWAV:
	if _cache.has("click"):
		return _cache["click"]
	var n := int(RATE * 0.05)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_v := 7
	for i in n:
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var t := float(i) / RATE
		buf[i] = ((float(seed_v) / 0x7fffffff - 0.5) * 0.8 + sin(TAU * 1900.0 * t) * 0.3) * exp(-90.0 * t)
	_cache["click"] = _wav(buf, 0.5)
	return _cache["click"]


static func _wav(buf: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(buf.size() * 2)
	for i in buf.size():
		pcm.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = pcm
	return w


## One-shot 3-D sound at `at` (a node in the scene).
static func play(at: Node3D, stream: AudioStreamWAV, db: float = 0.0) -> void:
	if at == null or not at.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	p.stream = stream
	p.volume_db = db
	p.unit_size = 14.0
	at.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
