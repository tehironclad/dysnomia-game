class_name BogFauna
extends Node3D
## Her Cedar Bog Lake in the land (WP 12.10): her four chips as the territory's fauna, in the numbers her GASP IV model
## gives at this block (CedarBog). Plants (mint chips with green blades) in the north quarter, herbivores (peach) and
## carnivores (pink, a red triangle) in the south, the ooze (the bottom) in the west, her Sun chip with its rays on a
## station in the east that says what they are. Scenery labelled as her model, never chain data; with the head unread
## there is no lake. One MultiMesh a kind; nothing collides (they are knee high).

const PATCH_R := 18.0  ## each kind's meadow
const RADII := [150.0, 175.0, 200.0, 225.0, 250.0, 275.0]  ## along each quarter's axis, out past the plain
const SWING := [0.0, 0.22, -0.22, 0.44, -0.44]  ## radians off the axis
const CORE_KEEP := 130.0
const SIZE := [0.8, 0.9, 1.15, 1.8]  ## plant, herbivore, carnivore, sun (m across)
const TONE := [Color("#dbf7eb"), Color("#fcebcc"), Color("#fcdbed"), Color("#faf0a8")]  ## her mint, peach, pink, yellow
const REFRESH_S := 30.0
const NEAR_M := 170.0  ## animate only within this of a meadow

var address := ""
var lake: Dictionary = {}
var _critter_mat: ShaderMaterial
var counts: Array = [0, 0, 0, 0, 0]
var patches := {}  ## "n" | "s" | "w" | "e" → Vector2 (or absent: no clear ground)
var _height: Callable
var _head: Callable
var _mm: Array = []  ## MultiMesh per kind 0..2
var _ooze: MultiMesh
var _sun: Node3D
var _label: Label3D
var _signs := {}
var _plants: Array = []  ## [{at, rot, ph}]
var _beasts: Array = []  ## [{kind, at, to, wait, ph, blink, heading}]
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _refresh_t := 0.0


## Pure: a meadow's centre on a quarter's axis (dir), clear of `avoid` ([{at: Vector2, r}]) and the Core's plain, inside
## the border keep; Vector2.INF when there is none.
static func patch_at(dir: Vector2, avoid: Array, patch_r: float = PATCH_R) -> Vector2:
	for r in RADII:
		for sw in SWING:
			var c: Vector2 = dir.rotated(sw) * r
			if c.length() - patch_r < CORE_KEEP or not TerritoryLayout.inside(c, patch_r):
				continue
			var clear := true
			for a in avoid:
				if c.distance_to(a["at"]) < float(a["r"]) + patch_r + 4.0:
					clear = false
					break
			if clear:
				return c
	return Vector2.INF


## Her chip as a mesh for a kind (0 plant, 1 herbivore, 2 carnivore, 3 sun), standing on its pins; 1 m across (scaled).
static func chip_mesh(kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(TONE[kind])  # her body tone (MultiMesh instance colours stay white)
	var w := 1.0
	var body_h := 0.28
	var leg := 0.3
	_box(st, Vector3(0, leg + body_h * 0.5, 0), Vector3(w, body_h, w), 0.0, true)
	for i in 4:  # her four gold pins a side, as legs
		var u := -0.5 + (31.0 + i * 12.5 - 21.0) / 58.0
		for side in 4:
			var at := Vector3(u * w, leg * 0.5, 0.5 * w + 0.04) if side == 0 else Vector3(u * w, leg * 0.5, -0.5 * w - 0.04)
			if side >= 2:
				at = Vector3(0.5 * w + 0.04 if side == 2 else -0.5 * w - 0.04, leg * 0.5, u * w)
			_box(st, at, Vector3(0.09, leg + 0.06, 0.09), 2.0)
	var top := leg + body_h
	match kind:
		0:  # her plant: green blades out of the chip
			for b in 7:
				var a := TAU * b / 7.0 + 0.3
				var base := Vector3(cos(a) * 0.2, top, sin(a) * 0.2)
				_blade(st, base, Vector3(cos(a) * 0.22, 0.7 + 0.16 * (b % 3), sin(a) * 0.22), 0.17)
		2:  # her carnivore's red triangle, standing on its back
			var y0 := top
			var tri := [Vector3(-0.22, y0, -0.3), Vector3(0.22, y0, -0.3), Vector3(0.0, y0 + 0.4, -0.36)]
			for f in [[0, 1, 2], [2, 1, 0]]:
				for k in f:
					st.set_uv(Vector2(0.5, 0.5))
					st.set_uv2(Vector2(4.0, 0.0))
					st.set_normal(Vector3(0, 0, 1) if f[0] == 0 else Vector3(0, 0, -1))
					st.add_vertex(tri[k])
		3:  # her Sun: rays round the chip
			for r in 12:
				var a := TAU * r / 12.0
				var d := Vector3(cos(a), 0.0, sin(a))
				_box(st, Vector3(0, top - body_h * 0.5, 0) + d * 0.86, Vector3(0.05, 0.05, 0.05) + d.abs() * 0.22, 5.0)
	st.generate_tangents()
	return st.commit()


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, part: float, top_uv := false) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3.UP, Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3.DOWN, Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, -1, 0)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var p := c + n * h.abs()
		var hu := (u * h).length()
		var hv := (v * h).length()
		var corners := [p - u * hu - v * hv, p + u * hu - v * hv, p + u * hu + v * hv, p - u * hu + v * hv]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var is_top: bool = top_uv and n == Vector3.UP
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			# The top face: her picture with the mouth toward +Z (the way it walks), so a chip coming at you smiles upright.
			st.set_uv(uvs[k])
			st.set_uv2(Vector2(1.0 if is_top else part, 0.0))
			st.add_vertex(corners[k])


static func _blade(st: SurfaceTool, base: Vector3, tip: Vector3, wdt: float) -> void:
	var side := Vector3(-tip.z, 0, tip.x).normalized() * wdt * 0.5
	var a := base - side
	var b := base + side
	var c := base + tip
	var n := (b - a).cross(c - a).normalized()
	for f in [[a, b, c, n], [c, b, a, -n]]:
		for k in 3:
			st.set_normal(f[3])
			st.set_uv(Vector2(0.5, 0.0 if k < 2 else 1.0) if f[0] == a else Vector2(0.5, 1.0 if k == 0 else 0.0))
			st.set_uv2(Vector2(3.0, 0.0))
			st.add_vertex(f[k])


## address: the territory; height_fn(x, z) → world y; avoid: [{at: Vector2, r}] (world xz); head_fn() → the head block.
func setup(addr: String, height_fn: Callable, avoid: Array, head_fn: Callable) -> void:
	address = addr
	_height = height_fn
	_head = head_fn
	_rng.seed = hash(addr + "#cedar-bog")
	for side in ["n", "s", "w", "e"]:
		var c := patch_at(Neighbours.outward(side), avoid)
		if c != Vector2.INF:
			patches[side] = c
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/bog_critter.gdshader")
	_critter_mat = mat
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = chip_mesh(kind)
		mm.instance_count = CedarBog.MAX[kind]
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 220.0
		add_child(mmi)
		_mm.append(mm)
	_build_ooze()
	_build_station(mat)
	for side in ["n", "s", "w"]:
		if patches.has(side):
			var s := Label3D.new()
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.pixel_size = 0.006
			s.font_size = 40
			s.outline_size = 10
			s.modulate = Color("#e9e3ff")
			s.visibility_range_end = 90.0
			var c: Vector2 = patches[side]
			s.position = Vector3(c.x, _height.call(c.x, c.y) + 2.4, c.y)
			add_child(s)
			_signs[side] = s
	_refresh()


func _build_ooze() -> void:
	if not patches.has("w"):
		return
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 0.5
	dome.is_hemisphere = true
	dome.radial_segments = 12
	dome.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#4a3b5c")
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color("#b870c2")  # her lilac
	m.emission_energy_multiplier = 0.6
	dome.material = m
	_ooze = MultiMesh.new()
	_ooze.transform_format = MultiMesh.TRANSFORM_3D
	_ooze.mesh = dome
	_ooze.instance_count = CedarBog.MAX[4]
	_ooze.visible_instance_count = 0
	var c: Vector2 = patches["w"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(address + "#ooze")
	for i in CedarBog.MAX[4]:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * PATCH_R * 0.8
		var p := c + Vector2(cos(a), sin(a)) * r
		var s := 1.3 + rng.randf() * 1.6
		_ooze.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s * 0.55, s)), Vector3(p.x, _height.call(p.x, p.y) - 0.05, p.y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _ooze
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 260.0
	add_child(mmi)


## Her Sun chip on a post in the east, and the station's lines (her model, labelled).
func _build_station(mat: ShaderMaterial) -> void:
	if not patches.has("e"):
		return
	var c: Vector2 = patches["e"]
	var y: float = _height.call(c.x, c.y)
	_sun = Node3D.new()
	_sun.position = Vector3(c.x, y, c.y)
	add_child(_sun)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.12
	pm.height = 2.2
	post.mesh = pm
	post.position.y = 1.1
	var post_m := StandardMaterial3D.new()
	post_m.albedo_color = Color("#3d2e52")
	post_m.metallic = 0.6
	post.material_override = post_m
	_sun.add_child(post)
	var chip := MeshInstance3D.new()
	chip.mesh = chip_mesh(3)
	chip.material_override = mat
	chip.scale = Vector3.ONE * SIZE[3]
	chip.position.y = 2.0
	chip.rotation.x = 1.1  # stood up toward the plaza like a sign, so her face reads
	chip.name = "SunChip"
	_sun.add_child(chip)
	_sun.look_at(Vector3(0.0, y, 0.0), Vector3.UP, true)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.0055
	_label.font_size = 40
	_label.outline_size = 10
	_label.modulate = Color("#fff6c8")
	_label.position = Vector3(0, 3.7, 0)
	_label.visibility_range_end = 110.0
	_sun.add_child(_label)


func _refresh() -> void:
	var head: int = int(_head.call()) if _head.is_valid() else -1
	lake = CedarBog.at(head, address)
	counts = [0, 0, 0, 0, 0] if lake.is_empty() else CedarBog.counts(lake["y"])
	if _label:
		_label.text = CedarBog.describe(lake)
	var chip := _sun.get_node_or_null("SunChip") as GeometryInstance3D if _sun else null
	if chip:  # her Sun glows with the model's solar input (95.9 × (1 ± 0.635))
		chip.set_instance_shader_parameter("glow_i", 0.0 if lake.is_empty() else clampf(float(lake["sun"]) / 156.8, 0.0, 1.0))
	var y: Array = lake.get("y", [])
	var lines := {"n": ["❖ PLANTS", 0], "s": ["▲ HERBIVORES · CARNIVORES", 1], "w": ["✦ OOZE", 4]}
	for side in _signs:
		var l: Array = lines[side]
		var v := "—" if y.is_empty() else ("%.2f" % float(y[l[1]]) if side != "s" else "%.3f · %.3f" % [float(y[1]), float(y[2])])
		_signs[side].text = "%s\nher Cedar Bog model · %s cal/cm²" % [l[0], v]
	Inspector.register(self, "Cedar Bog Lake",
		"%s\nHers: the model and its start (the HASP / GASP IV proof p. 7, after Pritsker's Cedar Bog Lake) and the four chips (Sun with rays, Plant with green blades, Herbivore, Carnivore with a red triangle). The engine is the site's (RKF45 under GASP IV's step rule, golden-checked against lib/gasp4.js). Ours: one model year is one season (%s blocks), each territory starts its season at its own point of the year (from its address: %.3f), plants stand in the north quarter, herbivores and carnivores in the south, the ooze in the west, the Sun in the east, %s plants, %s herbivores, %s carnivores and %s ooze mounds per cal/cm². Scenery from the model, not chain data: only the block is the chain's." % [
			CedarBog.describe(lake), TokenFormat.group(str(CedarBog.YEAR_BLOCKS)), CedarBog.phase(address),
			CedarBog.PER[0], CedarBog.PER[1], CedarBog.PER[2], CedarBog.PER[4]])
	_sync_plants()
	_sync_beasts()
	if _ooze:
		_ooze.visible_instance_count = counts[4]


func _sync_plants() -> void:
	if not patches.has("n"):
		return
	var c: Vector2 = patches["n"]
	while _plants.size() < counts[0]:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * PATCH_R
		var p := c + Vector2(cos(a), sin(a)) * r
		_plants.append({"at": Vector3(p.x, _height.call(p.x, p.y), p.y), "rot": _rng.randf() * TAU, "ph": _rng.randf() * TAU})
	_plants.resize(counts[0])
	_mm[0].visible_instance_count = _plants.size()
	_place_plants(0.0)


func _sync_beasts() -> void:
	if not patches.has("s"):
		return
	for kind in [1, 2]:
		var have := _beasts.filter(func(b): return b["kind"] == kind).size()
		while have < counts[kind]:
			var p := _spot(patches["s"])
			_beasts.append({"kind": kind, "at": p, "to": _spot(patches["s"]), "wait": _rng.randf() * 3.0, "ph": _rng.randf() * TAU,
				"blink": _rng.randf() * 4.0, "heading": _rng.randf() * TAU})
			have += 1
		while have > counts[kind]:
			for i in range(_beasts.size() - 1, -1, -1):
				if _beasts[i]["kind"] == kind:
					_beasts.remove_at(i)
					break
			have -= 1
	_place_beasts(0.0)


func _spot(c: Vector2) -> Vector2:
	var a := _rng.randf() * TAU
	return c + Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * PATCH_R


func _process(delta: float) -> void:
	_t += delta
	_refresh_t += delta
	if _refresh_t >= REFRESH_S or (lake.is_empty() and _head.is_valid() and int(_head.call()) >= 0):  # the head's first read
		_refresh_t = 0.0
		_refresh()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := func(side: String) -> bool:
		if not patches.has(side) or cam == null:
			return false
		var c: Vector2 = patches[side]
		return Vector2(cam.global_position.x, cam.global_position.z).distance_to(c) < NEAR_M
	if near.call("n"):
		_place_plants(delta)
	if near.call("s"):
		_step_beasts(delta)
		_place_beasts(delta)
	if _sun and near.call("e"):
		var chip := _sun.get_node_or_null("SunChip") as Node3D
		if chip:
			chip.position.y = 2.0 + sin(_t * 1.1) * 0.08


func _place_plants(_dt: float) -> void:
	for i in _plants.size():
		var p: Dictionary = _plants[i]
		var sway := sin(_t * 1.3 + float(p["ph"])) * 0.06
		var b := Basis(Vector3.UP, float(p["rot"])) * Basis(Vector3.RIGHT, sway)
		_mm[0].set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * SIZE[0]), p["at"]))
		_mm[0].set_instance_color(i, Color.WHITE)
		_mm[0].set_instance_custom_data(i, Color(1.0 if fmod(_t + float(p["ph"]), 5.0) < 0.15 else 0.0, 0.0, 0, 0))


## Wander, pause, and (the carnivores) close on the nearest herbivore, who turns away. Visual only: the numbers are the
## model's, nobody is eaten here.
func _step_beasts(dt: float) -> void:
	for b in _beasts:
		b["blink"] = float(b["blink"]) - dt
		if float(b["blink"]) < -0.15:
			b["blink"] = 2.5 + _rng.randf() * 4.0
		if float(b["wait"]) > 0.0:
			b["wait"] = float(b["wait"]) - dt
			continue
		var at: Vector2 = b["at"]
		var to: Vector2 = b["to"]
		var speed := 0.7 if int(b["kind"]) == 1 else 1.05
		if int(b["kind"]) == 2:
			var prey = _nearest(at, 1, 9.0)
			if prey != null:
				to = prey["at"]
		else:
			var hunter = _nearest(at, 2, 3.0)
			if hunter != null:
				var away: Vector2 = (at - Vector2(hunter["at"])).normalized()
				to = patches["s"] + (at - patches["s"] + away * 6.0).limit_length(PATCH_R)
				speed = 1.4
		var d := to - at
		if d.length() < 0.4:
			b["to"] = _spot(patches["s"])
			b["wait"] = 0.8 + _rng.randf() * 3.5
			continue
		var step := d.normalized() * minf(d.length(), speed * dt)
		b["at"] = at + step
		b["heading"] = lerp_angle(float(b["heading"]), atan2(step.x, step.y), clampf(dt * 6.0, 0.0, 1.0))
		b["to"] = to if int(b["kind"]) == 1 else b["to"]


func _nearest(at: Vector2, kind: int, within: float):
	var best = null
	var bd := within
	for o in _beasts:
		if int(o["kind"]) == kind:
			var dd: float = at.distance_to(o["at"])
			if dd < bd:
				bd = dd
				best = o
	return best


func _place_beasts(_dt: float) -> void:
	var n := [0, 0, 0]
	for b in _beasts:
		var kind := int(b["kind"])
		var i: int = n[kind]
		n[kind] += 1
		var at: Vector2 = b["at"]
		var moving := float(b["wait"]) <= 0.0
		var hop := absf(sin(_t * 7.0 + float(b["ph"]))) * (0.09 if moving else 0.0)
		var y: float = _height.call(at.x, at.y) + hop
		var bs := Basis(Vector3.UP, float(b["heading"])).scaled(Vector3.ONE * SIZE[kind])
		_mm[kind].set_instance_transform(i, Transform3D(bs, Vector3(at.x, y, at.y)))
		_mm[kind].set_instance_color(i, Color.WHITE)
		_mm[kind].set_instance_custom_data(i, Color(1.0 if float(b["blink"]) < 0.0 else 0.0, 0.0, 0, 0))
	for kind in [1, 2]:
		_mm[kind].visible_instance_count = n[kind]


## WP 26.6: the chips' material (BogStage shares it).
func critter_material() -> ShaderMaterial:
	return _critter_mat


## WP 26.6: where in the model's year the lake stands at the head block (0…1); 0 while the head is unread.
func year_frac() -> float:
	if lake.is_empty():
		return 0.0
	return fposmod(float(lake.get("t0", 0.0)) + float(lake.get("t", 0.0)), 1.0)

