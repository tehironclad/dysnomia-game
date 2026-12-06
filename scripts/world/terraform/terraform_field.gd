class_name TerraformField
extends Node3D
## Terraforming, out on the land (TerraformBook; LEARNINGS §63): reads this QING's 🌱 room lines from the chain, draws
## every counted site where it was staked, and lets you take the next step. Out past the Core plain, `terraform` stakes
## a site where you stand; by a site, Use takes its next step once its blocks have come (anyone may: shared work).
## Each step is one room line (CHOA.Chat: simulate → sign → receipt → read back), so it is the same for every player
## here and says who did it. What stands on a site is scenery from those lines; what grows is her quarter's kingdom.

signal changed  ## the sites were read again

const POLL_S := 60.0
const NEAR_M := 8.0          ## Use reaches a site from here
const ROAD_KEEP_M := 9.0     ## no staking on a road (the rule itself never looks at roads: they are ours to keep clear)
const SEE_M := 260.0         ## sites are drawn within this
const DETAIL_M := 120.0      ## small parts within this

var qing := ""
var sites: Array = []
var dropped: Array = []
var head := -1
var read_ok := false
var read_error := ""
var _scanned := TerraformBook.FROM_BLOCK - 1
var _lines: Array = []       ## resolved 🌱 lines {text, tx, block, log_index, from}
var _nodes := {}             ## id → {root, stage}
var _core: Node3D
var _hud
var _player: Node3D
var _h: Callable             ## Core-relative (x, z) → Core-relative height
var _road: Callable          ## Core-relative (x, z) → metres to a road
var _keep: Array = []        ## [{at: Vector2 Core-relative, r}] places to keep clear
var _reading := false
var _posting := false
var _prompt := ""
var _near_site: Dictionary = {}
var _can_stake := false
var _ground_mat: StandardMaterial3D
var _previewing := false


func setup(p_qing: String, core: Node3D, hud, player: Node3D, height_fn: Callable, road_dist: Callable, keep: Array) -> void:
	name = "TerraformField"
	qing = p_qing.to_lower()
	_core = core
	_hud = hud
	_player = player
	_h = height_fn
	_road = road_dist
	_keep = keep
	var t := Timer.new()
	t.wait_time = POLL_S
	t.timeout.connect(read)
	add_child(t)
	t.start()
	_explain()
	read.call_deferred()


## Reads the room lines since the last read (the chain's own logs), resolves each 🌱 line's signer, and redraws.
func read() -> void:
	if _reading or _previewing or qing == "" or not is_inside_tree():
		return
	_reading = true
	var h: int = await Chain.refresh_head()
	if h < 0:
		read_ok = false
		read_error = "the chain head could not be read"
		_reading = false
		_explain()
		return
	head = h
	var r: Dictionary = await ChatLog.tail(qing, true, _scanned, head)
	if not is_inside_tree():
		return
	if not r["ok"]:
		read_ok = false
		read_error = "eth_getLogs failed"
		_reading = false
		_explain()
		return
	var all_from := true
	for l in r["lines"]:
		if TerraformBook.parse(String(l.get("text", ""))).is_empty():
			continue
		var from := await TableBook.tx_from(String(l["tx"]))
		if from == "":
			all_from = false
		var x: Dictionary = l.duplicate()
		x["from"] = from
		_lines.append(x)
	if all_from:
		_scanned = head
	else:  # a signer not read yet: read those blocks again next time (lines already kept are replaced)
		_lines = _lines.filter(func(x): return String(x["from"]) != "")
	var c := TerraformBook.compile(_lines)
	sites = c.sites
	dropped = c.dropped
	read_ok = true
	read_error = ""
	_reading = false
	_redraw()
	_explain()
	changed.emit()


# --- Drawing -------------------------------------------------------------------------------------------------------------

func _redraw() -> void:
	var seen := {}
	for s in sites:
		seen[s.id] = true
		var have: Dictionary = _nodes.get(s.id, {})
		var grown := snappedf(TerraformBook.growth(s, head), 0.05)
		if not have.is_empty() and have.stage == s.stage and is_equal_approx(float(have.get("grown", 0.0)), grown):
			(have.label as Label3D).text = _plaque(s)
			continue
		if not have.is_empty():
			(have.root as Node3D).queue_free()
		_nodes[s.id] = _build(s, grown)
	for id in _nodes.keys():
		if not seen.has(id):
			(_nodes[id].root as Node3D).queue_free()
			_nodes.erase(id)


func _at(x: float, z: float, lift: float = 0.0) -> Vector3:
	return _core.global_position + Vector3(x, float(_h.call(x, z)) + lift, z)


func _build(s: Dictionary, grown: float) -> Dictionary:
	var kd: Dictionary = Qingdom.KINGDOMS[TerraformBook.kingdom_of(s)]
	var c: Color = kd.night
	var root := Node3D.new()
	root.name = "Site_" + String(s.id)
	add_child(root)
	var sp := _spread(s.x, s.z)
	var drop := 0.0
	if s.stage == "terra":
		root.global_position = _at(s.x, s.z, -0.05)
	else:  # built up: the terraces stand on the middle of the ground under them and reach down past the lowest
		root.global_position = _core.global_position + Vector3(s.x, (sp.x + sp.y) * 0.5 - 0.05, s.z)
		drop = minf((sp.y - sp.x) * 0.5 + 0.3, 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = String(s.id).hex_to_int()
	root.rotation.y = rng.randf() * TAU
	var steel := VehicleModels.mat(Color(0.13, 0.135, 0.15), 0.4, 0.8)
	# Terra: the ground raked and staked out, a rope of light at knee height, a survey lamp on a tripod.
	_disc(root, 6.4, 0.05, 0.03, _ground())
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		var p := Vector3(cos(a), 0, sin(a)) * 6.6
		StorefrontKit.box(root, Vector3(0.09, 1.3, 0.09), p + Vector3(0, 0.65, 0), steel)
		StorefrontKit.box(root, Vector3(0.14, 0.1, 0.14), p + Vector3(0, 1.33, 0), StorefrontKit.glow(c, 1.6))
	var rope := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 6.58
	t.outer_radius = 6.64
	t.rings = 48
	t.ring_segments = 4
	rope.mesh = t
	rope.position.y = 0.95
	rope.material_override = CoreDressing.glow_dim(c, 0.35)
	root.add_child(rope)
	if s.stage == "terra":
		for k in 3:
			var a := k * TAU / 3.0
			var leg := StorefrontKit.box(root, Vector3(0.05, 1.7, 0.05), Vector3(cos(a) * 0.35, 0.82, sin(a) * 0.35), steel)
			leg.rotation = Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2)
		StorefrontKit.box(root, Vector3(0.22, 0.16, 0.22), Vector3(0, 1.72, 0), StorefrontKit.glow(c, 2.4))
	# Firma: the ground built up in two terraces of compacted regolith, a hairline of light at each edge.
	if s.stage != "terra":
		_disc(root, 6.2, 0.26 + drop, 0.13 - drop * 0.5, _ground(true), 6.5)
		_disc(root, 4.4, 0.2, 0.36, _ground(true), 4.7)
		for r in [6.2, 4.4]:
			var edge := MeshInstance3D.new()
			var et := TorusMesh.new()
			et.inner_radius = r - 0.03
			et.outer_radius = r + 0.03
			et.rings = 48
			et.ring_segments = 4
			edge.mesh = et
			edge.position.y = 0.26 if r > 5.0 else 0.46
			edge.material_override = CoreDressing.glow_dim(c, 0.5)
			root.add_child(edge)
	# Life: her quarter's kingdom grows on the top terrace.
	if s.stage == "life":
		var g := maxf(grown, 0.15)
		match TerraformBook.kingdom_of(s):
			"plant":
				_plants(root, rng, g, c)
			"machine":
				_machine(root, rng, g, c, steel)
			"animal":
				_animals(root, rng, g, c)
			_:
				_fungi(root, rng, g, c)
	# The plaque: what this is, who did each step, and what comes next.
	var post := StorefrontKit.box(root, Vector3(0.12, 1.5, 0.12), Vector3(0, 0.75, -7.4), steel)
	post.name = "PlaquePost"
	var lab := Label3D.new()
	lab.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 26
	lab.pixel_size = 0.0075
	lab.outline_size = 6
	lab.modulate = Color(0.92, 0.94, 1.0)
	lab.position = Vector3(0, 2.4, -7.4)
	lab.visibility_range_end = 45.0
	lab.text = _plaque(s)
	root.add_child(lab)
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var small := gi.get_aabb().size.length() < 2.0
		gi.visibility_range_end = DETAIL_M if small else SEE_M
		if small:
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"root": root, "stage": s.stage, "grown": grown, "label": lab}


## Pure-ish: the lowest and highest ground (Core-relative) under a site's 6.6 m radius: Vector2(min, max).
func _spread(x: float, z: float) -> Vector2:
	var lo := float(_h.call(x, z))
	var hi := lo
	for k in 8:
		var a := k * TAU / 8.0
		var y := float(_h.call(x + cos(a) * 6.6, z + sin(a) * 6.6))
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return Vector2(lo, hi)


func _disc(root: Node3D, r: float, h: float, y: float, m: Material, bottom: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = bottom if bottom > 0.0 else r
	cm.height = h
	cm.radial_segments = 40
	cm.rings = 1
	mi.mesh = cm
	mi.position.y = y
	mi.material_override = m
	root.add_child(mi)
	return mi


func _ground(firm: bool = false) -> StandardMaterial3D:
	if _ground_mat == null:
		_ground_mat = StandardMaterial3D.new()
		_ground_mat.albedo_texture = load("res://assets/textures/polyhaven/moon_dusted_02/moon_dusted_02_diff_1k.jpg")
		_ground_mat.normal_enabled = true
		_ground_mat.normal_texture = load("res://assets/textures/polyhaven/moon_dusted_02/moon_dusted_02_nor_gl_1k.jpg")
		_ground_mat.uv1_triplanar = true
		_ground_mat.uv1_scale = Vector3.ONE * 0.5
		_ground_mat.roughness = 0.95
		_ground_mat.albedo_color = Color(0.7, 0.68, 0.72)  # raked: a shade darker than the regolith round it
	if not firm:
		return _ground_mat
	var m := _ground_mat.duplicate() as StandardMaterial3D
	m.albedo_color = Color(0.92, 0.9, 0.94)  # compacted: paler, finer
	m.uv1_scale = Vector3.ONE * 1.4
	return m


## North, ❖ her Plant kingdom: jointed stems with toothed collars at every node (her Equisetum's phytomers).
func _plants(root: Node3D, rng: RandomNumberGenerator, g: float, c: Color) -> void:
	var n := int(8 + 22 * g)
	var stem := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.06
	cm.height = 1.0
	cm.radial_segments = 6
	mm.mesh = cm
	var col := MultiMeshInstance3D.new()
	var mc := MultiMesh.new()
	mc.transform_format = MultiMesh.TRANSFORM_3D
	var tm := CylinderMesh.new()
	tm.top_radius = 0.1
	tm.bottom_radius = 0.07
	tm.height = 0.07
	tm.radial_segments = 8
	mc.mesh = tm
	var stems: Array = []
	var collars: Array = []
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 4.0
		var h := (0.9 + rng.randf() * 3.6) * g
		var base := Vector3(cos(a) * r, 0.46, sin(a) * r)
		var lean := Basis(Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5).normalized(), rng.randf() * 0.12)
		stems.append(Transform3D(lean.scaled(Vector3(1, h, 1)), base + lean * Vector3(0, h * 0.5, 0)))
		var nodes := int(2 + h * 2.2)
		for k in nodes:
			collars.append(Transform3D(lean, base + lean * Vector3(0, h * (k + 1) / float(nodes + 1), 0)))
	mm.instance_count = stems.size()
	for i in stems.size():
		mm.set_instance_transform(i, stems[i])
	mc.instance_count = collars.size()
	for i in collars.size():
		mc.set_instance_transform(i, collars[i])
	stem.multimesh = mm
	stem.material_override = VehicleModels.mat(Color(0.12, 0.42, 0.28), 0.6, 0.0)
	col.multimesh = mc
	col.material_override = CoreDressing.glow_dim(c, 0.55)
	root.add_child(stem)
	root.add_child(col)
	_disc(root, 4.2, 0.02, 0.47, CoreDressing.glow_dim(c.darkened(0.5), 0.12))  # a moss of light under them


## East, ◈ her Machine kingdom: a condenser mast with its rings, panels round it and pipes out to the rim.
func _machine(root: Node3D, rng: RandomNumberGenerator, g: float, c: Color, steel: Material) -> void:
	var h := 3.0 + 6.0 * g
	var mast := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.18
	cm.bottom_radius = 0.32
	cm.height = h
	mast.mesh = cm
	mast.position.y = 0.46 + h * 0.5
	mast.material_override = steel
	root.add_child(mast)
	for k in int(2 + 3 * g):
		var ring := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = 0.34
		rt.outer_radius = 0.42
		ring.mesh = rt
		ring.position.y = 0.46 + h * (k + 1) / (3.0 + 3.0 * g)
		ring.material_override = CoreDressing.glow_dim(c, 0.6)
		root.add_child(ring)
	StorefrontKit.box(root, Vector3(0.3, 0.3, 0.3), Vector3(0, 0.46 + h + 0.15, 0), StorefrontKit.glow(c, 2.5))
	var panels := int(2 + 4 * g)
	for k in panels:
		var a := k * TAU / panels + 0.3
		var p := StorefrontKit.box(root, Vector3(1.4, 0.04, 0.9), Vector3(cos(a) * 2.8, 0.95, sin(a) * 2.8),
			VehicleModels.mat(Color(0.06, 0.09, 0.16), 0.15, 0.7))
		p.rotation = Vector3(0, -a, 0.45)
		StorefrontKit.box(root, Vector3(0.06, 0.5, 0.06), Vector3(cos(a) * 2.8, 0.7, sin(a) * 2.8), steel)
		var pipe := StorefrontKit.box(root, Vector3(2.4, 0.09, 0.09), Vector3(cos(a + 0.5) * 2.0, 0.52, sin(a + 0.5) * 2.0), steel)
		pipe.rotation.y = -(a + 0.5)


## South, ▲ her Animal kingdom: burrow mounds with their mouths, and a clutch of eggs glowing in the middle.
func _animals(root: Node3D, rng: RandomNumberGenerator, g: float, c: Color) -> void:
	var mounds := int(3 + 4 * g)
	for k in mounds:
		var a := k * TAU / mounds + rng.randf() * 0.4
		var r := 2.6 + rng.randf() * 1.2
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.7 + 0.4 * g
		sm.height = 0.7 + 0.4 * g
		sm.radial_segments = 16
		sm.rings = 8
		m.mesh = sm
		m.position = Vector3(cos(a) * r, 0.46, sin(a) * r)
		m.material_override = _ground(true)
		root.add_child(m)
		var hole := _disc(root, 0.22 + 0.1 * g, 0.02, 0.0, VehicleModels.mat(Color(0.01, 0.01, 0.015), 1.0, 0.0))
		hole.position = Vector3(cos(a) * (r - 0.5), 0.62 + 0.15 * g, sin(a) * (r - 0.5))
		hole.rotation = Vector3(0, -a, PI * 0.42)
	var eggs := int(3 + 6 * g)
	for k in eggs:
		var a := k * TAU / eggs
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.42
		e.mesh = sm
		e.position = Vector3(cos(a) * 0.5, 0.62, sin(a) * 0.5)
		e.rotation.z = 0.3
		e.material_override = CoreDressing.glow_dim(c, 0.5)
		root.add_child(e)


## West, ✦ her Fungal kingdom: caps on pale stems, and the mycelium spreading out from them as hairlines of light.
func _fungi(root: Node3D, rng: RandomNumberGenerator, g: float, c: Color) -> void:
	var n := int(5 + 14 * g)
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 3.8
		var h := (0.4 + rng.randf() * 2.2) * g + 0.2
		var p := Vector3(cos(a) * r, 0.46, sin(a) * r)
		var st := StorefrontKit.box(root, Vector3(0.08 + 0.06 * h, h, 0.08 + 0.06 * h), p + Vector3(0, h * 0.5, 0),
			VehicleModels.mat(Color(0.75, 0.72, 0.68), 0.7, 0.0))
		st.name = "Stem"
		var cap := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.2 + 0.32 * h
		sm.height = (0.2 + 0.32 * h) * 0.8
		sm.is_hemisphere = true
		sm.radial_segments = 16
		sm.rings = 6
		cap.mesh = sm
		cap.position = p + Vector3(0, h, 0)
		cap.material_override = CoreDressing.glow_dim(c, 0.35 + 0.3 * rng.randf())
		root.add_child(cap)
	for k in int(6 + 10 * g):
		var a := k * TAU / (6.0 + 10.0 * g) + rng.randf() * 0.3
		var len := 2.0 + 3.0 * g
		var hair := StorefrontKit.box(root, Vector3(len, 0.012, 0.03), Vector3(cos(a) * len * 0.5, 0.47, sin(a) * len * 0.5), CoreDressing.glow_dim(c, 0.4))
		hair.rotation.y = -a


func _plaque(s: Dictionary) -> String:
	var kd: Dictionary = Qingdom.KINGDOMS[TerraformBook.kingdom_of(s)]
	var lines := PackedStringArray(["%s TERRAFORM · site %s · %s quarter" % [kd.sigil, s.id, String(s.quarter).to_upper()]])
	for st in TerraformBook.STAGES:
		if s.by.has(st):
			lines.append("%s %s by %s · block %s" % [st.to_upper(), TerraformBook.STAGE_WORDS[st], TableBook.short(String(s.by[st])),
				ArcadeScores.grouped(int(s.at[st]))])
	var nx := TerraformBook.next_step(s)
	if nx.is_empty():
		lines.append("her %s kingdom grows here: %d %%" % [kd.name, int(round(TerraformBook.growth(s, head) * 100.0))])
	elif head >= 0 and head >= int(nx.from):
		lines.append("%s: ready now, anyone (%s)" % [String(nx.op).to_upper(), ControlsHelp.key_of("interact")])
	else:
		lines.append("%s from block %s%s" % [String(nx.op).to_upper(), ArcadeScores.grouped(int(nx.from)),
			(" (~%s)" % WeatherForecast.minutes(int(nx.from) - head)) if head >= 0 else ""])
	return "\n".join(lines)


# --- Playing -------------------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _player == null or _core == null or _hud == null or not _player.is_visible_in_tree():
		_set_prompt("")
		return
	var rel := Vector2(_player.global_position.x - _core.global_position.x, _player.global_position.z - _core.global_position.z)
	_near_site = {}
	var best := NEAR_M
	for s in sites:
		var d := rel.distance_to(Vector2(s.x, s.z))
		if d < best:
			best = d
			_near_site = s
	_can_stake = false
	if not _near_site.is_empty():
		var nx := TerraformBook.next_step(_near_site)
		if nx.is_empty():
			_set_prompt("")
		elif head >= int(nx.from):
			_set_prompt("%s  %s site %s (one room line; anyone may)" % [ControlsHelp.key_of("interact"),
				"firm up" if nx.op == "firma" else "bring to life", _near_site.id])
		else:
			_set_prompt("")
		return
	if not read_ok or not TerraformBook.on_land(rel.x, rel.y):
		_set_prompt("")
		return
	var wallet := String(Session.wallet)
	_can_stake = TerraformBook.stake_check(sites, wallet, rel.x, rel.y) == "" and _clear_here(rel)
	_set_prompt(("%s  stake a terraform site here (terra → firma → life; one room line)" % ControlsHelp.key_of("terraform")) if _can_stake else "")


func _clear_here(rel: Vector2) -> bool:
	if _road.is_valid() and float(_road.call(rel.x, rel.y)) < ROAD_KEEP_M:
		return false
	var sp := _spread(rel.x, rel.y)
	if sp.y - sp.x > 1.5:
		return false  # too steep to build up here (the rule allows it; the game helps you pick level ground)
	for k in _keep:
		if rel.distance_to(k.at) < float(k.r) + 8.0:
			return false
	return true


func _set_prompt(t: String) -> void:
	if t == _prompt:
		return
	_prompt = t
	if t == "":
		_hud.hide_prompt()
	else:
		_hud.show_prompt(t)


func _unhandled_input(event: InputEvent) -> void:
	if _posting:
		return
	if event.is_action_pressed("interact") and not _near_site.is_empty():
		var nx := TerraformBook.next_step(_near_site)
		if nx.is_empty() or head < int(nx.from):
			return
		get_viewport().set_input_as_handled()
		_post(TerraformBook.line_step(String(nx.op), String(_near_site.id)),
			"Terraform · %s site %s" % ["firm up" if nx.op == "firma" else "bring to life", _near_site.id])
	elif event.is_action_pressed("terraform") and _can_stake:
		get_viewport().set_input_as_handled()
		var rel := Vector2(_player.global_position.x - _core.global_position.x, _player.global_position.z - _core.global_position.z)
		var x := roundi(rel.x)
		var z := roundi(rel.y)
		_post(TerraformBook.line_terra(x, z), "Terraform · stake a site at %d, %d" % [x, z])


## One step as a room line, through the same path as every room line (TableBook.post: Wallet.send simulates, signs,
## waits for the receipt; the line is read back from its block); then the sites are read again.
func _post(text: String, label: String) -> void:
	var blocker := ChatController._signer_blocker()
	if blocker == "":
		blocker = ChatController._identity_blocker()
	var ctx := {"qing": qing, "room_name": String(Registry.get_territory(qing).get("name", ""))}
	if blocker != "":
		_hud.ticker("TERRAFORM · %s" % blocker, DeepFieldTheme.MUTED, 8.0)
		AccessSteps.popup(self, "terraform", ctx)
		return
	_posting = true
	_hud.ticker("TERRAFORM · approve the room line in your wallet window… (simulate → sign → receipt → read back)", DeepFieldTheme.MUTED, 12.0)
	var res: Dictionary = await TableBook.post(qing, text, label)
	_posting = false
	if not is_inside_tree():
		return
	if not res.get("ok", false):
		_hud.ticker("TERRAFORM · not posted (%s): %s" % [res.get("stage", "?"), res.get("message", "cancelled")], DeepFieldTheme.MUTED, 10.0)
		if AccessSteps.goal_for_failure(res, "terraform") != "":
			AccessSteps.popup(self, "terraform", ctx)
		return
	await read()
	var mine: Array = sites.filter(func(s): return TerraformBook.id_of(String(res["hash"])) == s.id or s.at.values().has(int(res["block"])))
	_hud.ticker("TERRAFORM · posted in block %s and read back · %s" % [ArcadeScores.grouped(int(res["block"])),
		"it counts" if not mine.is_empty() else "not counted (%s)" % _why_dropped(String(res["hash"]))], Color("#9be7c4"), 12.0)
	Cues.play(self, "confirm")


func _why_dropped(tx: String) -> String:
	for d in dropped:
		if String(d.tx) == tx.to_lower():
			return String(d.why)
	return "still being read"


## Tools' still (--view=terraform): a PREVIEW of the three steps and her four kingdoms grown, never read from the chain.
func preview() -> void:
	_previewing = true
	head = TerraformBook.FROM_BLOCK + 50000
	var demo: Array = []
	# Seven sites between the south and east quarters: the three steps, then her four kingdoms grown (each forced to a
	# kingdom for the picture; a real site's kingdom is its quarter's).
	var at := [[96, 118, "terra", "south"], [122, 104, "firma", "south"], [150, 92, "life", "east"], [108, 146, "life", "south"],
		[136, 132, "life", "north"], [164, 120, "life", "west"], [80, 150, "life", "south"]]
	for i in at.size():
		var b := TerraformBook.FROM_BLOCK + 10 * i
		var s := {"id": "0x%08x" % (0xc0ffee00 + i), "x": at[i][0], "z": at[i][1], "quarter": at[i][3], "stage": at[i][2],
			"by": {"terra": "0x0000000000000000000000000000000000000001"}, "at": {"terra": b}, "tx": ""}
		if at[i][2] != "terra":
			s.by["firma"] = s.by.terra
			s.at["firma"] = b + TerraformBook.STAGE_BLOCKS
		if at[i][2] == "life":
			s.by["life"] = s.by.terra
			s.at["life"] = head - (400 if i == 6 else 30000)  # one sprouting, the rest grown
		demo.append(s)
	sites = demo
	read_ok = true
	set_process(false)
	_redraw()
	for id in _nodes:
		var lab: Label3D = _nodes[id].label
		lab.text = "PREVIEW · " + lab.text


func _explain() -> void:
	var counts := {"terra": 0, "firma": 0, "life": 0}
	for s in sites:
		counts[s.stage] += 1
	Inspector.register(self, "Terraforming",
		"%s\nRule (ours, after her roadmap's three words terra → firma → life): each step is a room line in this QING (🌱 terra x z · 🌱 firma <site> · 🌱 life <site>), read back from the chain by everyone. A site stands out on the land (%d m or more from the Core), %d m from any other; %d per wallet, %d per territory. Each step comes %d blocks (~1 h) after the last, and anyone may take it. What grows is her quarter's kingdom. AFFECTION's terraform calls change no land, and nothing here says they do.\n%s" % [
			("Read to block %s: %d sites (%d staked, %d firm, %d living); %d lines not counted." % [ArcadeScores.grouped(head), sites.size(),
				counts.terra, counts.firma, counts.life, dropped.size()]) if read_ok else ("Not read: %s (—)." % read_error if read_error != "" else "Reading this QING's room lines…"),
			int(TerraformBook.QUARTER_FROM_M), int(TerraformBook.SITE_GAP_M), TerraformBook.PER_WALLET, TerraformBook.MAX_SITES,
			TerraformBook.STAGE_BLOCKS, "Key: %s stakes a site where you stand; Use at a site takes its next step." % ControlsHelp.key_of("terraform")])
