class_name MeteorShower
extends Node3D
## Meteors (SkyWeather). A shower: streaks from one radiant (the forecast's
## direction) raining over the player; some burn up, some strike the ground with
## a flash and a puff of regolith. A sparkle: one shooting star a block throws,
## high and far, no impact. Everything is tweened meshes: nothing per frame but
## the spawn clock.

const MAX_LIVE := 40
const STREAK := Color("#fff4d6")
const EMBER := Color("#ffb060")

var _height: Callable   # (x, z) → ground y
var _on := false
var _strength := 0.0
var _radiant := Vector3(0.3, 0.8, -0.5)
var _clock := 0.0
var _next := 0.0
var _live := 0
var _rng := RandomNumberGenerator.new()
## Strike points queued by SkyWeather (world positions): the next impacts land there, in order,
## and `struck` says so; with none queued a meteor burns up on the way.
var targets: Array = []
signal struck(at: Vector3)
static var _mat: StandardMaterial3D
static var _ember_mat: StandardMaterial3D


func setup(height_at: Callable) -> void:
	_height = height_at
	_rng.seed = 11


## The shower is on or off; `azimuth_deg` (0 = north, clockwise) and `elevation_deg` place its radiant.
func set_shower(on: bool, strength: float, azimuth_deg: float, elevation_deg: float) -> void:
	_on = on and DisplayServer.get_name() != "headless"
	_strength = clampf(strength, 0.0, 1.0)
	_radiant = direction(azimuth_deg, elevation_deg)


func is_on() -> bool:
	return _on


## A unit vector from a compass azimuth (0 = north = -Z, 90 = east = +X) and an elevation.
static func direction(azimuth_deg: float, elevation_deg: float) -> Vector3:
	var az := deg_to_rad(azimuth_deg)
	var el := deg_to_rad(clampf(elevation_deg, 0.0, 89.0))
	return Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()


## Meteors fall around whoever is looking: the current camera (the player's, or a tool's view).
func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam else global_position


func _process(delta: float) -> void:
	if not _on:
		return
	_clock += delta
	if _clock < _next:
		return
	_clock = 0.0
	_next = lerpf(1.3, 0.3, _strength) * _rng.randf_range(0.6, 1.4)
	_spawn_one()


func _spawn_one() -> void:
	if _live >= MAX_LIVE:
		return
	var at := _eye()
	var impact := not targets.is_empty()
	var end: Vector3
	if impact:
		end = targets.pop_front()  # the forecast's strike point (the same on every machine)
	else:
		# A ground point around the player; the meteor comes down the radiant's line and burns up.
		var r := _rng.randf_range(30.0, 240.0)
		var a := _rng.randf_range(0.0, TAU)
		var gx := at.x + cos(a) * r
		var gz := at.z + sin(a) * r
		var gy: float = float(_height.call(gx, gz)) if _height.is_valid() else at.y
		end = Vector3(gx, gy, gz)
	var side := _radiant.cross(Vector3.UP).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	var start := end + _radiant * 560.0 + side * _rng.randf_range(-40.0, 40.0)
	if not impact:
		end = start.lerp(end, _rng.randf_range(0.45, 0.75))  # burns up on the way
	_fly(start, end, _rng.randf_range(0.7, 1.1), _rng.randf_range(12.0, 24.0), impact)


## A tool's picture: streaks held mid-flight (no tweens: a software renderer's frames
## are seconds long) and one strike's flash, never freed. Preview only.

func hold_preview() -> void:
	# A tool's camera stands near the Core looking north (-Z): strikes ending on the ground
	# ahead, each held part way down the radiant's line.
	var side := _radiant.cross(Vector3.UP).normalized()
	for i in 9:
		var gx := -130.0 + 32.0 * i + 11.0 * float(i % 3)
		var gz := -70.0 - 22.0 * float((i * 5) % 7)
		var gy: float = float(_height.call(gx, gz)) if _height.is_valid() else 0.0
		var end := Vector3(gx, gy, gz)
		var start := end + _radiant * 560.0 + side * (12.0 * float(i % 4) - 18.0)
		_fly(start, end, 1.0, 14.0 + 2.0 * float(i % 5), true, 0.8 + 0.03 * float(i % 5))
	var at := Vector3(18.0, 0.0, -34.0)
	if _height.is_valid():
		at.y = float(_height.call(at.x, at.z))
	_strike(at, true)


## A block's shooting star: far and high, a long streak sliding across the sky.
func sparkle(sp: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or sp.is_empty():
		return
	var dir := direction(float(sp.get("azimuth_deg", 0.0)), float(sp.get("elevation_deg", 40.0)))
	var at := _eye()
	var centre := at + dir * 700.0
	var side := dir.cross(Vector3.UP).normalized()
	var travel := side * 160.0 * float(sp.get("length", 1.0)) - Vector3(0.0, 40.0, 0.0)
	_fly(centre - travel * 0.5, centre + travel * 0.5, 1.4, 22.0, false)


func _fly(start: Vector3, end: Vector3, seconds: float, length_m: float, impact: bool, hold_at: float = -1.0) -> void:
	_live += 1
	var root := Node3D.new()
	add_child(root)
	root.global_position = start
	var dir := (end - start).normalized()
	var head := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.6, 0.6, length_m)
	head.mesh = bx
	head.material_override = _material()
	head.position = Vector3(0.0, 0.0, length_m * 0.5)  # the streak trails behind the head
	root.add_child(head)
	if absf(dir.dot(Vector3.UP)) < 0.999:
		root.look_at_from_position(start, start + dir, Vector3.UP)
	else:
		root.look_at_from_position(start, start + dir, Vector3.FORWARD)
	# look_at points -Z at the target, so the streak (on +Z) trails behind the head.
	if hold_at >= 0.0:
		root.global_position = start.lerp(end, hold_at)
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "global_position", end, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if not impact:
		tw.tween_property(head, "scale", Vector3(0.2, 0.2, 0.3), seconds * 0.35).set_delay(seconds * 0.65)
	tw.set_parallel(false)
	tw.tween_callback(func():
		if impact:
			_strike(end)
		root.queue_free()
		_live -= 1)


func _strike(at: Vector3, hold_it: bool = false) -> void:
	var flash := OmniLight3D.new()
	flash.light_color = EMBER
	flash.light_energy = 7.0
	flash.omni_range = 34.0
	flash.shadow_enabled = false
	add_child(flash)
	flash.global_position = at + Vector3(0.0, 1.5, 0.0)
	var ember := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.9
	sp.height = 1.8
	ember.mesh = sp
	ember.material_override = _ember_material()
	add_child(ember)
	ember.global_position = at + Vector3(0.0, 0.3, 0.0)
	LandDust.spawn(self, at, 1.0)
	LandDust.spawn(self, at + Vector3(0.4, 0.0, -0.3), 0.7)
	if hold_it:
		return
	struck.emit(at)
	if at.distance_to(_eye()) < 160.0:
		Cues.play(self, "meteor")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "light_energy", 0.0, 0.5)
	tw.tween_property(ember, "scale", Vector3(0.05, 0.05, 0.05), 2.2).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_callback(func():
		flash.queue_free()
		ember.queue_free())


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.albedo_color = STREAK
		_mat.emission_enabled = true
		_mat.emission = STREAK
		_mat.emission_energy_multiplier = 5.0
	return _mat


static func _ember_material() -> StandardMaterial3D:
	if _ember_mat == null:
		_ember_mat = StandardMaterial3D.new()
		_ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ember_mat.albedo_color = EMBER
		_ember_mat.emission_enabled = true
		_ember_mat.emission = EMBER
		_ember_mat.emission_energy_multiplier = 4.0
	return _ember_mat
