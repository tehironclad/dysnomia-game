extends SceneTree
## Renders the avatar in a lit studio: every head in a line-up, or one head in
## a strip of animation poses. Needs a renderer (Xvfb + lavapipe):
##   xvfb-run … godot --path . --resolution 1600x900 -s res://tools/avatar_sheet.gd -- \
##       --out=/abs/sheet.png [--mode=heads|poses|closeup|outfits|specimens] [--head=rat] [--acc=crown,halo]
##       [--body=male|female] [--outfit=pilot] [--seed=3] [--pose=idle|run|walk] [--wallet=0x…[,0x…]] [--npc=<seed>]
##       [--fov=<deg>] (zoom) [--lau=0x…[,0x…]] (mode tardigrades)
## `tardigrades` (or `bears`): one teddy bear per --lau, grown from that LAU's curve (TeddyBear): its reactor is read from the chain
## (QfnReader, read-only), front above and back below; a LAU that does not read stands as nothing.
## `outfits`: every design (Outfits.KINDS), male and female, in one line-up; with --wallet, every design
## printed with that wallet's specimen. `specimens`: one avatar per --wallet (each wearing its own identity:
## design, colours and specimen, PlayerSpecimen), facing you above and turned away below (the back print).
## `closeup`: the first wallet (or --npc seed) front and back, near. --civilian drops the Ⓐ and jetpack.
## Nothing here touches the chain: a specimen is pure (the wallet's Aura picks it).
## Characters are her chip creatures (ChipCreature) unless Settings says people; --people / --chips force either.

var _out := ""
var _mode := "heads"
var _head := "bear"
var _acc: Array = []
var _body := "male"
var _outfit := ""
var _seed := 0
var _pose := "idle"
var _wallet := ""
var _wallets: Array = []
var _npc := -1
var _fov := 0.0
var _only: Array = []
var _civilian := false
var _chip = null  ## null: the setting's; true/false: --chips / --people
var _laus: Array = []  ## --lau: the tardigrades mode's LAUs


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--head="):
			_head = a.substr(7)
		elif a.begins_with("--body="):
			_body = a.substr(7)
		elif a.begins_with("--outfit="):
			_outfit = a.substr(9)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
		elif a.begins_with("--pose="):
			_pose = a.substr(7)
		elif a == "--people":
			_chip = false
		elif a == "--chips":
			_chip = true
		elif a == "--civilian":
			_civilian = true  # off duty: no badge, patch or jetpack (as NPCs)
		elif a.begins_with("--only="):
			_only = Array(a.substr(7).split(",", false))
		elif a.begins_with("--wallet="):
			_wallets = Array(a.substr(9).split(",", false))
			_wallet = String(_wallets[0]) if not _wallets.is_empty() else ""
		elif a.begins_with("--npc="):
			_npc = int(a.substr(6))
		elif a.begins_with("--fov="):
			_fov = float(a.substr(6))  # zoom: a narrower lens at the same spot
		elif a.begins_with("--lau="):
			_laus = Array(a.substr(6).split(",", false))
		elif a.begins_with("--acc="):
			_acc = Array(a.substr(6).split(",", false))
	_run.call_deferred()


func _studio() -> Node3D:
	var root := Node3D.new()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.035, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.7)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	env.environment = e
	root.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 28, 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.9
	rim.light_color = Color(0.6, 0.75, 1.0)
	root.add_child(rim)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 30)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.08, 0.085, 0.11)
	fm.roughness = 0.6
	floor.material_override = fm
	root.add_child(floor)
	return root


func _model(kind: String, acc: Array, at: Vector3) -> Node3D:
	var m := Node3D.new()
	m.set_script(load("res://scripts/player/human_avatar.gd"))
	m.set("civilian", _civilian)
	if _chip != null:
		m.set("chip", _chip)
	m.position = at
	current_scene.add_child(m)
	if _npc >= 0:
		m.set_specimen(PlayerSpecimen.for_npc(_npc))
	m.set_body(_body)
	if _wallet != "" and _mode != "outfits":
		m.wear_identity(_wallet)
	elif _outfit != "":
		m.set_outfit(_outfit, _seed)
		if _wallet != "":
			m.set_specimen(PlayerSpecimen.for_wallet(_wallet))
	m.set_head(kind, acc)
	return m


func _label(text: String, at: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.body_font()  # her kingdom sigils fall back to the system's fonts
	l.font_size = 48 if _mode != "specimens" else 24
	l.pixel_size = 0.004
	l.position = at
	l.modulate = Color(0.85, 0.9, 1.0)
	current_scene.add_child(l)


func _run() -> void:
	var root := _studio()
	root.name = "Studio"
	get_root().add_child(root)
	current_scene = root
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var models: Array = []
	if _mode == "heads":
		var kinds: Array = AvatarHeads.KINDS
		var acc_for := {"rat": ["crown"], "bird": [], "skull": ["horns"], "robot": [], "frog": ["wizard"], "dog": ["halo"]}
		for i in kinds.size():
			var x := (i - (kinds.size() - 1) * 0.5) * 0.95
			models.append(_model(kinds[i], acc_for.get(kinds[i], []), Vector3(x, 0, 0)))
			_label(kinds[i], Vector3(x, 2.25, 0))
		cam.fov = 40
		cam.position = Vector3(0, 1.4, 13.5)
		cam.look_at(Vector3(0, 1.05, 0))
	elif _mode == "outfits":
		var kinds: Array = Outfits.KINDS if _only.is_empty() else _only
		var vel: Vector3 = {"idle": Vector3.ZERO, "walk": Vector3(0, 0, 1.7), "run": Vector3(0, 0, 6.0)}.get(_pose, Vector3.ZERO)
		for row in 2:
			_body = "male" if row == 0 else "female"
			for i in kinds.size():
				var x := (i - (kinds.size() - 1) * 0.5) * 1.05
				_outfit = kinds[i]
				var m := _model(_head, _acc, Vector3(x + row * 0.5, 0, -row * 1.4))
				m.rotation_degrees.y = 25 if _pose == "idle" else 90
				m.set_meta("pose", [_pose, vel, true, false])
				m.set_meta("phase", i * 0.21 + row * 0.1)
				models.append(m)
				if row == 0:
					_label(String(kinds[i]), Vector3(x, 2.15, 0.3))
		cam.fov = 38
		cam.position = Vector3(0.25, 1.5, 1.2 + kinds.size() * 1.15)
		cam.look_at(Vector3(0.25, 0.9, -0.7))
	elif _mode == "closeup":
		# Front (the chest plate) and back (the print, or the jetpack's panel), near.
		var front := _model(_head, _acc, Vector3(-0.42, 0, 0))
		front.rotation_degrees.y = 12
		var back := _model(_head, _acc, Vector3(0.42, 0, 0))
		back.rotation_degrees.y = 180 + 25  # turned away, the left arm's stripes toward the camera
		models.append_array([front, back])
		var sp: Dictionary = front.specimen
		_label(PlayerSpecimen.tag_line(sp) if not sp.is_empty() else "no specimen", Vector3(0, 1.98, 0.3))
		cam.fov = 30
		cam.position = Vector3(0, 1.42, 2.55)
		cam.look_at(Vector3(0, 1.22, 0))
	elif _mode == "tardigrades" or _mode == "bears":
		var laus: Array = _laus if not _laus.is_empty() else ["0x142c18fa7617393b7d33aaa1aa7a58d323112326"]
		var gap := 1.25
		var reader = load("res://scripts/qfn/qfn_reader.gd")
		var tg = load("res://scripts/player/tardigrade.gd")
		for i in laus.size():
			var r: Dictionary = await reader.read(String(laus[i]))
			var des: Dictionary = tg.design(r)
			for row in 2:
				var x := (i - (laus.size() - 1) * 0.5) * gap
				var m := _model(_head, _acc, Vector3(x + row * gap * 0.5, 0, -row * 1.3))
				m.rotation_degrees.y = 12 if row == 0 else 192
				m.set_tardigrade(des)
				models.append(m)
				if row == 0:
					_label(("LAU %s\nR %d · r %d · d %d · block %d" % [String(laus[i]).left(10), des["R"], des["r"], des["d"], des["block"]])
						if not des.is_empty() else "LAU %s\n— (not read)" % String(laus[i]).left(10), Vector3(x, 2.25 + 0.3 * (i % 2), 0.3))
		cam.fov = 34
		cam.position = Vector3(gap * 0.25, 1.75, 2.2 + laus.size() * 1.3)
		cam.look_at(Vector3(gap * 0.25, 1.15, -0.65))
	elif _mode == "specimens":
		var ws: Array = _wallets if not _wallets.is_empty() else ["0x%040x" % 1]
		var gap := 1.2
		for row in 2:
			_civilian = _civilian or row == 1  # turned away: off duty, so the back print shows (no jetpack)
			for i in ws.size():
				_wallet = String(ws[i])
				var x := (i - (ws.size() - 1) * 0.5) * gap
				var m := _model(_head, _acc, Vector3(x + row * gap * 0.5, 0, -row * 1.3))
				m.rotation_degrees.y = 12 if row == 0 else 192
				models.append(m)
				if row == 0:
					var sp: Dictionary = m.specimen
					var who := PlayerSpecimen.title(sp) if not sp.is_empty() else "no specimen"
					_label("%s\n%s %s · %s" % [who, PlayerSpecimen.sigils(), String(sp.get("material", "—")), _wallet.left(8)],
						Vector3(x, 2.2 + 0.3 * (i % 2), 0.3))
		cam.fov = 34
		cam.position = Vector3(gap * 0.25, 1.75, 2.2 + ws.size() * 1.25)
		cam.look_at(Vector3(gap * 0.25, 1.15, -0.65))
	else:  # poses: idle, walk ×3, sprint ×2, falling, flying
		var poses := [["idle", Vector3.ZERO, true, false], ["walk", Vector3(0, 0, 6), true, false], ["walk", Vector3(0, 0, 6), true, false],
			["walk", Vector3(0, 0, 6), true, false], ["sprint", Vector3(0, 0, 14), true, false], ["sprint", Vector3(0, 0, 14), true, false],
			["fall", Vector3(0, -6, 2), false, false], ["fly", Vector3(0, 1, 12), false, true]]
		for i in poses.size():
			var x := (i - (poses.size() - 1) * 0.5) * 1.15
			var m := _model(_head, _acc, Vector3(x, 0, 0))
			m.rotation_degrees.y = 90  # side-on: the gait reads best in profile
			m.set_meta("pose", poses[i])
			m.set_meta("phase", i * 0.37)  # staggered phases across the walk/run frames
			models.append(m)
			_label(poses[i][0], Vector3(x, 2.25, 0))
		cam.fov = 36
		cam.position = Vector3(0, 1.3, 13.5)
		cam.look_at(Vector3(0, 1.0, 0))
	if _fov > 0.0:
		cam.fov = _fov
	# Let the animation run; poses get staggered phases.
	for f in 90:
		for m in models:
			if m.has_meta("pose"):
				var p: Array = m.get_meta("pose")
				m.update_movement(p[1], p[2], p[3])
				if f == 30 and m.anim:
					m.anim.seek(float(m.get_meta("phase")), true)
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(_out)
	print("saved ", _out)
	quit()
