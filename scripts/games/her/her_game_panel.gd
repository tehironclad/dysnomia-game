class_name HerGamePanel
extends CanvasLayer
## The frame every one of her mini-games plays in (2026-12-06, the owner: "build everything": her engine house, her
## MONIAC, her bog, her bears): a dark glass panel over the world, a title in the game's colour, the game's own picture
## (`_draw_view`, a Control it draws on), a status line, the how-to card (GameHowto: rules + every control as a key chip,
## then the controls strip), a result with your best (HerGames, this machine). The game steps at a fixed 10 Hz
## (`_tick`), so a run is the same however fast the machine is. Esc leaves. Free: nothing is signed or posted.

signal closed(score: int)

const TICK := 0.1

var game_id := ""        ## for HerGames' best
var best_key := ""       ## the territory (or "") the best is kept under
var title := ""
var accent := Color("#ffd27a")
var running := false
var finished := false
var score := 0
var preview := false     ## tools' stills: a frozen run, nothing kept
var compact := false     ## WP 26.3: the game stands in the world (the engine room): no dimmed screen and no picture, a strip
var view: Control
var status: Label
var howto: GameHowto
var _acc := 0.0
var _panel: PanelContainer


func _ready() -> void:
	layer = 45
	if not compact:
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.6)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(accent)
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", sb)
	if compact:
		sb.bg_color = Color(0.03, 0.03, 0.05, 0.82)
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		_panel.anchor_left = 0.5
		_panel.anchor_right = 0.5
		_panel.anchor_top = 1.0
		_panel.anchor_bottom = 1.0
		_panel.offset_bottom = -64.0
		_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_panel.set_anchors_preset(Control.PRESET_CENTER)
		_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var t := Label.new()
	t.theme_type_variation = "DisplayLabel"
	t.text = title
	t.add_theme_color_override("font_color", accent)
	v.add_child(t)
	view = Control.new()
	view.custom_minimum_size = view_size() if not compact else Vector2.ZERO
	view.visible = not compact
	view.draw.connect(func(): _draw_view(view))
	v.add_child(view)
	status = Label.new()
	status.theme_type_variation = "MonoLabel"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(view_size().x if not compact else 760.0, 0)
	v.add_child(status)
	howto = GameHowto.new()
	howto.name = "HowTo"
	add_child(howto)
	howto.setup(howto_spec())
	howto.dismissed.connect(func(_m): _begin())
	howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0, false)
	_setup()
	view.queue_redraw()
	if Levels.tool_run() and OS.get_cmdline_user_args().has("--her-play"):  # tools' stills: a run in progress (PREVIEW)
		howto.close_card(false)
		preview = true
		_begin()
		preview_run()
		running = false  # frozen: the still shows the run as it stood
		status.text = "PREVIEW · " + status.text


## Tools' stills: play a little of a run (a steady hand), so the picture shows a game under way.
func preview_run() -> void:
	for i in 180:
		_tick()


func view_size() -> Vector2:
	return Vector2(860, 420)


## Overridden: {title, tag, accent, rules: [..], controls: [[key, words]], verb}.
func howto_spec() -> Dictionary:
	return {"title": title, "tag": "", "accent": accent, "rules": [], "controls": [], "verb": "start"}


func _setup() -> void:
	pass


func _begin() -> void:
	running = true


## Overridden: one fixed step of the game.
func _tick() -> void:
	pass


## Overridden: the game's picture.
func _draw_view(_c: Control) -> void:
	pass


func _process(delta: float) -> void:
	if not running or finished:
		return
	_acc += delta
	while _acc >= TICK and running and not finished:
		_acc -= TICK
		_tick()
	view.queue_redraw()


## Ends the run: keeps the best (HerGames) and says so.
func finish(p_score: int, words: String) -> void:
	if finished:
		return
	finished = true
	running = false
	score = p_score
	if preview:
		status.text = "%s\nScore %s (PREVIEW: nothing kept)" % [words, TokenFormat.group(str(score))]
		view.queue_redraw()
		return
	var was := HerGames.best(game_id, best_key)
	var new_best := HerGames.record(game_id, best_key, score)
	status.text = "%s\nScore %s%s · %s to leave, %s to play again" % [words, TokenFormat.group(str(score)),
		(" · a new best!" if was >= 0 else " · your first") if new_best else " · best %s" % TokenFormat.group(str(was)),
		ControlsHelp.key_of("ui_cancel"), ControlsHelp.key_of("interact")]
	view.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if howto and howto.wants(event):
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if finished and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		restart()
		return
	if running:
		_input_game(event)


## Overridden: the game's keys while it runs.
func _input_game(_event: InputEvent) -> void:
	pass


func restart() -> void:
	finished = false
	score = 0
	_acc = 0.0
	_setup()
	_begin()


func close() -> void:
	if howto:
		howto.end()
	closed.emit(score)
	queue_free()


## Draw helpers (the view's own coordinates).
static func bar(c: Control, r: Rect2, frac: float, col: Color, back := Color(1, 1, 1, 0.06)) -> void:
	c.draw_rect(r, back)
	var f := clampf(frac, 0.0, 1.0)
	c.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * (1.0 - f), r.size.x, r.size.y * f), col)
	c.draw_rect(r, Color(col, 0.6), false, 1.5)


static func text(c: Control, at: Vector2, s: String, col := Color.WHITE, size := DeepFieldTheme.FS_MIN, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	c.draw_string(DeepFieldTheme.mono_font(), at, s, align, width, maxi(size, DeepFieldTheme.FS_MIN), col)
