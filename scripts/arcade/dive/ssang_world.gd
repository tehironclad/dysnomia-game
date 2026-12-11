extends ArcadeWorld
## Ssang, dived into: her steam nozzle side-on, a channel of dark iron walls lit along their lips, steam streaming
## through it (faster in the throat), the Turtle (her QFN-16 body with four flippers and its slug) and the striped
## Zorse holding its twin-armed trap over the cushion. The 2D game (ssang.gd) rules every step; this only stages it.
## Her units (960 × 440, y down) become metres at M a unit, y up.

const M := 0.01
const DEPTH := 1.6
const STEAM := 90
var wall_out := 3.0  ## how far the walls reach past the channel (m); the town's rig (WP 26.1) has them thinner, a pipe

var _walls: MeshInstance3D
var _walls_level := -1
var _turtle: Node3D
var _jet: MeshInstance3D
var _zorse: Node3D
var _arm_a: Node3D
var _arm_b: Node3D
var _arm_mat: ShaderMaterial
var _lips: MeshInstance3D
var _steam: MultiMesh
var _drops: MultiMesh


func controls_list() -> Array:
	if game != null and game.has_method("duo_stats"):  # WP 23.3: two players, one key each
		return [["%s / →" % ControlsHelp.key_of("move_right"), "pilot jets the Turtle"], ["%s / ←" % ControlsHelp.key_of("move_left"), "keeper holds the trap"]]
	return [["%s / %s" % [ControlsHelp.key_of("move_right"), ControlsHelp.key_of("jump")], "jet"],
		[ControlsHelp.key_of("move_left"), "hold: open the trap"]]


func controls_hint() -> String:
	if game != null and game.has_method("duo_stats"):
		return "pilot: %s or → jets · keeper: hold %s or ← to open the trap" % [ControlsHelp.key_of("move_right"), ControlsHelp.key_of("move_left")]
	return "%s or %s jet · hold %s: open the trap" % [ControlsHelp.key_of("move_right"), ControlsHelp.key_of("jump"), ControlsHelp.key_of("move_left")]


func _v(px: float, py: float, z: float = 0.0) -> Vector3:
	return Vector3((px - 480.0) * M, (220.0 - py) * M, z)


func _build() -> void:
	make_environment(Color(0.008, 0.01, 0.02), Color(0.05, 0.08, 0.12), 0.02, 1.2)
	make_camera(52.0)
	if not in_place:  # in a town (the Ssang rig, WP 26.1) the town's sun lights it
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-35, 20, 0)
		key.light_energy = 0.7
		add_child(key)
	_walls = MeshInstance3D.new()
	add_child(_walls)
	_lips = MeshInstance3D.new()
	_lips.material_override = neon_mat(Color("#bde6fc"), 1.6)
	add_child(_lips)
	# The Turtle: her QFN-16 body (teal), sixteen mint pads flush in its edge, the slug, four flippers, an eye.
	_turtle = Node3D.new()
	add_child(_turtle)
	var teal := mat(Color("#008c73"), 0.45)
	var mint := neon_mat(Color("#ccfceb"), 1.2)
	add_mesh(box_mesh(Vector3(0.26, 0.26, 0.07)), teal, _turtle)
	for i in 4:
		var t := -0.075 + i * 0.05
		for at in [Vector3(t, 0.125, 0), Vector3(t, -0.125, 0), Vector3(0.125, t, 0), Vector3(-0.125, t, 0)]:
			var p := add_mesh(box_mesh(Vector3(0.03, 0.03, 0.075)), mint, _turtle)
			p.position = at
	var slug := add_mesh(box_mesh(Vector3(0.12, 0.12, 0.074)), mint, _turtle)
	slug.position = Vector3.ZERO
	for f in [[-0.13, 0.13, -0.7], [0.13, 0.13, 0.7], [0.13, -0.13, 2.4], [-0.13, -0.13, -2.4]]:
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.06
		var fl := add_mesh(s, teal, _turtle)
		fl.position = Vector3(f[0], f[1], 0)
		fl.rotation.z = f[2]
		fl.scale = Vector3(1.0, 0.5, 0.5)
	var eye := SphereMesh.new()
	eye.radius = 0.032
	eye.height = 0.064
	add_mesh(eye, mint, _turtle).position = Vector3(0.18, 0.02, 0.0)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.05
	cone.height = 0.4
	_jet = add_mesh(cone, neon_mat(Color(0.5, 0.91, 1.0), 2.5, true, 0.8), _turtle)
	_jet.rotation_degrees.z = 90.0
	_jet.position = Vector3(-0.33, 0, 0)
	# The Zorse: a striped body, its head and ears toward the Turtle, and the trap.
	_zorse = Node3D.new()
	add_child(_zorse)
	var hide := mat(Color("#e6dfd3"), 0.7)
	var ink := mat(Color("#1a1a1f"), 0.6)
	var body := SphereMesh.new()
	body.radius = 0.3
	body.height = 0.4
	add_mesh(body, hide, _zorse).position = Vector3(0.46, 0, 0)
	for i in 5:
		var st := add_mesh(box_mesh(Vector3(0.035, 0.36, 0.5)), ink, _zorse)
		st.position = Vector3(0.28 + i * 0.1, 0, 0)
		st.scale = Vector3(1.0, 1.0 - absf(i - 2) * 0.12, 1.0 - absf(i - 2) * 0.15)
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.18
	var hd := add_mesh(head, hide, _zorse)
	hd.position = Vector3(0.18, 0.24, 0)
	hd.rotation.z = 0.5
	for ex in [0.24, 0.16]:
		var ear := CylinderMesh.new()
		ear.top_radius = 0.0
		ear.bottom_radius = 0.035
		ear.height = 0.16
		add_mesh(ear, ink, _zorse).position = Vector3(ex, 0.42, 0)
	_arm_mat = neon_mat(Color("#edc44c"), 1.6)
	_arm_a = _arm(1.0)
	_arm_b = _arm(-1.0)
	var cushion := add_mesh(box_mesh(Vector3(0.8, 0.06, DEPTH * 0.8)), neon_mat(Color(0.4, 0.91, 0.98), 0.6, true, 0.35), _zorse)
	cushion.position = Vector3(0.2, -0.31, 0)
	# Steam and spilt water.
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	_steam = pool_multimesh(dot, neon_mat(Color(0.66, 0.9, 1.0), 0.8, true, 0.5), STEAM)
	_drops = pool_multimesh(dot, neon_mat(Color(0.5, 0.91, 1.0), 2.0), 24)
	_steam.visible_instance_count = STEAM
	_drops.visible_instance_count = 24
	for i in STEAM:
		_steam.set_instance_color(i, Color(1, 1, 1, 0.3 + (i % 5) * 0.12))
	for i in 24:
		_drops.set_instance_color(i, Color.WHITE)
	camera.position = Vector3(0, 0.5, 5.9)


func _arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0, side * 0.04, 0)
	_zorse.add_child(pivot)
	var bar := add_mesh(box_mesh(Vector3(0.3, 0.025, 0.05)), _arm_mat, pivot)
	bar.position = Vector3(-0.15, 0, 0)
	pivot.set_meta("side", side)
	return pivot


## The channel's two walls for this level's nozzle: a dark slab above the upper lip and one below the lower (their
## faces toward the camera), and each lip a lit ribbon. Rebuilt when the level (its throat) changes.
func _build_walls() -> void:
	var g = game
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 24.0
	var px := 0.0
	var z := DEPTH * 0.5
	while px < 960.0 - 0.1:
		var qx := px + step
		for wall in [-1.0, 1.0]:
			var a: Vector3 = _v(px, g.mid(px) + wall * g.half(px), z)
			var b: Vector3 = _v(qx, g.mid(qx) + wall * g.half(qx), z)
			var out := Vector3(0, -wall * wall_out, 0)  # away from the channel (her y is down)
			for v in [a, a + out, b + out, a, b + out, b]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(v)
			var w := Vector3(0, -wall * 0.035, 0.002)
			for v in [a, a + w, b + w, a, b + w, b]:
				lip.add_vertex(v)
			# the lip's floor, back into the channel's depth
			for v in [a, b, b - Vector3(0, 0, DEPTH), a, b - Vector3(0, 0, DEPTH), a - Vector3(0, 0, DEPTH)]:
				st.set_normal(Vector3(0, wall * -1.0, 0) * -1.0)
				st.add_vertex(v)
		px = qx
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.12) if not in_place else Color(0.3, 0.28, 0.26)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.5
	m.metallic = 0.4 if not in_place else 0.7
	m.emission_enabled = true
	m.emission = Color(0.03, 0.045, 0.06) if not in_place else Color(0.07, 0.08, 0.09)
	_walls.mesh = st.commit()
	_walls.material_override = m
	_lips.mesh = lip.commit()
	_walls_level = g.level


func _sync(_delta: float) -> void:
	var g = game
	if g.level != _walls_level:
		_build_walls()
	_turtle.position = _v(g.x, g.y, 0.0)
	_turtle.rotation.z = clampf(-g.vy / 400.0, -0.6, 0.6)
	_jet.visible = g.jet > 0.0
	_jet.scale = Vector3.ONE * (0.6 + g.jet * 2.0)
	_zorse.position = _v(g.trap_x(), g.trap_y, 0.0)
	var a: float = 0.95 if (g.trap_open or g.caught) else 0.15
	for arm in [_arm_a, _arm_b]:
		arm.rotation.z = -float(arm.get_meta("side")) * a
	_arm_mat.set_shader_parameter("color", Color("#edc44c") if a > 0.5 else Color("#7a8aad"))
	for i in STEAM:
		var px := fmod(i * 137.0 + g.lt * g.flow(fmod(i * 137.0, 960.0)) * 0.9, 960.0)
		var py: float = g.mid(px) + (float((i * 61) % 200) - 100.0) * g.half(px) / 110.0
		_steam.set_instance_transform(i, Transform3D(Basis(), _v(px, py, (float((i * 29) % 100) / 100.0 - 0.5) * DEPTH * 0.8)))
	var drops: Array = g.drops
	for i in 24:
		var t := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
		if i < drops.size():
			t = Transform3D(Basis(), _v(drops[i].x, drops[i].y, 0.1))
		_drops.set_instance_transform(i, t)
	# The camera holds the whole nozzle, as her page does, leaning a little toward the Turtle.
	var want := clampf(_turtle.position.x * 0.12, -0.4, 0.4)
	camera.position.x = lerpf(camera.position.x, want, 0.05)
	camera.look_at(Vector3(camera.position.x * 0.5, 0.0, 0.0), Vector3.UP)


func hud() -> Dictionary:
	var g = game
	var out := {"no_lives": true, "stats": PackedStringArray(["LEVEL %d" % g.level, "WATER %s mg" % g._thousands(g.mg), "MACH %.2f" % g.mach()]),
		"bars": [["WATER", float(g.mg) / float(g.MG0), ICE if g.mg == g.MG0 else GOLD]]}
	if g.has_method("duo_stats"):  # WP 23.3: Ssang for two
		var st: PackedStringArray = g.duo_stats()
		st.append_array(out["stats"])
		out["stats"] = st
	if g.msg_t > 0.0:
		out["center"] = g.msg
		out["center_color"] = GOLD if g.caught else INK
	return out
