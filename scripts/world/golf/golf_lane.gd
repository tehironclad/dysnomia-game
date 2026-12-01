class_name GolfLane
extends Node3D
## The Galactic Golf lane on the sky deck: the felt, the rails, the drop at the far edge, and the
## hole's props built from the sim's layout (dress) and moved by it (render). Local frame: +Z toward
## the tee and the player, −Z toward the roof's edge; 1 mu (GolfSim) = 0.1 mm. It only READS the sim.

const MU := 0.0001
const FELT := Color(0.05, 0.06, 0.12)
const MASS_COLORS := [Color(0.45, 0.7, 1.0), Color(1.0, 0.62, 0.3), Color(1.0, 0.3, 0.35)]
const DOTS := 24

var fx: FairFx
var _props: Node3D
var _ball: MeshInstance3D
var _cup: Node3D
var _accretion: MeshInstance3D
var _worms: Array = []
var _dots: Array = []
var _dot_cold: Material
var _dot_hot: Material
var _tee_ring: MeshInstance3D
var _drop_strip: MeshInstance3D
var _seen_hole := -1
var _shown_layout: Dictionary = {}


func build() -> void:
	var w := HALF_W_M() * 2.0 + 0.2
	var len := (GolfSim.NEAR_Z - GolfSim.FAR_Z) * MU
	var cz := (GolfSim.NEAR_Z + GolfSim.FAR_Z) * 0.5 * MU
	# The felt: a dark navy slab speckled by its own emission (space felt), on a thin plinth
	var felt := FairKit.paint(FELT, 0.95, 0.0)
	felt.emission_enabled = true
	felt.emission = Color(0.08, 0.1, 0.22)
	felt.emission_energy_multiplier = 0.35
	FairKit.box(self, Vector3(w, 0.06, len), Vector3(0, -0.03, cz), felt)
	FairKit.box(self, Vector3(w + 0.3, 0.08, len + 0.2), Vector3(0, -0.1, cz), FairKit.paint(Color(0.16, 0.17, 0.2), 0.6, 0.6))
	# Rails: the sides and the one behind the tee glow; the far edge is open (the drop)
	var rail := FairKit.glow(Color(0.5, 0.95, 1.0), 2.2, 1.2)
	for sx in [-1.0, 1.0]:
		FairKit.box(self, Vector3(0.05, 0.08, len), Vector3(sx * (w * 0.5 - 0.025), 0.04, cz), rail)
	FairKit.box(self, Vector3(w, 0.08, 0.05), Vector3(0, 0.04, GolfSim.NEAR_Z * MU + 0.025), rail)
	_drop_strip = FairKit.box(self, Vector3(w, 0.012, 0.12), Vector3(0, 0.006, GolfSim.FAR_Z * MU + 0.06), FairKit.glow(Color(1.0, 0.45, 0.2), 3.0, 1.5))
	FairKit.label(self, "▼ THE VOID ▼  300 m  ▼", Vector3(0, 0.03, GolfSim.FAR_Z * MU + 0.32), 22, Color(1.0, 0.6, 0.3), 0.0, Color(0.02, 0.01, 0.0), 0.004).rotation.x = -PI * 0.5
	# The tee
	_tee_ring = FairKit.mesh(self, FairKit.torus_mesh(0.05, 0.07, 24, 4), Vector3(0, 0.004, GolfSim.TEE_Z * MU), FairKit.glow(Color(0.5, 1.0, 0.6), 2.0, 1.0), Vector3.ZERO, false)
	# The ball
	_ball = FairKit.mesh(self, FairKit.sphere_mesh(GolfSim.BALL_R * MU, 14), Vector3(0, GolfSim.BALL_R * MU, GolfSim.TEE_Z * MU), FairKit.glow(Color(1.0, 1.0, 0.95), 1.4, 0.8), Vector3.ZERO, false)
	# The black hole (moved per hole)
	_cup = Node3D.new()
	add_child(_cup)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.0, 0.0, 0.0)
	FairKit.cyl(_cup, GolfSim.CUP_R * MU, GolfSim.CUP_R * MU, 0.006, Vector3(0, 0.003, 0), black, 28)
	_accretion = FairKit.mesh(_cup, FairKit.torus_mesh(GolfSim.CUP_R * MU, GolfSim.CUP_R * MU + 0.035, 36, 5), Vector3(0, 0.012, 0), FairKit.glow(Color(0.75, 0.45, 1.0), 4.0, 2.0), Vector3.ZERO, false)
	_accretion.scale = Vector3(1, 0.3, 1)
	FairKit.omni(_cup, Vector3(0, 0.3, 0), Color(0.7, 0.45, 1.0), 1.2, 1.6, 0.6)
	# The aim: dots along the putt's predicted path
	_dot_cold = FairKit.glow(Color(0.5, 0.95, 1.0), 3.0, 1.5)
	_dot_hot = FairKit.glow(Color(0.35, 1.0, 0.5), 5.0, 2.5)
	for i in DOTS:
		var d := FairKit.mesh(self, FairKit.sphere_mesh(0.012, 6), Vector3.ZERO, _dot_cold, Vector3.ZERO, false)
		d.visible = false
		_dots.append(d)
	_props = Node3D.new()
	_props.name = "Props"
	add_child(_props)
	fx = FairFx.new()
	fx.name = "Fx"
	add_child(fx)
	fx.set_mode("still")


static func HALF_W_M() -> float:
	return GolfSim.HALF_W * MU


## Lane metres for a sim point (mu), at height y.
static func at(x_mu: int, z_mu: int, y: float = 0.0) -> Vector3:
	return Vector3(x_mu * MU, y, z_mu * MU)


## Builds the hole's props from the sim's layout (planets, asteroids, the wormhole; the cup moves).
func dress(sim: GolfSim) -> void:
	if sim.layout == _shown_layout:
		return
	_shown_layout = sim.layout
	for c in _props.get_children():
		c.queue_free()
	_worms.clear()
	for p in sim.layout["planets"]:
		var r: float = int(p[2]) * MU
		var m := int(p[3])
		var c: Color = MASS_COLORS[clampi(m - 1, 0, 2)]
		var body := FairKit.paint(c.darkened(0.35), 0.7, 0.1)
		body.emission_enabled = true
		body.emission = c
		body.emission_energy_multiplier = 0.5
		FairKit.mesh(_props, FairKit.sphere_mesh(r, 18), at(int(p[0]), int(p[1]), r), body)
		var ring := FairKit.mesh(_props, FairKit.torus_mesh(r * 1.35, r * 1.6, 32, 4), at(int(p[0]), int(p[1]), r), FairKit.glow(c, 1.6, 0.8), Vector3.ZERO, false)
		ring.scale = Vector3(1, 0.12, 1)
		ring.rotation.x = 0.35
		# The halo (a slingshot pass): a faint ring on the felt
		var halo := FairKit.mesh(_props, FairKit.torus_mesh(r + GolfSim.HALO * MU - 0.012, r + GolfSim.HALO * MU, 40, 4), at(int(p[0]), int(p[1]), 0.004), FairKit.glow(c, 0.6, 0.3), Vector3.ZERO, false)
		halo.scale = Vector3(1, 0.2, 1)
		var l := FairKit.label(_props, "M%d" % m, at(int(p[0]), int(p[1]), r * 2.0 + 0.06), 20, c * 1.4, 0.0, Color(0.02, 0.02, 0.04), 0.0032)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for q in sim.layout["rocks"]:
		var r2: float = int(q[2]) * MU
		var rock := FairKit.mesh(_props, FairKit.sphere_mesh(r2, 7), at(int(q[0]), int(q[1]), r2 * 0.9), FairKit.paint(Color(0.42, 0.4, 0.38), 0.95, 0.05))
		rock.scale = Vector3(1.0, 0.8, 1.15)
		rock.rotation.y = float(int(q[0]) % 7) * 0.6
	var worm: Array = sim.layout["worm"]
	for i in worm.size():
		var w: Vector2i = worm[i]
		var c2 := Color(1.0, 0.6, 0.25) if i == 0 else Color(0.4, 0.9, 1.0)
		var t := FairKit.mesh(_props, FairKit.torus_mesh(GolfSim.WORM_R * MU - 0.03, GolfSim.WORM_R * MU, 36, 5), at(w.x, w.y, 0.02), FairKit.glow(c2, 3.5, 1.8), Vector3.ZERO, false)
		t.scale = Vector3(1, 0.25, 1)
		_worms.append(t)
		var inner := FairKit.mesh(_props, FairKit.torus_mesh(GolfSim.WORM_R * MU * 0.5, GolfSim.WORM_R * MU * 0.55, 24, 4), at(w.x, w.y, 0.03), FairKit.glow(c2, 2.0, 1.0), Vector3.ZERO, false)
		inner.scale = Vector3(1, 0.25, 1)
		_worms.append(inner)
	_cup.position = at(sim.cup_at(sim.tick).x, sim.cup_at(sim.tick).y)


## Every frame while a round runs (and once at rest): the ball, the cup, the aim, the spins.
func render(sim: GolfSim, aim_x: float) -> void:
	dress(sim)
	var c := sim.cup_at(sim.tick)
	_cup.position = at(c.x, c.y)
	var t := Time.get_ticks_msec() * 0.001
	_accretion.rotation.y = t * 2.4
	for i in _worms.size():
		_worms[i].rotation.y = t * (1.6 if i % 2 == 0 else -2.8)
	var sinking := sim.phase == "show" and sim.holed
	if sinking:
		var u := clampf(float(sim.phase_t) / GolfSim.SHOW_T, 0.0, 1.0)
		_ball.position = at(c.x, c.y, GolfSim.BALL_R * MU * (1.0 - u) - 0.04 * u)
		_ball.scale = Vector3.ONE * maxf(0.05, 1.0 - u)
	else:
		_ball.position = at(sim.ball.x, sim.ball.y, GolfSim.BALL_R * MU)
		_ball.scale = Vector3.ONE
	_ball.visible = not (sim.phase == "show" and not sim.holed and sim.last_text.begins_with("LOST"))
	var aiming := sim.phase == "ready" and not sim.done
	if aiming:
		var path := sim.trace(int(round(aim_x)), sim.meter, DOTS * 6, 6)
		var hot := not path.is_empty() and String(path[-1][2]) == "holed"
		for i in DOTS:
			var d: MeshInstance3D = _dots[i]
			if i < path.size():
				d.visible = true
				d.position = at(int(path[i][0]), int(path[i][1]), 0.02)
				d.material_override = _dot_hot if hot else _dot_cold
				d.scale = Vector3.ONE * (1.6 if i == path.size() - 1 else 1.0)
			else:
				d.visible = false
	else:
		for d in _dots:
			d.visible = false
	_tee_ring.visible = sim.ball == Vector2i(0, GolfSim.TEE_Z) or aiming


## Where the ball is (lane space), for effects.
func ball_pos() -> Vector3:
	return _ball.position


func cup_pos() -> Vector3:
	return _cup.position


## The first-person eye behind the ball, looking down the lane toward the drop.
func eye_for(sim: GolfSim) -> Transform3D:
	var b := sim.ball if sim != null else Vector2i(0, GolfSim.TEE_Z)
	var bp := at(b.x, b.y)
	var from := Vector3(bp.x * 0.35, 1.45, minf(bp.z + 1.35, GolfSim.NEAR_Z * MU + 0.9))
	var look := Vector3(bp.x * 0.5, 0.05, bp.z - 1.6)
	return Transform3D(Basis.looking_at(look - from, Vector3.UP), from)


## The wide shot: the lane from the side, the drop and the view beyond.
func cheer_eye() -> Transform3D:
	var from := Vector3(2.7, 2.3, 3.3)
	var look := Vector3(-0.3, 0.0, -1.6)
	return Transform3D(Basis.looking_at(look - from, Vector3.UP), from)
