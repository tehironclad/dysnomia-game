extends PlaceBase
## The Nothing (WP 12.16; NothingPlan holds the rules and the words): the beginning levels walked and typed, for a
## wallet that checks out as new (Levels.is_new). A mote of light in black nothing; the next step glows ahead. Use at a
## lit thing, or T and type the step. Each signed step changes the world only once the chain says so (Session →
## Levels.facts_now): the ember, the forge and your body, the floor, CHO's ring, the name stone, the egg and your larva,
## the heart and the sky, the Ⓐ well, the gates. A gate is a territory: your first Su there takes you to it.

const COLOR_DARK := Color(0.2, 0.2, 0.26)
const LOG_LINES := 7

var _facts := {}
var _preview := ""  ## --nothing=<step>: tools' previews (forced facts, nothing signed)
var _stations := {}  ## id → {root, label, light, mesh, mat}
var _mote: Node3D
var _floor: MeshInstance3D
var _stars: MultiMeshInstance3D
var _gates: Array = []  ## [{root, label, pick}]
var _picks: Array = []
var _picks_state := "idle"
var _picks_block := -1
var _near := ""  ## a station id, or "gate:<i>"
var _busy := false
var _shown_current := ""
var _log: Label
var _line: LineEdit
var _ladder: Label
var _lines: Array = []
var _t := 0.0
var _env: Environment
var _swap_layer: CanvasLayer
var _was_unformed := false  ## the body was not there when this visit began (so its forming is played)
var _forged_before := -1  ## the forge's first known answer this visit: 1 already done (no ceremony), 0 not yet, -1 unread
var _evolving: LauEvolutionView
var _evolved := false
var _evolve_t := -1.0  ## --evolve=<t>: previews hold her timeline at t once the design is in
var _forge_card: ForgeCard
## Where each station's sign stands (a taller place, a higher sign; the done plate sits lower on every one).
const SIGN_Y := {"forge": 3.6, "name": 4.3, "bind": 4.5, "gas": 3.0, "wake": 3.2, "play": 4.0, "affection": 2.6}


func _ready() -> void:
	floor_y = 0.0
	if Levels.tool_run():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--nothing="):
				_preview = a.substr(10)
			if a.begins_with("--evolve="):
				_evolve_t = clampf(float(a.substr(9)), 0.0, 1.0)
			if a.begins_with("--forge-card="):  # the forge's card, filled in (PREVIEW: nothing is forged)
				var nm := a.substr(13)
				(func():
					await get_tree().process_frame
					_open_forge()
					_forge_card.preview_fill(nm)).call_deferred()
	_environment()
	_build_ground()
	_build_stations()
	_build_floor()
	_build_stars()
	exit_at = Vector3(0, -999, 0)  # no exit door: the gates are the way out, or LEAVE / Esc → front door
	var spawn := NothingPlan.SPAWN
	if Levels.tool_run():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--at="):  # tools' stills: stand a few metres before a station, facing it
				var st := NothingPlan.station(a.substr(5))
				if not st.is_empty():
					spawn = Vector3(st["at"].x + 4.0, 0.1, st["at"].y + 6.0)
	var yaw := 0.0
	if spawn != NothingPlan.SPAWN:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--at="):
				var st2 := NothingPlan.station(a.substr(5))
				yaw = atan2(-(st2["at"].x - spawn.x), -(st2["at"].y - spawn.z))
	setup_player(spawn, yaw)
	setup_hud("THE NOTHING")
	_rebuild_keys()
	_build_console()
	_mote = _make_mote()
	player.add_child(_mote)
	Session.changed.connect(_refresh)
	Wallet.tx_stage.connect(func(label, stage, info):
		_say("%s: %s %s" % [label, stage, String(info.get("hash", info.get("message", "")))]))
	_say("Nothing. Not yet. You have a wallet, and nothing else.")
	_refresh()


# --- the world -----------------------------------------------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0, 0, 0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.25, 0.25, 0.32)
	_env.ambient_light_energy = 0.12
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.9
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.02, 0.02, 0.04)
	_env.fog_density = 0.035
	we.environment = _env
	add_child(we)
	# Motes of dust drifting in the dark, so walking reads as moving.
	var dust := GPUParticles3D.new()
	dust.amount = 160
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.visibility_aabb = AABB(Vector3(-40, -5, -80), Vector3(80, 20, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 4, 40)
	pm.gravity = Vector3(0, 0.02, 0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.08
	dust.process_material = pm
	var q := SphereMesh.new()
	q.radius = 0.012
	q.height = 0.024
	q.radial_segments = 4
	q.rings = 2
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_color = Color(0.55, 0.6, 0.75, 0.5)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	dust.draw_pass_1 = q
	dust.position = Vector3(0, 1.5, -30)
	add_child(dust)


func _glow_mat(c: Color, energy: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## Each station: a shape of its own, a light, a sign; shown by NothingPlan.light.
func _build_stations() -> void:
	for s in NothingPlan.STATIONS:
		var id := String(s["id"])
		var root := Node3D.new()
		root.name = "Station_" + id
		var at: Vector2 = s["at"]
		root.position = Vector3(at.x, 0.0, at.y)
		add_child(root)
		var mat := _glow_mat(COLOR_DARK, 0.0)
		# Each step's place, made to be seen (NothingStations: the brazier, the furnace and anvil, the gyroscope…).
		var mi := NothingStations.build(id, root, mat)
		var lamp := OmniLight3D.new()
		lamp.omni_range = 7.0
		lamp.light_energy = 0.0
		lamp.position.y = 1.6
		root.add_child(lamp)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.pixel_size = 0.008
		lab.font_size = 40
		lab.outline_size = 10
		lab.position.y = 2.7
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.visibility_range_end = 26.0
		root.add_child(lab)
		_stations[id] = {"root": root, "label": lab, "light": lamp, "mesh": mi, "mat": mat}


## Something to stand on in the nothing: an unseen plane at y = 0 (2026-12-06: with none, you fell through, the
## controller's safety lift threw you 3 m up, and you fell again every two seconds: the camera bobbed, Use and the
## jumps failed). The glass floor below is only how it looks once your LAU exists.
func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)


## The floor of the Void, once there is a LAU to stand on it: a glass path from where you arrived to the gates.
func _build_floor() -> void:
	_floor = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26.0, 76.0)
	_floor.mesh = pm
	_floor.position = Vector3(0, 0.01, -28.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.6, 0.9, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.6
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = Color(0.25, 0.4, 0.8)
	m.emission_energy_multiplier = 0.15
	_floor.material_override = m
	_floor.visible = false
	add_child(_floor)


## Stars: none in the nothing; a few once the ember catches, the whole sky once you have played.
func _build_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.2
	s.radial_segments = 4
	s.rings = 2
	mm.mesh = s
	mm.instance_count = 700
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5eed
	for i in mm.instance_count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.05, 1), rng.randf_range(-1, 1)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.4, 1.4)), d * 320.0 + Vector3(0, 0, -30)))
	mm.visible_instance_count = 0
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.9, 0.92, 1.0)
	_stars.material_override = sm
	add_child(_stars)


## You, before you have a body: a mote of light at chest height.
func _make_mote() -> Node3D:
	var root := Node3D.new()
	root.name = "Mote"
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.16
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = _glow_mat(Color(0.75, 0.9, 1.0), 1.4)  # a mote, not a sun: at 4.0 its bloom hid the way ahead
	mi.position.y = 1.2
	root.add_child(mi)
	var l := OmniLight3D.new()
	l.omni_range = 4.5
	l.light_energy = 0.7
	l.light_color = Color(0.7, 0.85, 1.0)
	l.position.y = 1.2
	root.add_child(l)
	return root


func _build_gates() -> void:
	for g in _gates:
		g["root"].queue_free()
	_gates.clear()
	for i in _picks.size():
		var pk: Dictionary = _picks[i]
		var at := NothingPlan.gate_at(i, _picks.size())
		var root := Node3D.new()
		root.position = Vector3(at.x, 0, at.y)
		add_child(root)
		root.look_at(Vector3(NothingPlan.station("join")["at"].x, 0, NothingPlan.station("join")["at"].y), Vector3.UP, true)
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 1.0
		t.outer_radius = 1.15
		t.rings = 40
		t.ring_segments = 6
		ring.mesh = t
		ring.rotation.x = PI * 0.5
		ring.position.y = 1.3
		var hue := Color.from_hsv(float(i) / maxf(1.0, _picks.size()), 0.55, 1.0)
		ring.material_override = _glow_mat(hue, 1.6)
		root.add_child(ring)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.pixel_size = 0.005
		lab.font_size = 36
		lab.outline_size = 9
		lab.position.y = 2.75
		lab.text = "%d · %s\n%s Hypobar per Su" % [i + 1, String(pk["name"]), TokenFormat.group(BigInt.to_decimal(pk["omega"]))]
		root.add_child(lab)
		_gates.append({"root": root, "label": lab, "pick": pk})


# --- the facts and what they light ---------------------------------------------------------------------------------

func _refresh() -> void:
	_facts = NothingPlan.preview_facts(_preview) if _preview != "" else Levels.facts_now()
	if _forged_before < 0 and _facts.get("forge") != null:
		_forged_before = 1 if _facts.get("forge") == true else 0
	var w := NothingPlan.world(_facts)
	for id in _stations:
		var st: Dictionary = _stations[id]
		var lit := NothingPlan.light(id, _facts)
		var s := NothingPlan.station(id)
		var on := lit in ["current", "done", "optional"]
		st["root"].visible = lit != "dark"
		var c := Color(0.75, 0.9, 1.0) if lit == "current" else (Color(1.0, 0.8, 0.45) if lit == "done" else Color(0.6, 0.6, 0.75))
		st["mat"].albedo_color = c.darkened(0.3) if on else COLOR_DARK
		st["mat"].emission = c
		st["mat"].emission_energy_multiplier = 1.8 if lit == "current" else (0.7 if on else 0.0)
		st["light"].light_energy = 1.4 if lit == "current" else (0.5 if on else 0.0)
		st["light"].light_color = c
		var extra := ""
		match id:
			"gas":
				extra = "\nyour PLS: " + _pls_text()
			"name":
				if w["named"] and Session.player != null:
					extra = "\n“%s”" % String(Session.player.username)
			"affection":
				extra = "\nyour Ⓐ: " + _aff_text()
		# The step to do now speaks up; a done one shrinks to a small plate lower down, so it never covers the next
		# (2026-12-06: the ember's sign sat on top of the forge's, both too small to read).
		var lab: Label3D = st["label"]
		if lit == "done":
			lab.text = "%s  ✓" % s["name"]
			lab.visibility_range_end = 9.0  # a done step's plate is read up close only: it never stands in front of the next step's sign
			lab.font_size = 30
			lab.position.y = float(SIGN_Y.get(id, 2.7)) - 0.6
			lab.modulate = Color(c, 0.7)
		else:
			lab.text = "%s%s\n%s%s" % [s["name"], "  —" if lit == "unknown" else "", String(s["use"]), extra]
			lab.visibility_range_end = 26.0
			lab.font_size = 52 if lit == "current" else 40
			lab.position.y = float(SIGN_Y.get(id, 2.7)) + (0.3 if lit == "current" else 0.0)
			lab.modulate = c
	_dress_done()
	_floor.visible = w["floor"]
	_stars.multimesh.visible_instance_count = 700 if w["sky"] else (60 if w["ember"] else 0)
	_env.ambient_light_energy = 0.55 if w["sky"] else (0.25 if w["floor"] else 0.12)
	_update_body()
	var cur := NothingPlan.current(_facts)
	if cur != _shown_current:
		_shown_current = cur
		_say(NothingPlan.narration(cur))
	if (cur == "join" or w["gates"]) and _picks_state == "idle":
		_read_picks()
	_ladder.text = _ladder_text()


## No body until your LAU exists and its curve is read (your teddy bear, TeddyBear); the mote until then. If the body forms during this
## visit (the forge's LAU read for the first time), her timeline plays first (LauEvolutionView: YI → LAU → bear).
func _update_body() -> void:
	var model := player.get_node_or_null("PlayerModel") as Node3D
	var des: Dictionary = model.get("tardigrade") if model != null and model.get("tardigrade") is Dictionary else {}
	var formed := not des.is_empty()
	if _evolve_t >= 0.0:
		if formed and _evolving == null:
			_start_evolution(des)
			_evolving.t_fixed = _evolve_t
		formed = false
	elif _preview != "":
		formed = NothingPlan.world(_facts)["body"] and model != null
	elif not formed:
		_was_unformed = true
	elif _was_unformed and _forged_before == 0 and not _evolved and _evolving == null:
		_start_evolution(des)  # forged during this visit: the curve becomes you (an LAU forged earlier just appears)
	if _evolving != null:
		formed = false
	if model:
		model.visible = formed
	if _mote:
		_mote.visible = not formed and _evolving == null


func _start_evolution(des: Dictionary) -> void:
	_evolving = LauEvolutionView.new()
	_evolving.position = Vector3(0, 1.3, 0)
	player.add_child(_evolving)
	_evolving.play(des, 12.0)
	_say("Your LAU's registers draw a YI, it becomes your LAU's curve, and the curve becomes you (her timeline, read at block %d)." %
		int(des.get("block", -1)))
	_evolving.finished.connect(func():
		_evolved = true
		_evolving.queue_free()
		_evolving = null
		var model := player.get_node_or_null("PlayerModel") as Node3D
		if model:
			model.visible = true
			model.scale = Vector3.ONE * 0.2
			create_tween().tween_property(model, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_say("Your bear, grown from your LAU's curve (R %d, r %d, d %d): her plush, your Shio in its sewn heart. That is how everyone will see you." % [
			int(des["R"]), int(des["r"]), int(des["d"])]))


func _ladder_text() -> String:
	var rows := PackedStringArray()
	for L in Levels.ladder(_facts):
		var mark: String = {"done": "✓", "current": "→", "unknown": "—", "optional": "·"}.get(String(L["state"]), " ")
		rows.append("%s %d  %s" % [mark, int(L["n"]), String(L["title"])])
	return "\n".join(rows)


func _pls_text() -> String:
	var ps: PlayerState = Session.player
	if ps == null or not ps.ok or not ps.pls_ok:
		return "—"
	return "%s PLS" % TokenFormat.wei_to_tokens(ps.pls, 18, 3)


func _aff_text() -> String:
	var ps: PlayerState = Session.player
	if ps == null or not ps.ok or not bool(ps.holdings_read.get("affection", {}).get("wallet", false)):
		return "—"
	return "%s Ⓐ" % TokenFormat.wei_to_tokens(ps.holdings.get("affection", {}).get("wallet", PackedInt64Array()), 18, 2)


# --- the HUD: the ladder, a log, the command line --------------------------------------------------------------------

func _rebuild_keys() -> void:
	var hint: Node = hud_layer.get_child(0).get_node_or_null("Keys")
	if hint == null:
		return
	for c in hint.get_children():
		c.queue_free()
	var keys := [[ControlsHelp.key_of("interact"), "use"], [ControlsHelp.key_of("chat"), "type a step"], [ControlsHelp.key_of("controls_help"), "controls"]]
	for i in keys.size():
		hint.add_child(DeepFieldTheme.key_chip(String(keys[i][0])))
		var kl := Label.new()
		kl.theme_type_variation = "MutedLabel"
		kl.text = String(keys[i][1]) + ("" if i == keys.size() - 1 else "   ")
		hint.add_child(kl)


func _build_console() -> void:
	info_label.text = "The beginning, walked. Each lit thing is a step; the chain decides when it is done."
	_ladder = Label.new()
	_ladder.theme_type_variation = "MonoLabel"
	_ladder.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	info_label.get_parent().add_child(_ladder)
	var root: Control = hud_layer.get_child(0)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -460
	box.offset_right = 460
	box.offset_top = -330
	box.offset_bottom = -140
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	_log = Label.new()
	_log.theme_type_variation = "MonoLabel"
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_log.add_theme_constant_override("outline_size", 6)
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_log)
	_line = LineEdit.new()
	_line.placeholder_text = "type a step: CHECK · FORGE <name> <SYMBOL> · BIND · WAKE · PLAY · SU <n> · HELP"
	_line.add_theme_font_override("font", DeepFieldTheme.mono_font())
	_line.visible = false
	_line.text_submitted.connect(_on_typed)
	_line.gui_input.connect(func(e: InputEvent):
		if e is InputEventKey and e.pressed and e.is_action_pressed("ui_cancel"):
			_line.accept_event()
			_close_line())
	box.add_child(_line)


func _say(text: String) -> void:
	if text == "":
		return
	_lines.append(text)
	if _lines.size() > LOG_LINES:
		_lines = _lines.slice(_lines.size() - LOG_LINES)
	if _log:
		_log.text = "\n".join(_lines)


func _open_line(prefill: String = "") -> void:
	_line.visible = true
	_line.text = prefill
	_line.caret_column = prefill.length()
	_line.grab_focus()
	ChatInputGuard.suspend()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _close_line() -> void:
	if not _line.visible:
		return
	_line.visible = false
	_line.release_focus()
	ChatInputGuard.restore()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_typed(text: String) -> void:
	_close_line()
	if text.strip_edges() == "":
		return
	_say("> " + text)
	_do(NothingPlan.parse(text))


# --- doing the steps ---------------------------------------------------------------------------------------------------

func _do(cmd: Dictionary) -> void:
	var v := String(cmd["verb"])
	var args: Array = cmd.get("args", [])
	match v:
		"help":
			for h in NothingPlan.HELP:
				_say(h)
		"look", "next":
			_say(NothingPlan.narration(NothingPlan.current(_facts)))
		"levels":
			LevelsPanel.open(get_tree().root)
		"leave":
			get_tree().change_scene_to_file("res://scenes/ui/front_door.tscn")
		"gas":
			_say("Reading your wallet… (your PLS: %s)" % _pls_text())
			Session.refresh()
		"forge":
			var fa := NothingPlan.forge_args(args)
			if fa[0] == "":
				_say("The forge wants a name and a symbol: FORGE <name> <SYMBOL>.")
				_open_line("FORGE ")
				return
			_sign("forge", fa[0], fa[1])
		"name":
			if args.is_empty():
				_say("Carve what? NAME <name> (up to 12 bytes: a letter is 1, an emoji 4).")
				_open_line("NAME ")
				return
			_sign("name", " ".join(args), "")  # tx_for holds it to the chain's 12 bytes and says so
		"bind", "wake", "play":
			_sign(v, "", "")
		"affection":
			_open_swap()
		"join":
			if args.is_empty() or not String(args[0]).is_valid_int():
				_say("Which gate? SU <number> (the numbers are over the gates)." if not _picks.is_empty() else "The gates are not read yet (—).")
				return
			var i := int(args[0]) - 1
			if i < 0 or i >= _picks.size():
				_say("There is no gate %s." % args[0])
				return
			_su(_picks[i])
		"":
			pass
		_:
			_say("Nothing answers to \"%s\". HELP lists what does." % String(cmd.get("word", "")))


## One identity step (OnboardingPanel.tx_for): simulated, signed in your wallet, its receipt read, then the chain re-read.
func _sign(key: String, nm: String, sym: String) -> void:
	if _preview != "":
		_say("(preview: nothing is signed)")
		return
	if _busy:
		_say("One thing at a time: the last step is still in the wallet.")
		return
	var ps: PlayerState = Session.player
	var lau := ps.lau if ps != null and ps.has_lau() else Session.forged_lau
	var tx := OnboardingPanel.tx_for(key, lau, nm, sym)
	if tx.has("error"):
		_say(String(tx["error"]))
		return
	_busy = true
	_say("%s: simulated first, then your wallet asks you to sign…" % tx["label"])
	var res: Dictionary = await Wallet.send(String(tx["label"]), String(tx["to"]), String(tx["data"]))
	if res["ok"] and key == "forge":
		var made := await OnboardingPanel.find_forged_lau(res["receipt"], res["simulated"])
		if made != "":
			Session.remember_forged(made)
			_say("Forged in block %d: your LAU is %s. Your body grows from its curve. Next: carve your name at the stone (CHO reads it when you bind)." % [res["block"], made])
		else:
			_say("Confirmed in block %d, but the new LAU could not be picked out of the logs (tx %s)." % [res["block"], res["hash"]])
	elif res["ok"]:
		_say("%s: confirmed in block %d." % [tx["label"], res["block"]])
	else:
		_say("%s: %s" % [tx["label"], res["message"]])
	_busy = false
	await Session.refresh()


## The forge's card: your LAU's name and its symbol, suggested from the name (ForgeCard); FORGE signs as every step does.
func _open_forge() -> void:
	if _forge_card != null and is_instance_valid(_forge_card):
		return
	_forge_card = ForgeCard.new()
	_forge_card.forge.connect(func(nm, sym):
		_say("The forge takes %s · $%s." % [nm, sym])
		_sign("forge", nm, sym))
	_forge_card.closed.connect(func(): _forge_card = null)
	add_child(_forge_card)
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED
		_forge_card.closed.connect(func(): player.process_mode = Node.PROCESS_MODE_INHERIT)


## What a done step leaves: your LAU's plate over the anvil, your name carved in the monolith (both read, never typed).
func _dress_done() -> void:
	var ps: PlayerState = Session.player if _preview == "" else null
	if _stations.has("forge"):
		var plate := _stations["forge"]["root"].get_node("Shape/Plate") as Node3D
		var lau := ps.lau if ps != null and ps.has_lau() else String(Session.forged_lau)
		var forged: bool = _facts.get("forge") == true
		plate.visible = forged
		if forged:
			var nm := String(ps.lau_name) if ps != null else ""
			var sym := String(ps.lau_symbol) if ps != null else ""
			var t := "YOUR LAU\n%s%s" % [("%s · $%s\n" % [nm, sym]) if nm != "" else "", TableBook.short(lau) if lau != "" else "—"]
			(plate.get_node("Text") as Label3D).text = t
			(plate.get_node("Back") as Label3D).text = t
	if _stations.has("name"):
		var carved := _stations["name"]["root"].get_node("Shape/Carved") as Label3D
		carved.text = String(ps.username).to_upper() if ps != null and _facts.get("name") == true and String(ps.username) != "" else ""


func _open_swap() -> void:
	if _swap_layer != null and is_instance_valid(_swap_layer):
		return
	_swap_layer = CanvasLayer.new()
	_swap_layer.layer = 40
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_swap_layer.add_child(center)
	var sp := SwapPanel.new()
	center.add_child(sp)
	add_child(_swap_layer)
	sp.setup("", "the nothing", "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.closed.connect(func():
		_swap_layer.queue_free()
		_swap_layer = null
		player.process_mode = Node.PROCESS_MODE_INHERIT
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		Session.refresh())
	sp.open()


## The gates: the territories paying the most Hypobar per Su right now (Fornax held ÷ Entropy, one Multicall, one block).
func _read_picks() -> void:
	_picks_state = "reading"
	_say("The gates are opening: reading which territories pay Hypobar per Su now…")
	var head: int = await Chain.refresh_head()
	if head < 0:
		_picks_state = "failed"
		_say("The chain did not answer (—). The gates stay shut for now.")
		return
	var terr: Array = Registry.all()
	var calls: Array = []
	for q in terr:
		calls.append(Multicall.make_call(Contracts.FORNAX, "balanceOf(address)", [q["address"]]))
	var res: Array = await Chain.multicall.run(calls, "", head)
	var live: Array = []
	for i in terr.size():
		var v = Multicall.value(res[i], ["uint256"]) if i < res.size() and res[i] is Dictionary else null
		if v == null or String(terr[i].get("entropy", "")) == "":
			continue
		var om := BigInt.div(BigInt.from_hex(v[0]), BigInt.from_decimal(String(terr[i]["entropy"])))
		if not BigInt.is_zero(om):
			live.append({"address": String(terr[i]["address"]), "name": String(terr[i].get("name", "")), "omega": om})
	live.sort_custom(func(a, b): return BigInt.cmp(a["omega"], b["omega"]) > 0)
	_picks = live.slice(0, NothingPlan.GATES)
	_picks_block = head
	_picks_state = "ok" if not _picks.is_empty() else "failed"
	_build_gates()
	if _picks_state == "ok":
		_say("%d gates, read at block %d. Each is a territory; the number is its Hypobar per Su." % [_picks.size(), head])


## The first Su at a gate's territory: simulated from your wallet, signed, the bar re-read; then through the gate.
func _su(pk: Dictionary) -> void:
	if _preview != "":
		_say("(preview: nothing is signed)")
		return
	var ps: PlayerState = Session.player
	if _busy or ps == null or not ps.has_yue():
		_say("Your YUE is not there yet (—): wake it first, at the egg.")
		return
	_busy = true
	_say("Simulating a Su at %s from your wallet…" % pk["name"])
	var p: Dictionary = await Moves.su_preview(Session.wallet, ps.yue, String(pk["address"]))
	if not p["ok"]:
		_say("A Su at %s would revert: %s" % [pk["name"], p["message"]])
		_busy = false
		return
	var res: Dictionary = await Wallet.send("Su at %s" % pk["name"], p["to"], p["data"])
	_busy = false
	if not res["ok"]:
		_say("Su at %s: %s" % [pk["name"], res["message"]])
		return
	var r: Dictionary = await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [String(pk["address"])], ["uint256", "uint256"], "", res["block"])
	if r["ok"]:
		_say("Confirmed in block %d: your bar at %s is %s Hypobar. Through the gate…" % [res["block"], pk["name"],
			TokenFormat.group(BigInt.to_decimal(BigInt.from_hex(r["values"][0])))])
	else:
		_say("Mined in block %d; the bar re-read failed (—). Through the gate…" % res["block"])
	await Session.refresh()
	await get_tree().create_timer(1.5).timeout
	Travel.go(get_tree(), String(pk["address"]))


# --- walking ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if player == null or DoorSequence.active_in(self):
		return
	# Life in the lit things (NothingStations.tick): the brazier roars once your wallet holds PLS, the hammer strikes
	# at the forge, the gyroscope turns, the egg's veins run, the heart beats once you have played.
	var w := NothingPlan.world(_facts)
	for id in _stations:
		NothingStations.tick(id, _stations[id]["root"], NothingPlan.light(id, _facts), bool(w["ember"]), _t, delta, _busy)
	if _mote and _mote.visible:
		_mote.position.y = sin(_t * 2.0) * 0.06
	_update_body()
	# What Use would do here.
	var near := ""
	var pp := Vector2(player.global_position.x, player.global_position.z)
	for id in _stations:
		var lit := NothingPlan.light(id, _facts)
		if lit in ["current", "optional", "done"] and pp.distance_to(NothingPlan.station(id)["at"]) < NothingPlan.REACH:
			near = id
	for i in _gates.size():
		var g: Vector3 = _gates[i]["root"].position
		if pp.distance_to(Vector2(g.x, g.z)) < NothingPlan.REACH:
			near = "gate:%d" % i
	if near != _near:
		_near = near
		var k := ControlsHelp.key_of("interact")
		var text := ""
		if near.begins_with("gate:"):
			var pk: Dictionary = _gates[int(near.substr(5))]["pick"]
			text = "%s  Su at %s, and through" % [k, pk["name"]]
		elif near != "":
			var s := NothingPlan.station(near)
			text = ("%s  %s" % [k, s["use"]]) if NothingPlan.light(near, _facts) != "done" else "%s (done)" % s["name"]
		PromptFade.set_text(prompt_label, text)
	if player.global_position.y < -25.0:
		player.global_position = NothingPlan.SPAWN + Vector3(0, 1.0, 0)
		player.velocity = Vector3.ZERO


func _use() -> void:
	if _near.begins_with("gate:"):
		_su(_gates[int(_near.substr(5))]["pick"])
		return
	if _near == "" or NothingPlan.light(_near, _facts) == "done":
		return
	match _near:
		"gas":
			_do({"verb": "gas"})
		"forge":
			_open_forge()
		"name":
			_open_line("NAME ")
		"affection":
			_open_swap()
		_:
			_sign(_near, "", "")


func _unhandled_input(event: InputEvent) -> void:
	if _line and _line.visible:
		return
	if DoorSequence.active_in(self):
		return
	if event.is_action_pressed("chat"):
		get_viewport().set_input_as_handled()
		_open_line()
	elif event.is_action_pressed("interact") and not panel_open() and _forge_card == null:
		get_viewport().set_input_as_handled()
		_use()
	elif event.is_action_pressed("controls_help") and help:
		get_viewport().set_input_as_handled()
		_close_settings()
		help.toggle()
	elif event.is_action_pressed("settings"):
		get_viewport().set_input_as_handled()
		_toggle_settings()
	elif event.is_action_pressed("ui_cancel") and ((help and help.visible) or (_settings and _settings.visible)):
		get_viewport().set_input_as_handled()
		if help and help.visible:
			help.toggle()
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_close_settings()
	elif event.is_action_pressed("ui_cancel") and pause != null:
		get_viewport().set_input_as_handled()
		if pause.is_open():
			pause.close()
			_pause_resume()
		else:
			pause.open("The Nothing", "Esc resumes. Front door leaves the beginning for now.")
			player.process_mode = Node.PROCESS_MODE_DISABLED


## Leaving the beginning (the Esc menu's Leave): back to the front door; it waits here for next time.
func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/front_door.tscn")


func _exit_tree() -> void:
	if _line and _line.visible:
		ChatInputGuard.restore()
