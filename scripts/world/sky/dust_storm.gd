class_name DustStorm
extends Node3D
## The dust of an electrostatic storm (SkyWeather): blown motes around the player
## and a few big soft gusts, both on CPU particles that follow the camera, plus
## the fog it thickens. The sky's own veil is the sky shader's `storm` uniform.
## Nothing here is a chain fact: the strength and the wind come from the forecast.

const MOTES := 1400
const GUSTS := 36
const BOX := Vector3(72.0, 26.0, 72.0)
const DUST := Color(0.58, 0.52, 0.44)

var _motes: CPUParticles3D
var _gusts: CPUParticles3D
var _intensity := 0.0
var _wind := Vector3.RIGHT
var _rumble: AudioStreamPlayer
static var _mote_mat: StandardMaterial3D
static var _gust_mat: StandardMaterial3D


func setup() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Motes: thin streaks aligned to their velocity (grains blown past, not snow).
	_motes = _emitter(Shares.particles(MOTES), Vector2(0.06, 0.55), 2.4, _mote_material(), 0.5)
	_motes.particle_flag_align_y = true
	_gusts = _emitter(Shares.particles(GUSTS), Vector2(9.0, 9.0), 7.0, _gust_material(), 0.09)
	_gusts.scale_amount_min = 0.6
	_gusts.scale_amount_max = 1.6
	_rumble = AudioStreamPlayer.new()
	_rumble.bus = "SFX"
	_rumble.stream = _rumble_stream()
	_rumble.volume_db = -80.0
	add_child(_rumble)


## 0 = none. `wind`: where the dust blows to (horizontal). Called every frame while a storm
## ramps; cheap when nothing changed.
func set_intensity(v: float, wind: Vector3) -> void:
	v = clampf(v, 0.0, 1.0)
	if wind.length() > 0.001:
		_wind = Vector3(wind.x, 0.0, wind.z).normalized()
	if is_equal_approx(v, _intensity):
		return
	_intensity = v
	if _motes == null:
		return
	for e: CPUParticles3D in [_motes, _gusts]:
		e.emitting = v > 0.02
		e.direction = _wind
		var base_a := 0.5 if e == _motes else 0.09
		e.color = Color(DUST.r, DUST.g, DUST.b, base_a * v)
	_motes.initial_velocity_min = lerpf(10.0, 22.0, v)
	_motes.initial_velocity_max = lerpf(18.0, 38.0, v)
	_gusts.initial_velocity_min = lerpf(4.0, 9.0, v)
	_gusts.initial_velocity_max = lerpf(7.0, 14.0, v)
	if v > 0.02:
		if not _rumble.playing:
			_rumble.play()
		_rumble.volume_db = linear_to_db(clampf(v * 0.55, 0.0001, 1.0))
	elif _rumble.playing:
		_rumble.stop()


func intensity() -> float:
	return _intensity


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if _motes and _intensity > 0.0 else null
	if cam:
		# The box rides with the camera (the player's, or a tool's view); the wind blows through it.
		global_position = cam.global_position + Vector3(0.0, 4.0, 0.0) - _wind * (BOX.x * 0.25)


func _emitter(amount: int, size_m: Vector2, life_s: float, mat: Material, alpha: float) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.amount = amount
	e.lifetime = life_s
	e.emitting = false
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = BOX * 0.5
	e.direction = _wind
	e.spread = 9.0
	e.gravity = Vector3(0.0, -0.35, 0.0)
	e.scale_amount_min = 0.5
	e.scale_amount_max = 1.0
	e.color = Color(DUST.r, DUST.g, DUST.b, alpha)
	var grad := Gradient.new()  # fades in and out over its life
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.add_point(0.15, Color(1, 1, 1, 1))
	grad.add_point(0.85, Color(1, 1, 1, 1))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
	e.color_ramp = grad
	var q := QuadMesh.new()
	q.size = size_m
	q.material = mat
	e.mesh = q
	add_child(e)
	return e


static func _mote_material() -> StandardMaterial3D:
	if _mote_mat == null:
		_mote_mat = _soft_material(24, 0.5, 0.0)
		_mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED  # the streak lies along the wind
		_mote_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mote_mat


static func _gust_material() -> StandardMaterial3D:
	if _gust_mat == null:
		_gust_mat = _soft_material(64, 0.5, 0.0)
	return _gust_mat


## A soft radial sprite: unshaded, alpha, billboard, vertex colour = the particle's colour.
static func _soft_material(px: int, from: float, to: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(from, to)
	tex.width = px
	tex.height = px
	m.albedo_texture = tex
	return m


## Wind: 3 s of low-passed noise, looped. Rendered once (no file, no network).
static var _rumble_cache: AudioStreamWAV


static func _rumble_stream() -> AudioStreamWAV:
	if _rumble_cache:
		return _rumble_cache
	var rate := 11025
	var n := rate * 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08   # brown-ish rumble
		lp2 += (lp - lp2) * 0.3
		var swell := 0.6 + 0.4 * sin(TAU * float(i) / n)   # one gust per loop, seamless
		buf[i] = lp2 * swell * 2.2
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	for i in n:
		pcm.encode_s16(i * 2, int(clampf(buf[i] / peak, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = pcm
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_rumble_cache = w
	return w
