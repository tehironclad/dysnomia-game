extends ArcadeWorld
## Pact Forge, dived into: a forge floor in the Void. The signal's bits stand as a row of plinths
## (dim until forged, ice for a square, gold for a square × base), the live accumulator hangs over
## them in neon, and the seal it must reach burns above. On a Wheatstone pact a diamond bridge rises
## with its four arms (LAU, GWAT, YUE, QING), lighting gold when it balances. The 2D game
## (pact_forge.gd) owns every number; this only stages them.

const MAX_BITS := 24
const ARM_COLORS := {"LAU": MAGENTA, "GWAT": Color("#9dff7a"), "YUE": GOLD, "QING": ICE}

var _plinths: Array = []
var _bit_labels: Array = []
var _acc: Label3D
var _seal: Label3D
var _head: Label3D
var _msg: Label3D
var _bridge: Node3D
var _arms := {}
var _bridge_ring: MeshInstance3D
var _core: MeshInstance3D


func controls_list() -> Array:
	return [["%s / ↑" % ControlsHelp.key_of("move_forward"), "square (the bit is 0)"],
		[ControlsHelp.key_of("jump"), "square, then × base (the bit is 1)"]]


func controls_hint() -> String:
	return "%s square (bit 0) · %s square × base (bit 1)" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("jump")]


func _build() -> void:
	make_environment(Color(0.006, 0.004, 0.014), Color(0.04, 0.0, 0.06), 0.006, 1.2)
	make_camera(62.0)
	camera.position = Vector3(0, 3.2, 9.5)
	camera.look_at(Vector3(0, 1.6, 0), Vector3.UP)
	starfield(700, 220.0, 0xFA77, 1.6)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 25, 0)
	key.light_energy = 0.7
	add_child(key)
	var floor_m := PlaneMesh.new()
	floor_m.size = Vector2(40, 40)
	add_mesh(floor_m, mat(Color(0.02, 0.02, 0.04), 0.9))
	for i in MAX_BITS:
		var p := add_mesh(box_mesh(Vector3(0.36, 0.5, 0.36)), neon_mat(DIM, 0.6))
		p.visible = false
		_plinths.append(p)
		var l := label3d("", 48, INK)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.004
		l.visible = false
		_bit_labels.append(l)
	_core = add_mesh(_sphere(0.45), neon_mat(accent, 2.2))
	_core.position = Vector3(0, 2.0, -1.5)
	_acc = _label(96, ICE, Vector3(0, 3.0, 0))
	_seal = _label(56, GOLD, Vector3(0, 4.0, -1.0))
	_head = _label(40, INK, Vector3(0, 4.8, -1.5))
	_msg = _label(52, GOLD, Vector3(0, 2.4, 1.0))
	_bridge = Node3D.new()
	_bridge.position = Vector3(0, 1.4, -3.0)
	add_child(_bridge)
	var tm := TorusMesh.new()
	tm.inner_radius = 2.1
	tm.outer_radius = 2.2
	tm.rings = 4
	tm.ring_segments = 4
	_bridge_ring = add_mesh(tm, neon_mat(ICE, 1.4), _bridge)
	_bridge_ring.rotation = Vector3(PI * 0.5, 0, PI * 0.25)
	var spots := {"LAU": Vector3(-1.6, 1.6, 0), "GWAT": Vector3(1.6, 1.6, 0), "YUE": Vector3(-1.6, -1.2, 0), "QING": Vector3(1.6, -1.2, 0)}
	for arm in spots:
		var l := label3d("", 40, ARM_COLORS[arm])
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.004
		l.position = spots[arm]
		remove_child(l)
		_bridge.add_child(l)
		_arms[arm] = l
	_bridge.visible = false


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s


func _label(size: int, c: Color, pos: Vector3) -> Label3D:
	var l := label3d("", size, c)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.005
	l.position = pos
	return l


func _sync(delta: float) -> void:
	var g = game
	var n: int = g.bits.size()
	var span := minf(0.5, 9.0 / maxf(1.0, n))
	for i in MAX_BITS:
		var p: MeshInstance3D = _plinths[i]
		var l: Label3D = _bit_labels[i]
		p.visible = i < n
		l.visible = i < n
		if i >= n:
			continue
		var x := (i - (n - 1) * 0.5) * span
		var c := DIM
		var h := 0.25
		if i < g.idx:
			c = GOLD if g.bits[i] == 1 else ICE
			h = 0.55 if g.bits[i] == 1 else 0.4
		elif i == g.idx and g.sealed <= 0.0:
			c = MAGENTA if g.jam > 0.0 else INK
			h = 0.3 + 0.06 * sin(_t * 8.0)
		p.position = Vector3(x, h * 0.5, 0)
		p.scale = Vector3(span / 0.5 * 0.8, h / 0.5, 0.8)
		p.material_override.set_shader_parameter("color", c)
		p.material_override.set_shader_parameter("energy", 2.4 if i < g.idx else 0.8)
		l.text = str(g.bits[i])
		l.modulate = c
		l.position = Vector3(x, h + 0.25, 0.2)
	_acc.text = str(g.acc)
	_acc.modulate = MAGENTA if g.jam > 0.0 else (GOLD if g.sealed > 0.0 else ICE)
	_seal.text = "SEAL %d" % g.target
	_head.text = "PACT %d · %s · GUARD %d · %d^%d mod P" % [g.pact_n, g.ORDERS[g.order], g.guard, g.base, g.signal_exp]
	_head.modulate = g.ORDER_COLORS[g.order]
	_msg.text = g.msg
	_msg.modulate = GOLD if g.sealed > 0.0 else MAGENTA
	_core.rotation.y += delta * (3.0 if g.flash > 0.0 else 0.6)
	_core.material_override.set_shader_parameter("color", g.flash_c if g.flash > 0.0 else accent)
	var br: Dictionary = g.bridge
	_bridge.visible = not br.is_empty()
	if _bridge.visible:
		_arms["LAU"].text = "LAU %d" % int(br["lau"])
		_arms["GWAT"].text = "GWAT %d" % int(br["gwat"])
		_arms["QING"].text = "QING %d" % int(br["qing"])
		_arms["YUE"].text = "YUE %s" % (str(g.acc) if g.idx > 0 else "?")
		_bridge_ring.material_override.set_shader_parameter("color", GOLD if g.balanced else ICE)
		_bridge.rotation.y = 0.15 * sin(_t * 0.7)
	# A slow sway so the floor reads as a place.
	camera.position = Vector3(sin(_t * 0.25) * 1.2, 3.2, 9.5)
	camera.look_at(Vector3(0, 1.8, -0.5), Vector3.UP)


func hud() -> Dictionary:
	var g = game
	var out := {"stats": PackedStringArray(["PACT %d" % g.pact_n, "BIT %d / %d" % [g.idx, g.bits.size()], "SEALS IN A ROW %d" % g.streak]),
		"flash": g.flash, "flash_color": g.flash_c}
	out["bars"] = [["CLOCK", clampf(g.clock / g.clock_max, 0.0, 1.0), MAGENTA if g.clock < g.clock_max * 0.25 else ICE]]
	return out
