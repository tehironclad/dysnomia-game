class_name BogStage
extends Node3D
## The bog's Sun station, staged (WP 26.6, LEARNINGS §160): the combined case (BogCase on the real Gasp4) played in the world.
## A pond before the Sun post holds the lake's own chips (BogFauna.chip_mesh, her mint plants, peach herbivores, pink
## carnivores), as many as the run's levels say at the year's moment; two levers on a stand by the GASP IV console are the
## design alternatives: STOCK (a time event, every DT years) and SPRAY (a state event at a threshold the herbivores cross).
## A run plays across the water: each STOCK a cyan ripple and new plants, each SPRAY a red mist and the herbivores thinned,
## at the times the engine gives them. Idle, the pond shows the case (BogCase.HERS) at the head block's moment of the year.
## Her model, her events, her chips; the pond, the levers and the counts' scale are ours.

const POND_R := 3.2
const SCALE := [35.0, 1.0, 1.0]      ## a level that fills its ring (as BogCasePanel's trace)
const MAX := [18, 10, 7]             ## chips at a full level
const CHIP_K := 0.5                  ## the chips at half their meadow size, to stand round a pond
const LEVER_LEN := 1.5
const SWING := 1.1                   ## radians from one end of a lever's list to the other

var sun_at := Vector3.ZERO           ## world: the Sun post
var out := Vector2.RIGHT             ## away from the Core
var pond_at := Vector3.ZERO
var lever_at := Vector3.ZERO
var _height: Callable
var _skirt := 0.0                    ## how far the ground under the pond falls below its water
var _mm: Array = []                  ## MultiMesh a kind
var _spots: Array = [[], [], []]     ## each kind's chip places (pond-local x, z) and phase
var _levers: Array = []              ## [{pivot: Node3D, knob mat, label}]
var _ripples: Array = []             ## [{mesh, t}]
var _mist: MeshInstance3D
var _mist_t := 0.0
var _t := 0.0
var _words: Label3D
var _shown := [0.0, 0.0, 0.0]
var _seen_events := 0
var _idle := true


## Pure-ish: the highest ground in a disc (centre `c`, radius `r`), sampled on rings.
func ground_top(height_fn: Callable, c: Vector2, r: float) -> float:
	var hi := -INF
	var lo := INF
	for ring in [0.0, 0.5, 1.0]:
		for k in (1 if ring == 0.0 else 16):
			var a := TAU * k / 16.0
			var h := float(height_fn.call(c.x + cos(a) * r * ring, c.y + sin(a) * r * ring))
			hi = maxf(hi, h)
			lo = minf(lo, h)
	_skirt = maxf(0.0, hi - lo)
	return hi


static func count_of(kind: int, level: float) -> int:
	return clampi(int(round(level / SCALE[kind] * MAX[kind])), 0, MAX[kind])


## Pure: a lever's angle for value `v` in `list` (its first value at −SWING/2, its last at +SWING/2).
static func lever_angle(list: Array, v: float) -> float:
	var i := 0
	for k in list.size():
		if is_equal_approx(float(list[k]), v):
			i = k
	return lerpf(-SWING * 0.5, SWING * 0.5, float(i) / maxf(list.size() - 1, 1))


## Builds the stage by the Sun at `sun_world` (on the ground), facing the Core at `core_world`; the console stands at
## `console_world`. `height_fn(x, z)` = the ground.
func build(sun_world: Vector3, core_world: Vector3, console_world: Vector3, height_fn: Callable, mat: Material) -> void:
	name = "BogStage"
	_height = height_fn
	sun_at = sun_world
	var o := Vector2(sun_world.x - core_world.x, sun_world.z - core_world.z)
	out = o.normalized() if o.length() > 0.01 else Vector2.RIGHT
	var p := Vector2(sun_world.x, sun_world.z) - out * 5.2
	pond_at = Vector3(p.x, ground_top(height_fn, p, POND_R + 0.3), p.y)  # the water level with the highest ground under it
	var perp := Vector2(-out.y, out.x)
	var side := 1.0 if perp.dot(Vector2(console_world.x - sun_world.x, console_world.z - sun_world.z)) >= 0.0 else -1.0
	var l := Vector2(console_world.x, console_world.z) - out * 0.6 + perp * side * 2.1  # beside the console, away from the Sun
	lever_at = Vector3(l.x, float(height_fn.call(l.x, l.y)), l.y)
	_build_pond()
	_build_chips(mat)
	_build_levers()
	_words = Label3D.new()
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.font = DeepFieldTheme.display_font()
	_words.font_size = 44
	_words.pixel_size = 0.008
	_words.outline_size = 10
	_words.outline_modulate = Color(0, 0, 0, 0.85)
	_words.position = pond_at + Vector3(0, 2.3, 0)
	_words.text = ""
	add_child(_words)


func _build_pond() -> void:
	var water := MeshInstance3D.new()
	water.name = "Pond"
	var cm := CylinderMesh.new()
	cm.top_radius = POND_R
	cm.bottom_radius = POND_R * 0.96
	cm.height = 0.12 + _skirt
	cm.radial_segments = 48
	water.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.05, 0.12, 0.16)
	wm.metallic = 0.4
	wm.roughness = 0.08
	wm.emission_enabled = true
	wm.emission = Color(0.06, 0.22, 0.2)
	wm.emission_energy_multiplier = 0.5
	water.material_override = wm
	water.position = pond_at + Vector3(0, 0.09 - cm.height * 0.5, 0)  # its side a skirt down to the lowest ground
	add_child(water)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = POND_R - 0.05
	tm.outer_radius = POND_R + 0.22
	tm.rings = 48
	rim.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("#3d2e52")
	rm.metallic = 0.5
	rm.roughness = 0.4
	rim.material_override = rm
	rim.position = pond_at + Vector3(0, 0.08, 0)
	add_child(rim)
	_mist = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = POND_R * 0.9
	sm.height = 1.4
	_mist.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.3, 0.3, 0.0)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mist.material_override = mm
	_mist.position = pond_at + Vector3(0, 0.5, 0)
	_mist.visible = false
	add_child(_mist)


## The chips: plants floating on the water in rings, herbivores at the water's edge, carnivores on the bank behind them.
func _build_chips(mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 26006
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = BogFauna.chip_mesh(kind)
		mm.instance_count = MAX[kind]
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_mm.append(mm)
		for i in MAX[kind]:
			var a: float = TAU * (float(i) / MAX[kind]) + rng.randf() * 0.3
			var r := 0.0
			match kind:
				0: r = (0.3 + 0.6 * float(i % 3) / 2.0 + 0.12 * rng.randf()) * (POND_R - 0.4)
				1: r = POND_R + 0.5 + rng.randf() * 0.25
				2: r = POND_R + 1.2 + rng.randf() * 0.35
			_spots[kind].append({"at": Vector2(cos(a), sin(a)) * r, "ph": rng.randf() * TAU, "rot": rng.randf() * TAU})


func _build_levers() -> void:
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.6, 0.7)
	base.mesh = bm
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#5a4a78")
	iron.metallic = 0.4
	iron.roughness = 0.5
	base.material_override = iron
	base.position = lever_at + Vector3(0, 0.25, 0)
	base.rotation.y = atan2(out.x, out.y)
	add_child(base)
	var names := ["STOCK", "SPRAY"]
	var cols := [Color("#67e8f9"), Color("#ff5a5a")]
	var across := Vector3(-out.y, 0, out.x)
	for i in 2:
		var pivot := Node3D.new()
		pivot.position = lever_at + Vector3(0, 0.6, 0) + across * (0.5 if i == 0 else -0.5)
		pivot.rotation.y = atan2(out.x, out.y)
		add_child(pivot)
		var arm := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.035
		am.bottom_radius = 0.045
		am.height = LEVER_LEN
		arm.mesh = am
		arm.position.y = LEVER_LEN * 0.5
		arm.material_override = iron
		pivot.add_child(arm)
		var knob := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.14
		km.height = 0.28
		knob.mesh = km
		var kmat := StandardMaterial3D.new()
		kmat.albedo_color = cols[i].darkened(0.3)
		kmat.emission_enabled = true
		kmat.emission = cols[i]
		kmat.emission_energy_multiplier = 0.4
		knob.material_override = kmat
		knob.position.y = LEVER_LEN
		pivot.add_child(knob)
		var lab := Label3D.new()
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.font = DeepFieldTheme.mono_font()
		lab.font_size = 34
		lab.pixel_size = 0.0065
		lab.outline_size = 8
		lab.outline_modulate = Color(0, 0, 0, 0.85)
		lab.modulate = cols[i].lerp(Color.WHITE, 0.4)
		lab.position = pivot.position + Vector3(0, LEVER_LEN + 0.45 + 0.35 * i, 0) + across * (0.45 if i == 0 else -0.45)
		lab.text = names[i]
		add_child(lab)
		_levers.append({"pivot": pivot, "knob": kmat, "label": lab, "name": names[i]})
	show_levers(BogCase.HERS, -1)


## The levers at an alternative's settings; `sel` = the one in hand (−1 none).
func show_levers(alt: Dictionary, sel: int) -> void:
	var p := float(alt.get("period", 0.0))
	var th := float(alt.get("threshold", 0.0))
	var vals := [["STOCK", BogCase.PERIODS, p, "every %.2f yr" % p if p > 0.0 else "off"],
		["SPRAY", BogCase.THRESHOLDS, th, "herbivores ↑ %.2f" % th if th > 0.0 else "off"]]
	for i in _levers.size():
		var lv: Dictionary = _levers[i]
		(lv["pivot"] as Node3D).rotation.x = lever_angle(vals[i][1], float(vals[i][2]))
		(lv["knob"] as StandardMaterial3D).emission_energy_multiplier = 3.0 if i == sel else 0.4
		(lv["label"] as Label3D).text = "%s%s\n%s" % ["▸ " if i == sel else "", vals[i][0], vals[i][3]]


## Shows a run at `frac` of its year (0…1): the levels as chips, the events met so far as ripples and mist.
func show_run(run: Dictionary, frac: float) -> void:
	_idle = false
	var tnow := clampf(frac, 0.0, 1.0) * BogCase.HORIZON
	var y := level_at(run.get("samples", []), tnow)
	for j in 3:
		_shown[j] = y[j]
	var evs: Array = run.get("events", [])
	var met := 0
	for e in evs:
		if float(e["t"]) <= tnow + 1e-9:
			met += 1
	if met < _seen_events:
		_seen_events = 0  # a new run
	while _seen_events < met:
		var e: Dictionary = evs[_seen_events]
		_seen_events += 1
		if String(e["name"]) == "STOCK":
			_ripple(Color("#67e8f9"))
			_say("STOCK +0.30", Color("#67e8f9"))
		else:
			_mist_t = 1.2
			_say("SPRAY", Color("#ff7a7a"))


## Back to the case at the year's moment the head block gives (idle).
func idle(case_run: Dictionary, year_frac: float) -> void:
	_idle = true
	_seen_events = 0
	var y := level_at(case_run.get("samples", []), clampf(year_frac, 0.0, 1.0) * BogCase.HORIZON)
	for j in 3:
		_shown[j] = y[j]


## Pure: the levels at time t, linear between the engine's samples (at an event's instant, the value after it).
static func level_at(samples: Array, t: float) -> Array:
	if samples.is_empty():
		return [0.0, 0.0, 0.0]
	var k := 0
	while k + 1 < samples.size() and float(samples[k + 1]["t"]) <= t + 1e-12:
		k += 1
	var a: Dictionary = samples[k]
	var y: Array = (a["y"] as Array).duplicate()
	if k + 1 < samples.size() and float(samples[k + 1]["t"]) > float(a["t"]):
		var b: Dictionary = samples[k + 1]
		var u := clampf((t - float(a["t"])) / (float(b["t"]) - float(a["t"])), 0.0, 1.0)
		for j in y.size():
			y[j] = lerpf(float(a["y"][j]), float(b["y"][j]), u)
	return y


func _ripple(c: Color) -> void:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.3
	r.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	r.material_override = m
	r.position = pond_at + Vector3(0, 0.12, 0)
	add_child(r)
	_ripples.append({"mesh": r, "t": 0.0})


func _say(w: String, c: Color) -> void:
	_words.text = w
	_words.modulate = c


func _process(delta: float) -> void:
	_t += delta
	for kind in 3:
		var mm: MultiMesh = _mm[kind]
		var n := count_of(kind, float(_shown[kind]))
		mm.visible_instance_count = n
		for i in n:
			var s: Dictionary = _spots[kind][i]
			var at2: Vector2 = s["at"]
			var bob := sin(_t * (1.4 if kind == 0 else 2.2) + float(s["ph"])) * (0.04 if kind == 0 else 0.06)
			var wx := pond_at.x + at2.x
			var wz := pond_at.z + at2.y
			var gy := pond_at.y + 0.1 if kind == 0 else float(_height.call(wx, wz))
			var face := float(s["rot"]) if kind == 0 else atan2(-at2.x, -at2.y)  # beasts face the water
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, face).scaled(Vector3.ONE * BogFauna.SIZE[kind] * CHIP_K), Vector3(wx, gy + bob + (0.0 if kind == 0 else 0.0), wz)))
			mm.set_instance_color(i, BogFauna.TONE[kind] if kind > 0 else Color.WHITE)
			mm.set_instance_custom_data(i, Color(1.0 if fmod(_t + float(s["ph"]), 5.0) < 0.15 else 0.0, 0.0, 0, 0))
	for r in _ripples:
		r["t"] = float(r["t"]) + delta
		var u := float(r["t"]) / 1.6
		var m: MeshInstance3D = r["mesh"]
		m.scale = Vector3.ONE * (1.0 + u * POND_R * 3.0)
		(m.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - u, 0.0, 1.0)
	for r in _ripples.filter(func(x): return float(x["t"]) >= 1.6):
		(r["mesh"] as Node).queue_free()
	_ripples = _ripples.filter(func(x): return float(x["t"]) < 1.6)
	_mist_t = maxf(0.0, _mist_t - delta)
	_mist.visible = _mist_t > 0.0
	(_mist.material_override as StandardMaterial3D).albedo_color.a = 0.35 * clampf(_mist_t, 0.0, 1.0)
	if _idle:
		_words.text = ""


## The camera over the levers, the pond before it and the Sun beyond (world).
func view() -> Transform3D:
	var o3 := Vector3(out.x, 0, out.y)
	var across := Vector3(-out.y, 0, out.x)
	var mid := pond_at.lerp(lever_at, 0.4)
	var eye := mid - o3 * 10.5 + Vector3(0, 6.0, 0) + across * 0.8
	var at := mid + o3 * 1.5 + Vector3(0, 0.4, 0)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)
