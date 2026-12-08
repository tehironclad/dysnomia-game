class_name GolfCourse
extends Node3D
## Galactic Golf's 3D (v2): the tee box at this node's origin and, projected out along −Z, the hole as a
## hologram: a translucent fairway strip with its edge rails and distance marks, the green, the black
## hole with its flag, planets, asteroid fields, dust pools, the wormhole; the ball with a shadow and a
## trail; the aim (dots along the full-power carry and the landing ring). Each hole re-dresses itself
## from the sim's layout (dress) and turns by its bearing. It only READS the sim. 1 u (GolfSim) = 10 µm.

const U := 0.00001
const DOTS := 40
const TRAIL := 12
const HOLO := Color(0.35, 0.75, 1.0)
const GREEN := Color(0.45, 1.0, 0.65)
const MASS_COLORS := [Color(0.45, 0.7, 1.0), Color(1.0, 0.62, 0.3), Color(1.0, 0.3, 0.35)]

var fx: FairFx
var cheer_from := Vector3(3.2, 2.2, 3.0)    ## the wide shot (cheer_eye), in the course's frame: beside the tee box …
var cheer_look := Vector3(-0.5, 0.2, -12.0) ## … down the hologram (a place may move it: the roof's second lane does)
var _holo: Node3D            ## the hole's projection, turned by its bearing
var _props: Node3D
var _ball: MeshInstance3D
var _shadow: MeshInstance3D
var _trail: Array = []
var _trail_i := 0
var _cup: Node3D
var _accretion: MeshInstance3D
var _flag: Node3D
var _worms: Array = []
var _dots: Array = []
var _dot_cold: Material
var _dot_hot: Material
var _land_ring: MeshInstance3D
var _aim_line: MeshInstance3D
var _tee_ring: MeshInstance3D
var _shown_layout: Dictionary = {}
var _last_ball := Vector3i()


func build() -> void:
	# The tee box: a square of space felt on the roof, the tee ring, the ball
	var felt := FairKit.paint(Color(0.05, 0.06, 0.12), 0.95, 0.0)
	felt.emission_enabled = true
	felt.emission = Color(0.08, 0.1, 0.22)
	felt.emission_energy_multiplier = 0.35
	FairKit.box(self, Vector3(1.6, 0.05, 1.6), Vector3(0, -0.025, 0), felt)
	FairKit.box(self, Vector3(1.7, 0.03, 1.7), Vector3(0, -0.06, 0), FairKit.paint(Color(0.16, 0.17, 0.2), 0.6, 0.6))
	var rail := FairKit.glow(HOLO, 2.2, 1.2)
	for sx in [-1.0, 1.0]:
		FairKit.box(self, Vector3(0.04, 0.06, 1.6), Vector3(sx * 0.78, 0.03, 0), rail)
	FairKit.box(self, Vector3(1.6, 0.06, 0.04), Vector3(0, 0.03, 0.78), rail)
	_tee_ring = FairKit.mesh(self, FairKit.torus_mesh(0.05, 0.07, 24, 4), Vector3(0, 0.004, 0), FairKit.glow(GREEN, 2.0, 1.0), Vector3.ZERO, false)
	_holo = Node3D.new()
	_holo.name = "Holo"
	add_child(_holo)
	_props = Node3D.new()
	_props.name = "Props"
	_holo.add_child(_props)
	_ball = FairKit.mesh(_holo, FairKit.sphere_mesh(GolfSim.BALL_R * U * 1.2, 14), Vector3(0, GolfSim.BALL_R * U, 0), FairKit.glow(Color(1.0, 1.0, 0.95), 1.6, 0.9), Vector3.ZERO, false)
	var sh := StandardMaterial3D.new()
	sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.albedo_color = Color(0, 0, 0, 0.55)
	sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow = FairKit.cyl(_holo, 0.07, 0.07, 0.004, Vector3(0, 0.005, 0), sh, 16)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in TRAIL:
		var t := FairKit.mesh(_holo, FairKit.sphere_mesh(0.035, 6), Vector3.ZERO, FairKit.glow(Color(0.8, 0.95, 1.0), 1.2, 0.6), Vector3.ZERO, false)
		t.visible = false
		_trail.append(t)
	_cup = Node3D.new()
	_holo.add_child(_cup)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.0, 0.0, 0.0)
	FairKit.cyl(_cup, GolfSim.CUP_R * U, GolfSim.CUP_R * U, 0.02, Vector3(0, 0.01, 0), black, 28)
	_accretion = FairKit.mesh(_cup, FairKit.torus_mesh(GolfSim.CUP_R * U, GolfSim.CUP_R * U + 0.12, 36, 5), Vector3(0, 0.03, 0), FairKit.glow(Color(0.75, 0.45, 1.0), 4.0, 2.0), Vector3.ZERO, false)
	_accretion.scale = Vector3(1, 0.3, 1)
	FairKit.omni(_cup, Vector3(0, 0.8, 0), Color(0.7, 0.45, 1.0), 1.6, 5.0, 0.6)
	_flag = Node3D.new()
	_cup.add_child(_flag)
	FairKit.cyl(_flag, 0.02, 0.02, 2.4, Vector3(0, 1.2, 0), FairKit.paint(Color(0.9, 0.9, 0.95), 0.4, 0.8), 8)
	FairKit.box(_flag, Vector3(0.7, 0.4, 0.02), Vector3(0.35, 2.15, 0), FairKit.glow(Color(1.0, 0.55, 0.9), 3.0, 1.5))
	FairKit.box(_flag, Vector3(0.02, 60.0, 0.02), Vector3(0, 32.0, 0), FairKit.glow(Color(0.75, 0.45, 1.0), 1.0, 0.4))  # a light up from the pin: seen from the tee
	_dot_cold = FairKit.glow(HOLO, 3.0, 1.5)
	_dot_hot = FairKit.glow(GREEN, 5.0, 2.5)
	for i in DOTS:
		var d := FairKit.mesh(_holo, FairKit.sphere_mesh(0.07, 6), Vector3.ZERO, _dot_cold, Vector3.ZERO, false)
		d.visible = false
		_dots.append(d)
	_land_ring = FairKit.mesh(_holo, FairKit.torus_mesh(0.9, 1.1, 32, 4), Vector3.ZERO, _dot_cold, Vector3.ZERO, false)
	_land_ring.scale = Vector3(1, 0.2, 1)
	_land_ring.visible = false
	_aim_line = FairKit.box(_holo, Vector3(0.03, 0.01, 1.0), Vector3.ZERO, FairKit.glow(HOLO, 2.0, 1.0))
	_aim_line.visible = false
	fx = FairFx.new()
	fx.name = "Fx"
	add_child(fx)
	fx.set_mode("still")


## Hologram metres for a sim point (u); +z in the sim runs out along the hologram's −Z.
static func at(x_u: int, z_u: int, y: float = 0.0) -> Vector3:
	return Vector3(-x_u * U, y, -z_u * U)


static func at3(p: Vector3i) -> Vector3:
	return Vector3(-p.x * U, p.y * U, -p.z * U)


## Builds the hole (once per layout): the strip, the green, the hazards; turns the projection.
func dress(sim: GolfSim) -> void:
	if sim.layout == _shown_layout:
		return
	_shown_layout = sim.layout
	_holo.rotation.y = deg_to_rad(float(int(sim.layout["bearing"])) * 0.1)
	for c in _props.get_children():
		c.queue_free()
	_worms.clear()
	var lay: Dictionary = sim.layout
	var length: float = int(lay["length"]) * U
	var w := GolfSim.FAIRWAY_W * U
	var behind := GolfSim.BEHIND * U
	var green_r := GolfSim.GREEN_R * U
	var total := length + green_r + behind * 2.0
	var cz := -(total * 0.5 - behind)
	# The strip: a translucent, faintly lit plane, bright rails along its edges, a mark every 50 m
	var holo := StandardMaterial3D.new()
	holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.albedo_color = Color(HOLO.r, HOLO.g, HOLO.b, 0.14)
	holo.emission_enabled = true
	holo.emission = HOLO
	holo.emission_energy_multiplier = 0.35
	holo.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := FairKit.box(_props, Vector3(w, 0.02, total), Vector3(0, -0.01, cz), holo)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rail := FairKit.glow(HOLO, 2.4, 1.2)
	for sx in [-1.0, 1.0]:
		FairKit.box(_props, Vector3(0.12, 0.08, total), Vector3(sx * w * 0.5, 0.04, cz), rail)
	FairKit.box(_props, Vector3(w, 0.08, 0.12), Vector3(0, 0.04, -(length + green_r + behind)), rail)
	var m := 50
	while m * GolfSim.M < int(lay["length"]):
		var zz := -m
		FairKit.box(_props, Vector3(w, 0.03, 0.08), Vector3(0, 0.015, zz), FairKit.glow(HOLO, 1.2, 0.6))
		for sx in [-1.0, 1.0]:
			var l := FairKit.label(_props, "%d m" % m, Vector3(sx * (w * 0.5 - 0.9), 0.05, zz + 0.9), 48, HOLO * 1.3, 0.0, Color(0.01, 0.02, 0.04), 0.012)
			l.rotation.x = -PI * 0.5
		m += 50
	# The green: a brighter disc
	var g: Vector2i = lay["green"]
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(GREEN.r, GREEN.g, GREEN.b, 0.3)
	gm.emission_enabled = true
	gm.emission = GREEN
	gm.emission_energy_multiplier = 0.5
	FairKit.cyl(_props, green_r, green_r, 0.03, at(g.x, g.y, 0.005), gm, 48).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FairKit.mesh(_props, FairKit.torus_mesh(green_r - 0.06, green_r + 0.06, 64, 4), at(g.x, g.y, 0.03), FairKit.glow(GREEN, 1.6, 0.8), Vector3.ZERO, false).scale = Vector3(1, 0.3, 1)
	# Asteroid fields: a dark disc and a scatter of rocks
	var rock := FairKit.paint(Color(0.42, 0.4, 0.38), 0.95, 0.05)
	var rough_m := StandardMaterial3D.new()
	rough_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rough_m.albedo_color = Color(0.35, 0.33, 0.3, 0.45)
	for q in lay["rough"]:
		var r: float = int(q[2]) * U
		FairKit.cyl(_props, r, r, 0.03, at(int(q[0]), int(q[1]), 0.012), rough_m, 32)
		for i in 18:
			var a := TAU * i / 18.0 + float(int(q[0]) % 7) * 0.3
			var rr := r * (0.25 + 0.7 * fposmod(i * 0.618, 1.0))
			var rk := FairKit.mesh(_props, FairKit.sphere_mesh(0.18 + 0.12 * fposmod(i * 0.37, 1.0), 6), at(int(q[0]), int(q[1]), 0.12) + Vector3(cos(a) * rr, 0, sin(a) * rr), rock)
			rk.scale = Vector3(1.0, 0.7, 1.2)
			rk.rotation.y = a
	# Dust pools: a dark, dusty disc with a soft rim
	var pool_m := StandardMaterial3D.new()
	pool_m.albedo_color = Color(0.3, 0.22, 0.16)
	pool_m.roughness = 1.0
	for q in lay["pools"]:
		var r2: float = int(q[2]) * U
		FairKit.cyl(_props, r2, r2, 0.04, at(int(q[0]), int(q[1]), 0.015), pool_m, 32)
		FairKit.mesh(_props, FairKit.torus_mesh(r2 - 0.1, r2 + 0.1, 48, 4), at(int(q[0]), int(q[1]), 0.03), FairKit.glow(Color(1.0, 0.6, 0.3), 1.0, 0.5), Vector3.ZERO, false).scale = Vector3(1, 0.25, 1)
		var l2 := FairKit.label(_props, "DUST POOL", at(int(q[0]), int(q[1]), 0.06), 40, Color(1.0, 0.7, 0.4), 0.0, Color(0.05, 0.02, 0.0), 0.01)
		l2.rotation.x = -PI * 0.5
	# Planets: solid, ringed, lit by their mass; a halo ring on the felt (a slingshot pass)
	for p in lay["planets"]:
		var r3: float = int(p[2]) * U
		var mass := int(p[3])
		var c: Color = MASS_COLORS[clampi(mass - 1, 0, 2)]
		var body := FairKit.paint(c.darkened(0.35), 0.7, 0.1)
		body.emission_enabled = true
		body.emission = c
		body.emission_energy_multiplier = 0.5
		FairKit.mesh(_props, FairKit.sphere_mesh(r3, 20), at(int(p[0]), int(p[1]), r3), body)
		var ring := FairKit.mesh(_props, FairKit.torus_mesh(r3 * 1.35, r3 * 1.6, 36, 4), at(int(p[0]), int(p[1]), r3), FairKit.glow(c, 1.6, 0.8), Vector3.ZERO, false)
		ring.scale = Vector3(1, 0.12, 1)
		ring.rotation.x = 0.35
		var halo := FairKit.mesh(_props, FairKit.torus_mesh(r3 + GolfSim.HALO * U - 0.05, r3 + GolfSim.HALO * U, 48, 4), at(int(p[0]), int(p[1]), 0.02), FairKit.glow(c, 0.6, 0.3), Vector3.ZERO, false)
		halo.scale = Vector3(1, 0.2, 1)
		var l3 := FairKit.label(_props, "M%d" % mass, at(int(p[0]), int(p[1]), r3 * 2.0 + 0.3), 40, c * 1.4, 0.0, Color(0.02, 0.02, 0.04), 0.008)
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# The wormhole: two spinning rings
	var worm: Array = lay["worm"]
	for i in worm.size():
		var wv: Vector2i = worm[i]
		var c2 := Color(1.0, 0.6, 0.25) if i == 0 else Color(0.4, 0.9, 1.0)
		var t := FairKit.mesh(_props, FairKit.torus_mesh(GolfSim.WORM_R * U - 0.12, GolfSim.WORM_R * U, 48, 6), at(wv.x, wv.y, 0.06), FairKit.glow(c2, 3.5, 1.8), Vector3.ZERO, false)
		t.scale = Vector3(1, 0.25, 1)
		_worms.append(t)
		var inner := FairKit.mesh(_props, FairKit.torus_mesh(GolfSim.WORM_R * U * 0.5, GolfSim.WORM_R * U * 0.56, 32, 4), at(wv.x, wv.y, 0.1), FairKit.glow(c2, 2.0, 1.0), Vector3.ZERO, false)
		inner.scale = Vector3(1, 0.25, 1)
		_worms.append(inner)
		var l4 := FairKit.label(_props, "WORMHOLE %s" % ("A" if i == 0 else "B"), at(wv.x, wv.y, 1.2), 40, c2 * 1.3, 0.0, Color(0.02, 0.02, 0.04), 0.008)
		l4.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cup.position = at(sim.cup_now().x, sim.cup_now().y)
	for tr in _trail:
		tr.visible = false
	_last_ball = sim.ball


## Every frame while a round runs (and once at rest): the ball, the cup, the aim, the spins.
func render(sim: GolfSim, aim_x: float, club: int) -> void:
	dress(sim)
	var c := sim.cup_now()
	_cup.position = at(c.x, c.y)
	var t := Time.get_ticks_msec() * 0.001
	_accretion.rotation.y = t * 2.4
	_flag.rotation.y = t * 0.3
	for i in _worms.size():
		_worms[i].rotation.y = t * (1.6 if i % 2 == 0 else -2.8)
	var sinking := sim.phase == "show" and sim.holed
	if sinking:
		var u := clampf(float(sim.phase_t) / GolfSim.SHOW_T, 0.0, 1.0)
		_ball.position = at(c.x, c.y, GolfSim.BALL_R * U * (1.0 - u) - 0.1 * u)
		_ball.scale = Vector3.ONE * maxf(0.05, 1.0 - u)
	else:
		_ball.position = at3(sim.ball) + Vector3(0, GolfSim.BALL_R * U, 0)
		_ball.scale = Vector3.ONE
	_shadow.position = Vector3(_ball.position.x, 0.006, _ball.position.z)
	var hgt := maxf(0.0, _ball.position.y)
	_shadow.scale = Vector3.ONE * clampf(1.0 + hgt * 0.08, 1.0, 3.0)
	_shadow.visible = not sinking
	if sim.phase == "fly" and sim.ball != _last_ball:
		if sim.tick % 3 == 0:
			var tr: MeshInstance3D = _trail[_trail_i % TRAIL]
			_trail_i += 1
			tr.position = _ball.position
			tr.visible = true
		_last_ball = sim.ball
	elif sim.phase == "ready" and sim.phase_t == 0:
		for tr in _trail:
			tr.visible = false
	var aiming := sim.phase == "ready" and not sim.done
	_land_ring.visible = aiming
	_aim_line.visible = aiming
	if aiming:
		var path := sim.trace(club, int(round(aim_x)), 1000, 900, 6)
		var first := -1
		var holed := false
		for i in path.size():
			var ev := String(path[i][3])
			if first < 0 and ev in ["bounce", "stop", "holed", "void", "pool"]:
				first = i
			if ev == "holed":
				holed = true
		var n := mini(DOTS, first + 1 if first >= 0 else path.size())
		var mat: Material = _dot_hot if holed else _dot_cold
		for i in DOTS:
			var d: MeshInstance3D = _dots[i]
			if i < n and i < path.size():
				var p: Array = path[i]
				d.visible = true
				d.position = Vector3(-int(p[0]) * U, maxf(0.05, int(p[1]) * U), -int(p[2]) * U)
				d.material_override = mat
			else:
				d.visible = false
		if first >= 0:
			var lp: Array = path[first]
			_land_ring.position = Vector3(-int(lp[0]) * U, 0.03, -int(lp[2]) * U)
			_land_ring.material_override = mat
		else:
			_land_ring.visible = false
		var angle := deg_to_rad(float(int(round(aim_x)) * GolfSim.AIM_DEG) / GolfSim.AIM)
		var from := _ball.position
		var dir := Vector3(-sin(angle), 0, -cos(angle))
		var b := Basis.looking_at(dir, Vector3.UP)
		b.z *= 30.0
		_aim_line.transform = Transform3D(b, Vector3(from.x, 0.02, from.z) + dir * 15.0)
	else:
		for d in _dots:
			d.visible = false
	_tee_ring.visible = sim.ball.x == 0 and sim.ball.z == 0


func ball_global() -> Vector3:
	return _holo.to_global(_ball.position)


func cup_global() -> Vector3:
	return _holo.to_global(_cup.position)


## The eye (this node's space): behind the ball looking at the pin while aiming and swinging; a chase
## camera in flight; over the green at the end of a hole.
func eye_for(sim: GolfSim) -> Transform3D:
	var bp := at3(sim.ball)
	var cp := at(sim.cup_now().x, sim.cup_now().y)
	var to_pin := Vector3(cp.x - bp.x, 0, cp.z - bp.z)
	var dir := to_pin.normalized() if to_pin.length() > 0.5 else Vector3(0, 0, -1)
	var from: Vector3
	var look: Vector3
	match sim.phase:
		"fly":
			var v := Vector3(-sim.vel.x, 0, -sim.vel.z)
			var vd := v.normalized() if v.length() > 1.0 else dir
			from = bp - vd * 7.0 + Vector3(0, 3.0 + bp.y * 0.25, 0)
			look = bp + Vector3(0, 0.3, 0)
		"show":
			from = cp + Vector3(2.5, 2.2, 3.5)
			look = cp + Vector3(0, 0.3, 0)
		_:
			var green := sim.on_green()
			from = bp - dir * (2.4 if green else 3.4) + Vector3(0, 1.25 if green else 1.75, 0)
			look = bp + dir * (8.0 if green else 24.0) + Vector3(0, 0.0 if green else 0.6, 0)
	var xf := Transform3D(Basis.looking_at(look - from, Vector3.UP), from)
	return _holo.transform * xf


## The wide shot: beside the tee box, down the hologram.
func cheer_eye() -> Transform3D:
	return Transform3D(Basis.looking_at(cheer_look - cheer_from, Vector3.UP), cheer_from)
