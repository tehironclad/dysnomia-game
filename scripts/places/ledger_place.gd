extends PlaceBase
## The Post Office (the Ledger Quarter, 2026-12-06; docs/RESEARCH_UNIQUE_2026-12-06.md #2): her "POST OFFICE QUEUEING
## SITUATION" (GASP IV repro proof, panel 19) as a place behind the territory's LedgerFront.
##
## Hers: the lavender hall, the booth "POST OFFICE / CTC", the gold counter rail, JOE at the window, the customers' yellow-
## tabbed letters, "THE END OF SPOOL IS BACK THERE (NNQ=7, N=32)", "QFN Turtle Counter: CTC Spool 0x0E7E..0E83 +
## SCOREBOARD JOE"; Cardinal Scheuchzer and his guardians (The QFNs Book); the split tally (42 stock : 21 foil).
## Ours, and real: the queue is this room's last NNQ = 7 lines (each a write on the chain, its speaker wearing their own
## specimen, stamped with its block; a new line is served at the window and the queue steps up); your own letters not yet
## mined wait back there, past the end of the spool; Scheuchzer's lamps show your last write (Ledger); the tally wall is
## every AFFECTION payment into this QING (TallyBook, from Transfer logs); the book is your own (Ledger.records).
## Her windows (WP 17.10, PostWindows, LEARNINGS §102): her M/G/1 → M/G/3. A transaction carrying several lines (ChatOutbox's
## batch) opens the two side windows and their clerks; each letter's plaque shows its wait (yours: signing, this computer's
## clock → its block's time, the chain's; anyone else's "—"); the board over the counter sets the means beside hers.

const LAVENDER := Color("#c9b8ea")
const BOOTH := Color("#7f8fe8")
const GOLD := Color("#e7c36b")
const ENVELOPE := Color("#f3eedf")
const TAB := Color("#f2c919")

const HALF_W := 8.0
const BACK_Z := -10.0
const FRONT_Z := 7.0
const HEIGHT := 5.4
const COUNTER_Z := -7.2
const NNQ := 7          ## hers: the queue's length
const SLOT_M := 1.1
const FRONT_SLOT := Vector3(0.0, 0.0, -6.3)
const WINDOW := Vector3(0.0, 0.0, -6.75)
const SERVED_OUT := Vector3(6.4, 0.0, -5.6)  ## served: out through the side door
const SIDE_X := 2.95  ## the side windows' bays (between the counter's posts at ±1.5 and ±4.4)
const SHUTTER_TOP := 3.67   ## the roller shutter hangs from its drum under the sign box
const SHUTTER_H := 2.5      ## down: from the drum to the counter
const SHUTTER_ROLLED := 0.16  ## up: what is left showing under the drum
const STATUE_AT := Vector3(-6.1, 0.0, 1.6)
const TALLY_X := HALF_W - 0.06
const PENDING_MAX := 3
const WALK := 1.3

var territory: Dictionary = {}
var qing := ""
var statue: ScheuchzerStatue
var joe: HumanAvatar
var _queue: Array = []   # [{key, line, avatar, tag, target, leaving, phase}] front first
var _pending: Array = []  # [{id, avatar, tag}] your letters not yet mined
var _plaques: Array = []  # Label3D per slot, on the right rope's posts
var _spool_board: Label3D
var _book_board: Label3D
var _tally_root: Node3D
var _tally_head: Label3D
var _tally_rows: Array = []
var _tally_state := "reading"  # reading | ok | failed
var _stamp: Label3D
var _stamp_t := 0.0
var _spot := ""
var _first := true
var _t0 := 0
const SETTLE_MS := 8000  ## the first seconds: the site's copy of the lines gives way to the chain's; nobody is "served"
var _preview := ""
var _windows := 1          ## open now (PostWindows.open_now), 1 or 3
var _windows_force := 0    ## --post-windows=1|3: PREVIEW, the shutters only
var _shutters: Array = []  ## [left, right] MeshInstance3D roller shutters
var _open_f := 0.0         ## 0 shut … 1 rolled up
var _window_lamps: Array = []
var _clerks: Array = []
var _windows_board: Label3D  ## ours (measured here)
var _windows_hers: Label3D   ## hers
var _letters_by_tx := {}   ## your letters here (PostWindows.letters by tx)
var _lines_now: Array = []
var _pending_t := 0.0
var post_wall: PostWall      ## WP 20.10: her 704 boxes on the front wall, the till over the right bank
var _box: Dictionary = {}    ## PostBoxes.open(…)
var _till: Dictionary = {}   ## TillRead.read(…)
var _till_whos := {}
var _box_panel: PostBoxPanel


func _ready() -> void:
	floor_y = 0.0
	_t0 = Time.get_ticks_msec()
	_load_territory()
	_environment()
	_hall()
	_counter()
	_build_joe()
	_side_windows()
	_queue_rails()
	statue = ScheuchzerStatue.new()
	statue.name = "Scheuchzer"
	statue.position = STATUE_AT
	statue.rotation.y = deg_to_rad(65.0)
	add_child(statue)
	statue.build()
	_boards()
	post_wall = PostWall.new()
	post_wall.name = "PostWall"
	post_wall.position = Vector3(0.0, 0.0, FRONT_Z - 0.06)
	add_child(post_wall)
	post_wall.build()
	exit_at = Vector3(0.0, 0.0, FRONT_Z - 1.2)
	setup_player(Vector3(0.0, 0.1, 4.6), 0.0)
	add_door("slide", 2.0, 2.9, Vector3(0.0, 0.0, FRONT_Z - 0.05), BOOTH)
	exit_radius = 1.8
	setup_hud("THE POST OFFICE")
	info_label.text = "The Ledger: this room's letters, Cardinal Scheuchzer's lamps for your writes, the tally of every payment here."
	setup_chat("room", territory)
	var ledger := get_node_or_null("/root/Ledger")
	if ledger:
		ledger.changed.connect(func(_r): _refresh_ledger())
	var cf := get_node_or_null("/root/ChatFeed")
	if cf and cf.get("outbox"):
		cf.outbox.changed.connect(_refresh_pending)
	var al := get_node_or_null("/root/Alerts")
	if al:
		al.away_changed.connect(_refresh_box)
	var inv := get_node_or_null("/root/Invites")
	if inv:
		inv.notes_changed.connect(_refresh_box)
	Session.changed.connect(_refresh_box)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ledger-preview="):
			_preview = a.substr(17)
		elif a.begins_with("--post-windows="):
			_windows_force = 3 if a.substr(15) == "3" else 1
	_refresh_ledger()
	_refresh_pending()
	_read_tally()
	_refresh_box()
	_read_till()
	_apply_view()


func _load_territory() -> void:
	var addr := GameManager.territory_address
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			addr = a.substr(7)
	territory = Registry.get_territory(addr)
	if territory.is_empty():
		territory = Registry.all()[0] if Registry.count() > 0 else {}
	qing = String(territory.get("address", "")).to_lower()
	GameManager.territory_address = qing
	GameManager.territory_name = String(territory.get("name", ""))


# --- The hall -------------------------------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.04, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = LAVENDER
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.05
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-60, 25, 0)
	key.light_energy = 0.35
	key.light_color = Color(1.0, 0.95, 0.9)
	add_child(key)
	Config.register_scene(e, key)
	for at in [Vector3(0, HEIGHT - 0.4, -6.5), Vector3(0, HEIGHT - 0.4, 0.5), Vector3(-5.5, HEIGHT - 0.6, 2.5), Vector3(5.5, HEIGHT - 0.6, -2.0)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 11.0
		l.light_energy = 1.3
		l.light_color = Color(1.0, 0.93, 0.85)
		add_child(l)


func _hall() -> void:
	var floor_mat := GamesPlace.mat(Color(0.16, 0.13, 0.22), 0.5, 0.1)
	GamesPlace.box(self, Vector3(HALF_W * 2.0, 0.2, FRONT_Z - BACK_Z), Vector3(0, -0.1, (FRONT_Z + BACK_Z) * 0.5), floor_mat, true)
	# A gold line down the floor to the window (the queue's lane).
	GamesPlace.box(self, Vector3(0.06, 0.012, 11.5), Vector3(-1.05, 0.006, -0.6), GamesPlace.glow(GOLD, 1.2))
	GamesPlace.box(self, Vector3(0.06, 0.012, 11.5), Vector3(1.05, 0.006, -0.6), GamesPlace.glow(GOLD, 1.2))
	var wall := GamesPlace.mat(LAVENDER.darkened(0.18), 0.8)
	var wains := GamesPlace.mat(BOOTH.darkened(0.25), 0.6, 0.15)
	var mid_z := (FRONT_Z + BACK_Z) * 0.5
	var depth := FRONT_Z - BACK_Z
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(0.2, HEIGHT, depth), Vector3(sx * (HALF_W + 0.1), HEIGHT * 0.5, mid_z), wall, true)
		GamesPlace.box(self, Vector3(0.06, 1.1, depth), Vector3(sx * (HALF_W - 0.03), 0.55, mid_z), wains)
		GamesPlace.box(self, Vector3(0.08, 0.08, depth), Vector3(sx * (HALF_W - 0.05), 1.12, mid_z), GamesPlace.glow(GOLD, 1.0))
	GamesPlace.box(self, Vector3(HALF_W * 2.0, HEIGHT, 0.2), Vector3(0, HEIGHT * 0.5, BACK_Z - 0.1), wall, true)
	# The front wall, with the doorway.
	var side_w := HALF_W - 1.1
	for sx in [-1.0, 1.0]:
		GamesPlace.box(self, Vector3(side_w, HEIGHT, 0.2), Vector3(sx * (1.1 + side_w * 0.5), HEIGHT * 0.5, FRONT_Z + 0.1), wall, true)
	GamesPlace.box(self, Vector3(2.2, HEIGHT - 3.0, 0.2), Vector3(0, 3.0 + (HEIGHT - 3.0) * 0.5, FRONT_Z + 0.1), wall, true)
	GamesPlace.box(self, Vector3(HALF_W * 2.0, 0.2, depth), Vector3(0, HEIGHT + 0.1, mid_z), GamesPlace.mat(Color(0.2, 0.17, 0.28), 0.9))
	# The side door the served customers leave by.
	GamesPlace.box(self, Vector3(0.05, 2.4, 1.4), Vector3(HALF_W - 0.03, 1.2, SERVED_OUT.z), GamesPlace.glow(BOOTH, 1.6))


func _counter() -> void:
	# Her booth: the counter with its gold rail, the window frame, the sign.
	var wood := GamesPlace.mat(Color(0.3, 0.22, 0.4), 0.55, 0.1)
	GamesPlace.box(self, Vector3(9.0, 1.1, 0.8), Vector3(0, 0.55, COUNTER_Z - 0.4), wood, true)
	GamesPlace.box(self, Vector3(9.1, 0.06, 0.95), Vector3(0, 1.13, COUNTER_Z - 0.4), GamesPlace.mat(Color(0.12, 0.1, 0.16), 0.3, 0.4))
	GamesPlace.box(self, Vector3(9.0, 0.07, 0.07), Vector3(0, 1.24, COUNTER_Z + 0.02), GamesPlace.glow(GOLD, 2.0))
	for x in [-4.4, -1.5, 1.5, 4.4]:
		GamesPlace.box(self, Vector3(0.12, 2.6, 0.12), Vector3(x, 2.5, COUNTER_Z - 0.4), GamesPlace.mat(BOOTH.darkened(0.3), 0.5, 0.3))
	GamesPlace.box(self, Vector3(9.1, 0.5, 0.3), Vector3(0, 3.95, COUNTER_Z - 0.4), GamesPlace.mat(BOOTH, 0.5, 0.2))
	GamesPlace.box(self, Vector3(16.0, HEIGHT - 4.2, 0.2), Vector3(0, 4.2 + (HEIGHT - 4.2) * 0.5, COUNTER_Z - 0.5), GamesPlace.mat(LAVENDER.darkened(0.3), 0.8))
	# Behind the counter: pigeonholes (the spool's cells; hers: N = 32).
	var holes := GamesPlace.mat(Color(0.22, 0.18, 0.3), 0.7)
	GamesPlace.box(self, Vector3(8.0, 2.6, 0.4), Vector3(0, 2.2, BACK_Z + 0.25), holes)
	for i in 32:
		var cx := -3.5 + (i % 8) * 1.0
		var cy := 1.2 + (i / 8) * 0.62
		GamesPlace.box(self, Vector3(0.86, 0.5, 0.06), Vector3(cx, cy, BACK_Z + 0.47), GamesPlace.mat(Color(0.08, 0.06, 0.11), 0.9))
	var sign := _label("POST OFFICE / CTC", 120, Vector3(0, 3.95, COUNTER_Z - 0.22), LAVENDER.lerp(Color.WHITE, 0.45), true)
	sign.pixel_size = 0.0075
	var turtle := _label("QFN Turtle Counter: CTC Spool 0x0E7E..0E83 + SCOREBOARD JOE", 30, Vector3(0, 0.75, COUNTER_Z + 0.03), GOLD)
	turtle.pixel_size = 0.004
	# Her sign at the end of the queue.
	var end_z := FRONT_SLOT.z + (NNQ - 0.3) * SLOT_M
	GamesPlace.box(self, Vector3(1.5, 0.5, 0.04), Vector3(-1.45, 2.05, end_z - 0.02), GamesPlace.mat(Color(0.1, 0.07, 0.14), 0.6))
	var end := _label("THE END OF SPOOL IS BACK THERE\n(NNQ=7, N=32)", 40, Vector3(-1.45, 2.05, end_z + 0.01), Color("#fff1c9"), true)
	end.pixel_size = 0.0026
	end.outline_size = 4
	GamesPlace.box(self, Vector3(0.05, 1.8, 0.05), Vector3(-1.45, 0.9, end_z - 0.04), GamesPlace.mat(GOLD, 0.3, 0.8))
	_stamp = _label("", 40, Vector3(0, 2.0, COUNTER_Z + 0.1), Color("#ff6b81"), true)
	_stamp.pixel_size = 0.005
	_stamp.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _build_joe() -> void:
	joe = HumanAvatar.new()
	joe.name = "Joe"
	joe.civilian = true
	add_child(joe)
	joe.set_specimen(PlayerSpecimen.for_npc(0x10e))
	joe.position = Vector3(0.0, 0.0, COUNTER_Z - 1.3)
	joe.rotation.y = 0.0  # facing the hall (+Z)
	var tag := _label("JOE", 48, Vector3(0, 2.35, COUNTER_Z - 1.3), GOLD.lightened(0.3), true)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED


## One column of the windows' board: text wrapped to `w` metres, starting at `at` (its top-left: a left-aligned Label3D starts at its position).
func _board_column(parent: Node3D, at: Vector3, w: float, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 40
	l.pixel_size = 0.0034
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.width = w / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.position = at
	parent.add_child(l)
	return l


## Her M/G/3: two more windows in the counter's side bays, each a roller shutter, a lamp and a clerk; they open while a
## transaction carrying several lines is being served (PostWindows.open_now).
func _side_windows() -> void:
	var slat := GamesPlace.mat(Color(0.36, 0.33, 0.44), 0.45, 0.55)
	for side in [-1.0, 1.0]:
		var x: float = side * SIDE_X
		var sh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.78, 2.5, 0.05)
		sh.mesh = bm
		sh.material_override = slat
		sh.position = Vector3(x, SHUTTER_TOP - SHUTTER_H * 0.5, COUNTER_Z - 0.12)
		add_child(sh)
		for k in 9:  # the slats' seams
			GamesPlace.box(sh, Vector3(2.78, 0.018, 0.012), Vector3(0.0, -1.1 + k * 0.275, 0.032), GamesPlace.mat(Color(0.2, 0.18, 0.26), 0.6, 0.4))
		_shutters.append(sh)
		GamesPlace.box(self, Vector3(2.84, 0.16, 0.16), Vector3(x, SHUTTER_TOP + 0.06, COUNTER_Z - 0.12), GamesPlace.mat(BOOTH.darkened(0.35), 0.5, 0.4))  # the drum
		var lamp := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.5, 0.09, 0.04)
		lamp.mesh = lm
		lamp.position = Vector3(x, 3.6, COUNTER_Z - 0.08)
		add_child(lamp)
		_window_lamps.append(lamp)
		var n := _label("WINDOW %d" % (2 if side < 0.0 else 3), 34, Vector3(x, 3.42, COUNTER_Z - 0.05), GOLD.lightened(0.2), true)
		n.pixel_size = 0.0032
		var clerk := HumanAvatar.new()
		clerk.name = "Clerk%d" % (2 if side < 0.0 else 3)
		clerk.civilian = true
		add_child(clerk)
		clerk.set_specimen(PlayerSpecimen.for_npc(0x10e + (2 if side < 0.0 else 3)))
		clerk.position = Vector3(x, 0.0, COUNTER_Z - 1.3)
		clerk.visible = false
		_clerks.append(clerk)
	_set_windows(1, true)


## Opens/closes the side windows (the shutters roll in _process).
func _set_windows(n: int, at_once := false) -> void:
	_windows = 3 if n >= 3 else 1
	for i in _window_lamps.size():
		(_window_lamps[i] as MeshInstance3D).material_override = GamesPlace.glow(Color("#7dffb0"), 2.2) if _windows == 3 \
			else GamesPlace.mat(Color(0.25, 0.1, 0.12), 0.6)
	if at_once:
		_open_f = 1.0 if _windows == 3 else 0.0
		_roll_shutters(0.0)


func _roll_shutters(delta: float) -> void:
	_open_f = move_toward(_open_f, 1.0 if _windows == 3 else 0.0, delta * 0.7)
	var h := lerpf(SHUTTER_H, SHUTTER_ROLLED, _open_f)
	for i in _shutters.size():
		var sh: Node3D = _shutters[i]
		sh.scale.y = h / SHUTTER_H
		sh.position.y = SHUTTER_TOP - h * 0.5
		(_clerks[i] as Node3D).visible = _open_f > 0.45  # a clerk stands there once the shutter is up past their head


func _queue_rails() -> void:
	var post := GamesPlace.mat(GOLD, 0.3, 0.8)
	var rope := GamesPlace.glow(LAVENDER, 1.4)
	for sx in [-1.0, 1.0]:
		for i in NNQ:
			var z := FRONT_SLOT.z + i * SLOT_M
			GamesPlace.box(self, Vector3(0.07, 0.95, 0.07), Vector3(sx * 0.78, 0.48, z), post)
		GamesPlace.box(self, Vector3(0.03, 0.03, (NNQ - 1) * SLOT_M), Vector3(sx * 0.78, 0.86, FRONT_SLOT.z + (NNQ - 1) * SLOT_M * 0.5), rope)
	# A plaque on each right-hand post: the letter standing there (№, speaker, block).
	for i in NNQ:
		var z := FRONT_SLOT.z + i * SLOT_M
		GamesPlace.box(self, Vector3(0.36, 0.22, 0.03), Vector3(0.78, 1.08, z + 0.05), GamesPlace.mat(Color(0.08, 0.06, 0.12), 0.5))
		var pl := _label("№%d" % (i + 1), 26, Vector3(0.78, 1.08, z + 0.075), Color(1, 0.95, 0.85, 0.95))
		pl.pixel_size = 0.0019
		pl.outline_size = 3
		_plaques.append(pl)

func _boards() -> void:
	# The spool (left wall): the queue's letters, front first.
	_spool_board = _wall_board(Vector3(-HALF_W + 0.04, 2.6, -3.8), PI * 0.5)
	# The book (left wall, by Scheuchzer): your own writes.
	_book_board = _wall_board(Vector3(-HALF_W + 0.04, 2.6, 4.1), PI * 0.5)
	# Her windows' board, hung over the counter's front: hers beside ours.
	var hang := Node3D.new()
	hang.name = "WindowsBoard"
	hang.position = Vector3(0.0, 4.7, COUNTER_Z + 1.9)
	add_child(hang)
	GamesPlace.box(hang, Vector3(7.4, 1.32, 0.06), Vector3.ZERO, GamesPlace.mat(Color(0.07, 0.05, 0.1), 0.55, 0.2))
	GamesPlace.box(hang, Vector3(7.5, 0.035, 0.08), Vector3(0, 0.68, 0.0), GamesPlace.glow(GOLD, 1.6))
	GamesPlace.box(hang, Vector3(7.5, 0.035, 0.08), Vector3(0, -0.68, 0.0), GamesPlace.glow(GOLD, 1.6))
	for x in [-3.2, 3.2]:
		GamesPlace.box(hang, Vector3(0.025, HEIGHT - 4.7, 0.025), Vector3(x, (HEIGHT - 4.7) * 0.5 + 0.66, 0.0), GamesPlace.mat(GOLD, 0.3, 0.8))
	_windows_hers = _board_column(hang, Vector3(-3.55, 0.56, 0.04), 2.7, GOLD.lightened(0.3))
	_windows_board = _board_column(hang, Vector3(-0.55, 0.56, 0.04), 4.15, Color(1, 0.95, 0.85, 0.96))
	GamesPlace.box(hang, Vector3(0.02, 1.1, 0.02), Vector3(-0.72, 0.0, 0.04), GamesPlace.glow(GOLD, 1.2))
	# The tally wall (right): foils.
	_tally_root = Node3D.new()
	_tally_root.name = "Tally"
	_tally_root.position = Vector3(TALLY_X, 0.0, 0.7)
	_tally_root.rotation.y = -PI * 0.5
	add_child(_tally_root)
	GamesPlace.box(_tally_root, Vector3(9.4, 3.2, 0.04), Vector3(0.0, 2.45, -0.03), GamesPlace.mat(Color(0.24, 0.18, 0.12), 0.85))
	_tally_head = Label3D.new()
	_tally_head.font = DeepFieldTheme.mono_font()
	_tally_head.font_size = 30
	_tally_head.pixel_size = 0.0045
	_tally_head.modulate = GOLD.lightened(0.25)
	_tally_head.outline_size = 8
	_tally_head.outline_modulate = Color(0, 0, 0, 0.85)
	_tally_head.position = Vector3(0.0, 4.25, 0.02)
	_tally_head.width = 2000.0
	_tally_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tally_root.add_child(_tally_head)
	_draw_tally()


func _wall_board(at: Vector3, yaw: float) -> Label3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	GamesPlace.box(root, Vector3(5.0, 2.6, 0.04), Vector3(0, 0, -0.02), GamesPlace.mat(Color(0.07, 0.05, 0.1), 0.6))
	GamesPlace.box(root, Vector3(5.1, 0.05, 0.05), Vector3(0, 1.32, 0), GamesPlace.glow(GOLD, 1.2))
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 26
	l.pixel_size = 0.0040
	l.modulate = Color(1, 1, 1, 0.92)
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.width = 1180.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector3(-2.38, 1.2, 0.01)
	root.add_child(l)
	return l


func _label(text: String, size: int, at: Vector3, col: Color, display := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.display_font() if display else DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = col
	l.outline_size = 10
	l.outline_modulate = Color(0.04, 0.02, 0.08, 0.9)
	l.position = at
	add_child(l)
	return l


# --- The queue: this room's last NNQ lines --------------------------------------------------------

func on_lines(lines: Array, _fresh: Array) -> void:
	var chain_lines := lines.filter(func(l): return ChatLines.is_chain_shaped(l))
	var want: Array = chain_lines.slice(maxi(0, chain_lines.size() - NNQ))  # oldest first = the front
	var keys := want.map(func(l): return ChatLines.key(l))
	# Served: the customers whose letter left the spool walk to the window, then out.
	var served := false
	var settling := Time.get_ticks_msec() - _t0 < SETTLE_MS
	_lines_now = chain_lines
	var open := PostWindows.open_now(chain_lines)
	_set_windows(_windows_force if _windows_force > 0 else int(open["windows"]), _first)
	var leaving_now: Array = []
	if settling:
		_first = true  # placed, not walked in
		for c in _queue.duplicate():
			if not keys.has(c["key"]):
				(c["avatar"] as Node).queue_free()
				_queue.erase(c)
	for c in _queue:
		if not keys.has(c["key"]) and not c["leaving"]:
			c["leaving"] = true
			c["phase"] = 0
			c["target"] = WINDOW
			leaving_now.append(c)
			served = true
			if not _first:
				_stamp.text = "STAMPED · block %s" % TokenFormat.group(str(int(c["line"].get("block", -1))))
				_stamp_t = 3.0
	var at := PostWindows.assign(leaving_now.size(), _windows)
	for i in leaving_now.size():
		leaving_now[i]["target"] = window_at(int(at[i]))
	var kept: Array = _queue.filter(func(c): return not c["leaving"])
	var leaving: Array = _queue.filter(func(c): return c["leaving"])
	var by_key := {}
	for c in kept:
		by_key[c["key"]] = c
	var next: Array = []
	for i in want.size():
		var l: Dictionary = want[i]
		var k: String = keys[i]
		var c: Dictionary = by_key.get(k, {})
		if c.is_empty():
			c = _customer(l, k)
			c["avatar"].position = _slot(i) if _first else Vector3(0.0, 0.0, FRONT_Z - 1.4)
		c["line"] = l
		c["target"] = _slot(i)
		_dress(c)
		_tag(c, i)
		next.append(c)
	_queue = next + leaving
	for i in range(want.size(), _plaques.size()):
		(_plaques[i] as Label3D).text = "№%d" % (i + 1)
	_first = false
	_draw_spool(want)
	_draw_windows()
	if served:
		joe.hold_clip = "Interact"


## Where a served letter stands: 0 = JOE's window, 1 = window 2 (left), 2 = window 3 (right).
static func window_at(w: int) -> Vector3:
	match w:
		1: return Vector3(-SIDE_X, 0.0, WINDOW.z)
		2: return Vector3(SIDE_X, 0.0, WINDOW.z)
	return WINDOW


func _slot(i: int) -> Vector3:
	return FRONT_SLOT + Vector3(0.0, 0.0, i * SLOT_M)


func _customer(l: Dictionary, k: String) -> Dictionary:
	var a := HumanAvatar.new()
	a.civilian = true
	add_child(a)
	a.rotation.y = PI  # facing the window (−Z)
	_give_letter(a)
	return {"key": k, "line": l, "avatar": a, "target": Vector3.ZERO, "leaving": false, "phase": 0, "wallet": "?"}


## Her yellow-tabbed letter, in the right hand (HumanAvatar's hold point), or held in front where there is no rig.
func _give_letter(a: HumanAvatar) -> void:
	var env := Node3D.new()
	env.name = "Letter"
	var hand: Node3D = a.get("_glove_right")
	if hand:
		hand.add_child(env)
		env.position = Vector3(0.0, -0.06, 0.08)
		env.rotation = Vector3(0.0, PI * 0.5, 0.0)
		env.scale = Vector3.ONE * 1.6
	else:
		a.add_child(env)
		env.position = Vector3(0.35, 0.9, 0.1)
	GamesPlace.box(env, Vector3(0.3, 0.2, 0.014), Vector3.ZERO, GamesPlace.mat(ENVELOPE, 0.8))
	GamesPlace.box(env, Vector3(0.09, 0.06, 0.02), Vector3(0.09, 0.1, 0.0), GamesPlace.glow(TAB, 1.4))  # her yellow tab


## The speaker wears their own specimen once their wallet is read (RoomFeed resolves tx.from); until then a stand-in
## seeded from the line's tx (an NPC's specimen, as for anyone not yet read).
func _dress(c: Dictionary) -> void:
	var w := String(c["line"].get("wallet", "")).to_lower()
	if w == c["wallet"]:
		return
	c["wallet"] = w
	var a: HumanAvatar = c["avatar"]
	if w != "":
		a.wear_identity(w)
	else:
		a.set_specimen(PlayerSpecimen.for_npc(String(c["key"]).hash() & 0xffff))


func _tag(c: Dictionary, i: int) -> void:
	var l: Dictionary = c["line"]
	if i < _plaques.size():
		(_plaques[i] as Label3D).text = "№%d %s\nblock %s\n%s" % [i + 1, ChatLines.speaker(l).left(10), TokenFormat.group(str(int(l.get("block", -1)))),
			PostWindows.tag_of(l, _letters_by_tx, true)]


func _draw_spool(want: Array) -> void:
	var f: RoomFeed = chat_ctl.feed if chat_ctl else null
	var t := "THE SPOOL · this room's last %d letters (hers: NNQ = 7), front first\n\n" % NNQ
	if want.is_empty():
		if f == null or not f.is_loaded():
			t += "Reading this room's lines from its own logs…"
		elif not f.history_ok:
			t += "This room's lines could not be read: —"
		else:
			t += "No letters yet. Post the first (%s, or Use at the counter)." % ControlsHelp.key_of("chat")
	for i in want.size():
		var l: Dictionary = want[i]
		t += "№%d  %s: %s\n     block %s · %s · %s\n" % [i + 1, ChatLines.speaker(l).left(16), ChatLines.clean_text(String(l.get("text", "")), 46),
			TokenFormat.group(str(int(l.get("block", -1)))), _short(String(l.get("tx", ""))),
			PostWindows.tag_of(l, _letters_by_tx, not _letters_by_tx.has(String(l.get("tx", "")).to_lower()))]
	if not want.is_empty():
		t += "\nwait —: signed on another computer (only your own letters' signing moments are kept on this one)"
	_spool_board.text = t


## Your letters not yet mined (ChatFeed.outbox for this room): they wait back there, past the end of the spool.
func _refresh_pending() -> void:
	var cf := get_node_or_null("/root/ChatFeed")
	var entries: Array = []
	if cf and cf.get("outbox"):
		for e in cf.outbox.queued() + cf.outbox.in_flight():
			if String(e.get("qing", "")).to_lower() == qing:
				entries.append(e)
	entries = entries.slice(0, PENDING_MAX)
	for p in _pending:
		(p["avatar"] as Node).queue_free()
	_pending.clear()
	var me := String(Session.wallet).to_lower()
	for i in entries.size():
		var e: Dictionary = entries[i]
		var c := _customer({}, "pending:%d" % int(e.get("id", i)))
		var a: HumanAvatar = c["avatar"]
		if me != "":
			a.wear_identity(me)
		else:
			a.set_specimen(PlayerSpecimen.for_npc(0x5e1f))
		a.position = _slot(NNQ + i) + Vector3(0.0, 0.0, 0.5)
		var tag := Label3D.new()
		tag.font = DeepFieldTheme.mono_font()
		tag.font_size = 30
		tag.pixel_size = 0.0036
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color(TAB, 1.0)
		tag.outline_size = 8
		tag.outline_modulate = Color(0, 0, 0, 0.85)
		tag.position = Vector3(0, 2.05, 0)
		tag.text = "yours · %s\nnot yet mined" % String(e.get("state", "queued"))
		a.add_child(tag)
		c["tag"] = tag
		c["state"] = String(e.get("state", "queued"))
		_pending.append(c)
	_tick_pending()


## Your letters in hand: once the wallet has handed back the hash, the tag counts the wait so far (this computer's clock).
func _tick_pending() -> void:
	var ledger := get_node_or_null("/root/Ledger")
	var cf := get_node_or_null("/root/ChatFeed")
	var cur: Dictionary = ledger.current if ledger else {}
	var in_hand := cf != null and String(cf.get("_label")) != "" and String(cur.get("label", "")) == String(cf.get("_label")) \
		and not bool(cur.get("closed", false)) and int(cur.get("signed_ms", -1)) > 0
	for c in _pending:
		var tag: Label3D = c.get("tag")
		if tag == null:
			continue
		if in_hand and String(c.get("state", "")) == "signing":
			var ms := int(Time.get_unix_time_from_system() * 1000.0) - int(cur["signed_ms"])
			tag.text = "yours · signed %s ago\n(this computer's clock) · its block next" % PostWindows.seconds(maxi(ms, 0))
		else:
			tag.text = "yours · %s\nnot yet mined" % String(c.get("state", "queued"))


## The board over the counter (PostWindows.board_text) and the open windows' line; the plaques re-read your waits.
func _draw_windows(records = null) -> void:
	if _windows_board == null:
		return
	if records == null:
		var ledger := get_node_or_null("/root/Ledger")
		records = ledger.records if ledger else []
	_windows_hers.text = PostWindows.board_hers()
	var t := PostWindows.board_ours(PostWindows.means(records, qing), String(Session.wallet))
	var open := PostWindows.open_now(_lines_now)
	if _windows_force > 0:
		t += "\nPREVIEW: %s (--post-windows); nothing measured" % ("three windows forced open" if _windows_force == 3 else "JOE alone")
	elif int(open["lines"]) > 1:
		t += "\nOPEN NOW: three windows · its newest tx carries %d lines (block %s · %s)" % [int(open["lines"]),
			TokenFormat.group(str(int(open["block"]))), _short(String(open["tx"]))]
	_windows_board.text = t
	for i in mini(_queue.size(), _plaques.size()):
		var c: Dictionary = _queue[i]
		if not c["leaving"]:
			_tag(c, i)


func _process(delta: float) -> void:
	super._process(delta)
	_walk_queue(delta)
	_roll_shutters(delta)
	_pending_t -= delta
	if _pending_t <= 0.0 and not _pending.is_empty():
		_pending_t = 0.5
		_tick_pending()
	if _stamp_t > 0.0:
		_stamp_t -= delta
		_stamp.modulate.a = clampf(_stamp_t, 0.0, 1.0)
		if _stamp_t <= 0.0:
			_stamp.text = ""
			joe.hold_clip = ""
	_offer_spot()


func _walk_queue(delta: float) -> void:
	for c in _queue.duplicate():
		var a: HumanAvatar = c["avatar"]
		if not is_instance_valid(a):
			continue
		var to: Vector3 = c["target"] - a.position
		to.y = 0.0
		if to.length() > 0.06:
			var v := to.normalized() * minf(WALK, to.length() * 2.5)
			a.position += v * delta
			a.rotation.y = lerp_angle(a.rotation.y, atan2(v.x, v.z), clampf(delta * 8.0, 0.0, 1.0))
			a.update_movement(v, true, false)
			continue
		a.update_movement(Vector3.ZERO, true, false)
		if not c["leaving"]:
			a.rotation.y = lerp_angle(a.rotation.y, PI, clampf(delta * 5.0, 0.0, 1.0))
			continue
		# Served: at the window a moment, then out by the side door.
		c["phase"] = int(c["phase"]) + 1
		if int(c["phase"]) == 1:
			c["target"] = SERVED_OUT
		elif a.position.distance_to(SERVED_OUT) < 0.2:
			a.queue_free()
			_queue.erase(c)


# --- Scheuchzer and the book (Ledger) -------------------------------------------------------------

func _refresh_ledger() -> void:
	var rec := {}
	var records: Array = []
	var ledger := get_node_or_null("/root/Ledger")
	if ledger:
		rec = ledger.last()
		records = ledger.records
	if _preview != "":
		rec = preview_record(_preview)
		var tn := String(Registry.get_territory(String(GameManager.territory_address)).get("name", ""))
		if tn != "":
			rec["label"] = "Su at %s" % tn  # the turn strip reads a move's label (TurnStrip); still marked PREVIEW
		if ledger and ledger.lamps:
			ledger.lamps.show_record(rec)  # the overlay too, titled PREVIEW
	statue.show_record(rec)
	_book_board.text = book_text(records, String(Session.wallet))
	_letters_by_tx = PostWindows.by_tx(PostWindows.letters(records, qing))
	_draw_windows(records)


## A PREVIEW record for screenshots (--ledger-preview=0..4|<threat>): nothing sent, and it says so.
static func preview_record(what: String) -> Dictionary:
	var rec := {"label": "PREVIEW", "stages": [], "hash": "", "block": -1, "ok": false, "reread": false, "threat": "", "preview": true}
	if Scheuchzer.THREATS.has(what):
		rec["threat"] = what
		return rec
	var n := clampi(what.to_int(), 0, 4)
	if n >= 1:
		rec["stages"] = ["simulate", "sign"]
	if n >= 2:
		rec["hash"] = "0x" + "0".repeat(64)
	if n >= 3:
		rec["ok"] = true
	if n >= 4:
		rec["reread"] = true
	return rec


## Pure: the book board's text: your writes on this machine, newest first, each with his lamps (●○), its block and tx,
## or the threat it met. Nothing read = says so; no wallet = says so.
static func book_text(records: Array, wallet: String) -> String:
	var t := "YOUR BOOK · kept by Cardinal Scheuchzer: every write this machine made for your wallet\n\n"
	if wallet == "":
		return t + "No wallet connected: the book is your wallet's."
	if records.is_empty():
		return t + "No writes yet. Each one you make (a play, a post, a Su) lights his four lamps here."
	var shown := records.slice(maxi(0, records.size() - 9))
	shown.reverse()
	for r in shown:
		var lit := Scheuchzer.lamps_of(r)
		var lamps := "●".repeat(lit) + "○".repeat(4 - lit)
		var where := ""
		if String(r.get("threat", "")) != "":
			where = Scheuchzer.THREATS[String(r["threat"])]["name"]
		elif int(r.get("block", -1)) > 0:
			where = "block %s · %s" % [TokenFormat.group(str(int(r["block"]))), _short(String(r.get("hash", "")))]
		else:
			where = "in hand…"
		t += "%s  %s\n     %s\n" % [lamps, String(r.get("label", "a write")).left(40), where]
	return t


static func _short(h: String) -> String:
	return "%s…%s" % [h.left(8), h.right(4)] if h.length() > 14 else (h if h != "" else "—")


# --- The tally wall -------------------------------------------------------------------------------

func _read_tally() -> void:
	if qing == "":
		_tally_state = "failed"
		_draw_tally()
		return
	var r: Dictionary = await TallyBook.read(qing)
	if not is_inside_tree():
		return
	_tally_state = "ok" if r["ok"] else "failed"
	_tally_rows = r.get("rows", [])
	_tally_head.set_meta("span", [int(r.get("from_block", -1)), int(r.get("to_block", -1))])
	_draw_tally()


func _draw_tally() -> void:
	for ch in _tally_root.get_children():
		if ch.has_meta("stick"):
			ch.queue_free()
	var span: Array = _tally_head.get_meta("span", [-1, -1])
	match _tally_state:
		"reading":
			_tally_head.text = "THE TALLY · every AFFECTION payment into this QING, from its Transfer logs: reading…"
			return
		"failed":
			_tally_head.text = "THE TALLY · every AFFECTION payment into this QING, from its Transfer logs: —"
			return
	var me := String(Session.wallet).to_lower()
	_tally_head.text = ("THE TALLY · %d AFFECTION payment%s into this QING, blocks %s–%s (its Transfer logs). The QING keeps the " +
		"foil (red); the payer holds the stock (black): yours show both halves, joined.") % [_tally_rows.size(), "" if _tally_rows.size() == 1 else "s",
		TokenFormat.group(str(span[0])), TokenFormat.group(str(span[1]))]
	if _tally_rows.is_empty():
		_tally_head.text += "\nNo payments in these blocks."
	var g := tally_grid(_tally_rows.size())
	var cols: int = g["cols"]
	var sc: float = g["scale"]
	var rows := ceili(float(_tally_rows.size()) / float(cols))
	var top := 2.45 + float(rows - 1) * float(g["row"]) * 0.5 + 0.1  # centred on the board
	for i in _tally_rows.size():
		var row: Dictionary = _tally_rows[i]
		var cw := 9.0 / float(cols)
		var cx := -4.5 + cw * (float(i % cols) + 0.5)
		var cy := top - float(i / cols) * float(g["row"])
		var n := TallyStick.notches(String(row["amount_wei"]))
		var holder := Node3D.new()
		holder.set_meta("stick", true)
		holder.position = Vector3(cx, cy, 0.03)
		holder.scale = Vector3.ONE * sc
		_tally_root.add_child(holder)
		var foil := MeshInstance3D.new()
		foil.mesh = TallyMesh.stick(n, false)
		foil.material_override = TallyMesh.material()
		holder.add_child(foil)
		if String(row["from"]) == me and me != "":
			var stock := MeshInstance3D.new()
			stock.mesh = TallyMesh.stick(n, true)
			stock.material_override = TallyMesh.material()
			stock.position = Vector3(0.0, -0.045, 0.0)
			holder.add_child(stock)
		var lab := Label3D.new()
		lab.font = DeepFieldTheme.mono_font()
		lab.font_size = 22
		lab.pixel_size = minf(0.0052, 9.0 / float(cols) / 600.0) / sc  # the same size on the wall whatever the stick's scale
		lab.text = TallyStick.label(String(row["amount_wei"]), int(row["block"]), String(row["tx"])) + ("  · yours" if String(row["from"]) == me and me != "" else "")
		lab.modulate = Color(1, 0.95, 0.85, 0.9)
		lab.outline_size = 6
		lab.outline_modulate = Color(0, 0, 0, 0.85)
		lab.position = Vector3(0.0, -0.1, 0.0)
		holder.add_child(lab)


## Pure: how the wall lays out `n` sticks: few sticks stand large (a lone payment is still worth reading), many in four
## columns. {cols, scale, row} (row = metres between rows).
static func tally_grid(n: int) -> Dictionary:
	if n <= 2:
		return {"cols": 1, "scale": 3.2, "row": 1.1}
	if n <= 6:
		return {"cols": 2, "scale": 2.4, "row": 0.95}
	if n <= 12:
		return {"cols": 3, "scale": 1.9, "row": 0.62}
	return {"cols": 4, "scale": 1.5, "row": 0.42}


# --- Use: the counter, Scheuchzer ---------------------------------------------------------------

func _offer_spot() -> void:
	if player == null or _near_exit or chat_ctl == null or chat_ctl.is_open() or DoorSequence.active_in(self):
		_spot = "" if _near_exit else _spot
		return
	var p := player.global_position
	var s := ""
	if absf(p.x) < 4.4 and p.z < COUNTER_Z + 1.6 and p.z > COUNTER_Z - 0.2:
		s = "counter"
	elif Vector2(p.x - STATUE_AT.x, p.z - STATUE_AT.z).length() < 2.6:
		s = "statue"
	elif p.z > FRONT_Z - 2.4 and absf(p.x) > 2.0:
		s = "boxes"
	if s == _spot:
		return
	_spot = s
	var key := ControlsHelp.key_of("interact")
	match s:
		"counter": PromptFade.set_text(prompt_label, "%s  post a letter: say a line in this room (a write: Scheuchzer lights his lamps)" % key)
		"statue": PromptFade.set_text(prompt_label, "%s  ask Cardinal Scheuchzer about your last write" % key)
		"boxes": PromptFade.set_text(prompt_label, "%s  open your box: %s" % [key, PostBoxes.status_line(_box)])
		_: PromptFade.set_text(prompt_label, "")


func _unhandled_input(event: InputEvent) -> void:
	if _box_open():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_box()
		return
	if event.is_action_pressed("interact") and _spot != "" and not _near_exit and not panel_open() \
			and chat_ctl != null and not chat_ctl.is_open() and not DoorSequence.active_in(self):
		get_viewport().set_input_as_handled()
		match _spot:
			"counter":
				chat_ctl.open()
			"statue":
				var ledger := get_node_or_null("/root/Ledger")
				var rec: Dictionary = ledger.last() if ledger else {}
				if ledger and ledger.lamps:
					ledger.lamps.show_record(rec if not rec.is_empty() else {"label": "no write yet", "done": true})
				info_label.text = Scheuchzer.line_of(rec)
			"boxes":
				open_box()
		return
	super._unhandled_input(event)


# --- WP 20.10: her 704 boxes and the till ---------------------------------------------------------

## Your box from what the game already holds (the away card, the unread notes); nothing is read for it.
func _refresh_box() -> void:
	if not is_inside_tree():
		return
	var al := get_node_or_null("/root/Alerts")
	var inv := get_node_or_null("/root/Invites")
	_box = PostBoxes.open(Session.wallet, String(al.away_state) if al else "hidden", al.away_card if al else {},
		inv.notes if inv else [])
	if post_wall:
		post_wall.show_model(_box)
	if _spot == "boxes":
		_spot = ""  # the prompt's line follows the box
	if is_instance_valid(_box_panel) and _box_open():
		_box_panel.show_model(_box)


func open_box() -> void:
	PromptFade.set_text(prompt_label, "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var p := PostBoxPanel.open_on(_panels, _box)
	_box_panel = p
	p.letter_picked.connect(func(go: Dictionary):
		_close_box()
		var al := get_node_or_null("/root/Alerts")
		if al and String(go.get("to", "")) != "":
			al.go(go))
	var layer := _panels.get_node("PostBoxLayer")
	layer.tree_exited.connect(func():
		if is_inside_tree() and player:
			player.process_mode = Node.PROCESS_MODE_INHERIT
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED))


func _box_open() -> bool:
	return _panels != null and _panels.get_node_or_null("PostBoxLayer") != null


func _close_box() -> void:
	var layer := _panels.get_node_or_null("PostBoxLayer") if _panels else null
	if layer:
		layer.queue_free()


## PlaceBase's search line waits while your box is open.
func _any_open() -> bool:
	return _box_open()


func _read_till() -> void:
	if qing == "":
		_till = {"ok": false, "error": "no QING"}
		post_wall.set_till(Till.board_text(_till, String(territory.get("name", "")), {}, PostWall.TILL_ROWS, true))
		return
	var r: Dictionary = await TillRead.read(qing, String(territory.get("asset", "")), Session.wallet)
	if not is_inside_tree():
		return
	_till = r
	_draw_till()
	var pairs: Array = []
	for row in r.get("rows", []):
		pairs.append([String(row["soul"]), String(row["aura"])])
	if pairs.is_empty():
		return
	await SoulBook.resolve(pairs.slice(0, Till.ROWS_SHOWN))
	if is_inside_tree():
		_draw_till()


func _draw_till() -> void:
	_till_whos = {}
	for row in _till.get("rows", []):
		var e := SoulBook.cached(String(row["soul"]))
		if String(e.get("state", "")) == "known":
			_till_whos[String(row["soul"])] = "→ %s%s" % [AccessGates.short(String(e["wallet"])),
				" ✓" if e["aura_ok"] == true else (" ✗ Aura" if e["aura_ok"] == false else "")]
	post_wall.set_till(Till.board_text(_till, String(territory.get("name", "")), _till_whos, PostWall.TILL_ROWS, true))


# --- Views for tools/screenshot.gd ---------------------------------------------------------------

const VIEWS := {
	"queue": [Vector3(2.6, 2.4, 5.6), Vector3(-0.4, 1.2, -6.5)],
	"counter": [Vector3(1.8, 1.9, -1.8), Vector3(0.0, 1.6, -8.4)],
	"scheuchzer": [Vector3(-2.6, 2.3, 4.6), Vector3(-6.0, 2.1, 1.4)],
	"tally": [Vector3(1.0, 2.6, -1.2), Vector3(7.9, 2.6, -1.2)],
	"book": [Vector3(-3.0, 2.5, 3.6), Vector3(-7.9, 2.5, 4.0)],
	"spool": [Vector3(-3.2, 2.5, -3.8), Vector3(-7.9, 2.5, -3.8)],
	"windows": [Vector3(0.0, 2.3, 1.8), Vector3(0.0, 2.9, -7.2)],
	"boxes": [Vector3(0.0, 2.35, 1.8), Vector3(0.0, 2.2, 7.0)],
	"till": [Vector3(-4.5, 2.9, 3.0), Vector3(-4.5, 3.25, 7.0)],
	"post_box": [Vector3(4.5, 2.9, 3.0), Vector3(4.5, 3.0, 7.0)],
}


func _apply_view() -> void:
	var view := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
	if view == "mybox" and int(_box.get("box", -1)) >= 0:
		var at := post_wall.to_global(PostWall.box_pos(int(_box["box"])))
		var c := Camera3D.new()
		c.fov = 50.0
		add_child(c)
		c.look_at_from_position(at + Vector3(0.0, 0.25, -1.7), at + Vector3(0.0, 0.1, 0.0))
		c.current = true
		return
	if not VIEWS.has(view):
		return
	var cam := Camera3D.new()
	cam.fov = 80.0 if view == "boxes" else 64.0
	add_child(cam)
	cam.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
	cam.current = true
	if view in ["boxes", "till", "post_box"] and player:
		player.global_position = Vector3(-6.6, 0.1, -3.0)  # out of the front wall's views (the views only)
	if "--post-box" in OS.get_cmdline_user_args():
		open_box.call_deferred()


## This room's verbs (RoomVerbs, WP 13.5).
func room_verbs() -> String:
	return "ledger"


## WP 18.4: the things in here (PlaceObjects "post"): JOE's window, Scheuchzer's statue, the tally wall; WP 20.10 her
## boxes (the left bank from inside) and the till (over the right bank).
func search_anchors() -> Dictionary:
	return {"window": Vector3(0, 1.9, COUNTER_Z + 0.7), "statue": STATUE_AT + Vector3(0, 2.4, 0), "tally": Vector3(TALLY_X - 0.7, 2.2, 0.7),
		"boxes": Vector3(4.5, 1.7, FRONT_Z - 0.4), "till": Vector3(-4.5, 3.4, FRONT_Z - 0.4)}


## WP 20.10: Use's own action for "open the boxes" (PlaceObjects act:box).
func place_act(key: String) -> String:
	if key == "box":
		if int(_box.get("box", -1)) < 0:
			return "Your box is your wallet mod 704: connect a wallet first."
		open_box()
		return ""
	return super.place_act(key)


## Their lines, from what this room read: the queue and the windows from its lines, the lamps from your book, the tally
## from AFFECTION's Transfer logs.
func place_fact(key: String) -> Dictionary:
	match key:
		"queue":
			var f: RoomFeed = ChatFeed.current
			if f == null or not f.is_loaded():
				return {"text": "JOE's window: — (this room's lines not read yet).", "source": "QING room lines (LogEvent)"}
			var n := mini(_lines_now.size(), NNQ)
			if n == 0:
				return {"text": "JOE's window: nobody in the queue; no letters read.", "source": "QING room lines (LogEvent)", "block": f.head_seen}
			return {"text": "JOE's window: %d letter%s in the queue, this room's last lines, oldest at the front (her queue is %d long)." % [n,
				"" if n == 1 else "s", NNQ], "source": "QING room lines (LogEvent)", "block": int(_lines_now[_lines_now.size() - 1].get("block", -1))}
		"windows":
			var o := PostWindows.open_now(_lines_now)
			if int(o.get("block", -1)) < 0:
				return {"text": "The windows: one open (no letter read to open the others).", "source": "PostWindows (the room's lines)"}
			return {"text": "The windows: %d open. The newest letter's transaction carried %d line%s; several in one opens her side windows." % [
				int(o["windows"]), int(o["lines"]), "" if int(o["lines"]) == 1 else "s"], "source": "PostWindows (the room's lines)", "block": int(o["block"])}
		"lamps":
			var ledger := get_node_or_null("/root/Ledger")
			var rec: Dictionary = ledger.last() if ledger else {}
			if rec.is_empty():
				return {"text": "Scheuchzer's lamps wait: no write from this computer yet.", "source": "this computer (Ledger)"}
			return {"text": "Scheuchzer on your last write: %s" % Scheuchzer.line_of(rec), "source": "this computer (Ledger)"}
		"tally":
			var span: Array = _tally_head.get_meta("span", [-1, -1]) if _tally_head else [-1, -1]
			match _tally_state:
				"reading":
					return {"text": "The tally wall: reading AFFECTION's Transfer logs into this QING…", "source": "AFFECTION Transfer logs"}
				"failed":
					return {"text": "The tally wall: — (the Transfer logs didn't read).", "source": "AFFECTION Transfer logs"}
			return {"text": "The tally wall: %d AFFECTION payment%s into this QING in blocks %s–%s; the QING keeps the foil, the payer the stock." % [
				_tally_rows.size(), "" if _tally_rows.size() == 1 else "s", TokenFormat.group(str(span[0])), TokenFormat.group(str(span[1]))],
				"source": "AFFECTION Transfer logs (TallyBook)", "block": int(span[1])}
		"boxes":
			var src := "PostBoxes (the away card, the bell)"
			if int(_box.get("block", -1)) >= 0:
				return {"text": "Her 704 boxes. " + PostBoxes.status_line(_box) + ".", "source": src, "block": int(_box["block"])}
			return {"text": "Her 704 boxes. " + PostBoxes.status_line(_box) + ".", "source": src}
		"till":
			if _till.is_empty():
				return {"text": "The till: reading the QING's Withdrawal logs…", "source": "QING Withdrawal logs"}
			if not bool(_till.get("ok", false)):
				return {"text": "The till: — (%s)." % String(_till.get("error", "not read")), "source": "QING Withdrawal logs"}
			var rs: Array = _till.get("rows", [])
			var newest := (" The newest: " + Till.row_line(rs[0], _till.get("meta", {}), qing) + ".") if not rs.is_empty() else ""
			return {"text": "The till: %d withdrawal%s from this QING, by its owners.%s" % [rs.size(), "" if rs.size() == 1 else "s", newest],
				"source": "QING Withdrawal logs (Till)", "block": int(_till.get("block", -1))}
	return {}
