class_name GrowlPanel
extends CanvasLayer
## Her Growl Teacher, at her Auncient Court (WP 25.1, LEARNINGS §150; GrowlLessons is her rules, GrowlVoice her sound).
## Pick one of her nine lessons, hear its target, then tune your growl with her sliders until her match reaches 92 %.
## Her three accumulators (Agitation, Pleasure, Repetition) move with your hands and colour the growl; her echolocution
## probes them. A pass is kept on this computer (GrowlBook) and your bear can growl it: `/growl <lesson>`.
## Free; nothing is signed, posted or kept anywhere but here. Esc leaves.

signal closed
signal growled(lesson: String, params: Dictionary, acc: int, why: String)  ## WP 26.7: at the stone; why = "" sent aloud

const ACCENT := Color("#ff4fa3")
const KEYS := ["pitch", "lfo", "depth", "cutoff", "zener", "shear"]
const WORDS := {"pitch": "pitch (Hz)", "lfo": "LFO rate (Hz)", "depth": "LFO depth (Hz)", "cutoff": "cutoff (Hz)",
	"zener": "zener (×)", "shear": "shear (×)"}

var wallet := ""
var lesson := 0
var preview := false          ## tools' stills: nothing kept, no sound
var at_stone := false         ## WP 26.7: opened at the growl stone: "Growl aloud here"
var p := GrowlLessons.defaults()
var v := GrowlLessons.vaesen0()
var voice := GrowlVoice.new()
var book := {}
var _last := {}
var _player: AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _scope := PackedFloat32Array()
var _sliders := {}
var _vals := {}
var _shape: OptionButton
var _repel: CheckBox
var _lesson_b: Array = []
var _title: Label
var _say: Label
var _match: Label
var _bars: Control
var _status: Label
var _play_b: Button
var _setting := false


static func open_for(tree: SceneTree, start_id: String = "", still: bool = false, stone: bool = false) -> GrowlPanel:
	var old := tree.root.get_node_or_null("GrowlLayer")
	if old:
		old.queue_free()
	var g := GrowlPanel.new()
	g.name = "GrowlLayer"
	g.preview = still
	g.at_stone = stone
	g.wallet = Session.wallet
	tree.root.add_child(g)
	g.pick(maxi(0, GrowlLessons.index_of(start_id)))
	return g


func _ready() -> void:
	layer = 96
	ChatInputGuard.suspend()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.03, 0.02, 0.04, 0.97)
	for side in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + side, 14)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v0 := VBoxContainer.new()
	v0.add_theme_constant_override("separation", 6)
	card.add_child(v0)
	var head := HBoxContainer.new()
	v0.add_child(head)
	var t := Label.new()
	t.text = "GROWL TEACHER · THE AUNCIENT COURT"
	t.theme_type_variation = "DisplayLabel"
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	t.add_theme_color_override("font_color", ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_button(head, "Close (%s)" % ControlsHelp.key_of("ui_cancel"), close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v0.add_child(row)
	# Her nine lessons.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	left.add_theme_constant_override("separation", 3)
	row.add_child(left)
	for i in GrowlLessons.LESSONS.size():
		var ii := i
		_lesson_b.append(_button(left, "", func(): pick(ii)))
		_lesson_b[i].alignment = HORIZONTAL_ALIGNMENT_LEFT
	# The lesson, the sliders, the scope.
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(540, 0)
	mid.add_theme_constant_override("separation", 4)
	row.add_child(mid)
	_title = _label(mid, DeepFieldTheme.FS_LEAD, ACCENT)
	_say = _label(mid, DeepFieldTheme.FS_SMALL, DeepFieldTheme.MUTED)
	_say.custom_minimum_size = Vector2(540, 0)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	mid.add_child(grid)
	for k in KEYS:
		var l := _label(grid, DeepFieldTheme.FS_SMALL, DeepFieldTheme.INK)
		l.text = WORDS[k]
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.custom_minimum_size = Vector2(130, 0)
		var s := HSlider.new()
		var r: Array = GrowlLessons.SLIDERS[k]
		s.min_value = r[0]
		s.max_value = r[1]
		s.step = r[2]
		s.custom_minimum_size = Vector2(320, 22)
		s.focus_mode = Control.FOCUS_NONE
		var kk: String = k
		s.value_changed.connect(func(x): _slid(kk, x))
		grid.add_child(s)
		_sliders[k] = s
		_vals[k] = _label(grid, DeepFieldTheme.FS_SMALL, DeepFieldTheme.ICE)
		_vals[k].custom_minimum_size = Vector2(70, 0)
	var shape_row := HBoxContainer.new()
	shape_row.add_theme_constant_override("separation", 10)
	mid.add_child(shape_row)
	var shl := _label(shape_row, DeepFieldTheme.FS_SMALL, DeepFieldTheme.INK)
	shl.text = "carrier shape"
	shl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_shape = OptionButton.new()
	for sh in GrowlLessons.SHAPES:
		_shape.add_item(String(sh).capitalize())
	_shape.focus_mode = Control.FOCUS_NONE
	_shape.item_selected.connect(func(ix): _slid("shape", ix))
	shape_row.add_child(_shape)
	_repel = CheckBox.new()
	_repel.text = "repulsion"
	_repel.focus_mode = Control.FOCUS_NONE
	_repel.toggled.connect(func(on): _slid("repel", on))
	shape_row.add_child(_repel)
	var scope := Control.new()
	scope.custom_minimum_size = Vector2(540, 90)
	scope.draw.connect(func(): _draw_scope(scope))
	scope.name = "Scope"
	mid.add_child(scope)
	# The match, her accumulators, the buttons.
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(230, 0)
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	_match = _label(right, DeepFieldTheme.FS_TITLE, ACCENT)
	_bars = Control.new()
	_bars.custom_minimum_size = Vector2(230, 150)
	_bars.draw.connect(func(): _draw_bars(_bars))
	right.add_child(_bars)
	_play_b = _button(right, "Activate growl", _toggle_growl)
	if at_stone:  # WP 26.7: your bear growls these sliders where it stands; the Void hears it
		var b := _button(right, "Growl aloud here", _aloud_here)
		b.add_theme_color_override("font_color", ACCENT)
	_button(right, "Hear the target (2.5 s)", _hear)
	_button(right, "Echolocate", _echo)
	_status = _label(v0, DeepFieldTheme.FS_SMALL, Color("#ffe3a3"))
	_status.custom_minimum_size = Vector2(1040, 0)
	var foot := _label(v0, DeepFieldTheme.FS_CAPTION, DeepFieldTheme.MUTED)
	foot.custom_minimum_size = Vector2(1040, 0)
	foot.text = "From Maria's growl_teacher.html: the nine lessons and their numbers, the sliders, the sound's chain, the match and its 92 % " \
		+ "pass, the three accumulators and the echolocution. Ours: a pass is kept on this computer, and your bear growls it (/growl <lesson>). Free; nothing on chain."
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = GrowlVoice.RATE
	gen.buffer_length = 0.15
	_player.stream = gen
	add_child(_player)
	if not preview and DisplayServer.get_name() != "headless":
		_player.play()
		_gen = _player.get_stream_playback()
	book = GrowlBook.passed(wallet)
	_refresh_lessons()


## Her loadLesson: the target's sliders, moved by her offsets, the shape one off.
func pick(i: int) -> void:
	lesson = clampi(i, 0, GrowlLessons.LESSONS.size() - 1)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if preview:
		rng.seed = 42 + lesson
	p = GrowlLessons.start(lesson, rng, float(p.get("shear", 1.0)))
	_last = p.duplicate()
	_set_controls()
	var l: Dictionary = GrowlLessons.LESSONS[lesson]
	_title.text = "%d. %s" % [lesson + 1, l["title"]]
	_say.text = l["say"]
	_after_move()
	_refresh_lessons()


func _set_controls() -> void:
	_setting = true
	for k in KEYS:
		_sliders[k].value = float(p[k])
		_vals[k].text = ("%.1f" % float(p[k])) if k == "shear" else str(int(p[k]))
	_shape.select(int(p["shape"]))
	_repel.button_pressed = bool(p["repel"])
	_setting = false


func _slid(k: String, x) -> void:
	if _setting:
		return
	if k == "shape":
		p["shape"] = int(x)
	elif k == "repel":
		p["repel"] = bool(x)
	else:
		p[k] = GrowlLessons.snap(k, float(x))
		_vals[k].text = ("%.1f" % float(p[k])) if k == "shear" else str(int(p[k]))
	_after_move()


## Her updateParams: the accumulators move, the voice follows, the match is read; a pass is kept.
func _after_move() -> void:
	var m := GrowlLessons.move(v, p, _last, lesson, voice.mode == "growl")
	v = {"ag": m["ag"], "pl": m["pl"], "rp": m["rp"]}
	_last = {"pitch": p["pitch"], "lfo": p["lfo"], "depth": p["depth"], "cutoff": p["cutoff"]}
	voice.update(p, v)
	var acc := GrowlLessons.accuracy(p, lesson)
	_match.text = "MATCH %d %%" % acc
	_match.add_theme_color_override("font_color", Color("#7dffb0") if acc >= GrowlLessons.PASS else ACCENT)
	var id := String(GrowlLessons.LESSONS[lesson]["id"])
	if acc >= GrowlLessons.PASS:
		if not preview and GrowlBook.keep(wallet, id, acc, p):
			book = GrowlBook.passed(wallet)
			_refresh_lessons()
			_status.text = "Calibrated at %d %%: kept on this computer. Your bear can growl it now: /growl %s" % [acc, id]
		elif not _status.text.begins_with("Calibrated"):
			_status.text = "Match confirmed (%d %%): calibrated. %s" % [acc, GrowlLessons.LESSONS[lesson]["say"]]
	elif _status.text.begins_with("Match confirmed"):
		_status.text = ""
	_bars.queue_redraw()


func _refresh_lessons() -> void:
	for i in _lesson_b.size():
		var l: Dictionary = GrowlLessons.LESSONS[i]
		var done: Dictionary = book.get(l["id"], {})
		_lesson_b[i].text = "%s%d. %s%s" % ["▶ " if i == lesson else "", i + 1, l["title"], ("  ✓ %d %%" % int(done["accuracy"])) if not done.is_empty() else ""]


## WP 26.7: your bear growls the sliders as they stand, at the stone; over the game server everyone in the Void hears it.
func _aloud_here() -> void:
	var lid := String(GrowlLessons.LESSONS[lesson]["id"])
	var pp := p.duplicate()
	var acc := GrowlLessons.accuracy(pp, lesson)
	var why := "a preview: not sent" if preview else aloud(get_tree(), lid, pp)
	if not preview:
		GrowlAloud.play_at(get_tree(), GrowlAloud.my_bear(get_tree()), pp, GrowlAloud.words_of(lid, acc))
	_status.text = ("Your bear growled the %s aloud at %d %% : everyone in the Void hears it at your bear." % [GrowlLessons.LESSONS[lesson]["title"], acc]) \
		if why == "" else ("Your bear growled at %d %% (for you alone: %s)" % [acc, why])
	growled.emit(lid, pp, acc, why)


func _toggle_growl() -> void:
	if voice.mode == "growl":
		voice.stop()
		_play_b.text = "Activate growl"
	else:
		voice.p = p
		voice.v = v
		voice.start_growl()
		_play_b.text = "Deactivate growl"


func _hear() -> void:
	voice.start_target(lesson)
	_play_b.text = "Activate growl"
	_status.text = "Hearing the target for %s… (the target voice: the oscillator, its LFO and the lowpass only)" % GrowlLessons.LESSONS[lesson]["title"]


func _echo() -> void:
	var e := GrowlLessons.echo(v)
	v = e["v"]
	voice.chirp()
	if voice.mode == "":
		voice.mode = "target"  # the chirp alone, through the lowpass, then silence
		voice.p = p
		voice._left = int(GrowlVoice.RATE * 0.2)
		voice._gain = 0.0
		voice._gain_to = 0.0
	_status.text = GrowlLessons.echo_line(e)
	_bars.queue_redraw()


func _process(_d: float) -> void:
	if _gen == null:
		return
	var n := _gen.get_frames_available()
	if n <= 0:
		return
	var buf := voice.fill(n)
	_gen.push_buffer(buf)
	_scope.resize(mini(n, 512))
	for i in _scope.size():
		_scope[i] = buf[i].x
	var sc := find_child("Scope", true, false)
	if sc:
		sc.queue_redraw()
	if voice.mode == "" and _play_b.text != "Activate growl":
		_play_b.text = "Activate growl"


func _draw_scope(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(r, Color(0.05, 0.04, 0.07))
	c.draw_line(Vector2(0, r.size.y * 0.5), Vector2(r.size.x, r.size.y * 0.5), Color(1, 1, 1, 0.08))
	if _scope.size() < 2:
		return
	var pts := PackedVector2Array()
	for i in _scope.size():
		pts.append(Vector2(r.size.x * i / (_scope.size() - 1), r.size.y * (0.5 - 0.48 * clampf(_scope[i] / 0.6, -1.0, 1.0))))
	c.draw_polyline(pts, ACCENT, 1.5, true)


func _draw_bars(c: Control) -> void:
	var rows := [["AGITATION", float(v["ag"]), Color("#ff6b6b")], ["PLEASURE", float(v["pl"]), Color("#7dffb0")], ["REPETITION", float(v["rp"]), Color("#67e8f9")]]
	for i in rows.size():
		var y := 4.0 + i * 46.0
		HerGamePanel.text(c, Vector2(0, y + 14), "%s %d %%" % [rows[i][0], int(roundf(rows[i][1] * 100.0))], rows[i][2])
		c.draw_rect(Rect2(0, y + 22, 220, 12), Color(1, 1, 1, 0.06))
		c.draw_rect(Rect2(0, y + 22, 220.0 * clampf(rows[i][1], 0.0, 1.0), 12), rows[i][2])


## Your bear growls a lesson you passed, with the sliders you passed it with (GrowlBook), 1.8 s, where it stands; with the
## game server (WP 26.7) the players in your room hear it too (Net.growl_aloud). "" when it played; else why not.
## `last_aloud`: "" = it went over the server, else why it stayed on this computer.
static var last_aloud := ""


static func growl_once(tree: SceneTree, id: String) -> String:
	var i := GrowlLessons.index_of(id)
	if i < 0:
		return "No lesson called '%s'. Lessons: %s." % [id, ", ".join(GrowlLessons.LESSONS.map(func(l): return l["id"]))]
	var done: Dictionary = GrowlBook.passed(Session.wallet).get(id, {})
	if done.is_empty():
		return "Your bear hasn't learnt %s yet: pass it at the Growl Teacher (/growl, or the Court in the Void)." % GrowlLessons.LESSONS[i]["title"]
	var pp: Dictionary = GrowlLessons.defaults()
	pp.merge(done.get("params", {}), true)
	last_aloud = aloud(tree, id, pp)
	await GrowlAloud.play_at(tree, GrowlAloud.my_bear(tree), pp, GrowlAloud.words_of(id, GrowlLessons.accuracy(pp, i)))
	return ""


## WP 26.7: sends a growl over the game server (the players in your room hear it at your bear). "" = sent; else why not.
## Tools (-s) never send.
static func aloud(tree: SceneTree, id: String, params: Dictionary) -> String:
	if Levels.tool_run():
		return "a tool's run: not sent"
	var net := tree.root.get_node_or_null("Net")
	if net == null or not net.has_method("growl_aloud"):
		return "Not online: your bear growls for you alone."
	return String(net.call("growl_aloud", id, params))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	voice.stop()
	ChatInputGuard.restore()
	closed.emit()
	queue_free()


static func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


static func _label(parent: Control, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l
