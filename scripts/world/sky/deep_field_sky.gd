class_name DeepFieldSky
extends Node
## Drives the territory's sky and the sun from real numbers (WP 2.3; her night since Phase 11):
## stars seeded from the territory's address, her book's night ground (no nebula: no air), her organism's
## die drawn faintly as a constellation (the same plan as the ground, QingdomLand), and the sun placed
## by DysnomiaTime from the latest block's timestamp (advanced locally between reads).

const SHADER := preload("res://assets/shaders/deep_field_sky.gdshader")
## Dysnomia orbits ~37,350 km from Eris (radius ~1,163 km): ~3.6° across.
const ERIS_ANGULAR_DIAMETER_DEG := 3.57
## Where Eris hangs (Dysnomia is tidally locked: it never moves), as the sky shader draws it (eris_dir).
const ERIS_DIR := Vector3(0.35, 0.42, -0.84)
## Eris-shine (2026-12-06, "top tier": night had no key light at all, so the land and the walls went flat black): sunlight
## off Eris's ice, brightest when the sun lights the face we see (Eris full), fading in as night falls. Scenery from the
## same block clock as the day, the same for everyone.
const ERISSHINE_MAX := 0.42
var _eris_light: DirectionalLight3D
const RESYNC_S := 600.0
const SUN_MAX_ENERGY := 1.15  ## ~1/9,000 of Earth's daylight is still ~100–250× a full moon; eyes adapt
## Her book's night (lib/qfn.js THEMES.neon): the ground #2e1065 → #0e0520, her grain ink #bb97d8, Dysnomia cyan.
const NIGHT_BASE := Color("#05020c")
const NEB_B := Color("#0adbfa")  ## Dysnomia cyan: a City's aurora
const CON_SCALE := 300.0  ## metres of ground to one unit of the constellation's plane
const CON_MAX := 48

## 0 = full day (the sun high), 1 = night (the sun down); from the block clock, the same for everyone.
signal night_changed(night: float)

@export var environment_path: NodePath
@export var sun_path: NodePath

var material: ShaderMaterial
var block_timestamp := -1  ## unix seconds of the block we synced to
var block_number := -1
var _synced_at_ms := 0
var _last_fraction := -1.0
var _sun: DirectionalLight3D


## `q`: the territory's record (for her organism's constellation); without it the sky has no constellation.
func setup(params: Dictionary, address: String, q: Dictionary = {}) -> void:
	var env: WorldEnvironment = get_node(environment_path)
	_sun = get_node(sun_path)
	material = ShaderMaterial.new()
	material.shader = SHADER
	var sky := Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	material.set_shader_parameter("star_seed", float(BigInt.mod_int(BigInt.from_hex(address), 100003)))
	material.set_shader_parameter("eris_radius_deg", ERIS_ANGULAR_DIAMETER_DEG * 0.5)
	# Her night: no Mandelbrot field (the fractals are retired), her book's night ground, no nebula (no air).
	material.set_shader_parameter("field_strength", 0.0)
	material.set_shader_parameter("base_color", NIGHT_BASE)
	material.set_shader_parameter("aurora_color", NEB_B)  # a City's aurora in Dysnomia cyan
	_plan = QingdomLand.plan(q) if not q.is_empty() else {}
	if not _plan.is_empty():
		var con := constellation(_plan)
		material.set_shader_parameter("con_lines", con.lines)
		material.set_shader_parameter("con_line_n", (con.lines as PackedVector4Array).size())
		material.set_shader_parameter("con_stars", con.stars)
		material.set_shader_parameter("con_star_n", (con.stars as PackedVector3Array).size())
		var lam := String(QfnPackage.of(q).material)
		material.set_shader_parameter("con_color", DeepFieldTerrain.LAMINATE.get(lam, DeepFieldTerrain.LAMINATE["gold"]))
		material.set_shader_parameter("con_strength", 1.0)
	_explain(params)
	sync_time()


## Reads the latest block's timestamp (one RPC call). Until it answers, the sky
## keeps a neutral time and the inspector says the time is unknown.
## A City's aurora (0 = none), from Development.
func set_aurora(strength: float) -> void:
	_aurora = strength
	if material:
		material.set_shader_parameter("aurora", strength * (0.15 + 0.85 * maxf(_night, 0.0)))


var _aurora := 0.0
var _aurora_t := 0.0
var _plan: Dictionary = {}


## Her organism's die as a constellation: the plan's organism primitives as faint lines and stars in a plane of
## about ±1 (CON_SCALE metres of ground to one unit; north up). Pure: {lines: PackedVector4Array (x1, y1, x2, y2),
## stars: PackedVector3Array (x, y, brightness)}, at most CON_MAX of each, in the plan's order.
static func constellation(pl: Dictionary) -> Dictionary:
	var P: PackedFloat64Array = pl.prims
	var lines := []
	var stars := []
	var star := func(x: float, z: float, b: float) -> void:
		var p := Vector2(x, -z) / CON_SCALE
		for st in stars:
			if Vector2(st[0], st[1]).distance_to(p) < 0.03:
				st[2] = maxf(st[2], b)
				return
		if stars.size() < CON_MAX:
			stars.append([p.x, p.y, b])
	var line := func(x1: float, z1: float, x2: float, z2: float) -> void:
		if lines.size() < CON_MAX:
			lines.append(Vector4(x1 / CON_SCALE, -z1 / CON_SCALE, x2 / CON_SCALE, -z2 / CON_SCALE))
	for i in P.size() / QingdomLand.STRIDE:
		var o := i * QingdomLand.STRIDE
		if int(P[o + QingdomLand.F_SRC]) != QingdomLand.SRC_ORGANISM:
			continue
		var g := o + QingdomLand.F_G
		var t := int(P[o + QingdomLand.F_T])
		if t == QingdomLand.T_SEG:
			line.call(P[g], P[g + 1], P[g + 2], P[g + 3])
			star.call(P[g], P[g + 1], 0.6)
			star.call(P[g + 2], P[g + 3], 0.6)
		elif t == QingdomLand.T_DISC or (t == QingdomLand.T_RING and P[g + 2] < 30.0):
			star.call(P[g], P[g + 1], clampf(0.4 + P[g + 2] / 60.0, 0.4, 1.0))
		elif t == QingdomLand.T_RING:
			var pts := []
			for k in 8:
				var a := TAU * k / 8.0
				pts.append(Vector2(P[g] + P[g + 2] * cos(a), P[g + 1] + P[g + 2] * sin(a)))
			for k in 8:
				line.call(pts[k].x, pts[k].y, pts[(k + 1) % 8].x, pts[(k + 1) % 8].y)
				star.call(pts[k].x, pts[k].y, 0.5)
		elif t == QingdomLand.T_BOX or t == QingdomLand.T_ELL:
			var ca := P[g + 5] if t == QingdomLand.T_BOX else P[g + 4]
			var sa := P[g + 6] if t == QingdomLand.T_BOX else P[g + 5]
			var pts := []
			var nk := 4 if t == QingdomLand.T_BOX else 8
			for k in nk:
				var lu := P[g + 2] * (1.0 if k == 0 or k == 3 else -1.0) if nk == 4 else P[g + 2] * cos(TAU * k / nk)
				var lv := P[g + 3] * (1.0 if k < 2 else -1.0) if nk == 4 else P[g + 3] * sin(TAU * k / nk)
				pts.append(Vector2(P[g] + lu * ca - lv * sa, P[g + 1] + lu * sa + lv * ca))
			for k in nk:
				line.call(pts[k].x, pts[k].y, pts[(k + 1) % nk].x, pts[(k + 1) % nk].y)
				star.call(pts[k].x, pts[k].y, 0.5)
		elif t == QingdomLand.T_TRI:
			for k in 3:
				line.call(P[g + 2 * k], P[g + 2 * k + 1], P[g + (2 * k + 2) % 6], P[g + (2 * k + 3) % 6])
				star.call(P[g + 2 * k], P[g + 2 * k + 1], 0.5)
	var out_s := PackedVector3Array()
	for st in stars:
		out_s.append(Vector3(st[0], st[1], st[2]))
	return {"lines": PackedVector4Array(lines), "stars": out_s}


var _storm := 0.0
var _storm_wind := Vector3.RIGHT


## A dust storm's veil (SkyWeather): 0 = clear. `wind` is where the dust blows to
## (horizontal). The sun dims behind it, as it is placed.
func set_storm(strength: float, wind: Vector3) -> void:
	var v := clampf(strength, 0.0, 1.0)
	if is_equal_approx(v, _storm) and wind.is_equal_approx(_storm_wind):
		return
	_storm = v
	if wind.length() > 0.001:
		_storm_wind = Vector3(wind.x, 0.0, wind.z).normalized()
	if material:
		material.set_shader_parameter("storm", _storm)
		material.set_shader_parameter("storm_wind", _storm_wind)
	if _last_fraction >= 0.0:
		_place_sun(_last_fraction)


func storm() -> float:
	return _storm


## A solar storm's curtains (SkyWeather, from a window's hash), 0..1: day or night, higher and quicker than a City's.
func set_flare(strength: float) -> void:
	_flare = clampf(strength, 0.0, 1.0)
	if material:
		material.set_shader_parameter("flare", _flare * (0.35 + 0.65 * maxf(_night, 0.0)))


## Eris's shadow on the sun (SkyWeather, from a window's hash), 0..1: the disc darkens, the corona and stars show, the
## sunlight falls to a twentieth.
func set_eclipse(amount: float) -> void:
	var v := clampf(amount, 0.0, 1.0)
	if is_equal_approx(v, _eclipse):
		return
	_eclipse = v
	if material:
		material.set_shader_parameter("eclipse", _eclipse)
	if _last_fraction >= 0.0:
		_place_sun(_last_fraction)


var _flare := 0.0
var _eclipse := 0.0


## How much of its full daylight the sun gives now (0 at night), before any storm dims it.
func sun_fraction() -> float:
	if _sun == null or _last_fraction < 0.0:
		return 0.0
	var angle := (_last_fraction - 0.5) * TAU
	var dir := Vector3(sin(angle), cos(angle), 0.0).rotated(Vector3.RIGHT, deg_to_rad(-sun_tilt))
	return clampf(dir.y * 3.0, 0.0, 1.0)


func sync_time() -> void:
	var r := await Chain.rpc.get_block("latest")
	if r.get("ok", false) and r["result"] is Dictionary:
		block_timestamp = String(r["result"]["timestamp"]).hex_to_int()
		block_number = String(r["result"]["number"]).hex_to_int()
		_synced_at_ms = Time.get_ticks_msec()
		_last_fraction = -1.0
	_explain_time()


func now_unix() -> int:
	if block_timestamp < 0:
		return -1
	return block_timestamp + (Time.get_ticks_msec() - _synced_at_ms) / 1000


## Preview-only override (--day-fraction=0..1, used by screenshot tooling).
var _fraction_override := -1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--day-fraction="):
			_fraction_override = float(a.substr(15))


func _process(delta: float) -> void:
	if (_aurora > 0.0 or _storm > 0.0 or _flare > 0.0) and material:
		_aurora_t += delta
		if fmod(_aurora_t, 0.25) < delta:  # 4 Hz: the curtains / dust sheets drift, the sky isn't redrawn every frame
			material.set_shader_parameter("sky_time", _aurora_t)
	var ts := now_unix()
	var frac := 0.3 if ts < 0 else float(DysnomiaTime.from_unix(ts)["fraction"])
	if _fraction_override >= 0.0:
		frac = _fraction_override
	if absf(frac - _last_fraction) > 0.0005:  # ~1 DysnomiaTime minute
		_last_fraction = frac
		_place_sun(frac)
	if ts >= 0 and (Time.get_ticks_msec() - _synced_at_ms) / 1000.0 > RESYNC_S:
		_synced_at_ms = Time.get_ticks_msec()  # avoid re-entry while the call is in flight
		sync_time()


## The sun path's tilt in degrees: the territory's latitude (Habitat.climate, from the chain's coordinates; 28 unread).
## Polar suns skim the horizon all day; tropical ones climb near the zenith; south of the equator the sun crosses the north.
var sun_tilt := Habitat.DEFAULT_TILT


func set_latitude(climate: Dictionary) -> void:
	sun_tilt = float(climate.get("tilt", Habitat.DEFAULT_TILT))
	if _last_fraction >= 0.0:
		_place_sun(_last_fraction)


## Toward the sun (unit), and how much of its full light reaches the ground now (0 below the horizon, veiled by a storm,
## dark in an eclipse). For SunStreak (WP 15.9).
func sun_toward() -> Vector3:
	return _sun.global_transform.basis.z.normalized() if _sun and _sun.is_inside_tree() else Vector3.ZERO


func sun_strength() -> float:
	return clampf(_sun.light_energy / SUN_MAX_ENERGY, 0.0, 1.0) if _sun and _sun.visible else 0.0


## Sun path: one turn per Dysnomia day around a tilted axis; noon at 0.5.
func _place_sun(frac: float) -> void:
	if _sun == null:
		return
	var angle := (frac - 0.5) * TAU
	var dir := Vector3(sin(angle), cos(angle), 0.0).rotated(Vector3.RIGHT, deg_to_rad(-sun_tilt))
	# DirectionalLight3D shines along its -Z; point -Z away from the sun.
	_sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.FORWARD if absf(dir.y) > 0.99 else Vector3.UP)
	var elev := dir.y
	# ~96 AU from the Sun, daylight is ~1/9,000 of Earth's — yet that is still far
	# brighter than a full moon, and eyes adapt: by day the land gets real, hard,
	# airless sunlight (black sky, sharp shadows). Night falls to the filaments.
	# A dust storm veils the sun: down to a third of its light at full strength.
	_sun.light_energy = clampf(elev * 3.0, 0.0, 1.0) * SUN_MAX_ENERGY * (1.0 - 0.65 * _storm) * (1.0 - 0.95 * _eclipse)
	if material:
		material.set_shader_parameter("sun_dir", dir)  # Eris is lit by the sun even while it is below our horizon
	_sun.visible = elev > -0.05
	var n := night_of(elev)
	_place_erisshine(dir, n)
	if absf(n - _night) > 0.02:
		_night = n
		if material:
			material.set_shader_parameter("aurora", _aurora * (0.15 + 0.85 * n))  # an aurora is a night thing
			material.set_shader_parameter("flare", _flare * (0.35 + 0.65 * n))
		night_changed.emit(n)


var _night := -1.0


## Pure: how much of Eris's face we see lit, 0 (new) .. 1 (full), for the sun's direction.
static func eris_lit(sun_dir: Vector3) -> float:
	return 0.5 - 0.5 * sun_dir.normalized().dot(ERIS_DIR.normalized())


func _place_erisshine(sun_dir: Vector3, n: float) -> void:
	if _sun == null:
		return
	if _eris_light == null:
		_eris_light = DirectionalLight3D.new()
		_eris_light.name = "Erisshine"
		_eris_light.transform.basis = Basis.looking_at(-ERIS_DIR.normalized(), Vector3.UP)  # shines along −Z, from Eris
		_eris_light.light_color = Color(0.74, 0.77, 0.88)
		_eris_light.light_angular_distance = ERIS_ANGULAR_DIAMETER_DEG  # a broad disc: soft shadows
		_eris_light.shadow_enabled = bool(Config.preset().get("shadows", true))
		_eris_light.shadow_blur = 1.5
		# Two cascades to 90 m (perf, LEARNINGS §59: four to 140 m redrew every caster ~4× more, ~400 draw calls at High).
		_eris_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_eris_light.directional_shadow_max_distance = 90.0
		_sun.get_parent().add_child.call_deferred(_eris_light)
	_eris_light.light_energy = ERISSHINE_MAX * eris_lit(sun_dir) * n
	_eris_light.visible = _eris_light.light_energy > 0.01


## Pure: how much night it is for a sun elevation (the sun's direction's y): 1 below the horizon,
## 0 once the sun is a third of the way up, in between across dawn and dusk.
static func night_of(sun_elevation: float) -> float:
	return clampf(1.0 - sun_elevation / 0.33, 0.0, 1.0)


func night() -> float:
	return maxf(_night, 0.0)


func _explain(_params: Dictionary) -> void:
	var con := "The faint figure to the north-west: %s %s, this territory's organism, her die drawn as a constellation in its laminate's colour (hers: the organism and its drawing; ours: drawing it in the sky). The ground underfoot is the same specimen in relief." % [
		String(_plan.get("id", "")), String(_plan.get("organism", ""))] if not _plan.is_empty() else "No constellation: the territory's record was not given."
	Inspector.register(self, "Sky",
		"Stars: hashed per direction, seeded from the territory's address. No air: no clouds, no nebula, no blue; the sky is clear unless the chain rolls a storm (see Weather).\nHer night: her book's night ground (#05020c).\n%s\nEris: fixed (Dysnomia is tidally locked), %.2f° across (radius ~1,163 km at ~37,350 km)." % [
			con, ERIS_ANGULAR_DIAMETER_DEG])


func _explain_time() -> void:
	var t := now_unix()
	var line := "Time of day: unknown (latest block not read yet)" if t < 0 else \
		"Time of day: %s, from block %d's timestamp (DysnomiaTime: 34 h × 100 min × 34 s)." % [DysnomiaTime.format(t), block_number]
	Inspector.register(_time_anchor(), "Time of day", line)


var _anchor: Node = null


func _time_anchor() -> Node:
	if _anchor == null:
		_anchor = Node.new()
		_anchor.name = "TimeExplanation"
		add_child(_anchor)
	return _anchor
