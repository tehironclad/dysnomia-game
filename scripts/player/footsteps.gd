class_name Footsteps
extends Node
## Footsteps (IDEAS 2026-11-29 §7 #31): a crunch of regolith every stride on
## the ground, a metal tap on the Core's plaza and in the halls. Synthesised
## once, a few variants each, on the SFX bus; louder at a run. Nothing per
## frame but a distance counter.

const VARIANTS := 3
const BASE_DB := -16.0
const RUN_DB := -9.0

var player: CharacterBody3D
var _dist := 0.0
var _rng := RandomNumberGenerator.new()
var _streams := {}   ## surface → [AudioStreamWAV]
var _players: Array = []
var _i := 0
var surface_fn: Callable   ## () -> "regolith" | "metal"; "" = regolith


func _ready() -> void:
	player = get_parent() as CharacterBody3D
	_rng.seed = 3
	if DisplayServer.get_name() == "headless":
		return
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


## Pure: metres between steps at a ground speed (a walk ~1.3 m, a sprint ~2.2 m).
static func stride_for(speed: float) -> float:
	return lerpf(1.3, 2.2, clampf((speed - 2.0) / 12.0, 0.0, 1.0))


## Pure: the surface under the feet: the Core's plaza is metal, the ground regolith.
static func surface_at(dist_to_core: float, plaza_r: float, indoors: bool) -> String:
	return "metal" if indoors or dist_to_core < plaza_r else "regolith"


func _physics_process(delta: float) -> void:
	if player == null or _players.is_empty():
		return
	if not player.is_on_floor() or bool(player.get("is_flying")) or not player.visible:
		_dist = 0.0
		return
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	if v < 0.8:
		return
	_dist += v * delta
	var stride := stride_for(v)
	if _dist >= stride:
		_dist -= stride
		var s := String(surface_fn.call()) if surface_fn.is_valid() else "regolith"
		_step(s, clampf((v - 2.0) / 12.0, 0.0, 1.0))


func _step(surface: String, run: float) -> void:
	var p: AudioStreamPlayer = _players[_i % _players.size()]
	_i += 1
	p.stream = _stream(surface, _rng.randi() % VARIANTS)
	p.volume_db = lerpf(BASE_DB, RUN_DB, run)
	p.pitch_scale = _rng.randf_range(0.92, 1.08)
	p.play()


func _stream(surface: String, variant: int) -> AudioStreamWAV:
	if not _streams.has(surface):
		var arr: Array = []
		for i in VARIANTS:
			arr.append(render(surface, i))
		_streams[surface] = arr
	return _streams[surface][variant % VARIANTS]


## Pure-ish: a step's waveform (seeded by variant): regolith = a short filtered noise crunch,
## metal = a click with a ringing tap.
static func render(surface: String, variant: int) -> AudioStreamWAV:
	var rate := 22050
	var seconds := 0.11 if surface == "regolith" else 0.16
	var n := int(rate * seconds)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + variant + (7 if surface == "metal" else 0)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp := 0.0
	var ring := 820.0 + 90.0 * variant
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		if surface == "regolith":
			lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.35
			s = lp * exp(-28.0 * t) * (1.0 if t > 0.004 else t / 0.004) * 1.6
		else:
			var click := rng.randf_range(-1.0, 1.0) * exp(-90.0 * t) * 0.8
			s = click + 0.45 * sin(TAU * ring * t) * exp(-22.0 * t)
		pcm.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = pcm
	return w
