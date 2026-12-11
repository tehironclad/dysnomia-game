class_name SsangNetPanel
extends CanvasLayer
## Ssang for two over the game server (WP 23.4, LEARNINGS §146): the overlay a live "ssang" match is played in, at the
## arcade, each player at their own machine. Her game (ssang_two.gd) on a 320 × 240 screen drawn at twice that, stepped by
## SsangNetRun's lockstep: your one key (as pilot it jets her Turtle, as keeper it holds her Zorse's trap) goes to the other
## machine and theirs comes here (NetSsang); a step plays only with both. At the end this machine posts its "final"
## (Invites.send_move): both finals equal → the points decide; different → no result. Esc twice concedes and leaves.
## Nothing on chain; no stake (InviteBook: Ssang is played for the score).

signal closed
signal staged(game: Node2D)  ## rig mode (WP 26.1): the match's game, for the Ssang rig to stage in the town

const ACCENT := Color("#67e8f9")
const SCREEN := Vector2(640, 480)
const PILOT_KEYS := ["move_right", "look_right", "move_forward", "jump"]
const KEEPER_KEYS := ["move_left", "look_left", "move_back", "jump"]

var match_id := ""
var run: SsangNetRun = null
var watching := false        ## a spectator (WP 23.6): both players' keys come from the server, nothing is sent
var _guarded := false
var _leave_b: Button
var auto_key := false         ## tools (screenshot.gd --invite=ssang): this side's key is her demo's
var preview := ""             ## tools: "play" | "wait" | "over" (PREVIEW: the other machine is her demo here, nothing sent)
var _other: SsangNetRun = null  ## preview only
var _wire: Array = []           ## preview only: [due frame, to, body]
var _frame := 0
var _final_sent := false
var _esc_at := -100000  ## ms of the first Esc (a second within ESC_MS concedes and leaves)
var rig_mode := false   ## WP 26.1: played on the Ssang rig in the town: no screen of its own, the card shrunk to a strip
const ESC_MS := 2500
var _title: Label
var _sub: Label
var _you: Label
var _pts: RichTextLabel
var _status: Label
var _verdict: Label
var _foot: Label
var _concede_b: Button
var _vp: SubViewport


func _init(p_rig := false) -> void:
	rig_mode = p_rig
	layer = 96
	if rig_mode:
		_build_strip()
		return
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.02, 0.03, 0.045, 0.97)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	_title = Label.new()
	_title.text = "SSANG FOR TWO · ONLINE"
	_title.theme_type_variation = "DisplayLabel"
	_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	_title.add_theme_color_override("font_color", ACCENT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_leave_b = _button(head, "Leave (%s ×2)" % ControlsHelp.key_of("ui_cancel"), _leave)
	_sub = _caption(v, DeepFieldTheme.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 2
	svc.custom_minimum_size = SCREEN
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(svc)
	_vp = SubViewport.new()
	_vp.size = Vector2i(ArcadeGame.SIZE)
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(_vp)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_you = Label.new()
	_you.theme_type_variation = "DisplayLabel"
	_you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_you.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_you.add_theme_color_override("font_color", Color("#ffe3a3"))
	side.add_child(_you)
	_pts = RichTextLabel.new()
	_pts.bbcode_enabled = true
	_pts.fit_content = true
	_pts.scroll_active = false
	_pts.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_BODY)
	side.add_child(_pts)
	_status = _caption(side, DeepFieldTheme.ICE)
	_verdict = Label.new()
	_verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_verdict.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_verdict.add_theme_color_override("font_color", Color("#ffe3a3"))
	side.add_child(_verdict)
	_concede_b = _button(side, "Concede", _concede)
	_button(side, "The ladder…", func(): SsangLadderPanel.open_for(get_tree()))  # WP 23.5: this season's ratings
	_foot = _caption(v, DeepFieldTheme.MUTED)
	_foot.custom_minimum_size = Vector2(SCREEN.x + 334, 0)
	_foot.text = "Keys: D jets the Turtle (the 32), A opens the Zorse's trap (the 30). Here you hold ONE key: your role's. " \
		+ "Your key reaches the other machine and theirs reaches yours; a step plays only with both (never a guess). " \
		+ "Two legs, roles swapped. Nothing on chain; no stake."
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


## Plays Invites' match `id` (you are one of its players).
func bind(id: String) -> void:
	match_id = id
	var m := Invites.match_dict(id)
	var mine := (m.get("players", []) as Array).find(Invites.me()) if not m.is_empty() else -1
	_start(mine)
	Invites.sat_down(id)
	if not Invites.match_changed.is_connected(_on_match):
		Invites.match_changed.connect(_on_match)
	_on_match(id)


## Watch a live Ssang match (WP 23.6): asks the server (NetWatch), waits for its record, then opens over `tree`'s root and
## replays both players' keys from step 0 (the server keeps them while the match is live). "" or why not.
static func watch_in(tree: SceneTree, id: String) -> String:
	var old := tree.root.get_node_or_null("SsangWatchLayer")
	if old:
		old.queue_free()
	var why: String = Invites.watch(id)
	if why != "":
		return why
	var t0 := Time.get_ticks_msec()
	while Invites.match_dict(id).is_empty() and Time.get_ticks_msec() - t0 < 8000:
		await tree.process_frame
	if Invites.match_dict(id).is_empty():
		Invites.unwatch()
		return "The game server sent no record of that match: —"
	var p := SsangNetPanel.new()
	p.name = "SsangWatchLayer"
	tree.root.add_child(p)
	p.bind_watch(id)
	return ""


## Spectator: replays match `id` (its record is here; its keys come through Invites' inbox).
func bind_watch(id: String) -> void:
	watching = true
	match_id = id
	_start(-1)
	_title.text = "SSANG FOR TWO · WATCHING"
	_leave_b.text = "Leave (%s)" % ControlsHelp.key_of("ui_cancel")
	_foot.text = "You are watching: both players' keys come from the game server and this computer replays them, from the start " \
		+ "if you came late. The result is the one both players' machines agree on. Nothing on chain; no stake."
	if not _guarded:
		_guarded = true
		ChatInputGuard.suspend()  # the keys here move nobody: the player stands still while watching
	if not Invites.match_changed.is_connected(_on_match):
		Invites.match_changed.connect(_on_match)
	_on_match(id)


## Tools (screenshot.gd --ssang-net=play|wait|over): you and her demo, no server (PREVIEW).
func bind_preview(phase: String) -> void:
	preview = phase
	match_id = "s0preview"
	_start(0)
	_other = SsangNetRun.new(match_id, 1)
	_sub.text = "#%s · PREVIEW: the demo plays the other machine here; nothing is sent" % match_id
	if phase == "over":
		var guard := 0
		while not (run.finished and _other.finished) and guard < 40000:
			guard += 1
			_preview_frame()
		_show()


func _start(mine: int) -> void:
	run = SsangNetRun.new(match_id, mine)
	if rig_mode:
		run.game.visible = false  # the rig stages it in 3-D
		add_child(run.game)
		staged.emit(run.game)
		return
	_vp.add_child(run.game)
	run.game.queue_redraw()


## Rig mode: the match's words in a strip at the top right; the nozzle itself is the screen.
func _build_strip() -> void:
	var box := PanelContainer.new()
	box.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(ACCENT)
	sb.bg_color = Color(0.02, 0.03, 0.045, 0.82)
	for side in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + side, 10)
	box.add_theme_stylebox_override("panel", sb)
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -470.0
	box.offset_right = -14.0
	box.offset_top = 14.0
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # a wider line pushes it left, never off the screen
	add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	_title = Label.new()
	_title.text = "SSANG FOR TWO · ON THE RIG"
	_title.theme_type_variation = "DisplayLabel"
	_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	_title.add_theme_color_override("font_color", ACCENT)
	v.add_child(_title)
	_sub = _caption(v, DeepFieldTheme.MUTED)
	_you = Label.new()
	_you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_you.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_you.add_theme_color_override("font_color", Color("#ffe3a3"))
	v.add_child(_you)
	_pts = RichTextLabel.new()
	_pts.bbcode_enabled = true
	_pts.fit_content = true
	_pts.scroll_active = false
	_pts.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_SMALL)
	v.add_child(_pts)
	_status = _caption(v, DeepFieldTheme.ICE)
	_verdict = Label.new()
	_verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_verdict.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_verdict.add_theme_color_override("font_color", Color("#ffe3a3"))
	v.add_child(_verdict)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	_leave_b = _button(row, "Leave (%s ×2)" % ControlsHelp.key_of("ui_cancel"), _leave)
	_concede_b = _button(row, "Concede", _concede)
	_button(row, "The ladder…", func(): SsangLadderPanel.open_for(get_tree()))
	_foot = _caption(v, DeepFieldTheme.MUTED)
	_foot.text = "One key each, your role's; a step plays only with both. Two legs, roles swapped. Nothing on chain; no stake."
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	if run == null:
		return
	if preview != "":
		if not run.finished and preview != "over":
			_preview_frame()
		_show()
		return
	for body in Invites.ssang_take(match_id):
		run.receive(body)
	if not _over() or (watching and not run.finished):  # a spectator replays on to the end it has the keys for
		run.tick(delta, _my_key, func(b): Invites.ssang_send(match_id, b))
	if run.finished and not _final_sent and not watching:
		_final_sent = true
		Invites.send_move(match_id, "final", run.final_args)
	_show()


## Preview: a frame of both machines over a short pretend wire (four frames each way).
func _preview_frame() -> void:
	_frame += 1
	var pairs := [[run, 1], [_other, 0]]
	for pr in pairs:
		var r: SsangNetRun = pr[0]
		var to: int = pr[1]
		if r == _other and preview == "wait":
			continue
		r.tick(1.0 / 60.0, r.demo_key, func(b):
			var body: Dictionary = b.duplicate()
			body["match"] = match_id
			body["by"] = 1 - to
			_wire.append([_frame + 4, to, body]))
	var keep: Array = []
	for w in _wire:
		if int(w[0]) <= _frame:
			(run if int(w[1]) == 0 else _other).receive(w[2])
		else:
			keep.append(w)
	_wire = keep


## Your one key, by your role now: the pilot's keys jet, the keeper's hold the trap.
func _my_key() -> bool:
	if auto_key:
		return run.demo_key()
	for a in (PILOT_KEYS if run.role() == "pilot" else KEEPER_KEYS):
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			return true
	return false


func _over() -> bool:
	if preview != "":
		return run.finished
	var m := Invites.match_dict(match_id)
	return m.is_empty() or String(m.get("status", "")) == "over" or m.get("abandoned", false)


func _on_match(id: String) -> void:
	if id != match_id:
		return
	var m := Invites.match_dict(id)
	if m.is_empty():
		return
	var season := "season: reading its block…"  # WP 23.5: the ladder's season, as both machines read it
	if int(m.get("season", -1)) >= 0:
		season = "for the ladder: %s" % Season.label_known(int(m["season"]) * Season.SEASON_BLOCKS)
	elif String(m.get("season_note", "")) != "":
		season = String(m["season_note"]) + " (this match counts on no ladder)"
	elif (m.get("seasons", [[], []]) as Array).all(func(x): return not (x as Array).is_empty()):
		season = "the two machines read different seasons: this match counts on no ladder"
	_sub.text = "#%s · %s vs %s · %s" % [id, Invites.display(m["players"][0]), Invites.display(m["players"][1]), season]


func _name(i: int) -> String:
	if preview != "":
		return ["You", "Demo"][i]
	var m := Invites.match_dict(match_id)
	return Invites.display(m["players"][i]) if not m.is_empty() else SsangMatch.NAMES[i]


func _show() -> void:
	if run == null:
		return
	var mt: SsangMatch = run.game.match_
	var role := run.role()
	if run.me < 0:
		_you.text = "WATCHING · THE MATCH IS OVER" if mt.over() or run.finished else "WATCHING · LEG %d\n%s pilots, %s keeps the trap" \
			% [mt.leg + 1, _name(SsangMatch.pilot_of(mt.leg)), _name(SsangMatch.keeper_of(mt.leg))]
	elif mt.over() or run.finished:
		_you.text = "THE MATCH IS OVER"
	elif role == "pilot":
		_you.text = "LEG %d · YOU PILOT\nhold %s: the Turtle jets" % [mt.leg + 1, ControlsHelp.key_of("move_right")]
	else:
		_you.text = "LEG %d · YOU KEEP THE TRAP\nhold %s: the Zorse's trap opens (late but in time)" % [mt.leg + 1, ControlsHelp.key_of("move_left")]
	var lines: Array = []
	for i in 2:
		var tag := " (you)" if i == run.me else ""
		var job := "pilot" if SsangMatch.pilot_of(mt.leg) == i else "keeper"
		lines.append("[b]%s[/b]%s · %d pts%s" % [_name(i), tag, mt.pts[i], "" if mt.over() else " · " + job])
	lines.append("[color=#8e97a9]catch %d of %d this leg · shut traps %d / %d[/color]" % [mt.catches, SsangMatch.LEVELS, mt.faults[0], mt.faults[1]])
	_pts.text = "\n".join(lines)
	_status.text = ""
	if run.ls.drift >= 0:
		_status.text = "The two machines' games drifted apart at step %d: the match stops, no result." % run.ls.drift
	elif watching and run.ls.watch_drift >= 0:
		_status.text = "This computer's replay differs from the players' at step %d: what you see may not be their game." % run.ls.watch_drift
	elif watching and run.catching_up():
		_status.text = "Catching up: replaying the match so far… step %d" % run.ls.step
	elif run.stalled():
		_status.text = ("Waiting for the players' keys… (%.0f s)" % run.stalled_s) if watching \
			else "Waiting for %s's keys… (%.0f s)" % [_name(1 - maxi(0, run.me)), run.stalled_s]
	elif not run.finished:
		_status.text = "In step · %d steps played" % run.ls.step
	if Time.get_ticks_msec() - _esc_at < ESC_MS:
		_status.text = "%s again: concede and leave." % ControlsHelp.key_of("ui_cancel")
	_verdict.text = _verdict_text()
	_concede_b.visible = not run.finished and not _over() and preview == "" and not watching


func _verdict_text() -> String:
	if preview != "":
		return mt_verdict() if run.finished else ""
	var m := Invites.match_dict(match_id)
	if m.is_empty():
		return ""
	if m.get("abandoned", false):
		return "The game was abandoned."
	if String(m.get("status", "")) == "over":
		if m.get("no_result", false):
			return "No result: " + String((m["events"] as Array).back() if not (m["events"] as Array).is_empty() else "")
		var tail := " · both machines agree" if m.get("agreed", false) else ""
		if m["push"]:
			return "A draw" + tail
		return ("You won" if m["winner"] == Invites.me() else "%s won" % Invites.display(m["winner"])) \
			+ " · " + String((m["events"] as Array)[-2] if (m["events"] as Array).size() >= 2 else "") + tail
	if run.finished and watching:
		return "The match ended here: %s. Waiting for both players' machines…" % mt_verdict()
	if run.finished:
		return "Your game ended: %s. Waiting for the other machine's end…" % mt_verdict()
	return ""


func mt_verdict() -> String:
	var mt: SsangMatch = run.game.match_
	if mt.winner() < 0:
		return "a draw, %d each" % mt.pts[0]
	return "%s %d to %d" % [_name(mt.winner()), mt.pts[mt.winner()], mt.pts[1 - mt.winner()]]


func _concede() -> void:
	if preview == "" and not _over():
		Invites.send_move(match_id, "concede")


func _leave() -> void:
	if preview == "" and not watching and not _over() and not run.finished:
		_concede()
	close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _over() or run == null or run.finished or watching:
			close()
			return
		if Time.get_ticks_msec() - _esc_at < ESC_MS:
			_leave()
		else:
			_esc_at = Time.get_ticks_msec()


func close() -> void:
	if watching:
		Invites.unwatch()  # the server stops sending this match
	if _guarded:
		_guarded = false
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


static func _caption(parent: Control, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l
