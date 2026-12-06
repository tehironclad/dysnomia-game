class_name RockField
extends Node3D
## The land's stones (2026-12-06, LEARNINGS §59: the ground read as a dark void with lines). Her moon's regolith is strewn
## with them: pebbles near the eye, rocks, a few boulders, so the land has scale and catches the light. Two scanned moon
## rocks (Poly Haven, CC0, assets/models/polyhaven) in MultiMeshes cut into 90 m chunks, each chunk ending where its stones
## would be a few pixels (pebbles 60 m, rocks 160 m, boulders 420 m); only boulders cast shadows (perf). Placed by a hash of the territory's address, so everyone sees the
## same field; never on a road, a place's footprint, or near the border; rocks and boulders keep off the Core's package
## (r < 86 m), pebbles only off the plaza and the package's rim and pads (r < 30, 68–86 m). Scenery, not chain data.
## Boulders are solid.

const CHUNK_M := 90.0
const CORE_KEEP := 86.0          ## the package's rim and pads stand inside this
const PLAZA_KEEP := 30.0         ## pebbles may lie on the Core plain past the plaza…
const RIM_FROM := 68.0           ## …but not on the package's rim and pads
const BORDER_KEEP := 10.0
const ROAD_KEEP := TerritoryRoads.HALF_W + 2.0
## kind → count at High, size range (m, the stone's long side), chunk visibility end (m), shadows
const KINDS := {
	"pebble": {"n": 36000, "size": Vector2(0.12, 0.5), "end": 60.0, "shadow": false, "mesh": "", "lod": "pebble"},
	"rock": {"n": 800, "size": Vector2(0.7, 1.8), "end": 160.0, "shadow": false, "mesh": "moon_rock_01", "lod": "low"},
	"boulder": {"n": 50, "size": Vector2(2.6, 6.5), "end": 420.0, "shadow": true, "mesh": "moon_rock_03", "lod": "high"},
}
const MODEL := "res://assets/models/polyhaven/%s/%s_1k.gltf"

var counts := {}  ## kind → stones placed (for tests and the perf tools)


## Pure: the stones for a territory: [{kind, at: Vector3 (x, 0, z), yaw, scale, tilt: Vector2}], from `address`'s hash.
## `clear(x, z) -> bool` says where a stone may lie; `share` scales the counts (the quality level).
static func plan(address: String, clear: Callable, share: float = 1.0) -> Array:
	var rng := RandomNumberGenerator.new()
	var out: Array = []
	var half := JuliaHeightfield.SIZE_M * 0.5 - BORDER_KEEP
	var salt := 0
	for kind in KINDS:
		salt += 1
		rng.seed = (BigInt.mod_int(BigInt.from_hex(address), 2147483629) if address.begins_with("0x") else address.hash()) * 31 + salt
		var spec: Dictionary = KINDS[kind]
		var want := int(round(float(spec["n"]) * share))
		var tries := 0
		var got := 0
		while got < want and tries < want * 4:
			tries += 1
			var x := rng.randf_range(-half, half)
			var z := rng.randf_range(-half, half)
			# Stones gather: a second draw pulls half of them toward a few clusters per chunk (a field, not a sprinkle).
			if rng.randf() < 0.5:
				var cx := (floorf(x / 40.0) + 0.5) * 40.0
				var cz := (floorf(z / 40.0) + 0.5) * 40.0
				x = lerpf(x, cx, 0.6)
				z = lerpf(z, cz, 0.6)
			var size: Vector2 = spec["size"]
			var s := lerpf(size.x, size.y, pow(rng.randf(), 2.2))  # mostly small, a few large
			var yaw := rng.randf() * TAU
			var tilt := Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
			var r := Vector2(x, z).length()
			if (r < CORE_KEEP and kind != "pebble") or r < PLAZA_KEEP or (r > RIM_FROM and r < CORE_KEEP) or not clear.call(x, z):
				continue
			out.append({"kind": kind, "at": Vector3(x, 0.0, z), "yaw": yaw, "scale": s, "tilt": tilt})
			got += 1
	return out


## Pure: the road field's distance (m) at world (x, z): TerritoryRoads.field is TEX² bytes over the territory square.
static func road_distance(field: PackedByteArray, x: float, z: float) -> float:
	var tex := TerritoryRoads.TEX
	if field.size() != tex * tex:
		return TerritoryRoads.FIELD_M
	var half := JuliaHeightfield.SIZE_M * 0.5
	var k := clampi(int((x + half) / JuliaHeightfield.SIZE_M * tex), 0, tex - 1)
	var j := clampi(int((z + half) / JuliaHeightfield.SIZE_M * tex), 0, tex - 1)
	return float(field[j * tex + k]) / 255.0 * TerritoryRoads.FIELD_M


## Builds the field. `places`: footprints to keep clear, each {at: Vector2, r} (a disc) or {arc: [r0, r1, a0°, a1°]}
## (an annulus sector round the Core at `core`); `height_fn(x, z)` the ground's world height.
func build(address: String, height_fn: Callable, road_field: PackedByteArray, places: Array, share: float = 1.0, core := Vector2.ZERO) -> void:
	name = "RockField"
	var grid := occupancy(road_field, places, core)
	var clear := func(x: float, z: float) -> bool: return grid_clear(grid, x, z)
	var stones := plan(address, clear, share)
	var by_kind := {}
	for st in stones:
		var k: String = st["kind"]
		if not by_kind.has(k):
			by_kind[k] = []
		by_kind[k].append(st)
	for kind in by_kind:
		counts[kind] = (by_kind[kind] as Array).size()
		_build_kind(kind, by_kind[kind], height_fn)
	print("[Rocks] %s" % str(counts))


const GRID_M := 4.0


## Pure: where stones may not lie, on a GRID_M grid over the territory (1 = kept clear): the roads (with ROAD_KEEP), each
## place's disc (+4 m) and each arc. One pass each, so a stone's test is one lookup.
static func occupancy(road_field: PackedByteArray, places: Array, core := Vector2.ZERO) -> PackedByteArray:
	var n := int(ceil(JuliaHeightfield.SIZE_M / GRID_M))
	var half := JuliaHeightfield.SIZE_M * 0.5
	var g := PackedByteArray()
	g.resize(n * n)
	for j in n:
		for i in n:
			var x := -half + (i + 0.5) * GRID_M
			var z := -half + (j + 0.5) * GRID_M
			if road_distance(road_field, x, z) < ROAD_KEEP:
				g[j * n + i] = 1
	for p in places:
		if p.has("arc"):
			var a: Array = p["arc"]
			var r1: float = a[1]
			for j in n:
				for i in n:
					var q := Vector2(-half + (i + 0.5) * GRID_M, -half + (j + 0.5) * GRID_M) - core
					var r := q.length()
					if r < float(a[0]) - GRID_M or r > r1 + GRID_M:
						continue
					var deg := fposmod(rad_to_deg(atan2(q.y, q.x)), 360.0)
					if deg >= float(a[2]) and deg <= float(a[3]):
						g[j * n + i] = 1
			continue
		var at: Vector2 = p["at"]
		var rr := float(p["r"]) + 4.0
		var i0 := clampi(int((at.x - rr + half) / GRID_M), 0, n - 1)
		var i1 := clampi(int((at.x + rr + half) / GRID_M), 0, n - 1)
		var j0 := clampi(int((at.y - rr + half) / GRID_M), 0, n - 1)
		var j1 := clampi(int((at.y + rr + half) / GRID_M), 0, n - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var c := Vector2(-half + (i + 0.5) * GRID_M, -half + (j + 0.5) * GRID_M)
				if c.distance_to(at) < rr + GRID_M * 0.71:
					g[j * n + i] = 1
	return g


static func grid_clear(g: PackedByteArray, x: float, z: float) -> bool:
	var n := int(ceil(JuliaHeightfield.SIZE_M / GRID_M))
	var half := JuliaHeightfield.SIZE_M * 0.5
	var i := clampi(int((x + half) / GRID_M), 0, n - 1)
	var j := clampi(int((z + half) / GRID_M), 0, n - 1)
	return g.size() == n * n and g[j * n + i] == 0


func _build_kind(kind: String, stones: Array, height_fn: Callable) -> void:
	var spec: Dictionary = KINDS[kind]
	var mesh := pebble_mesh() if spec["lod"] == "pebble" else _mesh(String(spec["mesh"]), String(spec["lod"]))
	if mesh == null:
		return
	var long_side := maxf(mesh.get_aabb().size.x, maxf(mesh.get_aabb().size.z, mesh.get_aabb().size.y))
	var chunks := {}
	for st in stones:
		var at: Vector3 = st["at"]
		var cm := CHUNK_M * (0.5 if kind == "pebble" else 1.0)  # pebbles in finer chunks: they end sooner
		var key := Vector2i(int(floorf(at.x / cm)), int(floorf(at.z / cm)))
		if not chunks.has(key):
			chunks[key] = []
		var s: float = float(st["scale"]) / long_side
		var tilt: Vector2 = st["tilt"]
		var b := Basis(Vector3.UP, float(st["yaw"])) * Basis.from_euler(Vector3(tilt.x, 0.0, tilt.y))
		b = b.scaled(Vector3(s, s * 0.9, s))
		var y: float = height_fn.call(at.x, at.z) - float(st["scale"]) * 0.12  # bedded in the regolith
		chunks[key].append(Transform3D(b, Vector3(at.x, y, at.z)))
	for key in chunks:
		var xs: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [kind, key.x, key.y]
		mi.multimesh = mm
		mi.visibility_range_end = float(spec["end"])
		mi.visibility_range_end_margin = float(spec["end"]) * 0.15
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	if kind == "boulder":
		for st in stones:
			var at: Vector3 = st["at"]
			Solid.cylinder(self, float(st["scale"]) * 0.38, float(st["scale"]) * 0.6, Vector3(at.x, height_fn.call(at.x, at.z), at.z))


static var _meshes := {}


## A pebble by the ten thousand: a once-subdivided icosahedron (42 points, 80 faces) pushed about by a fixed noise and
## flattened, flat-shaded, in the scanned moon rock's own texture, mapped from above (triplanar). Unit size.
static func pebble_mesh() -> Mesh:
	if _meshes.has("pebble"):
		return _meshes["pebble"]
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t),
		Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1),
		Vector3(-t, 0, 1)]
	var faces: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10],
		[8, 6, 7], [9, 8, 1]]
	for i in verts.size():
		verts[i] = (verts[i] as Vector3).normalized()
	var mids := {}
	var out_faces: Array = []
	var mid := func(a: int, b: int) -> int:
		var k := Vector2i(mini(a, b), maxi(a, b))
		if not mids.has(k):
			verts.append(((verts[a] as Vector3) + (verts[b] as Vector3)).normalized())
			mids[k] = verts.size() - 1
		return mids[k]
	for f in faces:
		var a: int = mid.call(f[0], f[1])
		var b: int = mid.call(f[1], f[2])
		var c: int = mid.call(f[2], f[0])
		out_faces.append_array([[f[0], a, c], [f[1], b, a], [f[2], c, b], [a, b, c]])
	for i in verts.size():
		var v: Vector3 = verts[i]
		var n := sin(v.x * 5.1 + 1.3) * sin(v.y * 4.3 + 0.7) * sin(v.z * 6.7 + 2.1)
		verts[i] = Vector3(v.x * 1.0, v.y * 0.55, v.z * 0.8) * (1.0 + 0.22 * n) * 0.5 + Vector3(0, 0.12, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in out_faces:
		var a: Vector3 = verts[f[0]]
		var b: Vector3 = verts[f[1]]
		var c: Vector3 = verts[f[2]]
		var nrm := (b - a).cross(c - a).normalized()
		if nrm.dot(a + b + c) < 0.0:
			nrm = -nrm
			var tmp := b
			b = c
			c = tmp
		for v in [a, c, b]:
			st.set_normal(nrm)
			st.add_vertex(v)
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/models/polyhaven/moon_rock_01/textures/moon_rock_01_diff_1k.jpg")
	m.albedo_texture = tex
	m.albedo_color = Color(0.85, 0.82, 0.9)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(2.0, 2.0, 2.0)
	m.roughness = 0.95
	mesh.surface_set_material(0, m)
	_meshes["pebble"] = mesh
	return mesh


## A scanned rock's mesh: "low" its lightest LOD (pebbles and rocks by the thousand), "high" its fullest.
static func _mesh(id: String, lod: String) -> Mesh:
	var key := id + ":" + lod
	if _meshes.has(key):
		return _meshes[key]
	var ps: PackedScene = load(MODEL % [id, id])
	if ps == null:
		return null
	var n: Node = ps.instantiate()
	var best: Mesh = null
	var best_v := -1
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var v := (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if best == null or (lod == "low" and v < best_v) or (lod == "high" and v > best_v):
			best = m
			best_v = v
	n.free()
	if best:
		# A shade darker and cooler than the scan, to sit on her night ground instead of on top of it.
		var dup: Mesh = best.duplicate()
		for i in dup.get_surface_count():
			var mat := dup.surface_get_material(i)
			if mat is BaseMaterial3D:
				var m2: BaseMaterial3D = mat.duplicate()
				m2.albedo_color = m2.albedo_color * Color(0.8, 0.78, 0.86)
				dup.surface_set_material(i, m2)
		best = dup
	_meshes[key] = best
	return best
