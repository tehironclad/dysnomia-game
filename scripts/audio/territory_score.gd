class_name TerritoryScore
extends AudioStreamPlayer
## A territory's score (WP 7.3): a slow drone computed from its own numbers,
## rendered once into a looping AudioStreamWAV and cached under
## user://cache/score. Nothing is synthesised per frame.
##
## - in her 22 (WP 12.7, Edo22): the tonic is A1 (55 Hz) raised by the territory's EDO-22 detent (Waat mod 22,
##   her folio 193; the same detent tints the contours), so every QING sounds in its own key of her 22;
## - the chord: four partials on steps of 22 (the fifth 13, the octave 22, a third 7 or a sixth 16 above it, the
##   twelfth 35…), picked by the Julia constant c (its two coordinates choose);
## - each partial breathes on its own slow LFO; every frequency is snapped to a
##   whole number of cycles per loop, so the loop is seamless.
## The same territory always sounds the same, for every visitor.

const RATE := 16000
const LOOP_S := 8.0
const VERSION := 2  ## 2: her 22 equal steps (Edo22)
const CACHE_DIR := "user://cache/score"
## The chord's places, in steps of 22 over the tonic: root, fifth, octave, octave + third, twelfth, octave + sixth,
## two octaves, two octaves + second, two octaves + third.
const DEGREES := [0, 13, 22, 29, 35, 38, 44, 48, 51]


var _thread: Thread
var _ducked := false
const FULL_DB := -10.0
const DUCKED_DB := -26.0  ## under the player's own music (Jukebox)


## The player's own music started (on) or stopped: the score sinks under it, or comes back.
func duck(on: bool) -> void:
	_ducked = on
	var tw := create_tween()
	tw.tween_property(self, "volume_db", DUCKED_DB if on else FULL_DB, 1.2)


## Plays the score; a first visit renders it on a worker thread (cached after).
## `detent`: the territory's EDO-22 detent (QfnPackage.of(q).edo, Waat mod 22); null = not read (A1).
func play_for(address: String, params: Dictionary, entropy_decimal: String, detent = null) -> void:
	bus = "Music"
	add_to_group("territory_score")
	var jb := get_node_or_null("/root/Jukebox")
	_ducked = jb != null and jb.has_method("is_playing_music") and jb.is_playing_music()
	volume_db = DUCKED_DB if _ducked else FULL_DB
	var cached := load_cached(address)
	if cached:
		stream = cached
		play()
		return
	_thread = Thread.new()
	_thread.start(func():
		var w := render(voices(params, entropy_decimal, detent))
		_ready_to_play.call_deferred(address, w))


func _ready_to_play(address: String, w: AudioStreamWAV) -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	w.save_to_wav(_path(address))
	if is_inside_tree():
		stream = w
		play()


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


static func _path(address: String) -> String:
	return "%s/%s_v%d.wav" % [CACHE_DIR, address.to_lower(), VERSION]


static func load_cached(address: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(_path(address)):
		return null
	var w := AudioStreamWAV.load_from_file(_path(address))
	if w:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(RATE * LOOP_S)
	return w


## Pure: the partials {freq, amp, lfo} for a territory (snapped to the loop).
static func voices(params: Dictionary, entropy_decimal: String, detent = null) -> Array:
	var root := Edo22.tonic(detent)
	if detent == null:  # no Waat read: the key from Entropy instead (still one of her 22)
		var e := BigInt.from_decimal(entropy_decimal)
		root = Edo22.tonic(int(BigInt.divmod_small(e, 22)[1]) if not BigInt.is_zero(e) else 0)
	var c: Array = params.get("c", [0.0, 0.0])
	var a := int(absf(float(c[0])) * 1000.0)
	var b := int(absf(float(c[1])) * 1000.0)
	var picks := [0, 2 + a % 3, 4 + b % 3, mini(7 + (a + b) % 3, DEGREES.size() - 1)]  # DEGREES ends at 8
	var out: Array = []
	for i in picks.size():
		var f: float = Edo22.hz(root, DEGREES[picks[i]])
		f = roundf(f * LOOP_S) / LOOP_S  # whole cycles per loop
		var lfo := (1.0 + float((a + b * (i + 1)) % 3)) / LOOP_S  # 1..3 breaths per loop
		out.append({"freq": f, "amp": 0.34 / (1.0 + i * 0.55), "lfo": lfo, "phase": float(i) * 1.7})
	return out


static func render(vs: Array) -> AudioStreamWAV:
	var n := int(RATE * LOOP_S)
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var incs: Array = []
	var lfos: Array = []
	for v in vs:
		incs.append(TAU * float(v["freq"]) / RATE)
		lfos.append(TAU * float(v["lfo"]) / RATE)
	for i in n:
		var s := 0.0
		for k in vs.size():
			var env := 0.55 + 0.45 * sin(lfos[k] * i + float(vs[k]["phase"]))
			s += float(vs[k]["amp"]) * env * sin(incs[k] * i)
		pcm.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = pcm
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


