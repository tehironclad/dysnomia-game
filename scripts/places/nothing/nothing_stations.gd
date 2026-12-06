class_name NothingStations
extends RefCounted
## The Nothing's stations, made to be seen (2026-12-06, the owner: "the beginning levels deffo need to be cooler. the
## forge and ember need to be more extravagant.. same with the rest of the levels"). Each step of the beginning is a
## place with a shape of its own that wakes as the chain says it may (NothingPlan.light: dark → current → done):
##   gas        a stone brazier: a bed of coals; once your wallet holds PLS a fire roars up, sparks and embers rising
##   forge      a furnace with an arched mouth and a chimney, a molten channel to an anvil, a hammer that strikes;
##              once forged, your LAU's plate floats over the anvil, turning
##   bind       CHO's ring as a gyroscope: three rings turning on three axes round a core of light
##   name       a monolith, a seam of light down its face, your name carved once it is set
##   wake       an egg in a cradle of ribs, veins of light; it glows as it wakes
##   play       a heart of two lobes that beats once you have played, a ring of light rippling out on each beat
##   affection  a spiral of pink light winding up from a ring on the floor
##   join       a column of light (the gates themselves stand round it)
## Scenery from the chain's facts only (NothingPlan), never a fact itself.

const FIRE := Color(1.0, 0.55, 0.15)
const MOLTEN := Color(1.0, 0.62, 0.2)


static func stone(c: Color = Color(0.11, 0.1, 0.12)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	m.metallic = 0.1
	return m


static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * e
	return m


static func _box(p: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi


static func _cyl(p: Node3D, top: float, bottom: float, h: float, at: Vector3, m: Material, seg := 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	mi.mesh = c
	mi.position = at
	mi.material_override = m
	p.add_child(mi)
	return mi


static func _ball(p: Node3D, r: float, at: Vector3, m: Material, h := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = h if h > 0.0 else r * 2.0
	mi.mesh = s
	mi.position = at
	mi.material_override = m
	p.add_child(mi)
	return mi


static func _ring(p: Node3D, r: float, w: float, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - w
	t.outer_radius = r
	t.rings = 64
	t.ring_segments = 10
	mi.mesh = t
	mi.position = at
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi


static var _soft: Texture2D


## A soft round dot for every particle (one texture, made once).
static func soft() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft


## A particle system: additive soft dots, `colors` along their life.
static func particles(p: Node3D, nm: String, amount: int, life: float, at: Vector3, emit_r: float, vel: Vector2, spread: float,
		gravity: Vector3, size: float, colors: Array, orbit := 0.0) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.name = nm
	g.amount = amount
	g.lifetime = life
	g.position = at
	g.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = emit_r
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = gravity
	pm.orbit_velocity_min = orbit
	pm.orbit_velocity_max = orbit * 1.4
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0]) if colors.size() == 3 else PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray(colors)
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft()
	q.material = m
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.emitting = false
	p.add_child(g)
	return g


## Builds a station's shape under `root`; returns the hero mesh, which wears the state material `mat` (lit by
## NothingPlan.light through nothing_place's _refresh).
const SCALE := {"bind": 1.5, "name": 1.25, "wake": 1.6, "play": 1.7, "affection": 1.5}


static func build(id: String, root: Node3D, mat: Material) -> MeshInstance3D:
	var shape := Node3D.new()  # the station's shape, scaled to stand beside a body (its sign is not)
	shape.name = "Shape"
	shape.scale = Vector3.ONE * float(SCALE.get(id, 1.0))
	root.add_child(shape)
	return _build(id, shape, mat)


static func _build(id: String, root: Node3D, mat: Material) -> MeshInstance3D:
	match id:
		"gas":
			return _ember(root, mat)
		"forge":
			return _forge(root, mat)
		"bind":
			return _bind(root, mat)
		"name":
			return _monolith(root, mat)
		"wake":
			return _egg(root, mat)
		"play":
			return _heart(root, mat)
		"affection":
			return _affection(root, mat)
	return _join(root, mat)


static func _ember(root: Node3D, mat: Material) -> MeshInstance3D:
	var s := stone()
	for k in 4:  # four carved feet
		var a := k * PI * 0.5 + PI * 0.25
		_box(root, Vector3(0.3, 0.55, 0.3), Vector3(cos(a) * 0.62, 0.275, sin(a) * 0.62), s, Vector3(0, -a, 0))
	_cyl(root, 0.95, 0.55, 0.55, Vector3(0, 0.82, 0), s, 8)  # the bowl, octagonal
	_ring(root, 0.97, 0.07, Vector3(0, 1.1, 0), glow(FIRE, 0.25))
	var coals := Node3D.new()
	coals.name = "Coals"
	root.add_child(coals)
	for k in 9:
		var a := k * TAU / 9.0
		_ball(coals, 0.16 + 0.05 * (k % 3), Vector3(cos(a) * 0.42, 1.08, sin(a) * 0.42), glow(FIRE, 0.6))
	var hero := _ball(root, 0.24, Vector3(0, 1.14, 0), mat)
	var fl := OmniLight3D.new()
	fl.name = "FireLight"
	fl.light_color = Color(1.0, 0.55, 0.2)
	fl.omni_range = 8.0
	fl.position = Vector3(0, 1.8, 0)
	fl.light_energy = 0.0
	root.add_child(fl)
	particles(root, "Fire", 64, 0.85, Vector3(0, 1.2, 0), 0.32, Vector2(1.4, 2.4), 10.0, Vector3(0, 1.0, 0), 0.42,
		[Color(1.0, 0.8, 0.4, 0.45), Color(1.0, 0.4, 0.08, 0.3), Color(0.5, 0.04, 0.02, 0.0)])
	particles(root, "Sparks", 46, 2.4, Vector3(0, 1.3, 0), 0.25, Vector2(2.5, 5.0), 28.0, Vector3(0, -0.6, 0), 0.07,
		[Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 0.5, 0.1, 0.0)])
	particles(root, "Motes", 36, 6.0, Vector3(0, 1.6, 0), 0.9, Vector2(0.3, 0.8), 40.0, Vector3(0, 0.35, 0), 0.12,
		[Color(1.0, 0.7, 0.3, 0.9), Color(1.0, 0.4, 0.1, 0.6), Color(1.0, 0.3, 0.1, 0.0)], 0.12)
	particles(root, "Smoke", 14, 3.5, Vector3(0, 1.2, 0), 0.25, Vector2(0.3, 0.6), 15.0, Vector3(0, 0.25, 0), 0.6,
		[Color(0.4, 0.45, 0.6, 0.25), Color(0.2, 0.22, 0.3, 0.0)])
	return hero


static func _forge(root: Node3D, mat: Material) -> MeshInstance3D:
	var s := stone(Color(0.2, 0.17, 0.17))
	var furnace := Node3D.new()
	furnace.name = "Furnace"
	furnace.position = Vector3(0, 0, -1.6)
	root.add_child(furnace)
	_box(furnace, Vector3(3.4, 2.6, 2.0), Vector3(0, 1.3, 0), s)  # the body
	_box(furnace, Vector3(3.8, 0.3, 2.4), Vector3(0, 2.75, 0), s)  # its cornice
	_box(furnace, Vector3(3.6, 0.25, 2.2), Vector3(0, 0.125, 0), s)  # its plinth
	_cyl(furnace, 0.42, 0.55, 3.6, Vector3(0.9, 4.6, -0.2), s, 12)  # the chimney
	_ring(furnace, 0.5, 0.06, Vector3(0.9, 6.35, -0.2), glow(FIRE, 0.3), Vector3(0, 0, 0))
	# The arched mouth: a deep glowing recess and an arch of brighter stones round it.
	_box(furnace, Vector3(1.5, 1.2, 0.1), Vector3(0, 1.0, 1.0), glow(MOLTEN, 0.85))
	for k in 9:
		var a := PI * k / 8.0
		_box(furnace, Vector3(0.28, 0.22, 0.2), Vector3(cos(a) * 0.95, 1.6 + sin(a) * 0.55, 1.02), stone(Color(0.16, 0.12, 0.11)), Vector3(0, 0, a - PI * 0.5))
	particles(furnace, "MouthFire", 40, 0.7, Vector3(0, 1.0, 1.1), 0.4, Vector2(0.6, 1.4), 30.0, Vector3(0, 1.6, 0), 0.4,
		[Color(1.0, 0.8, 0.4, 0.45), Color(1.0, 0.4, 0.08, 0.3), Color(0.5, 0.05, 0.0, 0.0)])
	var heat := OmniLight3D.new()  # the mouth lights the anvil and the floor in front
	heat.name = "Heat"
	heat.light_color = Color(1.0, 0.55, 0.2)
	heat.light_energy = 2.2
	heat.omni_range = 9.0
	heat.position = Vector3(0, 1.0, 1.6)
	furnace.add_child(heat)
	particles(furnace, "ChimneySparks", 40, 3.0, Vector3(0.9, 6.4, -0.2), 0.3, Vector2(2.0, 4.0), 18.0, Vector3(0, -0.4, 0), 0.08,
		[Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.35, 0.05, 0.0)])
	# The molten channel from the mouth to the anvil.
	_box(root, Vector3(0.34, 0.06, 1.6), Vector3(0, 0.04, -0.2), glow(MOLTEN, 0.9))
	_box(root, Vector3(0.5, 0.05, 1.7), Vector3(0, 0.02, -0.2), s)
	# The anvil: base, waist, face and horn; its face is the hero (it lights with the step).
	var anvil := Node3D.new()
	anvil.name = "Anvil"
	anvil.position = Vector3(0, 0, 0.9)
	root.add_child(anvil)
	var iron := stone(Color(0.07, 0.07, 0.08))
	iron.metallic = 0.85
	iron.roughness = 0.35
	_box(anvil, Vector3(0.9, 0.35, 0.6), Vector3(0, 0.175, 0), iron)
	_box(anvil, Vector3(0.45, 0.4, 0.35), Vector3(0, 0.55, 0), iron)
	var hero := _box(anvil, Vector3(1.2, 0.22, 0.5), Vector3(0, 0.86, 0), mat)
	var horn := _cyl(anvil, 0.02, 0.2, 0.6, Vector3(0.85, 0.86, 0), iron, 12)
	horn.rotation.z = PI * 0.5
	# The hammer, floating, that strikes (NothingStations.tick).
	var hammer := Node3D.new()
	hammer.name = "Hammer"
	hammer.position = Vector3(0.0, 1.9, 0.9)
	root.add_child(hammer)
	_box(hammer, Vector3(0.5, 0.26, 0.26), Vector3(0, 0, 0), iron)
	_cyl(hammer, 0.04, 0.05, 0.9, Vector3(0, 0.45, 0), stone(Color(0.25, 0.16, 0.1)), 8)
	particles(root, "StrikeSparks", 60, 0.9, Vector3(0, 1.05, 0.9), 0.15, Vector2(2.5, 5.5), 70.0, Vector3(0, -6.0, 0), 0.07,
		[Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.45, 0.1, 0.0)])
	(root.get_node("StrikeSparks") as GPUParticles3D).one_shot = true
	(root.get_node("StrikeSparks") as GPUParticles3D).explosiveness = 0.95
	# Your LAU's plate, once forged: floats over the anvil, turning (its text set by nothing_place).
	var plate := Node3D.new()
	plate.name = "Plate"
	plate.position = Vector3(0, 2.3, 0.9)
	plate.visible = false
	root.add_child(plate)
	_box(plate, Vector3(1.1, 0.7, 0.06), Vector3.ZERO, glow(Color("#ffcf7a"), 0.9))
	var pl := Label3D.new()
	pl.name = "Text"
	pl.font_size = 40
	pl.pixel_size = 0.006
	pl.modulate = Color(0.15, 0.08, 0.02)
	pl.outline_size = 0
	pl.position = Vector3(0, 0, 0.04)
	plate.add_child(pl)
	var back := pl.duplicate() as Label3D
	back.position = Vector3(0, 0, -0.04)
	back.rotation.y = PI
	back.name = "Back"
	plate.add_child(back)
	return hero


static func _bind(root: Node3D, mat: Material) -> MeshInstance3D:
	var hero := _ring(root, 1.25, 0.12, Vector3(0, 1.6, 0), mat, Vector3(PI * 0.5, 0, 0))
	var g := Node3D.new()
	g.name = "Gyro"
	g.position = Vector3(0, 1.6, 0)
	root.add_child(g)
	_ring(g, 1.0, 0.06, Vector3.ZERO, glow(Color(0.6, 0.85, 1.0), 0.6), Vector3(0, 0, PI * 0.5)).name = "R1"
	_ring(g, 0.78, 0.05, Vector3.ZERO, glow(Color(0.8, 0.7, 1.0), 0.6)).name = "R2"
	_ball(root, 0.22, Vector3(0, 1.6, 0), glow(Color(0.75, 0.9, 1.0), 1.4))
	_cyl(root, 0.5, 0.7, 0.2, Vector3(0, 0.1, 0), stone(), 16)
	particles(root, "Orbit", 30, 5.0, Vector3(0, 1.6, 0), 1.3, Vector2(0.0, 0.1), 180.0, Vector3.ZERO, 0.09,
		[Color(0.6, 0.85, 1.0, 0.9), Color(0.6, 0.6, 1.0, 0.0)], 0.25)
	return hero


static func _monolith(root: Node3D, mat: Material) -> MeshInstance3D:
	var s := stone(Color(0.07, 0.07, 0.09))
	s.roughness = 0.4
	s.metallic = 0.3
	_box(root, Vector3(1.6, 0.2, 0.8), Vector3(0, 0.1, 0), stone())
	_box(root, Vector3(1.2, 2.8, 0.36), Vector3(0, 1.6, 0), s)
	var hero := _box(root, Vector3(0.05, 2.4, 0.38), Vector3(0, 1.6, 0), mat)  # the seam of light down its face
	var carved := Label3D.new()
	carved.name = "Carved"
	carved.font = DeepFieldTheme.display_font()
	carved.font_size = 56
	carved.pixel_size = 0.006
	carved.position = Vector3(0, 2.4, 0.19)
	carved.modulate = Color(1.0, 0.85, 0.55)
	carved.outline_size = 0
	root.add_child(carved)
	return hero


static func _egg(root: Node3D, mat: Material) -> MeshInstance3D:
	var s := stone()
	_cyl(root, 0.45, 0.6, 0.4, Vector3(0, 0.2, 0), s, 12)
	for k in 6:  # a cradle of ribs
		var a := k * TAU / 6.0
		var rib := _box(root, Vector3(0.06, 1.1, 0.06), Vector3(cos(a) * 0.42, 0.85, sin(a) * 0.42), s)
		rib.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
	var hero := _ball(root, 0.38, Vector3(0, 1.05, 0), mat, 0.98)
	var shell := _ball(root, 0.44, Vector3(0, 1.05, 0), glow(Color(0.7, 0.9, 1.0), 0.12), 1.1)
	shell.name = "Shell"
	particles(root, "Veins", 24, 3.0, Vector3(0, 1.05, 0), 0.45, Vector2(0.0, 0.2), 180.0, Vector3(0, 0.15, 0), 0.08,
		[Color(0.7, 0.95, 1.0, 0.9), Color(0.5, 0.7, 1.0, 0.0)], 0.3)
	return hero


static func _heart(root: Node3D, mat: Material) -> MeshInstance3D:
	var h := Node3D.new()
	h.name = "Heart"
	h.position = Vector3(0, 1.5, 0)
	root.add_child(h)
	var hero := _ball(h, 0.36, Vector3(-0.2, 0.12, 0), mat)
	_ball(h, 0.36, Vector3(0.2, 0.12, 0), mat)
	var tip := _cyl(h, 0.5, 0.02, 0.7, Vector3(0, -0.28, 0), mat, 16)
	tip.rotation.z = 0.0
	_ring(root, 0.6, 0.04, Vector3(0, 0.05, 0), glow(Color(1.0, 0.4, 0.55), 0.5)).name = "Pulse"
	_cyl(root, 0.08, 0.12, 1.1, Vector3(0, 0.55, 0), stone(), 8)
	return hero


static func _affection(root: Node3D, mat: Material) -> MeshInstance3D:
	var hero := _ring(root, 0.95, 0.15, Vector3(0, 0.05, 0), mat)
	particles(root, "Spiral", 60, 4.0, Vector3(0, 0.2, 0), 0.9, Vector2(0.6, 1.0), 5.0, Vector3(0, 0.3, 0), 0.12,
		[Color(1.0, 0.5, 0.75, 0.9), Color(1.0, 0.3, 0.6, 0.6), Color(1.0, 0.3, 0.6, 0.0)], 0.35)
	return hero


static func _join(root: Node3D, mat: Material) -> MeshInstance3D:
	var hero := _cyl(root, 0.2, 0.3, 1.0, Vector3(0, 0.5, 0), mat, 16)
	_cyl(root, 0.06, 0.06, 6.0, Vector3(0, 4.0, 0), glow(Color(0.75, 0.9, 1.0), 0.35), 8)
	return hero


## Life, each frame: what burns, turns, strikes and beats, by the step's state ("dark", "current", "done", …) and
## whether the place's fire is lit (`ember`: the wallet holds PLS). `busy`: a step is in the wallet.
static func tick(id: String, station: Node3D, lit: String, ember: bool, t: float, delta: float, busy: bool) -> void:
	var root := station.get_node("Shape") as Node3D
	var on := lit in ["current", "done", "optional"]
	match id:
		"gas":
			for n in ["Fire", "Sparks", "Motes"]:
				(root.get_node(n) as GPUParticles3D).emitting = ember
			(root.get_node("Smoke") as GPUParticles3D).emitting = not ember and on
			var coals := root.get_node("Coals") as Node3D
			coals.scale = Vector3.ONE * (1.0 + (0.05 * sin(t * 7.0) if ember else 0.0))
			(root.get_node("FireLight") as OmniLight3D).light_energy = (1.6 + 0.5 * sin(t * 11.0) + 0.3 * sin(t * 23.0)) if ember else 0.0
		"forge":
			(root.get_node("Furnace/MouthFire") as GPUParticles3D).emitting = on
			(root.get_node("Furnace/ChimneySparks") as GPUParticles3D).emitting = on
			var hammer := root.get_node("Hammer") as Node3D
			if lit == "current" or busy:
				# Raised, then down onto the anvil: a strike every 2.4 s (faster while the wallet signs).
				var period := 0.9 if busy else 2.4
				var ph := fmod(t, period) / period
				var drop := 1.0 - smoothstep(0.0, 0.12, ph) if ph < 0.12 else smoothstep(0.12, 0.6, ph)
				hammer.position.y = 1.15 + 0.9 * drop
				hammer.rotation.z = -0.6 * drop
				var sp := root.get_node("StrikeSparks") as GPUParticles3D
				if ph < 0.05 and not sp.emitting:
					sp.restart()
					sp.emitting = true
			else:
				hammer.position.y = 1.9 + 0.08 * sin(t * 1.3)
				hammer.rotation.z = -0.6
			var plate := root.get_node("Plate") as Node3D
			if plate.visible:
				plate.rotation.y += delta * 0.6
				plate.position.y = 2.3 + 0.1 * sin(t * 1.7)
		"bind":
			var g := root.get_node("Gyro") as Node3D
			if on:
				g.get_node("R1").rotation.x += delta * 0.9
				g.get_node("R2").rotation.z += delta * 1.3
				g.rotation.y += delta * 0.35
			(root.get_node("Orbit") as GPUParticles3D).emitting = on
		"wake":
			(root.get_node("Veins") as GPUParticles3D).emitting = on
			var shell := root.get_node("Shell") as Node3D
			shell.scale = Vector3.ONE * (1.0 + (0.04 * sin(t * 2.2) if on else 0.0))
		"play":
			var heart := root.get_node("Heart") as Node3D
			var beat := pow(maxf(0.0, sin(t * 2.4)), 12.0) if lit == "done" else (0.4 * pow(maxf(0.0, sin(t * 1.2)), 16.0) if on else 0.0)
			heart.scale = Vector3.ONE * (1.0 + 0.14 * beat)
			var pulse := root.get_node("Pulse") as Node3D
			var ph2 := fmod(t * 2.4 / TAU, 1.0)
			pulse.scale = Vector3.ONE * (1.0 + 3.0 * ph2) if on else Vector3.ONE
			pulse.visible = on
		"affection":
			(root.get_node("Spiral") as GPUParticles3D).emitting = on
