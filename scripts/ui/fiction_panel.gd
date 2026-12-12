class_name FictionPanel
extends PanelContainer
## The Void terminal (WP 12.11; it held the seven Void scenes of WP 9.8): "The Seven Colours", a parser game
## (SevenColours, the same story as the site's /void). Her split window: a status bar in the room's colour over the story,
## and a command line. Each room's window shows one live fact the host passes in (`facts`, written, "—" when unread), and
## the pitchfork sorts the player's own deck (BarDeck from Session.bars at its block). v2 (WP 20.5): the frame is lit by
## her scene's duty (SevenColours.duty); SAVE keeps the moves, sealed, on this computer (user://seven_colours.cfg, one per
## wallet; tool runs keep it in memory only) and RESTORE replays them only if the seal holds.
## Enter sends; Up recalls the last commands; Esc steps away (the story waits, this session).

signal closed

const WALK := ["pull conify", "pull saturate", "pull bond", "u", "put rod on left pan", "put cone on right pan", "u", "sign book", "u",
	"show soul to clerk", "u", "blow into pipe", "u", "open vault", "touch heart", "u", "knock on door"]  ## tools' previews only
const KEEP_LINES := 400
const SAVES := "user://seven_colours.cfg"

static var _state: Dictionary = {}  ## the story so far, kept across visits in a session
static var _lines: Array = []  ## [[kind, text]]: kind "story" | "cmd" | "room"
static var _tool_save = null  ## tool runs: the save, in memory only

var _status: Label
var _status_box: PanelContainer
var _text: RichTextLabel
var _input: LineEdit
var _recall: Array = []
var _recall_i := -1


func _init() -> void:
	visible = false
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color = Color(0.02, 0.015, 0.04, 0.96)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(900, 600)
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	_status_box = PanelContainer.new()
	col.add_child(_status_box)
	_status = Label.new()
	_status.add_theme_font_override("font", DeepFieldTheme.mono_font())
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_status.add_theme_color_override("font_color", Color(0.02, 0.02, 0.04))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_box.add_child(_status)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_following = true
	_text.selection_enabled = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("normal_font", DeepFieldTheme.mono_font())
	_text.add_theme_font_override("bold_font", DeepFieldTheme.mono_font())
	_text.add_theme_font_size_override("normal_font_size", DeepFieldTheme.FS_SMALL)
	_text.add_theme_font_size_override("bold_font_size", DeepFieldTheme.FS_SMALL)
	col.add_child(_text)
	var row := HBoxContainer.new()
	col.add_child(row)
	var caret := Label.new()
	caret.text = ">"
	caret.add_theme_font_override("font", DeepFieldTheme.mono_font())
	row.add_child(caret)
	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.placeholder_text = "type a command: LOOK, X LEDGER, ASK ALLEY ABOUT PRESS, SAVE, HELP"
	_input.add_theme_font_override("font", DeepFieldTheme.mono_font())
	_input.text_submitted.connect(_on_submit)
	_input.gui_input.connect(_on_input_key)
	row.add_child(_input)
	var foot := Label.new()
	foot.text = "Enter sends · Up recalls · Esc steps away · SAVE keeps your moves on this computer, sealed · the story is ours, its shape Maria's (the seven colours, Alley, the pitchfork, the Rings I–V)"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(foot)


## Opens the terminal with this moment's facts (SevenColours.FACT keys, written strings or null).
func open(facts: Dictionary = {}) -> void:
	if _state.is_empty():
		_state = SevenColours.create(facts)
		_lines = []
		_say(SevenColours.intro(_state))
	else:
		var f: Dictionary = SevenColours.create(facts)["facts"]
		_state["facts"] = f  # the windows show what is read now; the story keeps its place
		_lines.append(["story", ""])
		_say(SevenColours.look(_state))
	visible = true
	ChatInputGuard.suspend()  # typing never moves anything behind the screen
	_render()
	if is_inside_tree():
		_input.grab_focus.call_deferred()


## The old panel's entry (WP 9.8): opens the story.
func open_at(_i: int = 0) -> void:
	open({})


func close() -> void:
	if visible:
		visible = false
		ChatInputGuard.restore()
		closed.emit()


func is_open() -> bool:
	return visible


func text() -> String:
	return _text.get_parsed_text()


## One command, as typed.
func submit(cmd: String) -> void:
	_lines.append(["cmd", "> " + cmd])
	var r := SevenColours.step(_state, cmd, _kept())
	var room_before: int = _state.get("room", 0)
	_state = r["state"]
	if r.has("save"):
		_keep(String(r["save"]))
	_say(r["out"], int(_state["room"]) != room_before)
	if int(_state.get("score", 0)) >= 7 and not Levels.tool_run():  # Iris (WP 13.4): all seven rooms solved
		ReportCard.keep_colours(String(Session.wallet), int(_state.get("moves", 0)))
	if cmd.strip_edges() != "" and (_recall.is_empty() or _recall.back() != cmd):
		_recall.append(cmd)
	_recall_i = -1
	_render()


## Tools' previews (--if-play=N): the walkthrough's first N commands.
func preview_play(n: int) -> void:
	for i in mini(n, WALK.size()):
		submit(WALK[i])


## Tools' previews (--if-cmds="a;b;c"): these commands, once the session's bars are read (or 20 s have passed), with
## the facts read again.
func preview_cmds(cmds: Array) -> void:
	var tree := get_tree()
	var session := tree.root.get_node_or_null("Session")
	for i in 400:
		if session == null or String(session.wallet) == "" or int(session.bars_block) >= 0:
			break
		await tree.process_frame
	_state["facts"] = SevenColours.create(read_facts())["facts"]
	for c in cmds:
		submit(String(c))


static func reset_story() -> void:
	_state = {}
	_lines = []


## The save on this computer for this wallet ("guest" without one), or null.
static func _kept():
	if Levels.tool_run():
		return _tool_save
	var cf := ConfigFile.new()
	if cf.load(SAVES) != OK:
		return null
	return cf.get_value("saves", _who(), null)


static func _keep(text: String) -> void:
	if Levels.tool_run():
		_tool_save = text
		return
	var cf := ConfigFile.new()
	cf.load(SAVES)
	cf.set_value("saves", _who(), text)
	cf.save(SAVES)


static func _who() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var session := tree.root.get_node_or_null("Session") if tree else null
	var w := String(session.wallet).to_lower() if session else ""
	return w if w != "" else "guest"


func _say(out: Array, _moved := false) -> void:
	for t in out:
		_lines.append(["room" if _is_title(String(t)) else "story", String(t)])
	if _lines.size() > KEEP_LINES:
		_lines = _lines.slice(_lines.size() - KEEP_LINES)


## A room's title line, "THE DYAD (ORANGE)".
static func _is_title(t: String) -> bool:
	for c in SevenColours.COLOURS:
		if t.ends_with(" (" + c + ")") and t == t.to_upper():
			return true
	return false


## This moment's window facts for the story, written; null where nothing is read (the story shows "—").
static func read_facts() -> Dictionary:
	var f := {}
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root if tree else null
	var chain := root.get_node_or_null("Chain") if root else null
	var session := root.get_node_or_null("Session") if root else null
	var registry := root.get_node_or_null("Registry") if root else null
	var world := root.get_node_or_null("World") if root else null
	if chain and int(chain.head_block) >= 0:
		f["block"] = TokenFormat.group(str(chain.head_block))
	if session:
		var mo = Moiety.of_bars(session.bars, session.bars_block)
		if mo != null:
			f["side"] = "%s, block %d" % [Moiety.label(mo.side), mo.block]
		var ps: PlayerState = session.player
		if ps != null and ps.soul != "":
			f["soul"] = "Soul %s · Aura %s" % [ps.soul, ps.aura if ps.aura != "" else "—"]
		var rd: Readiness = session.readiness
		if rd != null:
			var parts: Array = []
			for h in [["fomalhaute", "Fomalhaute"], ["fornax", "Fornax"], ["tethys", "Tethys"], ["qzu", "Phobos"]]:
				var v: Dictionary = rd.holdings.get(h[0], {})
				parts.append("%s %s" % [h[1], String(v.get("verdict", "—"))])
			f["holdings"] = " · ".join(parts)
		if ps != null and ps.has_yue():
			f["yue"] = "YUE %s…%s, bars in %d QINGs" % [ps.yue.substr(0, 6), ps.yue.substr(ps.yue.length() - 4), session.bars.size()]
	if registry and int(registry.count()) > 0:
		f["qings"] = "%s QINGs, NewQing logs to block %s" % [TokenFormat.group(str(registry.count())), TokenFormat.group(str(registry.cursor_block))]
	if session and session.player != null and session.player.has_lau() and f.has("qings"):
		f["qings"] += " · your LAU %s…%s" % [session.player.lau.substr(0, 6), session.player.lau.substr(session.player.lau.length() - 4)]
	if world and world.nonce != null and (world.nonce as Fact).has_value():
		f["nonce"] = "%s at block %s" % [(world.nonce as Fact).display(), TokenFormat.group(str(world.block))]
	if session and int(session.bars_block) >= 0:
		f["deck"] = deck_fact(session.bars, int(session.bars_block), registry)
	return f


## The pitchfork's deck: your BarDeck at its block, each card's tower floors and which bar is larger, exactly (BigInt).
static func deck_fact(bars: Dictionary, block: int, registry = null) -> Dictionary:
	var names := {}
	if registry:
		for q in bars:
			names[String(q).to_lower()] = String(registry.get_territory(String(q)).get("name", ""))
	var cards: Array = []
	for c in BarDeck.of_bars(bars, block, names):
		var k := BigInt.cmp(c["hypo"], c["epi"])
		cards.append({"name": String(c["name"]), "raven": int(c["floors"][0]), "eagle": int(c["floors"][1]),
			"more": "raven" if k > 0 else ("eagle" if k < 0 else "even")})
	return {"at": "block " + TokenFormat.group(str(block)), "cards": cards}


func _exit_tree() -> void:
	if visible:
		ChatInputGuard.restore()


func _render() -> void:
	var room: int = _state.get("room", 0)
	var hue := Color(SevenColours.HEX[room])
	# Her scene's pwm_waveform: the frame is lit by duty ÷ period, a seventh at RED, all of it at VIOLET.
	var frame := DeepFieldTheme.panel_style()
	frame.bg_color = Color(0.02, 0.015, 0.04, 0.96)
	frame.set_border_width_all(2)
	frame.border_color = Color(hue.r, hue.g, hue.b, SevenColours.duty(_state))
	frame.shadow_color = Color(hue.r, hue.g, hue.b, 0.3 * SevenColours.duty(_state))
	frame.shadow_size = int(round(18.0 * SevenColours.duty(_state)))
	add_theme_stylebox_override("panel", frame)
	var sb := StyleBoxFlat.new()
	sb.bg_color = hue
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_status_box.add_theme_stylebox_override("panel", sb)
	_status.add_theme_color_override("font_color", Color(0.02, 0.02, 0.04) if hue.get_luminance() > 0.45 else Color(0.97, 0.97, 1.0))
	_status.text = SevenColours.status_line(_state)
	var b := ""
	for l in _lines:
		var t := String(l[1]).replace("[", "[lb]")
		match String(l[0]):
			"cmd":
				b += "[color=#8e97a9]%s[/color]\n" % t
			"room":
				b += "[color=#%s][b]%s[/b][/color]\n" % [hue.lightened(0.3).to_html(false), t]
			_:
				b += "[color=#dfe6f2]%s[/color]\n" % t
	_text.text = b


func _on_submit(t: String) -> void:
	_input.clear()
	submit(t)


func _on_input_key(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	var k := event as InputEventKey
	if k.is_action_pressed("ui_up") and not _recall.is_empty():
		_recall_i = _recall.size() - 1 if _recall_i < 0 else maxi(0, _recall_i - 1)
		_input.text = _recall[_recall_i]
		_input.caret_column = _input.text.length()
		_input.accept_event()
	elif k.is_action_pressed("ui_down") and _recall_i >= 0:
		_recall_i += 1
		_input.text = _recall[_recall_i] if _recall_i < _recall.size() else ""
		if _recall_i >= _recall.size():
			_recall_i = -1
		_input.caret_column = _input.text.length()
		_input.accept_event()
	elif k.is_action_pressed("ui_cancel"):
		_input.accept_event()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
