class_name HabitatField
extends Node3D
## Her organism's kin over the outer land (WP 13.6, LEARNINGS §69): the habitat's forms (Habitat.HABITATS[id].flora),
## frozen where they stood: the sailors' floats with their sails up, glass bells with lit comb rows, spined silica
## skeletons, diatoms' pillboxes, sixteen-cell plates, foraminifera's grain tubes, the trench's mounds, glass-sponge
## baskets, coral knobs, urchins and sea squirts, the placoderm's bone plates, spore valves. Each form is built from
## primitives (ours, after her organism's description in Qingdom.ORGANISMS) as ONE mesh in two colours (body, accent; the
## accent may glow), placed by a hash of the territory's address in MultiMeshes cut into 90 m chunks that end at
## a distance, beyond the Core plain (r ≥ PLAIN_KEEP) and clear of the roads and every place (RockField.occupancy). No
## colliders, no shadows: scenery, never chain data. The bare die (ORIGO) grows nothing.

const CHUNK_M := 90.0
const PLAIN_KEEP := 135.0   ## the Core plain and its rise stay clear
const BORDER_KEEP := 14.0
const END_M := 300.0        ## chunks end here (tall forms a little later)

var counts := {}  ## kind → forms placed (tests, perf tools)
var habitat_id := ""
var spots: Array = []  ## every form's ground spot (Vector2, world xz): the "habitat" preview view frames the thickest colony


## Pure: the forms for a territory: [{kind, at: Vector3 (world x, 0, z), yaw, h (m), tilt: Vector2}] from `address`'s
## hash; `clear(x, z)` in world metres (the territory square centred on the origin, as RockField), `core` the Core's xz.
static func plan(address: String, flora: Array, clear: Callable, share: float = 1.0, core := Vector2.ZERO) -> Array:
	var rng := RandomNumberGenerator.new()
	var out: Array = []
	var half := JuliaHeightfield.SIZE_M * 0.5 - BORDER_KEEP
	var salt := 101
	for f in flora:
		salt += 7
		rng.seed = (BigInt.mod_int(BigInt.from_hex(address), 2147483629) if address.begins_with("0x") else address.hash()) * 37 + salt
		var want := int(round(float(f["n"]) * share))
		var size: Vector2 = f["size"]
		var got := 0
		var tries := 0
		# Colonies: a few centres a quarter, most forms near one, some strewn between.
		var centres: Array = []
		for i in 14:
			var a := rng.randf() * TAU
			var r := rng.randf_range(PLAIN_KEEP + 20.0, half - 10.0)
			centres.append(core + Vector2(cos(a), sin(a)) * r)
		while got < want and tries < want * 5:
			tries += 1
			var p := Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half))
			if rng.randf() < 0.7:
				var c: Vector2 = centres[rng.randi() % centres.size()]
				p = c + Vector2(rng.randfn(0.0, 22.0), rng.randfn(0.0, 22.0))
			if absf(p.x) > half or absf(p.y) > half or p.distance_to(core) < PLAIN_KEEP or not clear.call(p.x, p.y):
				continue
			out.append({"kind": String(f["kind"]), "at": Vector3(p.x, 0.0, p.y), "yaw": rng.randf() * TAU,
				"h": lerpf(size.x, size.y, pow(rng.randf(), 1.8)), "tilt": Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))})
			got += 1
	return out


## Builds the field for a habitat (Habitat.of). `places` and `core` as RockField.build; `height_fn(x, z)` world height.
func build(address: String, hb: Dictionary, height_fn: Callable, road_field: PackedByteArray, places: Array,
		share: float = 1.0, core := Vector2.ZERO) -> void:
	name = "HabitatField"
	habitat_id = String(hb.get("id", ""))
	var h: Dictionary = hb.get("habitat", {})
	var flora: Array = h.get("flora", [])
	if flora.is_empty():
		return
	var grid := RockField.occupancy(road_field, places, core)
	var clear := func(x: float, z: float) -> bool: return RockField.grid_clear(grid, x, z)
	var forms := plan(address, flora, clear, share, core)
	for st in forms:
		spots.append(Vector2(st["at"].x, st["at"].z))
	for f in flora:
		var kind := String(f["kind"])
		var mine := forms.filter(func(st): return st["kind"] == kind)
		counts[kind] = mine.size()
		if mine.is_empty():
			continue
		_build_kind(f, mine, height_fn)
	print("[Habitat] %s %s" % [habitat_id, str(counts)])


## Frames `camera` at eye height just outside the thickest colony, looking into it (screenshot `--view=habitat`).
func frame(camera: Camera3D, height_fn: Callable) -> void:
	var best := Vector2.ZERO
	var most := -1
	for p in spots:
		var n := 0
		for q in spots:
			if p.distance_squared_to(q) < 30.0 * 30.0:
				n += 1
		if n > most:
			most = n
			best = p
	var away := best.normalized() if best.length() > 1.0 else Vector2(0, 1)
	var eye := best - away * 34.0 + Vector2(away.y, -away.x) * 6.0
	camera.position = Vector3(eye.x, float(height_fn.call(eye.x, eye.y)) + 3.2, eye.y)
	camera.look_at(Vector3(best.x, float(height_fn.call(best.x, best.y)) + 1.0, best.y))
	camera.fov = 62.0


func _build_kind(f: Dictionary, forms: Array, height_fn: Callable) -> void:
	var mesh := form_mesh(String(f["kind"]), f["a"], f["b"], float(f["glow"]))
	var chunks := {}
	for st in forms:
		var at: Vector3 = st["at"]
		var key := Vector2i(int(floorf(at.x / CHUNK_M)), int(floorf(at.z / CHUNK_M)))
		if not chunks.has(key):
			chunks[key] = []
		var s: float = st["h"]
		var tilt: Vector2 = st["tilt"]
		var b := Basis(Vector3.UP, float(st["yaw"])) * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.y))
		var wx := at.x
		var wz := at.z
		chunks[key].append(Transform3D(b.scaled(Vector3(s, s, s)), Vector3(wx, float(height_fn.call(wx, wz)) - s * 0.04, wz)))
	var tall := Vector2(f["size"]).y > 6.5
	for key in chunks:
		var xs: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [f["kind"], key.x, key.y]
		mi.multimesh = mm
		var end := END_M * (1.4 if tall else 1.0)
		mi.visibility_range_end = end
		mi.visibility_range_end_margin = end * 0.15
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


static var _meshes := {}


static func _mat(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	m.metallic_specular = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## One form, unit height (1 m tall before scaling), body in `a`, accent in `b` (the accent glows by `glow`).
static func form_mesh(kind: String, a: Color, b: Color, glow: float) -> ArrayMesh:
	var key := "%s/%s/%s/%.2f" % [kind, a.to_html(), b.to_html(), glow]
	if _meshes.has(key):
		return _meshes[key]
	var sa := SurfaceTool.new()
	var sb := SurfaceTool.new()
	sa.begin(Mesh.PRIMITIVE_TRIANGLES)
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	_parts(kind, sa, sb)
	var mesh := sa.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _mat(a, glow * 0.15))
	sb.commit(mesh)
	if mesh.get_surface_count() > 1:
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(b, glow))
	_meshes[key] = mesh
	return mesh


static func _cyl(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _sph(r: float, h: float = -1.0, seg := 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if h < 0.0 else h
	s.radial_segments = seg
	s.rings = maxi(4, seg / 2)
	return s


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


static func _put(st: SurfaceTool, m: PrimitiveMesh, at: Vector3, basis := Basis.IDENTITY) -> void:
	st.append_from(m, 0, Transform3D(basis, at))


## Directions spread over a sphere (Fibonacci), for spines.
static func _spread(n: int) -> Array:
	var out: Array = []
	for i in n:
		var y := 1.0 - (i + 0.5) / n * 2.0
		var r := sqrt(1.0 - y * y)
		var t := i * 2.399963
		out.append(Vector3(cos(t) * r, y, sin(t) * r))
	return out


static func _toward(d: Vector3) -> Basis:
	# A basis whose +Y points along d (cylinders stand on Y).
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP).normalized()
	return Basis(x, y, x.cross(y) * -1.0).orthonormalized()


static func _parts(kind: String, a: SurfaceTool, b: SurfaceTool) -> void:
	match kind:
		"float":  # by-the-wind sailor: a flat oval float, its sail standing diagonally
			_put(a, _cyl(0.5, 0.46, 0.08, 18), Vector3(0, 0.04, 0), Basis.from_scale(Vector3(1.0, 1.0, 0.72)))
			var sail := PrismMesh.new()
			sail.size = Vector3(0.7, 0.6, 0.03)
			_put(b, sail, Vector3(0, 0.38, 0), Basis(Vector3.UP, 0.7))
		"bell":  # glass squid / comb jelly: a tall tapering glass body, eight lit comb rows
			_put(a, _cyl(0.1, 0.3, 0.92, 14), Vector3(0, 0.46, 0))
			_put(a, _sph(0.12, -1.0, 10), Vector3(0, 0.92, 0))
			for i in 8:
				var t := TAU * i / 8.0
				var r := 0.22
				_put(b, _box(Vector3(0.035, 0.7, 0.035)), Vector3(cos(t) * r, 0.45, sin(t) * r), Basis(Vector3.FORWARD, cos(t) * 0.18) * Basis(Vector3.RIGHT, -sin(t) * 0.18))
		"spiked":  # radiolarian / urchin: a sphere, spines out
			_put(a, _sph(0.3, -1.0, 12), Vector3(0, 0.34, 0))
			for d in _spread(16):
				_put(b, _cyl(0.0, 0.025, 0.36, 5), Vector3(0, 0.34, 0) + d * 0.46, _toward(d))
		"pillbox":  # centric diatom: a frustule, lid over base, four raphe slits
			_put(a, _cyl(0.5, 0.5, 0.26, 20), Vector3(0, 0.13, 0))
			_put(b, _cyl(0.53, 0.53, 0.06, 20), Vector3(0, 0.29, 0))
			for i in 4:
				_put(a, _box(Vector3(0.34, 0.02, 0.05)), Vector3(0, 0.325, 0), Basis(Vector3.UP, PI * 0.25 * i))
		"plate16":  # Gonium: a flat colony of sixteen cells
			_put(a, _cyl(0.55, 0.55, 0.05, 16), Vector3(0, 0.03, 0))
			for j in 4:
				for i in 4:
					_put(b, _sph(0.085, -1.0, 8), Vector3(-0.27 + i * 0.18, 0.1, -0.27 + j * 0.18))
		"tubes":  # agglutinated foraminifer: four stepped chambers of stuck grains
			var y := 0.0
			for i in 4:
				var r := 0.22 - i * 0.035
				var hh := 0.26
				_put(a, _cyl(r * 0.92, r, hh, 9), Vector3(0.02 * i, y + hh * 0.5, 0))
				y += hh
			_put(b, _cyl(0.1, 0.1, 0.04, 9), Vector3(0.06, y + 0.02, 0))
		"mound":  # xenophyophore: a lumpy fragile mound
			_put(a, _sph(0.5, 0.6, 12), Vector3(0, 0.22, 0))
			_put(a, _sph(0.3, 0.4, 10), Vector3(0.32, 0.18, 0.1))
			_put(a, _sph(0.26, 0.36, 10), Vector3(-0.28, 0.16, -0.18))
			for d in _spread(9):
				if d.y > 0.0:
					_put(b, _sph(0.07, -1.0, 6), Vector3(d.x * 0.45, 0.22 + d.y * 0.28, d.z * 0.45))
		"basket":  # glass sponge: a lattice basket of spicules on a sieve plate
			for i in 10:
				var t := TAU * i / 10.0
				_put(b, _cyl(0.012, 0.016, 1.0, 4), Vector3(cos(t) * 0.3, 0.5, sin(t) * 0.3))
			for k in 6:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.28 + k * 0.006
				ring.outer_radius = 0.32 + k * 0.006
				ring.rings = 16
				ring.ring_segments = 4
				_put(a, ring, Vector3(0, 0.08 + k * 0.17, 0))
			_put(a, _cyl(0.32, 0.34, 0.04, 14), Vector3(0, 0.02, 0))
		"knobs":  # coralline crust: a cluster of knobs
			var spots := [[0.0, 0.0, 0.3], [0.32, 0.1, 0.2], [-0.26, 0.18, 0.22], [0.1, -0.3, 0.18], [-0.2, -0.22, 0.16], [0.28, -0.22, 0.14]]
			for s in spots:
				_put(a, _sph(s[2], s[2] * 2.4, 10), Vector3(s[0], s[2] * 1.0, s[1]))
				_put(b, _sph(s[2] * 0.45, -1.0, 8), Vector3(s[0], s[2] * 2.25, s[1]))
		"barrel":  # sea squirt: a barrel with its branchial and atrial siphons
			_put(a, _cyl(0.24, 0.3, 0.75, 12), Vector3(0, 0.375, 0))
			_put(a, _sph(0.24, 0.3, 12), Vector3(0, 0.75, 0))
			_put(b, _cyl(0.08, 0.1, 0.26, 8), Vector3(0.1, 0.95, 0), Basis(Vector3.FORWARD, -0.35))
			_put(b, _cyl(0.07, 0.09, 0.2, 8), Vector3(-0.12, 0.88, 0.05), Basis(Vector3.FORWARD, 0.6))
		"slab":  # placoderm: bone plates weathering out, a lateral-line groove on each
			for i in 3:
				var bs := Basis(Vector3.UP, i * 1.1) * Basis(Vector3.RIGHT, 0.5 + i * 0.25)
				_put(a, _box(Vector3(0.7 - i * 0.12, 0.08, 0.5 - i * 0.08)), Vector3(i * 0.12 - 0.12, 0.2 + i * 0.12, i * 0.05), bs)
				_put(b, _box(Vector3(0.5 - i * 0.1, 0.09, 0.03)), Vector3(i * 0.12 - 0.12, 0.2 + i * 0.12, i * 0.05), bs)
		"spore":  # myxozoan: two valves, four polar capsules
			var shell := _sph(0.36, 0.5, 12)
			_put(a, shell, Vector3(-0.1, 0.25, 0), Basis(Vector3.FORWARD, 0.25))
			_put(a, shell, Vector3(0.1, 0.25, 0), Basis(Vector3.FORWARD, -0.25))
			for i in 4:
				var t := TAU * i / 4.0 + 0.4
				_put(b, _sph(0.07, 0.16, 8), Vector3(cos(t) * 0.1, 0.55, sin(t) * 0.1))
		_:
			_put(a, _sph(0.3), Vector3(0, 0.3, 0))
