class_name RockField
extends Node3D
## The land's stones (2026-12-06, LEARNINGS §59: the ground read as a dark void with lines). Her moon's regolith is strewn
## with them: pebbles near the eye, rocks, a few boulders, so the land has scale and catches the light. Two scanned moon
## rocks (Poly Haven, CC0, assets/models/polyhaven) in MultiMeshes cut into 90 m chunks, each chunk ending where its stones
## would be a few pixels (pebbles 70 m, rocks 230 m). Placed by a hash of the territory's address, so everyone sees the
## same field; never on a road, the Core's package (r < 86 m), a place's footprint, or near the border. Scenery, not chain
## data. Boulders are solid.

const CHUNK_M := 90.0
const CORE_KEEP := 86.0          ## the package's rim and pads stand inside this
const BORDER_KEEP := 10.0
const ROAD_KEEP := TerritoryRoads.HALF_W + 2.0
## kind → count at High, size range (m, the stone's long side), chunk visibility end (m), shadows
const KINDS := {
	"pebble": {"n": 6000, "size": Vector2(0.18, 0.55), "end": 70.0, "shadow": false, "mesh": "moon_rock_01", "lod": "low"},
	"rock": {"n": 1100, "size": Vector2(0.7, 1.8), "end": 230.0, "shadow": true, "mesh": "moon_rock_01", "lod": "low"},
	"boulder": {"n": 70, "size": Vector2(2.6, 6.5), "end": 650.0, "shadow": true, "mesh": "moon_rock_03", "lod": "high"},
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
			if Vector2(x, z).length() < CORE_KEEP or not clear.call(x, z):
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


## Builds the field. `places`: [{at: Vector2, r}] footprints to keep clear; `height_fn(x, z)` the ground's world height.
func build(address: String, height_fn: Callable, road_field: PackedByteArray, places: Array, share: float = 1.0) -> void:
	name = "RockField"
	var clear := func(x: float, z: float) -> bool:
		if road_distance(road_field, x, z) < ROAD_KEEP:
			return false
		for p in places:
			if Vector2(x, z).distance_to(p["at"]) < float(p["r"]) + 4.0:
				return false
		return true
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


func _build_kind(kind: String, stones: Array, height_fn: Callable) -> void:
	var spec: Dictionary = KINDS[kind]
	var mesh := _mesh(String(spec["mesh"]), String(spec["lod"]))
	if mesh == null:
		return
	var long_side := maxf(mesh.get_aabb().size.x, maxf(mesh.get_aabb().size.z, mesh.get_aabb().size.y))
	var chunks := {}
	for st in stones:
		var at: Vector3 = st["at"]
		var key := Vector2i(int(floorf(at.x / CHUNK_M)), int(floorf(at.z / CHUNK_M)))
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
				m2.albedo_color = m2.albedo_color * Color(0.62, 0.6, 0.68)
				dup.surface_set_material(i, m2)
		best = dup
	_meshes[key] = best
	return best
