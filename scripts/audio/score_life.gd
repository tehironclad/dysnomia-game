class_name ScoreLife
extends Node
## A score with movement (IDEAS 2026-11-29 §7 #30). Over the territory's drone
## (TerritoryScore, static by design) three sounds come from live state only:
## - a note per new block, its pitch from the block's hash (SkyWeather.block_seen);
## - a chord swell when bars move here (TerritoryState.bars_moved);
## - on a confirmed Beat (CoreActions.beat_confirmed): her kettle drum and cymbal on her Bessel roots, and her Plein Jeu
##   at the Heart (WP 20.3, HerInstruments), tuned to the land's EDO-22 detent.
## Each is rendered once per pitch and cached; nothing is synthesised per frame.
## Music bus (the player's music volume), under the player's own jukebox.

const RATE := 22050
const NOTE_S := 0.9
const SWELL_S := 2.6
## The just major scale in her 22 equal steps (Edo22.MAJOR) and its octave: the ladder the block notes climb.
const SCALE := [0, 4, 7, 9, 13, 16, 20, 22]

var root := 110.0
var _cache := {}
var _last_hash := ""
var _heart: Node3D
var _beat: AudioStreamWAV       ## her drum + cymbal (rendered off the main thread at setup)
var _plein: AudioStreamWAV      ## her Plein Jeu
var _task := -1


## `detent`: the land's EDO-22 detent (QfnPackage.of(q).edo; null = not read: the drone's key from Entropy); `heart`:
## where her Plein Jeu sounds.
func setup(params: Dictionary, entropy_decimal: String, weather: Node, state: Node, actions: Node, detent = null, heart: Node3D = null) -> void:
	var vs := TerritoryScore.voices(params, entropy_decimal, detent)
	root = float(vs[0]["freq"]) * 2.0 if not vs.is_empty() else 110.0
	_heart = heart
	if weather and weather.has_signal("block_seen"):
		weather.block_seen.connect(_on_block)
	if state and state.has_signal("bars_moved"):
		state.bars_moved.connect(func(_d, _b): _play(swell_stream(root), -8.0))
	if actions and actions.has_signal("beat_confirmed"):
		actions.beat_confirmed.connect(func(_b): _on_beat())
		if DisplayServer.get_name() != "headless":
			var tonic := root * 0.5
			_task = WorkerThreadPool.add_task(func():
				_beat = HerInstruments.beat_stream(tonic)
				_plein = HerInstruments.plein_jeu_stream(tonic))


## A confirmed Beat: her kettle drum and cymbal here, her Plein Jeu from the Heart.
func _on_beat() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_play(_beat if _beat != null else kick_stream(root * 0.25), -5.0)
	if _plein == null or _heart == null or not _heart.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	p.stream = _plein
	p.volume_db = -7.0
	p.unit_size = 18.0
	_heart.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Pure: the note's frequency for a block hash: a step of the ladder, one or two octaves up.
static func note_freq(p_root: float, hash_hex: String) -> float:
	if hash_hex.length() < 10:
		return p_root * 2.0
	var h := int(hash_hex.substr(hash_hex.length() - 6).hex_to_int())
	var step: int = SCALE[h % SCALE.size()]
	var octaves := 1 if (h / SCALE.size()) % 2 == 0 else 2
	return Edo22.hz(p_root, step + Edo22.STEPS * octaves)


func _on_block(_number: int, hash_hex: String) -> void:
	if hash_hex == _last_hash:
		return
	_last_hash = hash_hex
	_play(note_stream(note_freq(root, hash_hex)), -14.0)


func _play(stream: AudioStreamWAV, db: float) -> void:
	if DisplayServer.get_name() == "headless" or stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func note_stream(freq: float) -> AudioStreamWAV:
	var key := "n%d" % int(round(freq))
	if not _cache.has(key):
		_cache[key] = _render(NOTE_S, func(t: float) -> float:
			var env := minf(1.0, t * 40.0) * exp(-3.2 * t)
			return env * (0.7 * sin(TAU * freq * t) + 0.2 * sin(TAU * freq * 2.0 * t) + 0.1 * sin(TAU * freq * 3.0 * t)))
	return _cache[key]


func swell_stream(p_root: float) -> AudioStreamWAV:
	var key := "s%d" % int(round(p_root))
	if not _cache.has(key):
		_cache[key] = _render(SWELL_S, func(t: float) -> float:
			var env := sin(PI * clampf(t / SWELL_S, 0.0, 1.0))
			return env * 0.35 * (sin(TAU * p_root * t) + 0.7 * sin(TAU * p_root * 1.5 * t) + 0.5 * sin(TAU * p_root * 2.5 * t)))
	return _cache[key]


func kick_stream(f: float) -> AudioStreamWAV:
	var key := "k%d" % int(round(f))
	if not _cache.has(key):
		_cache[key] = _render(0.5, func(t: float) -> float:
			var sweep := f * (1.0 + 6.0 * exp(-18.0 * t))
			return exp(-7.0 * t) * sin(TAU * sweep * t))
	return _cache[key]


static func _render(seconds: float, f: Callable) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in n:
		pcm.encode_s16(i * 2, int(clampf(float(f.call(float(i) / RATE)), -1.0, 1.0) * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = pcm
	return w
