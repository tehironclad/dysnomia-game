extends PlaceBase
## The Void: one board for everyone (Fomalhaute's LogEvent lines, written by
## LAU.Chat). You stand on a glass platform in open space with the monolith at
## its heart; the lines drift around you in slow rings, the newest closest and
## brightest, each with its block. Echoes of the latest speakers stand at the
## rim. A portal at the edge takes you back to the territory you came from.
## The seal (WP 9.4) stands off to the left: nine symbols round an ouroboros, pick the right three.
## The terminal (WP 9.8) stands off to the right: seven scenes, one per layer of the contracts.
## Her Auncient Court floats off the back-left: her five clockwork stuffed bears (AuncientCourt).
## Her Antikythera hangs under the glass (AntikytheraMachine): a crank on the platform turns its nine wheels with your
## numbers; a glass lift at the rim goes down to the deck among its chambers.

const PLATFORM_R := 9.0
## radius, height, how many lines. Four a ring, each ring turned a third of a step from the last, so the twelve
## newest lines stand every 30° round the platform at three heights and never stack on one another from the middle
## (2026-12-04: 24 lines on 6/8/10 overlapped and ran under the HUD).
const RINGS := [[12.5, 2.4, 4], [19.0, 4.8, 4], [27.0, 7.8, 4]]
const LINE_CHARS := 84  ## a line's text is cut at a word before this, with "…"

var _line_nodes: Array = []  # Label3D, newest first
var _spin := 0.0
var _ring_root: Node3D
var _mono: VoidMonolith
const SEAL_AT := Vector3(-5.6, 0, 1.2)
const SEAL_REACH := 2.2
const SEAL_REVEAL := "It opens. Behind it: every LAU.Chat line ever written stays in Fomalhaute's logs, for everyone."
var _seal_ring: MeshInstance3D
var _seal_panel: SealPanel
var _near_seal := false
const TERMINAL_AT := Vector3(5.6, 0, 1.2)
## Her Auncient Court (AuncientCourt): floating off the platform's back-left, facing its centre.
const COURT_AT := Vector3(-7.6, 0.4, -8.4)
const GROWL_STONE_AT := Vector3(-3.67, 0.0, 5.24)  ## WP 26.7: the growl stone, 6.4 m out at 125° (between the exit and the seal)
var court: AuncientCourt
var _fiction: FictionPanel
var _near_terminal := false
var machine: AntikytheraMachine
var _spot := ""            ## seal | terminal | crank | lift_down | lift_up | lift_call | ""
var _riding := false
var _ride_t := 0.0
var _ride_down := true
var _ride_carry := false   ## the player rides (false: the lift comes to them empty)
var _head_t := 0.0
const LIFT_GAP := [14, 15]  ## the rail segments left out at her machine's lift (160°)
const BRIDGE_GAP := [0]     ## WP 26.2: the rail segment left out at the bridge to the Dust Arena (east, 0°)


func _ready() -> void:
	floor_y = 0.0
	if GameManager.territory_name == "" and GameManager.territory_address != "":
		GameManager.territory_name = String(Registry.get_territory(GameManager.territory_address).get("name", ""))
	_environment()
	_platform()
	_mono = VoidMonolith.new()
	_mono.name = "Monolith"
	add_child(_mono)
	_mono.build()
	_mono.position = Vector3(0, 0, -3)
	_portal()
	_ring_root = Node3D.new()
	add_child(_ring_root)
	_collisions()
	exit_at = Vector3(0, 0, PLATFORM_R - 1.2)
	setup_player(Vector3(0, 0.1, 3.5), 0.0)
	add_door("curtain", 2.9, 2.9, Vector3(0, 0.25, PLATFORM_R - 0.4), DeepFieldTheme.ICE, true, false)  # open space: no wall to stop the camera at
	exit_radius = 2.0
	setup_hud("THE VOID")
	info_label.text = "One board for everyone: Fomalhaute's lines from block %d, written by LAU.Chat. Reading…" % Contracts.VOID_CHAT_FROM_BLOCK
	setup_chat("void", {})
	_build_seal()
	_build_terminal()
	_build_dust()
	court = AuncientCourt.new()
	court.name = "Court"
	court.position = COURT_AT
	court.rotation.y = atan2(-COURT_AT.x, -COURT_AT.z)
	court.scale = Vector3.ONE * 1.3
	add_child(court)
	court.build(DisplayServer.get_name() == "headless")
	growl_stone = GrowlStone.new()  # WP 26.7: where bears growl aloud
	add_child(growl_stone)
	growl_stone.build()
	growl_stone.position = GROWL_STONE_AT
	growl_stone.rotation.y = atan2(-GROWL_STONE_AT.x, -GROWL_STONE_AT.z)  # faces the platform's centre
	var net_node := get_node_or_null("/root/Net")
	if net_node and net_node.has_signal("growl_heard"):
		net_node.growl_heard.connect(func(d): if is_instance_valid(growl_stone):
			growl_stone.hear(String(d.get("n", "")), String(d["lesson"]), int(d["acc"]), d.get("duet", {})))
	for a in OS.get_cmdline_user_args():
		if Levels.tool_run() and a.begins_with("--growl-stone"):  # WP 26.7 stills (PREVIEW: made-up bears, labelled)
			_tool_growl_stone.call_deferred(a.get_slice("=", 1) if a.contains("=") else "board")
	court_floor = CourtFloor.new()  # WP 26.5: the dance floor before the bears
	court_floor.name = "DanceFloor"
	court.add_child(court_floor)
	court_floor.build(court)
	machine = AntikytheraMachine.new()
	add_child(machine)
	machine.build(QfnPackage.of(Registry.get_territory(GameManager.territory_address)).get("edo"))
	# WP 27.2: this season's best pairs beside the dance floor (this song's tempo) and on the MONIAC's deck.
	var dv := GhostBook.dance_variant(QfnPackage.of(Registry.get_territory(GameManager.territory_address)).get("edo"))
	PairBoard.hang(court_floor, "dance2", dv, "%d beats a minute" % (90 + 2 * dv),
		Vector3(-4.9, court_floor.floor_y + 1.5, -0.8), Vector3(0.0, court_floor.floor_y + 2.6, CourtFloor.STAND_Z + 3.4),
		Vector2(2.7, 2.2))
	PairBoard.hang(machine, "moniac2", 0, "", Vector3(3.3, AntikytheraMachine.DECK_Y + 1.0, 3.4),
		Vector3(0.0, AntikytheraMachine.DECK_Y + 2.3, 9.0), Vector2(2.2, 1.7))
	# WP 27.3: who waits for a partner on the floor (the second dancer's place) and on the deck.
	OpenSeatMark.place(court_floor, "dance2", Vector3(CourtFloor.stand_x(1, 2), court_floor.floor_y, CourtFloor.STAND_Z))
	OpenSeatMark.place(machine, "moniac2", Vector3(-1.6, AntikytheraMachine.DECK_Y, 6.2))
	_build_descent()
	Session.changed.connect(_wind_court)
	_wind_court()
	for a in OS.get_cmdline_user_args():
		if Levels.tool_run() and a.begins_with("--her="):  # tools' stills: her MONIAC, her bears' dance or her Court's desk
			if a.substr(6) == "court_desk":
				open_court_desk.call_deferred()
			else:
				open_her_game.call_deferred(a.substr(6))
	for a in OS.get_cmdline_user_args():
		if Levels.tool_run() and a.begins_with("--dust"):  # WP 26.2 stills: --dust[=pick|fight|over] (the demo's hands, PREVIEW)
			_tool_dust.call_deferred(a.get_slice("=", 1) if a.contains("=") else "pick")
	var seat_kind := Invites.take_seat(String(GameManager.territory_address))
	if seat_kind == "dust":  # WP 26.2: arrived for a Dust Arena match
		walk_to_dust.call_deferred()
	elif seat_kind == "moniac2":  # WP 26.4: arrived for a MONIAC run for two
		moniac_for_invite.call_deferred(1.6)
	elif seat_kind == "dance2":  # WP 26.5: arrived for a dance for two
		dance_for_invite.call_deferred(1.6)
	for a in OS.get_cmdline_user_args():
		if Levels.tool_run() and a.begins_with("--dance"):  # WP 26.5 stills: --dance[=play|net] (the demo's feet, PREVIEW)
			_tool_dance.call_deferred(a.get_slice("=", 1) if a.contains("=") else "play")
	for a in OS.get_cmdline_user_args():
		if Levels.tool_run() and a.begins_with("--moniac"):  # WP 26.4 stills: --moniac[=play|net] (the demo's hands, PREVIEW)
			_tool_moniac.call_deferred(a.get_slice("=", 1) if a.contains("=") else "play")
	if OS.get_cmdline_user_args().has("--crank"):
		_auto_crank.call_deferred()
	if OS.get_cmdline_user_args().has("--descent"):  # tools: ride her descent from the deck (live reads), quickly
		_tool_descent.call_deferred()
	var rim: Array = []
	for i in SpeakerEchoes.MAX:
		var a := deg_to_rad(lerpf(254.0, 320.0, float(i) / float(SpeakerEchoes.MAX - 1)))  # clear of her crank (202°), the Court's dance floor (≈ 210°–246°, WP 26.5) and the Saros dial (338°)
		var at := Vector3(cos(a) * (PLATFORM_R - 1.6), 0.0, sin(a) * (PLATFORM_R - 1.6))
		rim.append(Transform3D(Basis.looking_at(-at, Vector3.UP, true), at))
	echoes.spots = rim
	chat_ctl.lines_changed.connect(func(ls, _f): info_label.text = "One board for everyone: %d lines read from Fomalhaute's logs. Names are not unique: ✓ OG and ⚠ imposter compare the speaker's Aura." % ls.size())
	_apply_view()


## Fixed views for tools/screenshot.gd: --view=court.
const VIEWS := {"court": [Vector3(-3.4, 2.4, -3.6), Vector3(-9.6, 1.6, -11.0)],
	"growl_stone": [Vector3(-1.5, 2.3, 2.2), Vector3(-3.67, 1.7, 5.24)],
	"top": [Vector3(0.0, 60.0, 0.01), Vector3(0.0, 0.0, 0.0)],
	"antikythera": [Vector3(1.5, -3.6, 8.5), Vector3(-1.0, -2.9, -3.0)],
	"antikythera_deck": [Vector3(-9.0, -3.4, 5.5), Vector3(-3.5, -3.0, -3.5)],
	"antikythera_top": [Vector3(0.0, 4.2, 6.5), Vector3(0.0, -2.4, -2.5)],
	"crank": [Vector3(-2.2, 1.9, 1.4), Vector3(-4.85, 0.6, -2.0)]}


func _apply_view() -> void:
	var view := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
	if not VIEWS.has(view):
		return
	var cam := Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
	cam.current = true


func _environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/void_sky.gdshader")
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.4, 0.7)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 1.1
	e.glow_bloom = 0.15
	e.fog_enabled = true
	e.fog_light_color = Color(0.08, 0.05, 0.16)
	e.fog_density = 0.012
	e.fog_sky_affect = 0.0
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, 30, 0)
	key.light_energy = 0.4
	key.light_color = Color(0.7, 0.65, 1.0)
	add_child(key)
	Config.register_scene(e, key)
	var under := OmniLight3D.new()
	under.position = Vector3(0, -2.0, 0)
	under.omni_range = 18.0
	under.light_color = Color(0.5, 0.3, 1.0)
	under.light_energy = 2.0
	add_child(under)
	# Motes drifting up from the abyss.
	var motes := GPUParticles3D.new()
	motes.amount = Shares.particles(400)
	motes.lifetime = 14.0
	motes.preprocess = 14.0
	motes.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(35, 2, 35)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 15.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3.ZERO
	motes.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.7, 0.6, 1.0)
	dm.emission_enabled = true
	dm.emission = Color(0.7, 0.6, 1.0)
	dm.emission_energy_multiplier = 2.0
	dot.material = dm
	motes.draw_pass_1 = dot
	motes.position = Vector3(0, -25, 0)
	add_child(motes)


func _platform() -> void:
	var disc := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = PLATFORM_R
	c.bottom_radius = PLATFORM_R * 0.92
	c.height = 0.4
	c.radial_segments = 64
	disc.mesh = c
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.04, 0.035, 0.07, 0.5)  # clearer since 2026-12-06: her Antikythera turns under it
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.6
	glass.roughness = 0.08
	glass.rim_enabled = true
	glass.rim = 0.6
	disc.material_override = glass
	disc.position = Vector3(0, -0.2, 0)
	add_child(disc)
	var rim := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = PLATFORM_R - 0.06
	t.outer_radius = PLATFORM_R + 0.06
	t.rings = 96
	rim.mesh = t
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.6, 0.5, 1.0)
	rm.emission_enabled = true
	rm.emission = Color(0.6, 0.5, 1.0)
	rm.emission_energy_multiplier = 2.4
	rim.material_override = rm
	add_child(rim)
	# Concentric etched rings on the glass.
	for r in [3.0, 5.5]:
		var ring := MeshInstance3D.new()
		var tt := TorusMesh.new()
		tt.inner_radius = r - 0.02
		tt.outer_radius = r + 0.02
		tt.rings = 64
		ring.mesh = tt
		var m := rm.duplicate() as StandardMaterial3D
		m.emission_energy_multiplier = 0.7
		ring.material_override = m
		ring.position.y = 0.01
		add_child(ring)


func _portal() -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.45
	t.outer_radius = 1.6
	t.rings = 64
	ring.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = DeepFieldTheme.ICE
	m.emission_enabled = true
	m.emission = DeepFieldTheme.ICE
	m.emission_energy_multiplier = 2.5
	ring.material_override = m
	ring.rotation_degrees.x = 90.0
	ring.position = Vector3(0, 1.7, PLATFORM_R - 0.4)
	add_child(ring)
	var lab := Label3D.new()
	lab.text = "BACK TO %s" % GameManager.territory_name.to_upper()
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 36
	lab.pixel_size = 0.01
	lab.position = Vector3(0, 3.6, PLATFORM_R - 0.4)
	lab.rotation_degrees.y = 180.0
	lab.modulate = DeepFieldTheme.ICE
	add_child(lab)


func on_lines(lines: Array, _fresh: Array) -> void:
	for n in _line_nodes:
		(n as Node).queue_free()
	_line_nodes.clear()
	if not lines.is_empty():
		_mono.show_line(lines[-1])
	var shown := 0
	for ring in RINGS:
		shown += int(ring[2])
	var newest: Array = lines.slice(maxi(0, lines.size() - shown))
	newest.reverse()
	var idx := 0
	for ri in RINGS.size():
		var ring: Array = RINGS[ri]
		var r: float = ring[0]
		var h: float = ring[1]
		var n: int = ring[2]
		for k in n:
			if idx >= newest.size():
				return
			var l: Dictionary = newest[idx]
			var a := TAU * (float(k) + float(ri) / float(RINGS.size())) / float(n)
			var lab := Label3D.new()
			lab.font = DeepFieldTheme.mono_font()
			lab.font_size = 30
			lab.pixel_size = 0.006 + r * 0.00035
			lab.width = 520.0
			lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.outline_size = 8
			lab.outline_modulate = Color(0, 0, 0, 0.7)
			var fade := 1.0 - float(idx) / float(shown + 4)
			lab.modulate = Color(0.78, 0.72, 1.0, clampf(fade, 0.25, 1.0))
			var badge := " ✓" if l.get("badge", "") == "og" else (" ⚠" if l.get("badge", "") == "imposter" else "")
			lab.text = "%s%s\n%s\nblock %d" % [l["name"] if l["name"] != "" else "?", badge, ChatLines.clean_text(String(l["text"]), LINE_CHARS), l["block"]]
			lab.position = Vector3(cos(a) * r, h, sin(a) * r)
			_ring_root.add_child(lab)
			_line_nodes.append(lab)
			idx += 1



func _process(delta: float) -> void:
	super._process(delta)
	_spin += delta * 0.025
	if _ring_root:
		_ring_root.rotation.y = _spin
	if _seal_ring:
		_seal_ring.rotation.z = _spin * 4.0
	_head_t -= delta
	if _head_t <= 0.0 and machine:
		_head_t = 10.0
		_tick_head()
	if _riding:
		_ride_tick(delta)
		return
	if _descending:
		_descent_tick(delta)
		return
	if player == null or _side_open() or (chat_ctl and chat_ctl.is_open()) or _near_exit:
		return
	var s := _spot_at(player.global_position)
	_near_seal = s == "seal"
	_near_terminal = s == "terminal"
	if s != _spot:
		_spot = s
		var k := ControlsHelp.key_of("interact")
		var t := ""
		match s:
			"seal": t = "%s  read the seal" % k
			"terminal": t = "%s  use the terminal" % k
			"crank": t = "%s  turn the Antikythera's crank: your nine numbers, one block" % k
			"lift_down": t = "%s  lift down into the machine" % k
			"lift_up": t = "%s  lift up to the platform  ·  %s  on down: the eight landings" % [k, ControlsHelp.key_of("bar_menu")]
			"lift_call": t = "%s  call the lift" % k
			"moniac": t = "%s  work the MONIAC's valves: bring the chambers to their heads" % k
			"court": t = "%s  the Court: wind the bears, the Judge's Beat, dance, growl lessons" % k
			"dance": t = "%s  dance for the Court: strike each bear's note on the line" % k
			"growl_stone": t = "%s  the growl stone: your bear growls aloud here (a duet: two of you, one lesson)" % k
			"dust": t = "%s  the Dust Arena: pick two lines of the board, then fight for one on the floor" % k
		PromptFade.set_text(prompt_label, t)


var _her: HerGamePanel
var _desk: CourtDesk


## Her Court's desk (LEARNINGS §65): her singers wound by your Beat holdings, the Judge's real Beat, the free dance.
func open_court_desk() -> CourtDesk:
	if _desk != null and is_instance_valid(_desk):
		return _desk
	var q: Dictionary = Registry.get_territory(GameManager.territory_address)
	_desk = CourtDesk.new()
	_desk.court = court
	_desk.waat = String(q.get("waat", "")) if String(q.get("waat", "")) != "" else BigInt.to_decimal(BigInt.from_hex(Contracts.PHOBOS_WAAT))
	_desk.open_dance = func(): use_dance()  # WP 26.5: on the floor before the bears (WP 27.1: or with a ghost)
	_desk.open_growl = func(): open_growl()
	_desk.open_breeder = func(): walk_then(DustFloor.LECTERN_AT, 1.2, func(): open_dust(), "the Dust Arena")  # WP 26.2: the breeder stands on the floor
	_desk.hold = _hold_until
	get_tree().root.add_child(_desk)
	PromptFade.set_text(prompt_label, "")
	_hold_until(_desk.closed)
	return _desk


## The player waits until `sig` fires (an overlay's closed, with or without a score).
func _hold_until(sig: Signal) -> void:
	if player == null:
		return
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sig.connect(func(_s = 0):
		if player and not ((_desk != null and is_instance_valid(_desk) and not _desk.is_queued_for_deletion()) or (_her != null and is_instance_valid(_her))):
			player.process_mode = Node.PROCESS_MODE_INHERIT, CONNECT_ONE_SHOT)


## Her singers follow your Beat holdings as read (Session.readiness; unread stills none).
func _wind_court() -> void:
	if court == null:
		return
	var rd: Readiness = Session.readiness
	for i in ReactorMoves.SINGERS:
		var v: Dictionary = rd.holdings.get(String(ReactorMoves.SINGERS[i]), {}) if rd else {}
		court.set_wound(i, String(v.get("verdict", "")), String(v.get("detail", "")))


## Her MONIAC (on the deck) or her clockwork bears (the Court): a HerGamePanel over the place (LEARNINGS §64).
## Her Growl Teacher at her Court (WP 25.1); the player waits while it is open.
## WP 26.7: the Growl Teacher at the stone, on the lesson of the hour: "Growl aloud here".
func open_growl_stone(still := false) -> GrowlPanel:
	PromptFade.set_text(prompt_label, "")
	var lid := String(GrowlLessons.LESSONS[growl_stone.lesson]["id"]) if growl_stone and growl_stone.lesson >= 0 else ""
	var g := GrowlPanel.open_for(get_tree(), lid, still, true)
	g.growled.connect(func(l, _p, acc, why):
		if why != "" and growl_stone:  # it stayed on this computer: the stone still shows it
			growl_stone.hear("you (here only)", l, acc))
	_hold_until(g.closed)
	return g


func _tool_growl_stone(phase: String) -> void:
	await get_tree().create_timer(0.5).timeout
	growl_stone.hear("PREVIEW · a bear", "purr", 88)
	growl_stone.hear("PREVIEW · bear A", "snarl", 96)
	growl_stone.hear("PREVIEW · bear B", "snarl", 94, {"n": "PREVIEW · bear A", "acc": 96})
	if phase == "panel":
		open_growl_stone(true)


func open_growl() -> GrowlPanel:
	PromptFade.set_text(prompt_label, "")
	var g := GrowlPanel.open_for(get_tree())
	_hold_until(g.closed)
	return g


## The Dust Arena (WP 26.2): the breeder's battle on a floor east of the deck; the lectern by the bridge opens it.
var dust_floor: DustFloor
var _moniac: MoniacRoomPlay
var _dance: DanceFloorPlay
var court_floor: CourtFloor
var growl_stone: GrowlStone
var _dust: DustPlay


func _build_dust() -> void:
	dust_floor = DustFloor.new()
	add_child(dust_floor)
	dust_floor.build(Color("#67e8f9"))


## A Dust Arena match accepted (Invites.go_to_table): to the lectern, then the arena opens on your match.
func walk_to_dust() -> void:
	await get_tree().create_timer(1.6).timeout  # the walk in through the door first
	if not is_inside_tree():
		return
	print("[Dust] your match: the arena opens")
	open_dust()


func _tool_dust(phase: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:  # the board's lines are read first (the parents)
		var f := room_feed()
		if f and f.lines.filter(func(l): return ChatLines.is_chain_shaped(l)).size() >= 2:
			break
		await get_tree().process_frame
	var d := open_dust(true)
	await get_tree().process_frame
	match phase:
		"fight": d.preview_fight(70)
		"over": d.preview_fight(30000)
		"net": d.preview_net(300)
		"net_over": d.preview_net(20000)


func open_dust(still := false) -> DustPlay:
	if _dust != null and is_instance_valid(_dust):
		return _dust
	PromptFade.set_text(prompt_label, "")
	_dust = DustPlay.new()
	_dust.place = self
	_dust.floor3 = dust_floor
	_dust.preview = still
	get_tree().root.add_child(_dust)
	_hold_until(_dust.closed)
	return _dust


## WP 26.5: the Court's dance floor: walk to your place on the strike line, then dance (alone: BearPanel's song; for two:
## your match, DanceNetRun). `walk`: false for tools (the player is put there).
## WP 27.1: Use on the floor: dance alone, or (with ghosts kept by the game server for this song) with a ghost partner.
func use_dance() -> void:
	var q: Dictionary = Registry.get_territory(GameManager.territory_address)
	var v := GhostBook.dance_variant(QfnPackage.of(q).get("edo") if not q.is_empty() else null)
	GhostPartner.choose(self, "dance2", v, "The Court's dance floor", func(): open_dance_floor(),
		func(g: Dictionary): open_dance_floor("", true, g))


## WP 27.1: Use on the deck: the MONIAC alone, or with a ghost partner.
func use_moniac() -> void:
	GhostPartner.choose(self, "moniac2", 0, "The MONIAC deck", func(): open_moniac(), func(g: Dictionary): open_moniac("", g))


func open_dance_floor(match_id := "", walk := true, ghost: Dictionary = {}) -> DanceFloorPlay:
	if court_floor == null or (_dance != null and is_instance_valid(_dance)):
		return _dance
	var q: Dictionary = Registry.get_territory(GameManager.territory_address)
	var addr := String(q.get("address", "")).to_lower()
	var d := DanceFloorPlay.new()
	d.place = self
	d.floor3 = court_floor
	d.match_id = match_id
	d.ghost = ghost
	d.edo = QfnPackage.of(q).get("edo") if not q.is_empty() else null
	d.hide_layers = [hud_layer] if hud_layer else []
	if match_id == "" and ghost.is_empty():
		var b := BearPanel.new()
		b.title = "CLOCKWORK BEARS"
		b.accent = Color("#ef4444")
		b.edo = d.edo
		b.seed = (addr + DailyChallenge.day_of(int(Time.get_unix_time_from_system()))).hash()  # one song a day here
		var rd: Readiness = Session.readiness  # wound bears' lanes score double (LEARNINGS §65): holdings read "ok" only
		for i in 4:
			var key := String(ReactorMoves.SINGERS.get(BearDance.LANES[i], ""))
			b.fed[i] = rd != null and String(rd.holdings.get(key, {}).get("verdict", "")) == "ok"
		b.best_key = addr
		d.panel = b
	_dance = d
	var k := 0
	var n := 1
	if match_id != "":
		var m := Invites.match_dict(match_id)
		n = 2
		k = maxi(0, (m.get("players", []) as Array).find(Invites.me()))
	elif not ghost.is_empty():
		n = 2
		k = 1 - int(ghost.get("role", 0))
	var at := court_floor.stand(k, n)
	var go := func():
		start_dancing(at, court_floor.facing())
		get_tree().root.add_child(d)
		_hold_until(d.closed)
	PromptFade.set_text(prompt_label, "")
	if walk and player and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > 0.5:
		walk_then(at, 0.35, go, "the dance floor")
	else:
		go.call()
	return d


## WP 26.5: your avatar on the line, facing the bears, dancing (held: the Dance clip goes out as the anim byte, so others
## online see it); the player is held still, the model keeps moving.
func start_dancing(at: Vector3, face: Vector3) -> void:
	if player == null:
		return
	player.global_position = Vector3(at.x, player.global_position.y, at.z) if player.global_position.distance_to(at) < 1.0 else player.global_position
	var model := player.get_node_or_null("PlayerModel") as Node3D
	if model:
		var dir := face - model.global_position
		model.global_rotation.y = atan2(dir.x, dir.z)
		model.process_mode = Node.PROCESS_MODE_ALWAYS
		model.set("hold_clip", "Dance")
	var em := player.get_node_or_null("Emotes")
	if em:
		em.set("current", "emote_dance")


func stop_dancing() -> void:
	if player == null:
		return
	var model := player.get_node_or_null("PlayerModel") as Node3D
	if model:
		model.set("hold_clip", "")
		model.process_mode = Node.PROCESS_MODE_INHERIT
	var em := player.get_node_or_null("Emotes")
	if em:
		em.set("current", "")


## WP 26.5: your dance for two (Invites.go_to_table) opens on the floor.
func dance_for_invite(wait_s := 0.0) -> void:
	if wait_s > 0.0:
		await get_tree().create_timer(wait_s).timeout  # the walk in through the door first
	if not is_inside_tree():
		return
	var m := Invites.table_match(String(GameManager.territory_address), "dance2", Invites.me())
	if m.is_empty():
		return
	print("[Dance] your dance for two: the floor opens")
	open_dance_floor(String(m["id"]))


func _tool_dance(phase: String) -> void:
	await get_tree().create_timer(0.5).timeout
	if player:
		var at := court_floor.stand(0 if phase == "net" else 0, 2 if phase == "net" else 1)
		player.global_position = Vector3(at.x, player.global_position.y, at.z)
	if phase == "net":
		var r := open_dance_floor("preview", false)
		await get_tree().process_frame
		r.preview_net(1500)
		return
	var r2 := open_dance_floor("", false)
	await get_tree().process_frame
	r2.panel.preview_run()
	r2.panel.set_process(false)
	r2.floor3.strike(1, "perfect")
	r2._say("PERFECT")


## WP 26.4: the MONIAC worked on its deck: the camera off the deck's edge, the water in her chambers' glass, the wheels.
func open_moniac(match_id := "", ghost: Dictionary = {}) -> MoniacRoomPlay:
	if machine == null or (_moniac != null and is_instance_valid(_moniac)):
		return _moniac
	var addr := String(Registry.get_territory(GameManager.territory_address).get("address", "")).to_lower()
	var r := MoniacRoomPlay.new()
	r.machine = machine
	r.match_id = match_id
	r.ghost = ghost
	r.hide_layers = [hud_layer] if hud_layer else []
	if match_id == "" and ghost.is_empty():
		var m := MoniacPanel.new()
		m.title = "MONIAC"
		m.accent = Color("#5fd3ff")
		m.seed = (addr + str(Time.get_ticks_msec())).hash()
		m.best_key = addr
		r.panel = m
	PromptFade.set_text(prompt_label, "")
	_moniac = r
	get_tree().root.add_child(r)
	_hold_until(r.closed)
	return r


## WP 26.4: your MONIAC run for two (Invites.go_to_table) opens on the deck.
func moniac_for_invite(wait_s := 0.0) -> void:
	if wait_s > 0.0:
		await get_tree().create_timer(wait_s).timeout  # the walk in through the door first
	if not is_inside_tree():
		return
	var m := Invites.table_match(String(GameManager.territory_address), "moniac2", Invites.me())
	if m.is_empty():
		return
	print("[MONIAC] your run for two: the deck opens")
	open_moniac(String(m["id"]))


func _tool_moniac(phase: String) -> void:
	await get_tree().create_timer(0.5).timeout
	if phase == "net":
		var r := open_moniac("preview")
		await get_tree().process_frame
		r.preview_net(700)
		return
	var r2 := open_moniac()
	await get_tree().process_frame
	r2.panel.preview_run()
	r2.panel.set_process(false)


## Her DNA breeder (WP 25.2): the parents are the Void board's own lines (her breeder bound its child to Room 10, the Void).
func open_breeder() -> BreederPanel:
	PromptFade.set_text(prompt_label, "")
	var b := BreederPanel.open_for(get_tree(), room_feed())
	b.post_to = func(line: String):  # the Void's own board (LAU.Chat): its panel opens with the child drafted; you send it
		if chat_ctl:
			chat_ctl.open()
			chat_ctl.chat.prefill(line)
	_hold_until(b.closed)
	return b


func open_her_game(which: String) -> HerGamePanel:
	if _her != null and is_instance_valid(_her):
		return _her
	var q: Dictionary = Registry.get_territory(GameManager.territory_address)
	var addr := String(q.get("address", "")).to_lower()
	if which == "moniac":
		var m := MoniacPanel.new()
		m.title = "MONIAC"
		m.accent = Color("#5fd3ff")
		m.seed = (addr + str(Time.get_ticks_msec())).hash()
		m.best_key = addr
		_her = m
	else:
		var b := BearPanel.new()
		b.title = "CLOCKWORK BEARS"
		b.accent = Color("#ef4444")
		b.edo = QfnPackage.of(q).get("edo") if not q.is_empty() else null
		b.seed = (addr + DailyChallenge.day_of(int(Time.get_unix_time_from_system()))).hash()  # one song a day here
		var rd: Readiness = Session.readiness  # wound bears' lanes score double (LEARNINGS §65): holdings read "ok" only
		for i in 4:
			var key := String(ReactorMoves.SINGERS.get(BearDance.LANES[i], ""))
			b.fed[i] = rd != null and String(rd.holdings.get(key, {}).get("verdict", "")) == "ok"
		b.best_key = addr
		_her = b
	get_tree().root.add_child(_her)
	PromptFade.set_text(prompt_label, "")
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED
		_her.closed.connect(func(_s): player.process_mode = Node.PROCESS_MODE_INHERIT)
	return _her


## What Use does where the player stands.
func _spot_at(p: Vector3) -> String:
	var xz := Vector2(p.x, p.z)
	if p.y > -1.0:
		if xz.distance_to(Vector2(SEAL_AT.x, SEAL_AT.z)) < SEAL_REACH:
			return "seal"
		if xz.distance_to(Vector2(TERMINAL_AT.x, TERMINAL_AT.z)) < SEAL_REACH:
			return "terminal"
		if machine and xz.distance_to(Vector2(machine.crank_at.x, machine.crank_at.z)) < AntikytheraMachine.CRANK_REACH:
			return "crank"
		if growl_stone and xz.distance_to(Vector2(GROWL_STONE_AT.x, GROWL_STONE_AT.z)) < GrowlStone.REACH:
			return "growl_stone"  # WP 26.7
		if court_floor and xz.distance_to(Vector2(court_floor.stand(0, 1).x, court_floor.stand(0, 1).z)) < 1.4:
			return "dance"  # WP 26.5: on the strike line
		if xz.distance_to(Vector2(COURT_AT.x, COURT_AT.z)) < 5.5:
			return "court"
		if dust_floor and xz.distance_to(Vector2(DustFloor.LECTERN_AT.x, DustFloor.LECTERN_AT.z)) < DustFloor.LECTERN_REACH:
			return "dust"
	if machine:
		var lc := machine.lift_centre()
		var d := xz.distance_to(Vector2(lc.x, lc.z))
		var up_here := p.y > -1.0
		if d < AntikytheraMachine.LIFT_PAD_R + (0.2 if not up_here else 0.0) or (up_here and d < AntikytheraMachine.LIFT_PAD_R + 1.4):
			if up_here:
				return "lift_down" if not machine.lift_down else "lift_call"
			return "lift_up" if machine.lift_down else "lift_call"
		if not up_here:
			return "moniac"  # on the deck among her chambers: her MONIAC, by hand
	return ""


# --- Her Antikythera: the crank, the lift, the head ---------------------------------------------

func _crank() -> void:
	if machine.busy:
		return
	var qing := String(GameManager.territory_address)
	var ps: PlayerState = Session.player
	if qing == "":
		machine.show_missing("come from a territory: the cascade runs at its QING")
		return
	if Session.wallet == "" or ps == null or not ps.has_lau():
		machine.show_missing("connect a wallet with a LAU (the cascade starts from your Soul)")
		return
	machine.start_crank()
	var res: Dictionary = await Cascade.read(Session.wallet, ps.lau, qing)
	if is_inside_tree():
		machine.turn(res)


## --crank (tools): turn it once the session's player is read (or say why not).
func _auto_crank() -> void:
	for i in 60:
		if Session.player != null and Session.player.has_lau():
			break
		await get_tree().create_timer(0.5).timeout
	_crank()


func _tick_head() -> void:
	var h: int = await Chain.refresh_head()
	if is_inside_tree() and machine:
		machine.set_head(h)


func _start_ride(down: bool, carry: bool) -> void:
	_riding = true
	_ride_t = 0.0
	_ride_down = down
	_ride_carry = carry
	_spot = "?"
	PromptFade.set_text(prompt_label, "")
	if carry:
		player.set_physics_process(false)
		player.velocity = Vector3.ZERO


func _ride_tick(delta: float) -> void:
	_ride_t += delta
	var h := -AntikytheraMachine.DECK_Y
	var T := LandmarkPlan.lift_duration(h)
	var d := LandmarkPlan.lift_travel(minf(_ride_t, T), h)
	var y := -d if _ride_down else -h + d
	var lc := machine.lift_centre()
	machine.lift.position = Vector3(lc.x, y, lc.z)
	if _ride_carry and is_instance_valid(player):
		var at := player.global_position
		var off := Vector2(at.x - lc.x, at.z - lc.z).limit_length(AntikytheraMachine.LIFT_PAD_R - 0.4)
		player.global_position = Vector3(lc.x + off.x, y + 0.12, lc.z + off.y)
	if _ride_t >= T:
		_riding = false
		machine.lift_down = _ride_down
		if _ride_carry:
			player.velocity = Vector3.ZERO
			player.set_physics_process(true)
			if _ride_down:
				info_label.text = "The Antikythera from below: nine wheels, the MONIAC chambers on their arbors. The plates say what turned each one."


# --- Her descent (WP 20.6, Descent): the lift on down under the deck, eight landings, one call each ---------------------

var shaft: DescentShaft
var _desc_panel: DescentPanel
var _descending := false
var _desc_phase := ""       ## down | read | wait | bottom | up
var _desc_k := -1           ## the landing the car is going to, or at
var _desc_from := 0.0
var _desc_to := 0.0
var _desc_t := 0.0
var _desc_block := -1       ## pinned when the lift sets off (-2 while asking)
var _desc_hops: Array = []
var _desc_yours := {}
var _desc_fast := false     ## tools: short legs
const DESC_PAUSE_S := 0.9


func _build_descent() -> void:
	shaft = DescentShaft.new()
	add_child(shaft)
	shaft.build(machine.lift_centre(), Edo22.tonic(QfnPackage.of(Registry.get_territory(GameManager.territory_address)).get("edo")))
	_desc_panel = DescentPanel.new()
	_panels.add_child(_desc_panel)
	_desc_panel.up.connect(_descent_up)
	_desc_panel.strike.connect(_descent_strike)


func _start_descent() -> void:
	_descending = true
	_desc_hops = []
	_desc_yours = {}
	_desc_block = -2
	shaft.reset()
	PromptFade.set_text(prompt_label, "")
	info_label.text = "Descent: VOID.Nu() → SIU … SHIO.Rod() → SHA. One call at each landing, all at the block pinned now."
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	_desc_leg(0)
	_desc_block = await DescentRead.head()


func _desc_leg(k: int) -> void:
	_desc_k = k
	_desc_from = machine.lift.position.y
	_desc_to = DescentShaft.landing_y(k)
	_desc_t = 0.0
	_desc_phase = "down"


func _desc_car(y: float) -> void:
	var lc := machine.lift_centre()
	machine.lift.position = Vector3(lc.x, y, lc.z)
	if is_instance_valid(player):
		var at := player.global_position
		var off := Vector2(at.x - lc.x, at.z - lc.z).limit_length(AntikytheraMachine.LIFT_PAD_R - 0.4)
		player.global_position = Vector3(lc.x + off.x, y + 0.12, lc.z + off.y)


func _descent_tick(delta: float) -> void:
	_desc_t += delta
	match _desc_phase:
		"down", "up":
			var h := absf(_desc_to - _desc_from)
			var T := 0.25 if _desc_fast else LandmarkPlan.lift_duration(h)
			var d := h * minf(_desc_t / T, 1.0) if _desc_fast else LandmarkPlan.lift_travel(minf(_desc_t, T), h)
			_desc_car(_desc_from + signf(_desc_to - _desc_from) * d)
			if _desc_t >= T:
				if _desc_phase == "up":
					_descent_done()
				else:
					_desc_phase = "read"
					_desc_read_hop(_desc_k)
		"wait":
			_desc_car(machine.lift.position.y)
			if _desc_t >= (0.1 if _desc_fast else DESC_PAUSE_S):
				if _desc_k + 1 < Descent.HOPS.size():
					_desc_leg(_desc_k + 1)
				else:
					_desc_bottom()
		_:
			_desc_car(machine.lift.position.y)


func _desc_read_hop(k: int) -> void:
	while _desc_block == -2 and _descending:
		await get_tree().process_frame
	var h := {"ok": false, "address": "", "known": null}
	if _desc_block >= 0:
		h = await DescentRead.hop(k, Contracts.VOID if k == 0 else String(_desc_hops[k - 1]["address"]), _desc_block)
	if not _descending or not is_inside_tree():
		return
	_desc_hops.append(h)
	shaft.show_hop(k, Descent.plaque(k, h, _desc_block), "ok" if bool(h["ok"]) else "none")
	if not bool(h["ok"]):
		_desc_bottom()  # the lift stops at the first hop with no answer
		return
	_desc_t = 0.0
	_desc_phase = "wait"


func _desc_bottom() -> void:
	_desc_phase = "bottom"
	_desc_panel.show_hops(_desc_hops, _desc_block)
	_desc_panel.show_lights([null, null, null, null, null, null])
	_desc_panel.show_out([])
	_desc_panel.open()
	if Descent.reach(_desc_hops) < Descent.HOPS.size():
		_desc_panel.set_strikable(false, "The lift stopped at landing %d: no strings to strike." % _desc_hops.size())
		return
	info_label.text = "The bottom: YI's SHIO's Rod, a SHA. The six numbers on the bar; your Rod and Cone strung either side."
	_desc_panel.set_strikable(false, "Reading the six numbers and your LAU's Rod and Cone at block %d…" % _desc_block)
	var ns: Array = await DescentRead.lights(_desc_block)
	if not _descending:
		return
	shaft.show_lights(ns)
	_desc_panel.show_lights(ns)
	var ps: PlayerState = Session.player
	var lau := String(ps.lau) if ps != null and ps.has_lau() else ""
	_desc_yours = await DescentRead.yours(lau, Session.wallet, _desc_block)
	if not _descending:
		return
	_desc_panel.set_strikable(bool(_desc_yours.get("ok", false)), String(_desc_yours.get("why", "")))
	if bool(_desc_yours.get("ok", false)):
		_desc_panel.show_out(["Your LAU's Rod %s and Cone %s, read at block %d. Strike one: Pi against its Channel." % [
			Descent.short(String(_desc_yours["rod"])), Descent.short(String(_desc_yours["cone"])), _desc_block]])
	_desc_panel.set_pi(_desc_block)
	if _desc_fast:  # tools: --descent-strike=rod|cone strikes it once the reads are in
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--descent-strike="):
				_descent_strike(a.substr(17), -1)


func _descent_strike(which: String, typed_pi: int) -> void:
	if not bool(_desc_yours.get("ok", false)):
		return
	var pi := typed_pi if typed_pi > 0 else _desc_block
	var sha := String(_desc_yours[which])
	_desc_panel.show_out(["Striking your %s: React(%d, %d) as a call…" % [which.capitalize(), pi, Contracts.MOTZKIN_PRIME]])
	var ans: Dictionary = await DescentRead.strike(sha, pi, Contracts.MOTZKIN_PRIME, Session.wallet, _desc_block)
	if not _descending:
		return
	_desc_panel.show_out(Descent.strike_lines(which, sha, pi, Contracts.MOTZKIN_PRIME, ans, _desc_yours.get(which + "_channel"), _desc_block))
	if bool(ans.get("ok", false)):
		var notes := Descent.notes(int(ans["eta"]), int(ans["kappa"]))
		var j := 0 if which == "rod" else 1
		shaft.pluck(j, int(notes[0]))
		await get_tree().create_timer(0.35).timeout
		if is_inside_tree():
			shaft.pluck(j, int(notes[1]))


func _descent_up() -> void:
	_desc_panel.close()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_desc_from = machine.lift.position.y
	_desc_to = AntikytheraMachine.DECK_Y
	_desc_t = 0.0
	_desc_phase = "up"


func _descent_done() -> void:
	_descending = false
	_desc_phase = ""
	machine.lift_down = true
	if is_instance_valid(player):
		player.velocity = Vector3.ZERO
		player.set_physics_process(true)
	_spot = "?"


## --descent (tools): stand in the lift at the deck, then ride her descent quickly (the reads are live).
func _tool_descent() -> void:
	_desc_fast = true
	machine.lift_down = true
	_desc_car(AntikytheraMachine.DECK_Y)
	_start_descent()


## PlaceBase's search line waits while the lift rides her descent.
func _any_open() -> bool:
	return _descending


func _side_open() -> bool:
	return (_seal_panel and _seal_panel.is_open()) or (_fiction and _fiction.is_open())


func _unhandled_input(event: InputEvent) -> void:
	if _side_open() or _riding or _descending:
		return
	if _spot == "lift_up" and not _near_exit and event.is_action_pressed("bar_menu") and not panel_open() \
			and not (chat_ctl and chat_ctl.is_open()):
		get_viewport().set_input_as_handled()
		_start_descent()
		return
	if _spot in ["seal", "terminal", "crank", "lift_down", "lift_up", "lift_call", "moniac", "court", "dust", "dance", "growl_stone"] and not _near_exit and event.is_action_pressed("interact") \
			and not panel_open() and not (chat_ctl and chat_ctl.is_open()):
		get_viewport().set_input_as_handled()
		match _spot:
			"seal": _open_seal()
			"terminal": _open_terminal()
			"crank": _crank()
			"lift_down": _start_ride(true, true)
			"lift_up": _start_ride(false, true)
			"lift_call": _start_ride(not machine.lift_down, false)
			"moniac": use_moniac()
			"court": open_court_desk()
			"dust": open_dust()
			"dance": use_dance()
			"growl_stone": open_growl_stone()
		return
	super._unhandled_input(event)


## The seal of this place: a ring of nine symbols on a stand, and the panel that reads it.
func _build_seal() -> void:
	var stand := Node3D.new()
	stand.name = "Seal"
	add_child(stand)
	stand.position = SEAL_AT
	stand.look_at_from_position(SEAL_AT, Vector3(0, 0, 0), Vector3.UP)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(0.62, 0.55, 1.0)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.14
	pm.height = 1.1
	post.mesh = pm
	post.material_override = ring_mat
	post.position.y = 0.55
	stand.add_child(post)
	_seal_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.7
	tm.rings = 48
	_seal_ring.mesh = tm
	_seal_ring.material_override = ring_mat
	_seal_ring.rotation.x = PI * 0.5
	_seal_ring.position.y = 1.85
	stand.add_child(_seal_ring)
	for i in SealPuzzle.SLOTS:
		var dot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		dot.mesh = sm
		dot.material_override = ring_mat
		var a := TAU * i / SealPuzzle.SLOTS
		dot.position = Vector3(sin(a) * 0.66, cos(a) * 0.66, 0)
		_seal_ring.add_child(dot)
	var lab := Label3D.new()
	lab.text = "THE SEAL"
	lab.font_size = 40
	lab.pixel_size = 0.004
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.modulate = Color(0.75, 0.7, 1.0)
	lab.position.y = 2.75
	stand.add_child(lab)
	_seal_panel = SealPanel.new()
	_panels.add_child(_seal_panel)
	_seal_panel.closed.connect(func():
		player.process_mode = Node.PROCESS_MODE_INHERIT
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_near_seal = false)


func _open_seal() -> void:
	PromptFade.set_text(prompt_label, "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_seal_panel.open_seal(SealPuzzle.for_place("void"), SEAL_REVEAL)


func _collisions() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = PLATFORM_R
	sh.height = 0.4
	cs.shape = sh
	cs.position = Vector3(0, -0.2, 0)
	body.add_child(cs)
	# A low invisible rail so you don't walk off by accident (you can still jump).
	for i in 32:
		if i in LIFT_GAP or i in BRIDGE_GAP:
			continue  # the way onto her machine's lift; the bridge to the Dust Arena
		var a := TAU * i / 32.0
		var w := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.9, 1.0, 0.2)
		w.shape = b
		w.position = Vector3(cos(a) * (PLATFORM_R + 0.1), 0.5, sin(a) * (PLATFORM_R + 0.1))
		w.rotation.y = -a + PI * 0.5
		body.add_child(w)


## The terminal: a slab with a glowing screen, and the fiction panel it opens.
func _build_terminal() -> void:
	var t := Node3D.new()
	t.name = "Terminal"
	add_child(t)
	t.look_at_from_position(TERMINAL_AT, Vector3(0, 0, 0), Vector3.UP)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 1.3, 0.25)
	body.mesh = bm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.04, 0.09)
	dark.metallic = 0.5
	dark.roughness = 0.3
	body.material_override = dark
	body.position.y = 0.65
	t.add_child(body)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.72, 0.5)
	screen.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.77, 0.42, 1.0)
	screen.material_override = sm
	screen.position = Vector3(0, 0.95, -0.13)
	screen.rotation.y = PI
	t.add_child(screen)
	var lab := Label3D.new()
	lab.text = "THE SEVEN COLOURS"
	lab.font_size = 40
	lab.pixel_size = 0.004
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.modulate = Color(0.77, 0.6, 1.0)
	lab.position.y = 1.75
	t.add_child(lab)
	_fiction = FictionPanel.new()
	_panels.add_child(_fiction)
	_fiction.closed.connect(func():
		player.process_mode = Node.PROCESS_MODE_INHERIT
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_near_terminal = false)


## The console (WP 17.5): her terminal, her Court, the lift down to her MONIAC's deck.
func library_spot(spot: String) -> Dictionary:
	match spot:
		"terminal":
			return {"at": TERMINAL_AT + Vector3(-1.2, 0, 0), "near": 0.8, "act": _open_terminal}
		"court":
			return {"at": COURT_AT + Vector3(2.0, 0, 2.0), "near": 1.0, "act": func(): open_court_desk()}
		"growl":
			return {"at": COURT_AT + Vector3(2.0, 0, 2.0), "near": 1.0, "act": func(): open_growl()}
		"breeder", "dust":
			return {"at": DustFloor.LECTERN_AT, "near": 1.2, "act": func(): open_dust()}
		"dance":
			return {"at": court_floor.stand(0, 1), "near": 0.35, "act": func(): open_dance_floor("", false)} if court_floor else {}
		"moniac":
			if machine:
				var lc := machine.lift_centre()
				return {"at": Vector3(lc.x, 0, lc.z), "near": 1.0}
	return {}


func _open_terminal() -> void:
	PromptFade.set_text(prompt_label, "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_fiction.open(FictionPanel.read_facts())


## Previews (screenshot.gd --open=terminal|seal; --if-play=N plays the walkthrough's first N commands; --if-cmds="a;b"
## plays these).
func open_panel(which: String) -> void:
	if which == "seal":
		_open_seal()
	elif which == "terminal":
		_open_terminal()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--if-play="):
				_fiction.preview_play(int(a.substr(10)))
			elif a.begins_with("--if-cmds="):  # WP 20.5: any commands, once the session's bars are read
				_fiction.preview_cmds(Array(a.substr(10).split(";", false)))


## This room's verbs (RoomVerbs, WP 13.5).
func room_verbs() -> String:
	return "void"


## WP 18.4: the things in here (PlaceObjects "void"): her terminal, the seal, the crank, her Court.
func search_anchors() -> Dictionary:
	var a := {"terminal": TERMINAL_AT + Vector3(0, 1.75, 0), "seal": SEAL_AT + Vector3(0, 1.75, 0),
		"court": COURT_AT + Vector3(2.0, 1.4, 2.0)}
	if machine:
		a["crank"] = machine.crank_at + Vector3(0, 1.3, 0)
	return a


func place_act(key: String) -> String:
	match key:
		"terminal", "court":
			var sp := library_spot(key)
			walk_then(sp["at"], float(sp["near"]), sp["act"], "the terminal" if key == "terminal" else "the Court")
			return ""
		"seal":
			walk_then(SEAL_AT + Vector3(1.2, 0, 0), 0.6, _open_seal, "the seal")
			return ""
		"crank":
			if machine == null:
				return "The wheels aren't built here."
			walk_then(machine.crank_at, AntikytheraMachine.CRANK_REACH * 0.6, _crank, "the crank")
			return ""
	return super.place_act(key)
