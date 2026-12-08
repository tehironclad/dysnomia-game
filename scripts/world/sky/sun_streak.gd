class_name SunStreak
extends CanvasLayer
## The sun as a light you can feel (WP 15.9, LEARNINGS §90; ideas §3 #14). 96 AU out the sun is a hard point (the sky
## shader's disc); in airless light a camera still catches one thin horizontal streak through it. Forward+ at High and
## Ultra only (none on Compatibility or below High), and only while the sun is up, in front of the eye and not behind a
## building or a ridge (one ray every RAY_S). It fades with the sun's own light: a storm veils it, an eclipse ends it.
## Drawn on the screen under the HUD; scenery, nothing read.

const RAY_S := 0.15
const LENGTH := 0.42      ## of the viewport's width
const FADE_S := 0.25

var sky: DeepFieldSky
var _streak: Control
var _alpha := 0.0
var _seen := false
var _ray_t := 0.0
var _at := Vector2.ZERO
var _force := false       ## tools (--view=sun): judged regardless of the level the tool runs at


func setup(p_sky: DeepFieldSky) -> void:
	sky = p_sky
	layer = -1  # over the 3D, under every HUD layer
	_streak = Control.new()
	_streak.name = "Streak"
	_streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_streak.material = m
	_streak.draw.connect(_draw_streak)
	add_child(_streak)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view=sun") or a == "--sun-streak":
			_force = true


## Pure: whether this renderer and level draw the streak.
static func wanted(method: String, level: int) -> bool:
	return method == "forward_plus" and level >= 3


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var on := sky != null and cam != null and (_force or wanted(RenderingServer.get_current_rendering_method(), Config.level()))
	var strength := sky.sun_strength() if on else 0.0
	var to_sun := sky.sun_toward() if on else Vector3.ZERO
	if strength <= 0.01 or to_sun == Vector3.ZERO:
		on = false
	if on:
		var far := cam.global_position + to_sun * 4000.0
		if cam.is_position_behind(far):
			on = false
		else:
			_at = cam.unproject_position(far)
			_ray_t -= delta
			if _ray_t <= 0.0:
				_ray_t = RAY_S
				_seen = clear_to_sun(cam.get_world_3d(), cam.global_position, to_sun)
			on = _seen
	var target := strength if on else 0.0
	_alpha = move_toward(_alpha, target, delta / FADE_S)
	_streak.visible = _alpha > 0.005
	if _streak.visible:
		_streak.queue_redraw()


## Whether nothing solid stands between `from` and the sun. The border's force fields (BorderRing's FieldBody_*) are
## see-through: a ray passes them (up to a few) and goes on.
static func clear_to_sun(w: World3D, from: Vector3, to_sun: Vector3) -> bool:
	if w == null or w.direct_space_state == null:
		return true
	var exclude: Array[RID] = []
	for _i in 4:
		var q := PhysicsRayQueryParameters3D.create(from, from + to_sun * 1500.0)
		q.exclude = exclude
		var hit := w.direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return true
		var c := hit.get("collider") as Node
		if c == null or not String(c.name).begins_with("FieldBody"):
			return false
		exclude.append(hit["rid"])
	return false


func _draw_streak() -> void:
	var w := _streak.size.x * LENGTH
	var a := _alpha
	# A soft glow band, then the hot core line, both tapering to nothing at the ends (a gradient in quads).
	for layer_i in 2:
		var h := 9.0 if layer_i == 0 else 2.0
		var c := Color(1.0, 0.93, 0.82, 0.2 * a) if layer_i == 0 else Color(1.0, 0.98, 0.94, 0.85 * a)
		var n := 12
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var x0 := lerpf(-w * 0.5, w * 0.5, t0)
			var x1 := lerpf(-w * 0.5, w * 0.5, t1)
			var k0 := pow(1.0 - absf(t0 * 2.0 - 1.0), 2.2)
			var k1 := pow(1.0 - absf(t1 * 2.0 - 1.0), 2.2)
			var pts := PackedVector2Array([_at + Vector2(x0, -h * 0.5 * k0), _at + Vector2(x1, -h * 0.5 * k1),
				_at + Vector2(x1, h * 0.5 * k1), _at + Vector2(x0, h * 0.5 * k0)])
			var cols := PackedColorArray([Color(c, c.a * k0), Color(c, c.a * k1), Color(c, c.a * k1), Color(c, c.a * k0)])
			_streak.draw_polygon(pts, cols)
	# The point itself, a few pixels of white (the sky's disc is sub-pixel at this distance)
	_streak.draw_circle(_at, 2.2, Color(1.0, 0.98, 0.95, 0.8 * a))
