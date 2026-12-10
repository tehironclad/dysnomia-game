class_name ControlsHelp
extends PanelContainer
## F1: the controls, read from the InputMap itself, so this list can never
## disagree with the bindings (WP 7.4).

const ACTIONS := [
	["move_forward", "Move forward"], ["move_back", "Move back"], ["move_left", "Move left"], ["move_right", "Move right"],
	["jump", "Jump (triple jump in low gravity)"], ["sprint", "Run (hold; with the run toggle on: sprint)"], ["walk_toggle", "Run toggle (always run; moving is a walk)"], ["levels", "The beginning levels (create your person, wake your YUE, join a QING)"], ["radar", "Radar: off · players in this QING · players across Dysnomia"], ["specimen_book", "Her Specimen Book: what you have found walking her land, and where to find the rest"], ["journey", "Your journey: 3–6 QINGs, a Su at each stamps the stop; trail events on the road, faced with your cards"], ["pack", "Your pack: what you hold on the chain and what you kept from play (in the chat bar: > i, > x <item>, > put 5 fornax in lau)"], ["report_card", "Your report card: her Iris (pass or not yet), Thistle (your room lines), Report Card (what you did, with blocks)"], ["crouch_descend", "Crouch / descend (flying) · glass lift at the YUE Exchange: down to the lobby"],
	["look_left", "Look left (arrow keys / right stick: look while running)"], ["look_up", "Look up"],
	["toggle_fly", "Fly on / off (off in the air: you keep going, fall and land)"], ["toggle_camera", "First / third person"], ["interact", "Use: pylon Su · door: enter the hall · centre Beat · plinth WORLD · monolith: the Void · cabinet: dive in · pool or card table: sit down · fair stall: play (then the one button) · Swap Hall counter: swap on PulseX · YUE Exchange desk: Hong / Hung · the sky deck's tee: Galactic Golf"],
	["inspect", "How is this drawn?"], ["open_field", "The Field (all territories)"],
	["field_search", "The Field: search QINGs (type; Up/Down pick, Enter fly there)"], ["field_next", "The Field: next result"], ["field_prev", "The Field: previous result"], ["field_warp", "The Field: warp to the selected QING"], ["field_zoom_in", "The Field: zoom in (arrow keys turn the globe)"], ["field_zoom_out", "The Field: zoom out"], ["field_rings", "The Field: Rings I–V (the contracts, ring by ring)"], ["flashlight", "Flashlight (headlights when driving)"],
	["wingsuit", "Base jump: wingsuit on / off (in freefall)"], ["parachute", "Base jump: open the canopy"],
	["vehicle_enter", "Vehicle pad: get in / out (W/S drive, A/D steer, Space hop or lift, Shift boost, Ctrl brake)"], ["vehicle_reset", "Vehicle: back on its wheels"],
	["chat", "Chat bar anywhere in the territory (Enter send, Esc close); in a hall or the Void: the board"], ["arcade_start", "Arcade, inside a cabinet: play a credit"], ["daily_practice", "Today's challenge (front door card, or today's cabinet, marked TODAY): a free practice run (Enter: a scored try)"], ["arcade_view", "Arcade, inside a cabinet: 3D world / classic screen"], ["table_shoot", "Pool, seated: hold for power, release to strike · fair games: throw / swing / shoot (or Use)"], ["table_hit", "Twenty-One, seated: hit"], ["table_stand", "Twenty-One, seated: stand"], ["table_view", "Seated at a table: overhead / table view"], ["table_lobby", "Seated at a table: the games list (challenge, accept, concede, pay)"], ["fair_post", "Fair game result: post your score to the room (one approval; checked by replay)"], ["bar_menu", "Bar menu (at the counter in Sunny's Pub)"], ["game_help", "In any game, ride or vehicle: how to play and every control again (the strip along the bottom lists the keys)"], ["opportunities", "Opportunities: hot spots, leads in reach, crowns, streak"], ["guide", "Guide: the acts (again: Money, how money works here; again: close)"], ["settings", "Settings"], ["toggle_debug", "Performance overlay: fps, frame time, render scale (again: graphs; again: off)"], ["controls_help", "This list"],
	["chat_history", "Room chat history (scroll; hover a line for its block)"], ["chat_dock", "Fold / unfold the room chat dock (folded: an unread count)"], ["chat_source", "Chat dock: the room's lines / Sunny's Pub on Telegram (when the game server bridges it; free, not on chain)"],["chat_quick_1", "Quick line 1 into the chat bar (2–4: more; Enter sends)"], ["chat_recall_prev", "Chat bar: recall the previous line"], ["chat_mode", "Chat bar: say (free) / Telegram (free, when the server bridges it) / post (on chain)"], ["push_to_talk", "Push to talk (online voice; turn the mic on in Settings · Online & voice)"],
	["music_next", "Your music: next track (put .ogg / .mp3 / .wav files in the music folder: Settings · Music)"], ["music_prev", "Your music: previous track"], ["music_toggle", "Your music: pause / play"], ["photo_mode", "Photo mode: a free camera, the HUD hidden, a frame with the block; E saves a PNG to the photos folder (Esc menu › Photos)"], ["emote_wave", "Wave (emotes: others online see them; moving ends a held one)"], ["emote_dance", "Dance (again: stop)"], ["emote_sit", "Sit down where you stand (again: stand up)"], ["emote_talk", "Talk with your hands (again: stop)"], ["emote_motion", "Her basins' motions: each cleared basin teaches one (again: the next)"], ["notifications", "Notifications: game invites, stakes and wagers; who is online (invite them to pool or Twenty-One, or ask them to join you)"], ["activity_feed", "Fold / unfold the activity feed (online players' actions, under the territory card)"], ["act_tracker", "Fold / unfold \"What to do here\" (top right; a click on its title does the same)"], ["radial", "One-handed: hold for a ring (Use, the Field, Guide, levels, menu, this place's verbs); point and let go. A tap: click a slot"],
]

const COLS := 3  # three columns: the list fits a 720p screen at the type floor

## WP 22.3 (2026-12-10, the owner: "cleanup the menus and the controls making everything easier to use"): F1 opens on
## THE BASICS, the keys a player needs to get anywhere; "Every key" shows the rest under its group's heading. Every
## listed action is in exactly one group (a test checks), so the groups never hide a key.
const GROUPS := [
	["THE BASICS", ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "interact", "chat", "open_field", "act_tracker"]],
	["MOVING", ["walk_toggle", "crouch_descend", "look_left", "look_up", "toggle_fly", "toggle_camera", "flashlight", "wingsuit", "parachute",
		"vehicle_enter", "vehicle_reset", "radial", "radar"]],
	["TALKING AND PEOPLE", ["chat_history", "chat_dock", "chat_source", "chat_quick_1", "chat_recall_prev", "chat_mode", "push_to_talk",
		"notifications", "activity_feed", "emote_wave", "emote_dance", "emote_sit", "emote_talk", "emote_motion"]],
	["GAMES", ["game_help", "arcade_start", "arcade_view", "daily_practice", "table_shoot", "table_hit", "table_stand", "table_view",
		"table_lobby", "fair_post", "bar_menu"]],
	["PANELS (ALSO IN THE ESC MENU)", ["levels", "pack", "journey", "report_card", "specimen_book", "opportunities", "guide", "inspect",
		"settings", "controls_help", "photo_mode", "toggle_debug"]],
	["THE FIELD", ["field_search", "field_next", "field_prev", "field_warp", "field_zoom_in", "field_zoom_out", "field_rings"]],
	["YOUR MUSIC", ["music_next", "music_prev", "music_toggle"]],
]

## THE BASICS in fewer words (the full words stay in "Every key").
const BASIC_WORDS := {"interact": "Use what is in front of you (the prompt at the bottom names it)",
	"chat": "Talk: the chat bar (Enter sends, Esc closes)", "open_field": "Map: the Field, every territory",
	"act_tracker": "NOW (top right): fold or unfold what to do here", "sprint": "Run (hold)"}

var _cols: Array[GridContainer] = []
var show_all := false  ## WP 22.3: false = THE BASICS only
var _more: Button
var _head: Label


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.94
	add_theme_stylebox_override("panel", sb)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	_more = Button.new()
	_more.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_more.pressed.connect(func():
		show_all = not show_all
		_fill())
	top.add_child(_more)
	# Two columns, each key beside its words (the words wrap): the list fits a
	# 1280x720 screen instead of running off the bottom and the right edge.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	col.add_child(row)
	for i in COLS:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 2)
		row.add_child(g)
		_cols.append(g)


## WP 22.3: [[heading, [[key, words]…]]…]: THE BASICS (with the mouse and Esc) first, then each group; `all` false =
## THE BASICS alone. Actions in `hide` (the first hour's extras) are left out.
static func grouped(all: bool, hide: Dictionary = {}) -> Array:
	var words := {}
	for a in ACTIONS:
		words[a[0]] = a[1]
	var out: Array = []
	for g in GROUPS:
		var rs: Array = []
		for id in g[1]:
			if words.has(id) and not hide.has(id):
				rs.append([key_of(id), String(BASIC_WORDS.get(id, words[id]) if out.is_empty() else words[id])])
		if out.is_empty():
			rs.append(["Mouse", "Look (click first to capture it)"])
			rs.append(["Esc", "The menu: play, you, map, help, settings, leave · closes a panel"])
		out.append([g[0], rs])
		if not all:
			break
	if all:
		out.append(["GAMEPAD", [["Gamepad", PAD_LINE]]])
	return out


## [[key, words]] for every listed action, then the fixed mouse/Esc rows.
static func rows(hide: Dictionary = {}) -> Array:
	var out: Array = []
	for a in ACTIONS:
		if not hide.has(a[0]):
			out.append([key_of(a[0]), a[1]])
	out.append(["Mouse", "Look"])
	out.append(["Click", "Capture the mouse to look around"])
	out.append(["Esc", "The menu (resume, controls, guide, settings, the Field, front door, quit); close a panel"])
	out.append(["Gamepad", PAD_LINE])
	return out


## The gamepad, in one line (the bindings live in project.godot beside the keys).
const PAD_LINE := "left stick move · right stick look · A jump · X use · Y fly · LS sprint · RS camera · LB crouch · RB flashlight · D-pad: guide, controls, how drawn, opportunities · Back the Field · Start the menu (settings are in it) · B back · RT (held) the ring: point with RS"


## The gamepad button or stick bound to an action, as a short name ("A", "LS↑"); "" if none.
static func pad_of(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	const BUTTONS := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right"}
	const AXES := {0: "LS", 1: "LS", 2: "RS", 3: "RS", 4: "LT", 5: "RT"}
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and BUTTONS.has(e.button_index):
			return String(BUTTONS[e.button_index])
		if e is InputEventJoypadMotion and AXES.has(e.axis):
			if e.axis >= 4:
				return String(AXES[e.axis])  # a trigger: held, no direction
			var arrows := ["←", "→"] if e.axis % 2 == 0 else ["↑", "↓"]
			return String(AXES[e.axis]) + (arrows[0] if e.axis_value < 0.0 else arrows[1])
	return ""


func _fill() -> void:
	for g in _cols:
		for c in g.get_children():
			c.queue_free()
	var k := key_of("controls_help")
	_head.text = ("CONTROLS  ·  %s closes" % k) if show_all else ("THE BASICS  ·  %s again: every key" % k)
	_more.text = "Just the basics" if show_all else "Every key ▸"
	var groups := grouped(show_all, {} if FirstHour.over() else FirstHour.HIDDEN)  # the first hour's extras are not listed yet
	var flat: Array = []  # [heading] or [key, words]
	for g in groups:
		if show_all:
			flat.append([g[0]])
		flat.append_array(g[1])
	var cols := COLS if show_all else 1
	var per := (flat.size() + cols - 1) / cols
	for i in flat.size():
		var g: GridContainer = _cols[mini(i / per, cols - 1)]
		var r: Array = flat[i]
		var kl := Label.new()
		kl.theme_type_variation = "MonoLabel"
		kl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		kl.add_theme_color_override("font_color", DeepFieldTheme.ICE)
		kl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var d := Label.new()
		d.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(470, 0)
		if r.size() == 1:  # a group's heading
			kl.text = ""
			d.text = String(r[0])
			d.theme_type_variation = "DisplayLabel"
			d.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
		else:
			kl.text = String(r[0])
			d.text = String(r[1])
		g.add_child(kl)
		g.add_child(d)


## The keycap a player sees for Godot's key name ("Slash" -> "/").
const KEY_LABELS := {"Slash": "/", "BracketLeft": "[", "BracketRight": "]", "Equal": "=", "Minus": "-",
	"Escape": "Esc", "Period": ".", "Comma": ",", "Semicolon": ";", "Apostrophe": "'", "QuoteLeft": "`"}


static func key_label(godot_name: String) -> String:
	return String(KEY_LABELS.get(godot_name, godot_name))


static func key_of(action: String) -> String:
	if not InputMap.has_action(action):
		return "—"
	var names: PackedStringArray = []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var code: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
			names.append(key_label(OS.get_keycode_string(code)))
		elif e is InputEventMouseButton:
			names.append("Mouse %d" % e.button_index)
	return " / ".join(names) if not names.is_empty() else "—"


static func lines() -> String:
	var out: PackedStringArray = []
	for r in rows():
		out.append("%-10s %s" % [r[0], r[1]])
	return "\n".join(out)


## WP 22.3: the key cycles THE BASICS → every key → closed (the button switches too).
func toggle() -> void:
	if not visible:
		show_all = false
		_fill()
		visible = true
	elif not show_all:
		show_all = true
		_fill()
	else:
		visible = false
