extends Control
## The front door: the title screen. Behind it, the moon Dysnomia carrying every
## QING at its chain coordinates (FieldGlobe: warm halos are developed QINGs), under
## a sky whose faint Mandelbrot Field marks the featured QING's c; the featured
## QING's specimen plate (Phase 11: her QFN-16 package, Qingdom) sits in the corner card, and
## who-you-are carries your package (Qingdom.player). Everything drawn is a real number.
##
## The doors, in this order: Connect wallet · Beginning levels · Explore without a wallet · Continue to
## my QING · Games (the console, WP 17.5: every game in the town) · The Field. Then a territory search, the Void (identity), opportunities,
## the guide and settings. Right: who you are (an AccessSteps path in until you can
## play as yourself; then your LAU, your QINGs and your YUE). Bottom: news and the
## status strip (chain block, QINGs, WORLD, online players when the Net server is up, this
## build's version). Top: a dismissible "Dysnomia x.y.z is out" notice when the site's download
## manifest names a newer release (UpdateCheck; read once per launch, never in dev builds).
## Under the doors, "Today's challenge" (DailyCard: the day's arcade game, its top score, time
## left, Play → DailyPlay; Board → the full board on the right, DailyBoard).
## Keyboard: the arrow keys move between the doors, Enter opens one.

## The front door's More ▾ (WP 22.5): [label, open_panel key].
const MORE := [["Your identity (the Void)", "void"], ["Opportunities: where a Su counts most", "opps"], ["Guide: the acts", "guide"],
	["Money: where it goes", "money"], ["Your look", "look"]]
const SETTINGS := preload("res://scripts/ui/settings_menu.gd")
const RIGHT_W := 680  # the right column (who you are, the sky card): the access steps wrap less
const SKY := preload("res://assets/shaders/deep_field_sky.gdshader")
const LAST_PATH := "user://travel.cfg"
const PANELS := ["summary", "void", "identity", "guide", "opps", "laus", "daily", "look"]
const INFO_EVERY_S := 60.0  ## the server's counts (where people are) are asked this often here
const DAILY_SCENE := "res://scenes/ui/daily_play.tscn"

var rows: Array = []
var featured := {}           ## the QING in the sky (a developed one when the snapshot has some)
var featured_row := {}
var _globe: FieldGlobe
var _war_towns: Array = []  ## WP 34.1: the war as the globe draws it now (restored after a replay)
var _replay: WarReplay  ## WP 36.1: the war replayed on the globe
var _replay_line: Label
var globe_spin := true  ## the backdrop turns slowly (a screenshot may stop it to face a town: --globe-face)
var _vp: SubViewport
var _cam: Camera3D
var _sky_mat: ShaderMaterial
var _emblem: SpecimenPlate  ## the featured QING's plate
var _search: LineEdit
var _status: Label
var _news: Label
var _strip := {}
var _btn := {}
var _right: VBoxContainer
var _right_scroll: ScrollContainer  ## the right column scrolls between the top and the strip: nothing on it overlaps
var _next: PanelContainer  ## NEXT: the one step the beginning levels (or the moves past them) ask for now
var _next_title: Label
var _next_plain: Label
var _path_open := false  ## the wallet check (AccessSteps) is folded until asked for
var _wallet_check: Button
var _next_go: Button  ## NEXT's button: "Begin in the Nothing…" for a new wallet, the list otherwise
var _next_raise: Button  ## WP 21.7: NEXT's "Go to <town>": the town to raise once the qingdom is open
var _next_raise_to := ""
var _next_args: Array = []  ## the last _refresh_next arguments (redrawn once FurnaceMap is read)
var _panels := {}
var _summary: VBoxContainer
var _sum_emblem: SpecimenPlate  ## your package (Qingdom.player: your LAU's, else your wallet's)
var _sum_name: Label
var _sum_face: HeadBadge  # your LAU's creature head, beside your name
var _sum_lines: Label
var _sum_qings: HFlowContainer
var _sum_state: Label
var _path: AccessSteps
var _card: IdentityCard
var _onboarding: OnboardingPanel
var _laus: LauPicker
var _laus_btn: Button
var _guide: GuidePanel
var _opps: OpportunitiesPanel
var _settings: PanelContainer
var _back: Button
var _left: VBoxContainer
var _folds: Array = []  ## kicker, lede, gap, title: folded in turn on a short window (_fit_left)
var _t := 0.0
var _head_timer := 0.0
var _lead_news := ""
var _current := "summary"
var _update: PanelContainer  ## the "new version" notice (hidden until UpdateCheck finds one)
var _update_text: Label
var _update_ver := ""
var _update_preview := false
var _daily_card: DailyCard
var _daily_board: DailyBoard
var _away: AwayCard  ## "while you were away" (Alerts), top of the right column
var _featured: PanelContainer  ## the sky's QING card: hidden while the away card shows (room for it)
var _weather_box: VBoxContainer  ## under it: this window's storms and showers across the QINGs (WeatherBoard)
var _weather_t := 0.0
var _weather_hash := ""
var _weather_start := -1
var _weather_reading := false
var _week_box: VBoxContainer  ## WP 16.3: the week so far, from the game server's S_INFO (WeatherWeek); hidden without it
const WEATHER_EVERY_S := 30.0
var _talk_box: VBoxContainer  ## WP 20.2: TALKING NOW, every QING's room lines from one log read (The Wire)
var _race_box: VBoxContainer  ## WP 21.4: THE SEASON, the towns' Motivation since the season's first block (SeasonRace)
var _rush_box: VBoxContainer  ## WP 28.1: THE LAND RUSH, who holds WORLD's land (LandRush), only while WORLD is live
var _stuck_box: VBoxContainer  ## WP 21.5: NEEDS FUEL, towns with bars at Ω 0 (FuelOffer.stuck)
const TALK_ROWS := 4
const SEASON_ROWS := 3  ## WP 21.4: the season's leaders shown on the front door
const RUSH_ROWS := 3  ## WP 28.1: the land rush's top holders and towns
const STUCK_ROWS := 3  ## WP 21.5: the towns that need fuel shown on the front door
const WEATHER_ROWS := 2


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	theme = DeepFieldTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rows = FieldIndex.build(Registry.all())
	_pick_featured()
	_build_backdrop()
	_build_left()
	_build_right()
	_build_bottom()
	_build_update()
	Session.changed.connect(_refresh_identity)
	Session.lead_changed.connect(_on_leads)
	Alerts.away_changed.connect(_refresh_away)
	Wallet.connected.connect(func(_a): _set_status(""))
	Registry.updated.connect(func(_n): _refresh_news())
	_refresh_identity()
	_refresh_news()
	_refresh_strip()
	_refresh_away()
	resized.connect(_layout)
	_layout.call_deferred()
	if not Registry.catching_up:
		Registry.catch_up()
	World.start()
	World.changed.connect(_refresh_strip)
	if Net.has_signal("status_changed"):
		Net.status_changed.connect(func(_s): _refresh_strip())
	_read_head()
	_check_update()
	_start_net_soon()
	if Net.client and Net.client.has_signal("info_received"):
		Net.client.info_received.connect(func(_i): _refresh_identity(); _show_week())  # Explore: where people are now; the week's weather
	# Arrival: fade the doors in; a step elsewhere may have asked for a panel
	_left.modulate.a = 0.0
	create_tween().tween_property(_left, "modulate:a", 1.0, 0.7).set_delay(0.15)
	if AccessSteps.front_door_open != "":
		open_panel(AccessSteps.front_door_open)
		AccessSteps.front_door_open = ""
	elif Config.first_run() and not LookPicker.seen() and not _tool_run():
		LookPicker.mark_seen()
		open_panel("look")  # the first launch: choose your look once
	(func(): _primary_button().grab_focus()).call_deferred()


# --- The featured QING and the backdrop -------------------------------------------

func _pick_featured() -> void:
	var all: Array = Registry.all()
	if all.is_empty():
		return
	var dev := FieldIndex.query(rows, "", {"min_tier": 2})
	var r: Dictionary = dev[randi() % dev.size()] if not dev.is_empty() else rows[randi() % rows.size()]
	featured_row = r
	featured = all[int(r["i"])]


func _build_backdrop() -> void:
	var bg := ColorRect.new()
	bg.color = DeepFieldTheme.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.8)
	env.ambient_light_energy = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.12
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.96, 0.9)
	_vp.add_child(sun)
	sun.look_at_from_position(Vector3(3.0, 1.1, -0.7), Vector3.ZERO, Vector3.UP)
	_globe = FieldGlobe.new()
	_vp.add_child(_globe)
	_globe.set_moon_tone(0.42)
	_globe.set_die_strength(0.75)  # her dies under the dots, quieter behind the doors
	_globe.setup(Registry.all(), rows)
	_mark_keeps()  # WP 28.4: keeps (spawned through GWAT) as bone rings at their own place
	if not World.changed.is_connected(_mark_keeps):
		World.changed.connect(_mark_keeps)
	var cols := PackedColorArray()
	for r in rows:
		cols.append(OrganismClass.color(int(r.get("organism", -1))))  # her organisms, as the Field opens on
	_globe.paint(cols, PackedByteArray(), -1, -1, _mine(), _last_visited())
	_globe.here_label.text = "LAST VISITED"  # on the title screen you are nowhere yet
	_globe.here_label.modulate = Color(1, 1, 1, 0.7)
	_globe.rotation = Vector3(0.32, 0.0, 0.0)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.position = Vector3(0, 0.0, 4.1)
	_cam.h_offset = -0.12
	_cam.v_offset = -0.02
	_vp.add_child(_cam)
	_cam.current = true
	if not featured.is_empty():
		# Her night (Phase 11, the land stream): no Mandelbrot field; her night colours, and the featured QING's
		# organism as a constellation (the same plan as its ground; DeepFieldSky.constellation).
		_sky_mat.set_shader_parameter("star_seed", float(BigInt.mod_int(BigInt.from_hex(String(featured["address"])), 9973)))
		_sky_mat.set_shader_parameter("field_strength", 0.0)
		_sky_mat.set_shader_parameter("base_color", DeepFieldSky.NIGHT_BASE)
		var con := DeepFieldSky.constellation(QingdomLand.plan(featured))
		_sky_mat.set_shader_parameter("con_lines", con.lines)
		_sky_mat.set_shader_parameter("con_line_n", (con.lines as PackedVector4Array).size())
		_sky_mat.set_shader_parameter("con_stars", con.stars)
		_sky_mat.set_shader_parameter("con_star_n", (con.stars as PackedVector3Array).size())
		_sky_mat.set_shader_parameter("con_dir", Vector3(-0.5, 0.35, -0.79).normalized())
		_sky_mat.set_shader_parameter("con_color", DeepFieldTerrain.LAMINATE.get(String(QfnPackage.of(featured).material), DeepFieldTerrain.LAMINATE["gold"]))
		_sky_mat.set_shader_parameter("con_strength", 0.9)
		_sky_mat.set_shader_parameter("eris_dir", Vector3(0.75, 0.55, -0.35).normalized())
	# Readability: a dark wash under the doors (left) and the strip (bottom).
	add_child(_wash(Vector2(1, 0), [0.0, 0.42, 0.62], [0.9, 0.55, 0.0]))
	add_child(_wash(Vector2(0, -1), [0.0, 0.2, 0.32], [0.85, 0.35, 0.0]))


func _wash(dir: Vector2, offs: Array, alphas: Array) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offs)
	var cs := PackedColorArray()
	for a in alphas:
		cs.append(Color(DeepFieldTheme.BLACK, a))
	g.colors = cs
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill_from = Vector2(0, 0) if dir.x > 0 else Vector2(0, 1)
	t.fill_to = Vector2(1, 0) if dir.x > 0 else Vector2(0, 0)
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# --- Left: title and the doors ----------------------------------------------------

func _label(text: String, variation: String, size: int, wrap: bool = true) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _door(key: String, title: String, sub: String, call: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(620, 58)  # 58 (was 66): room for today's challenge under the doors
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "   " + title
	b.add_theme_font_override("font", DeepFieldTheme.display_font())
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(call)
	var s := _label(sub, "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	s.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	s.offset_left = -330
	s.offset_right = -20
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.clip_text = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.name = "Sub"
	b.add_child(s)
	_btn[key] = b
	return b


func _style_door(b: Button, primary: bool) -> void:
	if primary:
		var sb := DeepFieldTheme.panel_style(DeepFieldTheme.ICE)
		sb.bg_color = Color(0.66, 0.9, 1.0, 0.17)
		var sh := sb.duplicate()
		sh.bg_color = Color(0.66, 0.9, 1.0, 0.28)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sh)
		b.add_theme_stylebox_override("focus", sh)
		b.add_theme_color_override("font_color", DeepFieldTheme.ICE)
		(b.get_node("Sub") as Label).add_theme_color_override("font_color", DeepFieldTheme.INK)
	else:
		(b.get_node("Sub") as Label).remove_theme_color_override("font_color")
		for k in ["normal", "hover", "focus"]:
			b.remove_theme_stylebox_override(k)
		b.remove_theme_color_override("font_color")


func _set_sub(key: String, text: String) -> void:
	(_btn[key].get_node("Sub") as Label).text = text


func _build_left() -> void:
	_left = VBoxContainer.new()
	_left.position = Vector2(112, 92)
	_left.custom_minimum_size = Vector2(620, 0)
	_left.add_theme_constant_override("separation", 12)
	add_child(_left)
	var kicker := _label("PULSECHAIN 369  ·  A MOON THAT COMPUTES ITSELF", "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
	kicker.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	_left.add_child(kicker)
	var title := _label("DYSNOMIA", "DisplayLabel", 104, false)
	_left.add_child(title)
	var lede := _label("Every territory here is a real QING on PulseChain, drawn from its own numbers. Walk them, react, talk in their rooms, play at their fairs: every change you see was made by a real transaction.", "MutedLabel", DeepFieldTheme.FS_BODY)
	lede.custom_minimum_size = Vector2(600, 0)
	_left.add_child(lede)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	_left.add_child(gap)
	_folds = [lede, gap, kicker, title]
	_left.add_child(_door("wallet", "CONNECT WALLET", "MetaMask, Rabby… · a small window", _toggle_wallet))
	_left.add_child(_door("levels", "BEGINNING LEVELS", "", func(): Levels.open_beginning(get_tree())))  # a new wallet walks it
	_left.add_child(_door("explore", "EXPLORE WITHOUT A WALLET", "", _explore))
	_left.add_child(_door("continue", "CONTINUE TO MY QING", "", _continue))
	_left.add_child(_door("games", "GAMES", "%d games · where each plays · what it costs" % GameLibrary.entries().size(), _open_console))
	_left.add_child(_door("field", "THE FIELD", "%d QINGs · search · filters" % Registry.count(), func(): Travel.field(get_tree())))
	_daily_card = DailyCard.new()
	_daily_card.play_pressed.connect(_play_daily)
	_daily_card.board_pressed.connect(func(): open_panel("daily"))
	_left.add_child(_daily_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_left.add_child(row)
	_search = LineEdit.new()
	_search.placeholder_text = "Find a QING: name, symbol, #n or 0x…"
	_search.custom_minimum_size = Vector2(0, 44)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_submitted.connect(func(_x): _go())
	row.add_child(_search)
	var go := Button.new()
	go.text = "Warp"
	go.custom_minimum_size = Vector2(84, 44)
	go.pressed.connect(_go)
	row.add_child(go)
	var rnd := Button.new()
	rnd.text = "Random"
	rnd.custom_minimum_size = Vector2(96, 44)
	rnd.pressed.connect(func(): Warp.to(get_tree(), Travel.random_address(get_tree())))
	row.add_child(rnd)
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 8)
	_left.add_child(more)
	# WP 22.5 (2026-12-10, "to many menus"): three buttons, not seven: Settings, More ▾ (the panels that are reading,
	# not doing), Quit. The doors above are the things to do.
	var st := Button.new()
	st.text = "Settings"
	st.custom_minimum_size = Vector2(0, 38)
	st.pressed.connect(_toggle_settings)
	more.add_child(st)
	var mb := MenuButton.new()
	mb.text = "More ▾"
	mb.flat = false
	mb.custom_minimum_size = Vector2(0, 38)
	mb.tooltip_text = "Your identity in the Void, where a Su counts most, the guide, money, your look"
	var pm := mb.get_popup()
	pm.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	for i in MORE.size():
		pm.add_item(String(MORE[i][0]), i)
	pm.id_pressed.connect(func(i: int): open_panel(String(MORE[i][1])))
	more.add_child(mb)
	var q := Button.new()
	q.text = "Quit"
	q.custom_minimum_size = Vector2(0, 38)
	q.pressed.connect(func(): get_tree().quit())
	more.add_child(q)
	_status = _label("", "MonoLabel", DeepFieldTheme.FS_CAPTION)
	_status.custom_minimum_size = Vector2(600, 0)
	_status.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	_status.visible = false
	_left.add_child(_status)


func _primary_button() -> Button:
	return _btn["continue"] if Session.wallet != "" and not _btn["continue"].disabled else _btn["wallet"]


func _set_status(t: String) -> void:
	_status.text = t
	_status.visible = t != ""  # an empty line would still take a row from the news
	_fit_left()


# --- Right: who you are -------------------------------------------------------------

func _build_right() -> void:
	# One column, top to the strip, that scrolls: who you are, the next step, the sky's QING and the weather, in that
	# order; the panels (identity, guide…) take its place. Its width follows the window (_layout).
	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "RightColumn"
	_right_scroll.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_right_scroll)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 10)
	_right_scroll.add_child(_right)
	_back = Button.new()
	_back.text = "←  Back"
	_back.visible = false
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back.pressed.connect(func(): open_panel("summary"))
	_right.add_child(_back)
	# The summary: your identity (connected) and the path in (AccessSteps)
	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override("separation", 10)
	_right.add_child(_summary)
	_away = AwayCard.new(false, RIGHT_W)
	_away.max_body_h = 300.0  # the lines scroll: the identity below stays on screen
	_away.go.connect(func(t): Alerts.go(t))
	_away.dismissed.connect(func(): Alerts.dismiss_away())
	_summary.add_child(_away)
	var idp := PanelContainer.new()
	_summary.add_child(idp)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	idp.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	_sum_emblem = SpecimenPlate.new()
	_sum_emblem.custom_minimum_size = Vector2(112, 112)
	_sum_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_sum_emblem)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var k := _label("WHO YOU ARE", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	info.add_child(k)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	info.add_child(name_row)
	_sum_face = HeadBadge.new("human", DeepFieldTheme.ICE, 40.0)
	_sum_face.visible = false
	name_row.add_child(_sum_face)
	_sum_name = _label("", "DisplayLabel", 24)
	_sum_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sum_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_row.add_child(_sum_name)
	_sum_lines = _label("", "MonoLabel", DeepFieldTheme.FS_CAPTION)
	info.add_child(_sum_lines)
	_sum_state = _label("", "MonoLabel", DeepFieldTheme.FS_CAPTION)
	info.add_child(_sum_state)  # under the wallet lines, aligned with them
	_sum_qings = HFlowContainer.new()
	_sum_qings.add_theme_constant_override("h_separation", 6)
	_sum_qings.add_theme_constant_override("v_separation", 6)
	col.add_child(_sum_qings)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	col.add_child(brow)
	var full := Button.new()
	full.text = "Avatar & holdings"
	full.pressed.connect(func(): open_panel("identity"))
	brow.add_child(full)
	_laus_btn = Button.new()
	_laus_btn.text = "Switch LAU…"
	_laus_btn.tooltip_text = "Every LAU this wallet owns; pick which one you play as"
	_laus_btn.pressed.connect(func(): open_panel("laus"))
	brow.add_child(_laus_btn)
	var fld := Button.new()
	fld.text = "My QINGs on the Field"
	fld.pressed.connect(func(): Travel.field(get_tree()))
	brow.add_child(fld)
	_panels["summary_id"] = idp
	_next = PanelContainer.new()
	_next.name = "NextStep"
	_summary.add_child(_next)
	var nb := VBoxContainer.new()
	nb.add_theme_constant_override("separation", 4)
	_next.add_child(nb)
	var nk := _label("NEXT", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	nk.add_theme_color_override("font_color", Color("#f9a8d4"))
	nb.add_child(nk)
	_next_title = _label("", "DisplayLabel", 20, false)
	nb.add_child(_next_title)
	_next_plain = _label("", "MutedLabel", DeepFieldTheme.FS_SMALL)
	nb.add_child(_next_plain)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	nb.add_child(nrow)
	var lv := Button.new()
	lv.text = "Beginning levels…"
	lv.pressed.connect(func(): Levels.open_beginning(get_tree()))
	_next_go = lv
	_next_raise = Button.new()  # WP 21.7: the town to raise (shown by _refresh_next)
	_next_raise.visible = false
	_next_raise.pressed.connect(func(): if _next_raise_to != "": Warp.to(get_tree(), _next_raise_to))
	nrow.add_child(_next_raise)
	nrow.add_child(lv)
	var wc := Button.new()
	_wallet_check = wc
	wc.text = "Wallet check"
	wc.tooltip_text = "Each thing playing as yourself needs, checked on chain (the wallet window, the network, your LAU, your YUE)"
	wc.pressed.connect(func():
		_path_open = not _path_open
		_path.visible = _path_open)
	nrow.add_child(wc)
	_path = AccessSteps.new()
	_path.compact = true
	_path.visible = false
	_summary.add_child(_path)
	var exc := ExpeditionCard.new()  # today's expeditions (LEARNINGS §62): three tasks a day, the same for everyone
	exc.custom_minimum_size = Vector2(0, 0)
	_summary.add_child(exc)
	_summary.add_child(MeetingCard.new())  # WP 15.2: meetings called in your rooms (hidden when none)
	_path.show_goal("identity", {"title": "Play as yourself", "subtitle": "Reading and exploring need no wallet. To react, talk and play, these come first; each one is checked on chain."},
		{"void": func(): open_panel("void"), "yue": func(): open_panel("void"), "front_door": func(): open_panel("identity")})
	_panels["summary"] = _summary
	_card = IdentityCard.new()
	_card.visible = false
	_card.holdings_toggled.connect(func(_o): _sync_featured())
	_right.add_child(_card)
	_panels["identity"] = _card
	_onboarding = OnboardingPanel.new()
	_onboarding.visible = false
	_right.add_child(_onboarding)
	_panels["void"] = _onboarding
	_laus = LauPicker.new()
	_laus.visible = false
	_right.add_child(_laus)
	_laus.switched.connect(func(_l): _refresh_identity())
	_panels["laus"] = _laus
	_guide = GuidePanel.new()
	_right.add_child(_guide)
	_panels["guide"] = _guide
	_opps = OpportunitiesPanel.new()
	_right.add_child(_opps)
	_panels["opps"] = _opps
	_daily_board = DailyBoard.new()
	_daily_board.visible = false
	_daily_board.custom_minimum_size = Vector2(RIGHT_W, 0)
	_daily_board.play_pressed.connect(_play_daily)
	_daily_board.practice_pressed.connect(_play_daily)
	_right.add_child(_daily_board)
	_panels["daily"] = _daily_board
	_look = LookPicker.new()
	_look.visible = false
	_look.custom_minimum_size = Vector2(RIGHT_W, 0)
	_look.done.connect(func(): open_panel("summary"))
	_right.add_child(_look)
	_panels["look"] = _look
	# Their own Close buttons: back to the summary, not an empty column with "← Back".
	for pk in ["guide", "opps"]:
		var pc: Control = _panels[pk]
		pc.visibility_changed.connect(func(): if not pc.visible and _current == pk: open_panel("summary"))


## Shows one panel on the right ("summary" | "void" | "identity" | "guide" | "money" | "opps").
## AccessSteps sends players here for the Void and their holdings.
func open_panel(which: String) -> void:
	if which == "":
		which = "summary"
	if which == "guide" or which == "money":  # one panel, two pages
		_guide.set_page("money" if which == "money" else "acts")
		which = "guide"
	if which == "holdings":  # the identity card with "Where to keep it" unfolded (HoldingsPanel)
		_card.toggle_holdings(1)
		which = "identity"
	if which != "identity" and _card != null:
		_card.toggle_holdings(0)
	_current = which
	for k in PANELS:
		var p: Control = _panels[k]
		var on: bool = k == which
		if k == "guide" or k == "opps":
			if on != p.visible:
				p.toggle()
		else:
			p.visible = on
	if which == "laus":
		_laus.refresh()
	if which == "daily":
		_daily_board.refresh()
	if which == "look":
		_look.refresh()
	_sync_featured()
	_back.visible = which != "summary"
	if which == "summary":
		_refresh_identity()


func _mine() -> Dictionary:
	var m := {}
	for a in Session.bars:
		m[String(a).to_lower()] = true
	return m


func _refresh_identity() -> void:
	var w := Session.wallet
	var connected := w != ""
	# Doors
	_btn["wallet"].text = "   " + ("WALLET  " + AccessGates.short(w) if connected else "CONNECT WALLET")
	_set_sub("wallet", "disconnect" if connected else "MetaMask, Rabby… · a small window")
	_btn["explore"].text = "   " + ("EXPLORE" if connected else "EXPLORE WITHOUT A WALLET")
	var lively := _explore_target()
	_set_sub("explore", ("%s · %s" % [String(lively.get("name", "—")), String(lively.get("why", ""))]) if not lively.is_empty() else "—")
	var tgt := _continue_target()
	_btn["continue"].disabled = tgt.is_empty()
	_set_sub("continue", ("%s · %s" % [String(Registry.get_territory(tgt["address"]).get("name", "—")), tgt["why"]]) if not tgt.is_empty()
		else ("no bars yet: one Su makes a QING yours" if connected else "connect, or visit a QING first"))
	# The beginning levels (Levels): until they are done, Explore is a look-only tour of one territory.
	var lf := Levels.facts_now()
	var lu = Levels.unlocked(lf)
	var next_t := ""
	for L in Levels.ladder(lf):
		if L["state"] == "current":
			next_t = String(L["title"])
			break
	var mv := Levels.moves_now()
	# WP 22.4: the door names the chapter you are in (PlayPath), and its next step.
	var path := PlayPath.of(lf, mv["facts"])
	var ci := int(path["current"])
	var pn: Dictionary = path["next"]
	_btn["levels"].text = "   " + (("CHAPTER %d OF %d · %s" % [ci + 1, path["chapters"].size(), String(path["chapters"][ci]["title"]).to_upper()]) if ci >= 0 else "YOUR PATH · EVERY CHAPTER DONE")
	_set_sub("levels", (("next: " + String(pn["title"])) if not pn.is_empty() else ("next: " + next_t if next_t != "" else "checking your identity on chain…")) if lu != true or not pn.is_empty() \
		else "the qingdom is open")
	_style_door(_btn["levels"], lu == false)
	if lu == false:
		_set_sub("explore", ("look-only tour · %s" % String(lively.get("name", "—"))) if not lively.is_empty() else "look-only tour")
	_style_door(_btn["wallet"], not connected)
	_style_door(_btn["continue"], connected and not tgt.is_empty())
	# Who you are
	var idp: Control = _panels["summary_id"]
	idp.visible = connected
	var ps: PlayerState = Session.player
	var complete := connected and ps != null and ps.ok and ps.has_lau() and ps.has_yue()
	_path.visible = _path_open
	_refresh_next(lf, lu, mv)
	if complete and not _path_open:
		_path.visible = false
	if not connected:
		return
	_show_sum_emblem(w, ps)
	if ps == null:
		_sum_name.text = "READING…"
		_sum_lines.text = "wallet %s\nLAU    checking…\nYUE    checking…" % AccessGates.short(w)
		_sum_state.text = ""
		_fill_qings([])
		return
	if ps.error != "":
		_sum_name.text = "—"
		_sum_lines.text = "wallet %s\nYour identity could not be read: %s" % [AccessGates.short(w), ps.error]
		return
	_sum_name.text = (ps.username if ps.username != "" else ("(no username)" if ps.has_lau() else "NO LAU YET")).to_upper()
	_sum_face.visible = ps.has_lau()
	if ps.has_lau():
		var pick := AvatarHeads.local_choice(w)
		var kind := pick if pick != "" else ps.head_kind()
		_sum_face.set_face(kind, HeadIcons.color_of(kind))
	_sum_lines.text = "wallet %s\nLAU    %s%s\nYUE    %s\nblock  %d" % [AccessGates.short(w),
		AccessGates.short(ps.lau) if ps.has_lau() else "— (none registered)",
		("  %s · %s" % [ps.lau_name, ps.lau_symbol]) if ps.has_lau() and ps.lau_name != "" else "",
		AccessGates.short(ps.yue) if ps.has_yue() else "— (not started)", ps.block]
	var mine: Array = []
	for a in Session.bars:
		mine.append([String(a).to_lower(), Session.bars[a][0]])
	mine.sort_custom(func(x, y): return BigInt.cmp(x[1], y[1]) > 0)
	var rd: Readiness = Session.readiness
	var lines: PackedStringArray = []
	if ps.has_yue():
		lines.append("QINGs  %s with your bars%s%s" % [str(mine.size()) if Session.bars_block > 0 else "—",
			(" · leading %d (known players)" % Session.leading.size()) if not Session.leading.is_empty() else "",
			(" · block %d" % Session.bars_block) if Session.bars_block > 0 else " · checking…"])
	if rd != null:
		lines.append("WORLD  %s" % {"no-account": "no account", "not-started": "not started", "blocked": "blocked",
			"not-ready": "not ready", "fragile": "ready · fragile", "ready": "ready"}.get(rd.state, rd.state))
	if Session.record != null:
		lines.append(Session.record.describe())
	if ps.has_yue() and Session.bars_block > 0 and mine.is_empty():
		# Ready but no bars anywhere yet: say what the first move is, and where.
		lines.append("NEXT   a Su at any QING builds your first bar (Opportunities: where Ω is highest)")
	_sum_state.text = "\n".join(lines)
	_fill_qings(mine, mine.size())


func _fill_qings(top: Array, total: int = -1) -> void:
	for c in _sum_qings.get_children():
		c.queue_free()
	for m in top.slice(0, 3):  # the three you hold most in; the rest behind "+N" (the Field, filtered to yours)
		var q: Dictionary = Registry.get_territory(m[0])
		var b := Button.new()
		b.text = "%s  ·  %s Hypobar" % [String(q.get("name", AccessGates.short(m[0]))), TokenFormat.group(BigInt.to_decimal(m[1]))]
		b.tooltip_text = "YUE.Bar(%s) at block %d. Warp there." % [m[0], Session.bars_block]
		b.pressed.connect(func(): Warp.to(get_tree(), m[0]))
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		_sum_qings.add_child(b)
	var more := (total if total >= 0 else top.size()) - mini(3, top.size())
	if more > 0:
		var mb := Button.new()
		mb.text = "+%d more" % more
		mb.tooltip_text = "Every QING where you have a bar, on the Field"
		mb.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		mb.pressed.connect(func(): Travel.field(get_tree()))
		_sum_qings.add_child(mb)


# --- The doors' actions -------------------------------------------------------------

## Today's challenge, full screen (DailyPlay).
func _play_daily() -> void:
	get_tree().change_scene_to_file(DAILY_SCENE)


## The daily board lives on the game server: ask for it here too (quiet when none answers).
func _start_net_soon() -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree() and Net.online_enabled and not Net.is_online():
		Net.start()
	await get_tree().create_timer(6.0).timeout
	if is_inside_tree() and _daily_card:
		_daily_card.refresh()


## Screenshots (--daily=card|board): the card is always there; "board" opens the board panel.
func preview_daily(which: String) -> void:
	if which == "board":
		open_panel("daily")


## Where Explore lands: the busiest known QING by the game server's counts, else a
## developed one (the featured QING, tier ≥ 2), else any (LivelyPick).
func _explore_target() -> Dictionary:
	var dev := FieldIndex.query(rows, "", {"min_tier": 2})
	var wire := WireRead.cached()
	var tw := _snapshot_towns()
	var pick := LivelyPick.pick(Net.room_counts(), Registry.all(), dev, _explore_pick, wire.get("rows", []) if bool(wire.get("ok", false)) else [],
		TownRise.closest(tw["towns"], tw["omegas"]))
	if int(pick.get("players", 0)) == 0 and not bool(pick.get("talk", false)) and not bool(pick.get("rising", false)) and not featured.is_empty():
		# No one online anywhere the server knows: the QING in the sky (developed when there is one).
		pick = {"address": String(featured["address"]).to_lower(), "name": String(featured.get("name", "")), "players": 0,
			"why": ("developed · %s" % FieldIndex.tier_text(featured_row)) if int(featured_row.get("tier", -1)) >= 2 else "a QING to walk"}
	return pick


var _explore_pick := randi()
var _info_t := 0.0
var _look: LookPicker


func _explore() -> void:
	var t := _explore_target()
	if t.is_empty():
		_set_status("The registry is empty: —")
		return
	Warp.to(get_tree(), String(t["address"]))


static func _last_visited() -> String:
	var c := ConfigFile.new()
	if c.load(LAST_PATH) != OK:
		return ""
	return String(c.get_value("travel", "last_qing", "")).to_lower()


## Where "Continue" goes: the QING you were last in (this machine), else your
## biggest bar, else one your wallet founded. {} when there is none.
func _continue_target() -> Dictionary:
	var last := _last_visited()
	if last != "" and Registry.has_territory(last):
		return {"address": last, "why": "last visited"}
	var best := ""
	var best_v := PackedInt64Array()
	for a in Session.bars:
		var hv: PackedInt64Array = Session.bars[a][0]
		if best == "" or BigInt.cmp(hv, best_v) > 0:
			best = String(a).to_lower()
			best_v = hv
	if best != "":
		return {"address": best, "why": "your biggest bar"}
	if Session.wallet != "":
		for r in rows:
			if String(r["creator"]) == Session.wallet:
				return {"address": r["address"], "why": "you founded it"}
	return {}


## The console (WP 17.5): every game in the town; Go warps to the QING you would continue to (else Explore's) first.
func _open_console() -> void:
	var t := _continue_target()
	if t.is_empty():
		t = _explore_target()
	ConsoleGo.open(get_tree(), String(t.get("address", "")))


func _continue() -> void:
	var t := _continue_target()
	if not t.is_empty():
		Warp.to(get_tree(), String(t["address"]))


func _go() -> void:
	var addr := Travel.resolve(get_tree(), _search.text)
	if addr == "":
		_set_status("No QING matches \"%s\". The Field has search with filters." % _search.text)
		return
	Warp.to(get_tree(), addr)


func _toggle_wallet() -> void:
	if Session.wallet != "":
		Wallet.disconnect_wallet()
	elif Wallet.connect_wallet():
		_set_status("A wallet window opened in your browser. Approve the connection there.")
	else:
		_set_status("Could not start the local wallet relay (ports %d+ busy?)." % Config.wallet_bridge_port)


func _toggle_settings() -> void:
	if _settings == null:
		_settings = PanelContainer.new()
		_settings.set_script(SETTINGS)
		_settings.visible = false
		add_child(_settings)
		_settings.settings_closed.connect(func(): _settings.hide_menu())
	if _settings.visible:
		_settings.hide_menu()
	else:
		_settings.show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("settings"):
		get_viewport().set_input_as_handled()
		_toggle_settings()
	elif event.is_action_pressed("ui_cancel") and _settings != null and _settings.visible:
		get_viewport().set_input_as_handled()
		_settings.hide_menu()
	elif event.is_action_pressed("ui_cancel") and _back.visible:
		get_viewport().set_input_as_handled()
		open_panel("summary")


# --- Top: the update notice ---------------------------------------------------------

func _build_update() -> void:
	# Top right, over the right column (the wallet chip and its toasts own the top centre)
	_update = PanelContainer.new()
	_update.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_update.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_update.offset_left = -112
	_update.offset_right = -112
	_update.offset_top = 32  # below the wallet chip, above the right column (92)
	_update.offset_bottom = 32
	var usb := DeepFieldTheme.panel_style(DeepFieldTheme.ICE)
	usb.content_margin_top = 5
	usb.content_margin_bottom = 5
	_update.add_theme_stylebox_override("panel", usb)
	_update.visible = false
	add_child(_update)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_update.add_child(h)
	_update_text = _label("", "MonoLabel", DeepFieldTheme.FS_SMALL, false)
	_update_text.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	_update_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(_update_text)
	var dl := Button.new()
	dl.text = "Download"
	dl.tooltip_text = "Opens %s in your browser" % UpdateCheck.DOWNLOAD_PAGE
	# Always the constant page: never a URL from the manifest (LEARNINGS §22)
	dl.pressed.connect(func(): OS.shell_open(UpdateCheck.DOWNLOAD_PAGE))
	h.add_child(dl)
	var later := Button.new()
	later.text = "Later"
	later.tooltip_text = "Hide this until the next version"
	later.pressed.connect(_dismiss_update)
	h.add_child(later)


## Once per launch (UpdateCheck caches the answer); quiet on any failure.
func _check_update() -> void:
	var r: Dictionary = await UpdateCheck.check_once(self, Config.site_api_enabled)
	if not is_inside_tree() or _update_preview:
		return
	var v := String(r.get("version", ""))
	if UpdateCheck.should_notify(UpdateCheck.current_version(), v, Config.update_dismissed):
		_show_update(v)


func _show_update(v: String) -> void:
	_update_ver = v
	var cur := UpdateCheck.current_version()
	_update_text.text = "%sDysnomia %s is out" % ["PREVIEW  ·  " if _update_preview else "", v]
	_update_text.tooltip_text = "You have %s. The download page lists every platform with its SHA-256." % (cur if cur != "" else "a dev build")
	_update_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_update.visible = true


## Screenshot preview (--update=x.y.z): the notice as if the site named that version.
func preview_update(v: String) -> void:
	_update_preview = true
	_show_update(v)


func _dismiss_update() -> void:
	_update.visible = false
	if not _update_preview:
		Config.update_dismissed = _update_ver
		Config.save_settings()


# --- Bottom: news, the featured QING, the status strip ------------------------------

func _build_bottom() -> void:
	# The featured QING (its specimen plate), bottom right
	var fc := PanelContainer.new()
	fc.name = "SkyTonight"
	_summary.add_child(fc)  # in the right column, under who you are and the next step (it scrolls; nothing overlaps)
	_featured = fc
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	fc.add_child(row)
	_emblem = SpecimenPlate.new()
	_emblem.custom_minimum_size = Vector2(118, 118)
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_emblem)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var k := _label("IN THE SKY TONIGHT", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	col.add_child(k)
	var nm := _label(String(featured.get("name", "—")).to_upper(), "DisplayLabel", 17)
	col.add_child(nm)
	var facts := _label("", "MonoLabel", DeepFieldTheme.FS_CAPTION)
	if not featured.is_empty():
		var kq := Qingdom.of(featured)
		var fk := OrganismClass.k_of(featured.get("entropy"))  # her class for its organism
		var tier := OrganismClass.word(fk)
		var why := SpecimenPlate.how(kq, String(featured.get("name", "This QING")), "QING.Entropy() = %s" % String(featured["entropy"]))
		facts.tooltip_text = why
		facts.mouse_filter = Control.MOUSE_FILTER_PASS
		facts.text = "%s · %s\n%s · reactors %s%s" % [SpecimenPlate.short_line(kq), tier,
			FieldIndex.tier_text(featured_row), FieldIndex.reactors_text(featured_row),
			(" (snapshot block %d)" % int(featured_row["dev_block"])) if int(featured_row["dev_block"]) > 0 else ""]
		_emblem.apply(kq)
		_emblem.tooltip_text = why
		Inspector.register(_emblem, "In the sky tonight", why)
		nm.add_theme_color_override("font_color", OrganismClass.color(fk))
	else:
		_emblem.apply(null)
	col.add_child(facts)
	var go := Button.new()
	go.text = "Explore it"
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.pressed.connect(_explore)
	col.add_child(go)
	# The weather this window, across every QING (WeatherBoard): where to go for a storm or a shower.
	_weather_box = VBoxContainer.new()
	_weather_box.add_theme_constant_override("separation", 2)
	col.add_child(_weather_box)
	_refresh_weather()
	_week_box = VBoxContainer.new()
	_week_box.add_theme_constant_override("separation", 2)
	_week_box.visible = false
	col.add_child(_week_box)
	_talk_box = VBoxContainer.new()
	_talk_box.add_theme_constant_override("separation", 2)
	col.add_child(_talk_box)
	_refresh_talk()
	_race_box = VBoxContainer.new()
	_race_box.add_theme_constant_override("separation", 2)
	col.add_child(_race_box)
	_refresh_race()
	_rush_box = VBoxContainer.new()
	_rush_box.add_theme_constant_override("separation", 2)
	_rush_box.visible = false
	col.add_child(_rush_box)
	_refresh_rush()
	if not World.changed.is_connected(_refresh_rush):
		World.changed.connect(_refresh_rush)  # World watch's first check lands after the front door opens
	_stuck_box = VBoxContainer.new()
	_stuck_box.add_theme_constant_override("separation", 2)
	col.add_child(_stuck_box)
	_refresh_stuck()
	# News, bottom left
	_news = _label("", "MonoLabel", DeepFieldTheme.FS_CAPTION)
	# As wide as the doors (it ran under the globe's labels) and growing upward from the strip.
	_news.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_news.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_news.offset_left = 112
	_news.offset_right = 112 + 620
	_news.offset_top = -106
	_news.offset_bottom = -124
	_news.custom_minimum_size = Vector2(620, 0)
	add_child(_news)
	# The status strip
	var strip := PanelContainer.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 112
	strip.offset_right = -112
	strip.offset_top = -98
	strip.offset_bottom = -46
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN  # taller content grows up, clear of the notice
	add_child(strip)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	strip.add_child(h)
	for key in ["chain", "qings", "world", "online"]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(cell)
		var t := _label(key.to_upper() if key != "qings" else "QINGS", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
		t.add_theme_color_override("font_color", DeepFieldTheme.DIM)
		cell.add_child(t)
		var v := _label("checking…", "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
		v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.clip_text = true
		cell.add_child(v)
		_strip[key] = v
	# This build (release.yml writes it): a narrow last cell
	var cur := UpdateCheck.current_version()
	var bc := VBoxContainer.new()
	bc.add_theme_constant_override("separation", 0)
	h.add_child(bc)
	var bt := _label("BUILD", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	bt.add_theme_color_override("font_color", DeepFieldTheme.DIM)
	bc.add_child(bt)
	var bv := _label(cur if cur != "" else "dev", "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
	bv.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	bv.tooltip_text = ("Dysnomia %s. New versions: %s" % [cur, UpdateCheck.DOWNLOAD_PAGE]) if cur != "" else "A development build (no release version)"
	bv.mouse_filter = Control.MOUSE_FILTER_PASS
	bc.add_child(bv)
	# Who made it: always on the title screen, under the strip
	var who := _label(About.COMMUNITY_NOTICE, "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	who.name = "CommunityNotice"
	who.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	who.offset_left = 112
	who.offset_right = -112
	who.offset_top = -40
	who.offset_bottom = -12
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	add_child(who)


func _refresh_strip() -> void:
	if _strip.is_empty():
		return
	_strip["chain"].text = ("PulseChain · block %s" % TokenFormat.group(str(Chain.head_block))) if Chain.head_block > 0 else "PulseChain · block —"
	_strip["qings"].text = "%d · NewQing logs to block %s%s" % [Registry.count(), TokenFormat.group(str(Registry.cursor_block)), " · catching up…" if Registry.catching_up else ""]
	_strip["world"].text = World.headline().trim_prefix("WORLD: ")
	_strip["world"].tooltip_text = World.headline()
	var online := Net.is_online()
	_strip["online"].text = ("%d online · %s" % [Net.client.peers.size() + 1, Net.client.server_name]) if online else Net.status_text()
	_strip["online"].tooltip_text = Net.status_text()


func _refresh_news() -> void:
	var parts: PackedStringArray = []
	var all: Array = Registry.all()
	if not all.is_empty():
		var newest: Dictionary = all[all.size() - 1]
		parts.append("Newest QING: %s (#%d, founded at block %s)" % [String(newest.get("name", "—")), all.size(), TokenFormat.group(str(int(newest.get("block", 0))))])
	var dev := FieldIndex.developed(rows)
	if not dev.is_empty():
		var top: Dictionary = dev[0]
		parts.append("Most developed: %s (%s, %s reactors) · %d developed of %d (snapshot block %s)" % [String(top["name"]), FieldIndex.tier_text(top),
			FieldIndex.reactors_text(top), dev.size(), rows.size(), TokenFormat.group(str(DevelopmentSnapshot.shipped_block()))])
	if _lead_news != "":
		parts.append(_lead_news)
	_news.text = "NEWS  ·  " + "\n".join(parts)
	_news.tooltip_text = "\n".join(parts)
	_news.mouse_filter = Control.MOUSE_FILTER_PASS


## The sky's QING card gives the right column up to the daily board (it needs the height) and
## to the away card (room for it).
## Reads the head and the window's first block (one or two calls), then every QING's weather is pure.
func _refresh_weather() -> void:
	if _weather_box == null or _weather_reading or _tool_run() and not OS.get_cmdline_user_args().has("--weather-board"):
		if _weather_box and _weather_box.get_child_count() == 0 and _tool_run():
			_show_weather([], -1)
		return
	_weather_reading = true
	var r: Dictionary = await Chain.rpc.get_block("latest")
	if not is_inside_tree():
		return
	var head := -1
	if r.get("ok", false) and r["result"] is Dictionary:
		head = String(r["result"].get("number", "0x0")).hex_to_int()
	var evs: Array = []
	if head >= 0:
		var start := WeatherForecast.window_start(head)
		if start != _weather_start:
			var rb: Dictionary = await Chain.rpc.get_block(start)
			if not is_inside_tree():
				return
			if rb.get("ok", false) and rb["result"] is Dictionary:
				_weather_hash = String(rb["result"].get("hash", ""))
				_weather_start = start
		if _weather_start == start:
			evs = WeatherBoard.events(_weather_hash, _weather_start, head, Registry.all(), _mine())
	_show_weather(evs, head)
	_weather_reading = false


func _show_weather(evs: Array, head: int) -> void:
	for c in _weather_box.get_children():
		c.queue_free()
	var k := _label("WEATHER NOW · %s" % (("%d QINGs this half hour" % evs.size()) if not evs.is_empty() else "every QING, this half hour"), "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	k.tooltip_text = "Block hashes roll the weather (H in a territory explains). The current window's first block decides every QING's; the next window isn't known yet."
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_weather_box.add_child(k)
	if head < 0:
		_weather_box.add_child(_label("— (the chain's head block not read)", "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	if evs.is_empty():
		_weather_box.add_child(_label("clear skies everywhere until block %d" % ((WeatherForecast.window_of(head) + 1) * WeatherForecast.WINDOW_BLOCKS), "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	for ev in evs.slice(0, WEATHER_ROWS):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_weather_box.add_child(row)
		var l := _label(("★ " if ev["mine"] else "") + WeatherBoard.short_line(ev), "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = WeatherBoard.line(ev)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.add_theme_color_override("font_color", WeatherForecast.COLORS.get(String(ev["kind"]), Color("#ffe9b0")))
		row.add_child(l)
		var b := Button.new()
		b.text = "Go"
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		var addr := String(ev["address"])
		b.pressed.connect(func(): Warp.to(get_tree(), addr))
		row.add_child(b)


## WP 20.2: TALKING NOW (The Wire): the QINGs whose rooms spoke in ≈ 7 days, newest first, from ONE log read with no address
## (kept for registry QINGs only); a click warps there. A failed read says "—", never "quiet".
func _refresh_talk() -> void:
	if _talk_box == null:
		return
	if WireRead.cached().is_empty():
		_show_talk({}, true)
	var r: Dictionary = await WireRead.read()
	if not is_inside_tree():
		return
	_show_talk(r, false)


func _show_talk(r: Dictionary, reading: bool) -> void:
	for c in _talk_box.get_children():
		c.queue_free()
	var k := _label("TALKING NOW · reading every room…" if reading else Wire.header(r), "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	k.tooltip_text = "" if reading else Wire.header_tip(r)
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_talk_box.add_child(k)
	if reading:
		return
	if not bool(r.get("ok", false)):
		_talk_box.add_child(_label("— (%s)" % String(r.get("error", "the room lines could not be read")), "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	var head := int(r.get("block", -1))
	for row in (r.get("rows", []) as Array).slice(0, TALK_ROWS):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		_talk_box.add_child(h)
		var l := _label(Wire.short_line(row, head), "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = Wire.tip(row)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(l)
		var b := Button.new()
		b.text = "Go"
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		var addr := String(row["qing"])
		b.pressed.connect(func(): Warp.to(get_tree(), addr))
		h.add_child(b)


## WP 21.4: THE SEASON: the towns that gained the most Hypobar (her Motivation) since the season's first block, each read
## at its block over the known players, and the last season's winner; a click warps there. A failed read says "—".
func _refresh_race() -> void:
	if _race_box == null:
		return
	if SeasonRaceRead.cached().is_empty():
		_show_race({}, true)
	var r: Dictionary = await SeasonRaceRead.read()
	if not is_inside_tree():
		return
	_show_race(r, false)


func _show_race(r: Dictionary, reading: bool) -> void:
	for c in _race_box.get_children():
		c.queue_free()
	var k := _label("THE SEASON · reading every town…" if reading else (SeasonRace.title(int(r["head"]), String(r["name"]))
		if bool(r.get("ok", false)) else "THE SEASON"), "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", ActTracker.RISE_COLOR)
	k.tooltip_text = ("Each town's Motivation this season: the Hypobar its known players gained since the season's first block " +
		"(seasons are %s blocks), read at that block and now. Nothing is awarded on chain and nothing resets: a Su in a town " +
		"adds its Ω to your bar there and to the town's total. The ended season's leader flies a pennant over its Room.") % TokenFormat.group(str(Season.SEASON_BLOCKS))
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_race_box.add_child(k)
	if reading:
		return
	if not bool(r.get("ok", false)):
		_race_box.add_child(_label("— (%s)" % String(r.get("error", "the towns could not be read")), "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	var shown := 0
	for row in r["now"]:
		if int(row["rank"]) <= 0 or shown >= SEASON_ROWS:
			continue
		shown += 1
		_race_row(SeasonRace.line(row), String(row["address"]))
	if shown == 0:
		var nl := SeasonRace.none_line(r["now"])
		_race_box.add_child(_label(nl + (": one Su starts it" if nl == "no town has gained yet this season" else ""), "MonoLabel",
			DeepFieldTheme.FS_CAPTION))
	var w := SeasonRace.winner(r["last"])
	if not w.is_empty():
		_race_row("last season: %s +%s" % [String(w["name"]), TokenFormat.group(BigInt.to_decimal(w["gained"]))], String(w["address"]))


## WP 32.1: RAVEN AGAINST EAGLE: every held cell for its holder's side (SideRead: their own bars over every QING), as a
## tug of war, the call, this season's close and your side. "—" until the sides are read.
func _fill_war(box: VBoxContainer) -> void:
	var r: Dictionary = await SideRead.read()
	if not is_instance_valid(box) or not is_inside_tree():
		return
	var head := _label("RAVEN AGAINST EAGLE", "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	head.add_theme_color_override("font_color", Color("#ffd27a"))
	head.tooltip_text = ("Every held cell counts for its holder's side: ■ Raven if their Hypobar (Motivation) leads over all " +
		"their bars, ◆ Eagle if their Epibar (Skill) does. A Su adds the town's Ω to your Hypobar and your LAU's Fornax share " +
		"to your Epibar, so where you Su and what your LAU holds choose your side. The side holding the most land when a " +
		"season closes wears its crown. From Maria's moieties: the two sides; ours: the war. Nothing is awarded on chain.")
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(head)
	if not bool(r.get("ok", false)):
		box.add_child(_label("— (%s)" % String(r.get("error", "the sides could not be read")), "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	var t: Dictionary = r["tally"]
	if _globe:  # WP 34.1: the war on the moon: each held town's spire in its side's colour (contested: white)
		var towns: Array = []
		for q in t["towns"]:
			var tw: Dictionary = t["towns"][q]
			var sd := String(tw["side"])
			towns.append({"qing": q, "color": SideWar.color_of(sd) if sd != "" else Color(0.93, 0.94, 0.97), "cells": int(tw["cells"])})
		_war_towns = towns
		if _replay == null:
			_globe.set_war(towns)
	var bar := SideWarBar.new()
	bar.set_tally(t)
	box.add_child(bar)
	box.add_child(_label(SideWar.call_line(t) + " · sides read at block %s" % TokenFormat.group(str(int(r.get("block", -1)))),
		"MonoLabel", DeepFieldTheme.FS_CAPTION))
	if Session.wallet != "":
		var mine := SideRead.side_known(Session.wallet, Moiety.of_bars(Session.bars, Session.bars_block))  # WP 33.1: a house first
		var you := _label(SideWar.you_line(t, mine.get("side") if not mine.is_empty() else null), "MonoLabel", DeepFieldTheme.FS_CAPTION)
		you.tooltip_text = SideWar.how_sides_work(String(mine.get("side", "")) if mine is Dictionary else "")
		you.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(you)
	var cs: Array = r.get("crowns", [])
	if not cs.is_empty():
		box.add_child(_label(SideWar.crown_line(cs[cs.size() - 1]), "MonoLabel", DeepFieldTheme.FS_CAPTION))
	var hb := Button.new()  # WP 33.1: the houses players make: found, join, leave
	hb.text = "Houses…"
	hb.tooltip_text = "The sides players make: found a house, join one, or choose Raven or Eagle (/house in a town's chat)"
	hb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hb.pressed.connect(func(): HousePanel.open_for(get_tree()))
	var rb := Button.new()  # WP 36.1: the war replayed on the globe, take by take
	rb.text = "▶ Replay the war"
	rb.tooltip_text = "Every proven take so far, in order, on the moon: a drum for each, a ring at its town, the spires growing"
	rb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rb.pressed.connect(func(): replay_war(r.get("sides", {})))
	var ob := Button.new()  # WP 38: calls to arms and bounties, over the moon
	ob.text = "Calls & bounties…"
	ob.tooltip_text = "The war's orders: calls to arms for a side, VITUS and H2O bounties on cells, and WAR's CO2"
	ob.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ob.pressed.connect(func(): WarOrdersPanel.open_for(get_tree()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(hb)
	row.add_child(rb)
	row.add_child(ob)
	box.add_child(row)
	_fill_orders(box)


## WP 38: one line of the war's orders: open calls, open bounties (worth summed per token), WAR's CO2. "—" unread.
func _fill_orders(box: VBoxContainer) -> void:
	var r: Dictionary = await WarOrdersRead.read()
	if not is_instance_valid(box) or not is_inside_tree():
		return
	box.add_child(_label(WarOrdersRead.summary(r), "MonoLabel", DeepFieldTheme.FS_CAPTION))


## WP 36.1: the war replayed on the globe (WarReplay): from the claims index's proven takes; the globe stops turning and
## brings each take's town to face you; a line over the strip names it. Pressed again: stops and puts the war back.
func replay_war(sides: Dictionary) -> void:
	if _globe == null:
		return
	if _replay != null:
		_end_replay()
		return
	var takes := WorldClaims.rows()
	if takes.is_empty():
		_show_replay_line("— (no proven take read yet)")
		return
	globe_spin = false
	_replay = WarReplay.new()
	add_child(_replay)
	_replay.said.connect(_show_replay_line)
	_replay.finished.connect(_end_replay)
	_replay.start(takes, sides, _globe, _cam, func(q): return SeasonRace.short_name(String(Registry.get_territory(q).get("name", String(q).left(10))), 24))


func _show_replay_line(text: String) -> void:
	if _replay_line == null:
		_replay_line = _label("", "MonoLabel", DeepFieldTheme.FS_BODY, false)  # the clear band under the wallet chip
		_replay_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_replay_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_replay_line.offset_top = 34
		_replay_line.offset_bottom = 58
		_replay_line.offset_left = -440
		_replay_line.offset_right = 440
		_replay_line.add_theme_color_override("font_color", Color("#ffd27a"))
		_replay_line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_replay_line.add_theme_constant_override("outline_size", 6)
		add_child(_replay_line)
	_replay_line.text = text
	_replay_line.visible = text != ""


func _end_replay() -> void:
	if _replay != null and is_instance_valid(_replay):
		_replay.queue_free()
	_replay = null
	_show_replay_line("")
	if _globe:
		_globe.set_war(_war_towns)
		_globe.quaternion = Quaternion.IDENTITY
		_globe.rotation = Vector3(0.32, _t * 0.025, 0.0)
	globe_spin = true


## WP 28.1: THE LAND RUSH: who holds WORLD's land, from the chain's own claims index (the last proven take per cell, all
## QINGs), this season's takes, and your place; a town's Go warps there. Hidden while WORLD is not live; "—" on a failed read.
func _refresh_rush() -> void:
	if _rush_box == null:
		return
	var r: Dictionary = await LandRushRead.read()
	if not is_inside_tree():
		return
	for c in _rush_box.get_children():
		c.queue_free()
	_rush_box.visible = bool(r.get("live", false))
	if not _rush_box.visible:
		return
	var k := _label("THE LAND RUSH · %s" % ("ENTROPY WORLD" if World.flavour == WorldFlavour.ENTROPY else "WORLD"), "MutedLabel",
		DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", ActTracker.RISE_COLOR)
	k.tooltip_text = ("Who holds WORLD's land: the last proven take on each cell (a Code whose receipt mints VITUS), read from " +
		"the chain, every QING. WORLD keeps no owner per cell, only its value: a later roll at or above it takes the cell. " +
		"Nothing is awarded on chain: this board is the game's.%s") % (" Entropy World is the launch kit's copy, not Maria's WORLD."
		if World.flavour == WorldFlavour.ENTROPY else "")
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_rush_box.add_child(k)
	if not bool(r.get("ok", false)):
		_rush_box.add_child(_label("— (%s)" % String(r.get("error", "the claims could not be read")), "MonoLabel", DeepFieldTheme.FS_CAPTION))
		return
	var war_box := VBoxContainer.new()  # WP 32.1: Raven against Eagle, filled when the holders' sides are read
	war_box.add_theme_constant_override("separation", 2)
	_rush_box.add_child(war_box)
	_fill_war(war_box)
	var b: Dictionary = r["board"]
	_rush_box.add_child(_label(LandRush.season_line(b) + (" (more to read)" if bool(r.get("partial", false)) else ""), "MonoLabel",
		DeepFieldTheme.FS_CAPTION))
	var ps: Array = b["players"]
	for i in mini(RUSH_ROWS, ps.size()):
		var w := String(ps[i]["wallet"])
		_rush_box.add_child(_label(LandRush.player_line(i + 1, ps[i], Net.names.display(w) if Net.names != null else NetProto.short_wallet(w)),
			"MonoLabel", DeepFieldTheme.FS_CAPTION))
	var ts: Array = b["towns"]
	for i in mini(RUSH_ROWS, ts.size()):
		var q := String(ts[i]["qing"])
		_race_row(LandRush.town_line(ts[i], SeasonRace.short_name(String(Registry.get_territory(q).get("name", q.left(10))), 22)), q, _rush_box)
	if Session.wallet != "":
		_rush_box.add_child(_label(LandRush.standing_line(LandRush.standing(b, Session.wallet)), "MonoLabel", DeepFieldTheme.FS_CAPTION))
	# WP 30.2: the land crown: this season's close, and the last crowns worn
	var close := _label(LandRush.closing_line(int(r.get("head", -1))), "MonoLabel", DeepFieldTheme.FS_CAPTION)
	close.add_theme_color_override("font_color", Color("#ffd27a"))
	_rush_box.add_child(close)
	var cs: Array = r.get("crowns", [])
	for i in range(cs.size() - 1, maxi(-1, cs.size() - 1 - RUSH_ROWS), -1):
		var cw := String(cs[i]["wallet"])
		_rush_box.add_child(_label(LandRush.crown_line(cs[i], Net.names.display(cw) if Net.names != null else NetProto.short_wallet(cw)),
			"MonoLabel", DeepFieldTheme.FS_CAPTION))
	# WP 28.4: THE KEEPS, QINGs spawned by a raid's roll (eGWAT's own logs; MAP never hears of them), newest first; Visit = the keep
	var kr: Dictionary = await KeepRead.read()
	if not is_inside_tree() or not bool(kr.get("ok", false)) or (kr["keeps"] as Array).is_empty():
		return
	var kk := _label("THE KEEPS · %d spawned" % (kr["keeps"] as Array).size(), "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	kk.add_theme_color_override("font_color", ActTracker.RISE_COLOR)
	kk.tooltip_text = "QINGs spawned by a raid's roll through GWAT (one per QING per wallet), read from eGWAT's own NewQing logs and each keep's own reads (GWAT() true, Asset() = its parent). Visit takes you into the keep: WORLD land of its own (a plain Su reverts there; Code and raids run)."
	kk.mouse_filter = Control.MOUSE_FILTER_PASS
	_rush_box.add_child(kk)
	var ks: Array = (kr["keeps"] as Array).duplicate()
	ks.reverse()
	for i in mini(RUSH_ROWS, ks.size()):
		var par := String(ks[i]["parent"])
		# WP 30.1: Visit = the keep itself (its own land, Registry.add_keep); the parent is named in the line
		_race_row(KeepBook.line(ks[i], SeasonRace.short_name(String(Registry.get_territory(par).get("name", par.left(10))), 18)),
			String(ks[i]["address"]) if Registry.is_keep(String(ks[i]["address"])) else par, _rush_box, "Visit")


## WP 21.5: NEEDS FUEL: towns with bars whose QING holds too little Fornax for a Su to add anything (Ω 0), closest to rising
## first; Go warps there and the fuel panel says what Fornax buys in Su. Hypobar from the development snapshot (its block),
## Ω from FurnaceMap's read (its block); an unread Ω is never called stuck. Nothing shown when none is.
func _refresh_stuck() -> void:
	if _stuck_box == null:
		return
	var fm: Dictionary = await FurnaceMap.read()
	if not is_inside_tree():
		return
	for c in _stuck_box.get_children():
		c.queue_free()
	if not bool(fm.get("ok", false)):
		return
	var tw := _snapshot_towns()
	var rows := FuelOffer.stuck(tw["towns"], tw["omegas"])
	var snap_block := int(tw["block"])
	if not _next_args.is_empty():
		_refresh_next.callv(_next_args)  # FurnaceMap is read: NEXT can name a town close to rising (WP 21.7)
	if rows.is_empty():
		return
	var k := _label("NEEDS FUEL · %d town%s where a Su adds nothing" % [rows.size(), "" if rows.size() == 1 else "s"], "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", ActTracker.FUEL_COLOR)
	k.tooltip_text = ("Ω = ⌊Fornax held by the QING ÷ its Entropy⌋ is what a Su adds; at 0 the town cannot rise by Su. Fornax sent to " +
		"it (Fuel, at its well or /fuel) lifts Ω for everyone there, and its owners can withdraw it. Hypobar from the development " +
		"snapshot%s; Ω read at block %s.") % [(" (block %s)" % TokenFormat.group(str(snap_block))) if snap_block > 0 else "",
		TokenFormat.group(str(fm.get("block", "—")))]
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_stuck_box.add_child(k)
	for row in rows.slice(0, STUCK_ROWS):
		_race_row(FuelOffer.stuck_line(row), String(row["address"]), _stuck_box)


## The towns with bars (development snapshot: Hypobar and its block) with Ω from FurnaceMap's last read (null unread).
static func _snapshot_towns() -> Dictionary:
	var towns: Array = []
	var block := -1
	var omegas := {}
	for a in DevelopmentSnapshot.addresses():
		var rec: Dictionary = DevelopmentSnapshot.lookup(a)
		if rec.has("hypo"):
			towns.append({"address": a, "name": String(Registry.get_territory(a).get("name", String(a).left(10))),
				"total": BigInt.from_decimal(String(rec["hypo"]))})
			block = maxi(block, int(rec.get("block", -1)))
			omegas[a] = FurnaceMap.omega_at(a)
	return {"towns": towns, "omegas": omegas, "block": block}


## WP 21.7: the town to raise: your Continue town when a Su raises it, else the one closest to rising ({} unread).
func _raise_target() -> Dictionary:
	var tw := _snapshot_towns()
	var close := TownRise.closest(tw["towns"], tw["omegas"])
	if close.is_empty():
		return {}
	var mine := String(_continue_target().get("address", "")).to_lower()
	for c in close:
		if String(c["address"]) == mine:
			return c
	return close[0]


func _race_row(text: String, addr: String, box: VBoxContainer = null, go_text: String = "Go") -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	(box if box != null else _race_box).add_child(h)
	var l := _label(text, "MonoLabel", DeepFieldTheme.FS_CAPTION, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	var b := Button.new()
	b.text = go_text
	b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	b.pressed.connect(func(): Warp.to(get_tree(), addr))
	h.add_child(b)


## WP 16.3: the week so far, the strongest of each kind across every QING, as the game server read it from each window's first
## block hash (Net.weather_week). Offline, or a server that doesn't keep it: nothing is shown (never a made-up week).
func _show_week() -> void:
	if _week_box == null:
		return
	for c in _week_box.get_children():
		c.queue_free()
	var wk: Dictionary = Net.weather_week() if Net.has_method("weather_week") else {}
	_week_box.visible = not wk.is_empty() and not (wk["best"] as Dictionary).is_empty()
	if not _week_box.visible:
		return
	var n := int(wk["windows"])
	var e := int(wk["expected"])
	var k := _label("THE WEEK SO FAR · %s" % ("strongest of each" if n == e else "%d of %d half hours read" % [n, e]), "MutedLabel", DeepFieldTheme.FS_CAPTION, false)
	k.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	k.tooltip_text = "%s.\nThe strongest of each kind across every QING, decided by each half hour's first block hash; the game server read them once each window was over. Next week's weather doesn't exist yet: its blocks aren't mined." % WeatherWeek.header(wk)
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	_week_box.add_child(k)
	for kind in WeatherWeek.KINDS:
		var b: Dictionary = wk["best"].get(kind, {})
		if b.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_week_box.add_child(row)
		var nm := String(b["name"]) if String(b["name"]) != "" else NetProto.short_wallet(String(b["qing"]))
		var l := _label("%s · %s · %d%% ~%s" % [WeatherForecast.name_of(kind, true), nm, int(b["strength"]) / 10, WeatherForecast.minutes(int(b["blocks"]))],
			"MonoLabel", DeepFieldTheme.FS_CAPTION, false)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = "The strongest %s this week: %s\nDecided by block %s's hash (%s…) · %s this week" % [WeatherForecast.name_of(kind),
			WeatherWeek.line(kind, b), TokenFormat.group(str(int(b["deciding"]))), String(b["hash"]).left(14), TokenFormat.group(str(int(wk["counts"].get(kind, 0))))]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.add_theme_color_override("font_color", WeatherForecast.COLORS.get(kind, Color("#ffe9b0")))
		row.add_child(l)
		var go := Button.new()
		go.text = "Go"
		go.tooltip_text = "Warp to %s" % nm
		go.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		var addr := String(b["qing"])
		go.pressed.connect(func(): Warp.to(get_tree(), addr))
		row.add_child(go)


func _sync_featured() -> void:
	if _featured == null:
		return
	_featured.visible = true  # it lives in the summary's scrolling column now: room for it beside the away card


## NEXT: the step the beginning levels ask for now (Levels), or the next move past them; hidden when all are done.
func _refresh_next(lf: Dictionary, lu, mv: Dictionary) -> void:
	if _next == null:
		return
	_next_args = [lf, lu, mv]
	if _next_raise:
		_next_raise.visible = false
	# WP 21.7: once the qingdom is open, the goal is a town: yours when a Su raises it, else the closest to rising.
	if lu == true:
		var rt := _raise_target()
		if not rt.is_empty():
			var r: Dictionary = rt["rise"]
			var pn: Dictionary = PlayPath.of(lf, mv["facts"])["next"]
			var lvl := ("chapter %d, %s" % [int(pn["chapter"]), String(pn["title"])]) if not pn.is_empty() else ""
			_next.visible = true
			_next_title.text = "RAISE A TOWN  ·  %s" % SeasonRace.short_name(String(rt["name"]), 24).to_upper()
			_next_plain.text = "%s. A Su there adds Ω to the town and to your own bar there; stoke it in one signature.%s" % [
				TownRise.line(r, String(rt["name"])), ("\nAfter that, your path: " + lvl) if lvl != "" else ""]
			_next_plain.tooltip_text = "%s\nHypobar from the development snapshot, Ω from the latest read of every QING's Fornax." % TownRise.detail(r)
			_next_plain.mouse_filter = Control.MOUSE_FILTER_PASS
			_wallet_check.visible = false
			if _next_raise:
				_next_raise.text = "Go to %s" % SeasonRace.short_name(String(rt["name"]), 22)
				_next_raise.visible = true
				_next_raise_to = String(rt["address"])
			if _next_go:
				_next_go.text = "Your path…"
			return
	# WP 22.4: the next step on the path (PlayPath: the chapter you are in, its first step not done).
	var path := PlayPath.of(lf, mv["facts"])
	var step: Dictionary = path["next"]
	var where := ("chapter %d of %d · %s" % [int(step["chapter"]), path["chapters"].size(), String(step["chapter_title"])]) if not step.is_empty() else ""
	_next.visible = not step.is_empty()
	if step.is_empty():
		return
	_next_title.text = "%s  ·  %s" % [String(step["title"]).to_upper(), where.to_lower()]
	_next_plain.text = String(step["plain"])
	_next_plain.tooltip_text = String(step["call"])
	_next_plain.mouse_filter = Control.MOUSE_FILTER_PASS
	_wallet_check.visible = lu != true  # once the qingdom is open, the wallet check has done its job
	if _next_go:
		_next_go.text = "Begin in the Nothing…" if Levels.is_new(lf) else "Beginning levels…"


## The right column's width follows the window: as wide as RIGHT_W where there is room, never under the doors.
func _layout() -> void:
	if _right_scroll == null or _left == null:
		return
	var vw := size.x
	var left_end := _left.position.x + _left.size.x
	var margin := 112.0 if vw >= 1700.0 else 40.0
	var w := clampf(vw - left_end - 48.0 - margin, 420.0, float(RIGHT_W))
	_right_scroll.offset_left = -margin - w
	_right_scroll.offset_right = -margin
	_right_scroll.offset_top = 92.0
	_right_scroll.offset_bottom = -112.0  # above the status strip
	_fit_left()
	_right.custom_minimum_size = Vector2(w - 14.0, 0)  # room for the scroll bar
	for c in [_path, _daily_board, _look]:
		if c != null:
			c.custom_minimum_size = Vector2(w - 14.0, 0)


## The doors' column ends above the status strip (its top is STRIP_TOP over the bottom). On a short window (720 px)
## it folds, in turn, the lede, the gap and the kicker, then sets the title smaller, until the last row of buttons fits.
const STRIP_TOP := 106.0
const TITLE_PX := 104
const TITLE_SHORT_PX := 64


func _fit_left() -> void:
	if _left == null or _folds.size() < 4 or size.y <= 0.0:
		return
	var room := size.y - STRIP_TOP - _left.position.y
	var title: Label = _folds[3]
	for k in 5:  # k = how many steps are folded
		for i in 3:
			_folds[i].visible = i >= k
		title.add_theme_font_size_override("font_size", TITLE_SHORT_PX if k >= 4 else TITLE_PX)
		if _left.get_combined_minimum_size().y <= room:
			break
	_left.reset_size()  # a Control never shrinks to a smaller minimum by itself


## "While you were away" (Alerts): reading → the card → hidden once dismissed. The sky's
## QING card steps aside while it shows, so the column can hold it.
func _refresh_away() -> void:
	if _away == null:
		return
	_away.set_card("hidden" if Alerts.away_dismissed else Alerts.away_state, Alerts.away_card)
	_sync_featured()
	if _sum_qings:
		_sum_qings.visible = not _away.visible  # the card names your QINGs (click to warp); room for both


func _on_leads(lost: Array, gained: Array, block: int) -> void:
	var parts: PackedStringArray = []
	for a in lost:
		parts.append("lost the lead at %s" % String(Registry.get_territory(a).get("name", a)))
	for a in gained:
		parts.append("took the lead at %s" % String(Registry.get_territory(a).get("name", a)))
	_lead_news = "Since you were last here (block %d): %s." % [block, "; ".join(parts)]
	_refresh_news()


## The news grows up from the strip; the doors (and today's challenge) grow down from the top.
## On a short canvas the news keeps only the lines that fit under them.
func _fit_news() -> void:
	if _news == null or _left == null:
		return
	var line_h := maxf(1.0, float(_news.get_line_height()))
	var bottom := size.y + _news.offset_bottom  # anchored to the bottom: its lowest line stays here
	var room := bottom - (_left.position.y + _left.get_combined_minimum_size().y) - 8.0
	var lines := int(floor(room / line_h))
	_news.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_news.max_lines_visible = lines if lines < _news.get_line_count() else -1
	_news.visible = lines >= 1


## Who you are: your package (Qingdom.player), the LAU's once it is read, the wallet's when there is none; "—"
## while reading or when the read failed (never a guess in place of a LAU not read yet).
func _show_sum_emblem(w: String, ps: PlayerState) -> void:
	var k = null
	if ps != null and ps.ok and ps.error == "":
		k = Qingdom.player(ps.lau if ps.has_lau() else "", w)
	_sum_emblem.apply(k)
	_sum_emblem.tooltip_text = SpecimenPlate.how(k, ("Your LAU %s" % ps.lau) if k != null and ps.has_lau() else "Your wallet %s" % w,
		"(the address mod 953,467,954,114,363)")


func _read_head() -> void:
	await Chain.refresh_head()
	_refresh_strip()


## A -s tool (screenshots, probes): no first-run panel opens by itself.
static func _tool_run() -> bool:
	return not OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless"


func _process(delta: float) -> void:
	_t += delta
	_info_t += delta
	if _info_t >= INFO_EVERY_S:
		_info_t = 0.0
		Net.ask_info()
	_weather_t += delta
	if _weather_t >= WEATHER_EVERY_S:
		_weather_t = 0.0
		_refresh_weather()
		if not WireRead.fresh():
			_refresh_talk()
		if not SeasonRaceRead.fresh():
			_refresh_race()
		if not LandRushRead.fresh():
			_refresh_rush()
	_fit_news()
	if _globe and globe_spin:
		_globe.rotation.y = _t * 0.025
	_head_timer += delta
	if _head_timer > 10.0:
		_head_timer = 0.0
		_read_head()


## WP 28.4: the keeps on the globe, once KeepRead has them (nothing before WORLD is live).
func _mark_keeps() -> void:
	var kr: Dictionary = await KeepRead.read()
	if is_inside_tree() and _globe != null and bool(kr.get("ok", false)):
		_globe.set_keeps(kr["keeps"])
