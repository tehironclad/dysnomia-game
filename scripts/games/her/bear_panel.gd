class_name BearPanel
extends HerGamePanel
## Her clockwork bears' dance (BearDance): four lanes, one bear each (her colours, her pitches), notes falling to the
## line; the Judge ticks the beat. ← ↓ ↑ → (A S W D) strike the lanes.

signal struck(lane: int, word: String)  ## WP 26.5: a strike ("" = nothing there): the Court's floor answers it

var seed := 1
var edo = null
var fed: Array = [false, false, false, false]  ## per lane: its singer wound by your Beat holding (read "ok"): double points
var sim: BearDance
var song_t := -2.0
var _gen: AudioStreamGeneratorPlayback
var _player: AudioStreamPlayer
var _voices: Array = []     ## [[freq, t_left]]
var _phase := {}
var _last_beat := -1
var _flash := [0.0, 0.0, 0.0, 0.0]
var _judge_text := ""


func view_size() -> Vector2:
	return Vector2(860, 460)


func howto_spec() -> Dictionary:
	return {"title": "Clockwork bears", "tag": "the Auncient Court dances", "accent": accent,
		"rules": ["Five clockwork bears: the Judge keeps the beat, the Witnesses and the Jurors sing at the pitches.",
			"Strike each bear's note as it reaches the line: right on it is PERFECT, near it GOOD. Combos multiply.",
			"The tempo is this territory's: the EDO-22 detent sets it."],
		"controls": [[ControlsHelp.key_of("move_left"), "Juror 1"], [ControlsHelp.key_of("move_back"), "Witness A"],
			[ControlsHelp.key_of("move_forward"), "Witness B"], [ControlsHelp.key_of("move_right"), "Juror 2"],
			[ControlsHelp.key_of("ui_cancel"), "leave"]],
		"verb": "wind them up"}


func _setup() -> void:
	game_id = "bears"
	sim = BearDance.new(edo, seed)
	for i in 4:
		sim.lane_mult[i] = 2 if i < fed.size() and bool(fed[i]) else 1
	song_t = -2.0
	_last_beat = -1
	if _player == null:
		_player = AudioStreamPlayer.new()
		var gs := AudioStreamGenerator.new()
		gs.mix_rate = 22050.0
		gs.buffer_length = 0.25
		_player.stream = gs
		_player.bus = "SFX"
		add_child(_player)
		_player.play()
		_gen = _player.get_stream_playback()
	status.text = "%d beats a minute (the EDO-22 detent %s)" % [int(sim.bpm), str(edo) if edo != null else "—"]


func _process(delta: float) -> void:
	_feed()
	if not running or finished:
		return
	song_t += delta
	var beat := int(floor(song_t * sim.bpm / 60.0))
	if beat != _last_beat and song_t >= 0.0:
		_last_beat = beat
		_voices.append([float(AuncientCourt.BEARS[0].freq), 0.05])  # the Judge's tick
	if sim.sweep(song_t) > 0:
		_judge_text = "MISS"
	for i in 4:
		_flash[i] = maxf(0.0, _flash[i] - delta * 4.0)
	status.text = "%s · combo %d · %s" % [_judge_text, sim.combo, TokenFormat.group(str(sim.score()))]
	if sim.done(song_t):
		finish(sim.score(), "The bears danced: %d perfect, %d good, %d missed, best combo %d." % [sim.counts.perfect, sim.counts.good,
			sim.counts.miss, sim.best_combo])
	view.queue_redraw()


func preview_run() -> void:
	song_t = 12.0
	for n in sim.notes:
		if float(n.t) < 11.5:
			sim.strike(int(n.lane), float(n.t))
	_judge_text = "PERFECT"
	_flash = [0.0, 1.0, 0.0, 0.4]


func _input_game(event: InputEvent) -> void:
	var lanes := ["move_left", "move_back", "move_forward", "move_right"]
	for i in 4:
		if event.is_action_pressed(lanes[i]):
			get_viewport().set_input_as_handled()
			_flash[i] = 1.0
			var j := sim.strike(i, song_t)
			struck.emit(i, j)
			if j != "":
				_judge_text = j.to_upper()
				var b: Dictionary = AuncientCourt.BEARS[BearDance.LANES[i]]
				_voices.append([float(b.freq), 0.18])
			return


## The bears' voices: short sine notes at her pitches into the generator.
func _feed() -> void:
	if _gen == null:
		return
	var n := _gen.get_frames_available()
	if n <= 0:
		return
	var rate := 22050.0
	var buf := PackedVector2Array()
	buf.resize(n)
	for f in n:
		var s := 0.0
		for v in _voices:
			if float(v[1]) > 0.0:
				var ph: float = float(_phase.get(v[0], 0.0)) + float(v[0]) / rate
				_phase[v[0]] = ph - floor(ph)
				s += sin(ph * TAU) * 0.18 * minf(1.0, float(v[1]) * 20.0)
				v[1] = float(v[1]) - 1.0 / rate
		buf[f] = Vector2(s, s)
	_gen.push_buffer(buf)
	_voices = _voices.filter(func(v): return float(v[1]) > 0.0)


func _draw_view(c: Control) -> void:
	if sim == null:
		return
	var line_y := 390.0
	var speed := 260.0  # px a second
	for i in 4:
		var b: Dictionary = AuncientCourt.BEARS[BearDance.LANES[i]]
		var col := Color(String(b.color))
		var x := 190.0 + i * 160.0
		c.draw_rect(Rect2(x - 55, 30, 110, line_y - 10), Color(col, 0.06 + 0.25 * _flash[i]))
		# Her bear at the line: a head with ears and button eyes, brighter when struck.
		var head := Color(col, 0.45 + 0.5 * _flash[i])
		c.draw_circle(Vector2(x - 24, line_y - 26), 12.0, head)
		c.draw_circle(Vector2(x + 24, line_y - 26), 12.0, head)
		c.draw_circle(Vector2(x, line_y), 34.0, head)
		c.draw_circle(Vector2(x, line_y + 10), 13.0, Color(1, 1, 1, 0.18))
		c.draw_circle(Vector2(x - 12, line_y - 8), 4.5, Color(0.05, 0.05, 0.08))
		c.draw_circle(Vector2(x + 12, line_y - 8), 4.5, Color(0.05, 0.05, 0.08))
		text(c, Vector2(x - 80, line_y + 62), String(b.role) + ("  ×2" if bool(fed[i]) else ""), col, DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 160)
	c.draw_line(Vector2(90, line_y), Vector2(770, line_y), Color(accent, 0.8), 2.0)
	for n in sim.notes:
		if n.judged != "":
			continue
		var dy: float = (float(n.t) - song_t) * speed
		if dy > line_y - 52 or dy < -40:
			continue
		var i2: int = n.lane
		var b2: Dictionary = AuncientCourt.BEARS[BearDance.LANES[i2]]
		c.draw_circle(Vector2(190.0 + i2 * 160.0, line_y - dy), 22.0, Color(String(b2.color)))
	text(c, Vector2(0, 20), sim.counts.keys().map(func(k): return "%s %d" % [k, sim.counts[k]]).reduce(func(a, x): return a + "   " + x, ""), Color(0.8, 0.85, 1.0), DeepFieldTheme.FS_MIN, HORIZONTAL_ALIGNMENT_CENTER, 860)
