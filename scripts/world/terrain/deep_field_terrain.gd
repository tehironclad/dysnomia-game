class_name DeepFieldTerrain
extends Node3D
## A territory's walkable ground (WP 2.2; the qingdom land since Phase 11). Heights: JuliaHeightfield at 725²
## (1 m spacing over 724 m, the collider's native resolution), her specimen in relief (QingdomLand). Mesh: every
## `mesh_step`-th sample. Light: deep_field_terrain.gdshader, her plate on the night body: the quarters' kingdom tints,
## her ink from the heightfield's ink field, the woodcut grain, the EDO-22 contours. Everything derives from the
## territory's own record (Entropy, Waat, address, founder), never from the viewer.

const SHADER := preload("res://assets/shaders/deep_field_terrain.gdshader")
const SAMPLES := int(JuliaHeightfield.SIZE_M) + 1  ## 1 m spacing (725 over 724 m)
## Her laminate colours for the organism's ink (lib/qfn.js THEMES.neon: gold, platinum, copper-rose).
const LAMINATE := {"gold": Color("#edc44c"), "platinum": Color("#d6e0f0"), "copper": Color("#f09c8b")}

@export var mesh_step := 2  ## 2 → 363² mesh vertices (2 m); 4 → 182² (4 m) on Potato/Low (Config preset "mesh_step")
var heightfield: JuliaHeightfield
var params: Dictionary = {}
var material: ShaderMaterial
var _mesh_instance: MeshInstance3D
var _shadow_instance: MeshInstance3D
const SHADOW_SINK_M := 0.45
## Her four engraving stages (Froben 3a, "Quatuor gradus sculpturae"; LEARNINGS §47): I linear keyblock (48 strokes),
## II parallel hatching (96), III cross-hatch (144), IV rubricated (184: the hatching and a red block at Pin 0). Which
## development tier cuts which stage is ours: Wild and Outpost I, Settlement and Town II, City III, Capital IV.
const ENGRAVE := [0, 0, 1, 1, 2, 3]
const ENGRAVE_STROKES := [48, 96, 144, 184]
const ENGRAVE_NAMES := ["I · linear keyblock", "II · parallel hatching", "III · cross-hatch", "IV · rubricated"]


## Pure: her engraving stage (0..3) for a development tier.
static func engrave_for(tier: int) -> int:
	return ENGRAVE[clampi(tier, 0, ENGRAVE.size() - 1)]
var _body: StaticBody3D
## The ground mesh is computed on a worker thread (2026-11-25: ~150–200 ms of GDScript at 363²):
## build() starts it, mesh_ready() says when it's drawn, finish_mesh() waits for it.
var _mesh_thread: Thread
var _mesh_arrays: Array = []  ## [ground arrays, shadow arrays or []] once computed
var _mesh_has_shadow := false
var _thread_step := 0  ## the step the running (or last) mesh thread computed
var _is_main := false


## Builds ground for a Registry territory record. Blocks while the heightfield
## computes the first time (~1.5 s at 725²); later loads come from the disk cache.
func build(q: Dictionary) -> void:
	params = DeepField.for_territory(q)
	heightfield = JuliaHeightfield.for_territory(q, SAMPLES)
	LoadProfile.mark("heightfield")
	_is_main = true
	_build_material()
	set_plate(q)
	set_edo(q)
	set_habitat(Habitat.of(q))
	mesh_step = _step_for_level()
	_start_mesh()
	_build_collider()
	LoadProfile.mark("collider")
	var cfg := _config()
	if cfg and cfg.has_signal("applied") and not cfg.applied.is_connected(_on_config):
		cfg.applied.connect(_on_config)
	Inspector.register(self, "Ground", explain(heightfield.plan))


## The Inspector's words for the ground: what is hers and what is ours.
static func explain(pl: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("This land is the specimen in relief: %s." % QingdomLand.describe(pl))
	lines.append("From Maria's work: the organism %s and its die (The QFNs Book vol. I pp. 9–10, the drawing), the four kingdoms and the segment and machine forms with their names (QFN_SEGMENTS.md), the ink and night colours, the EDO-22 ramp." % String(pl.organism))
	lines.append("From Maria's work: the pairs. Maria pairs every organism QFN-k with the segment QFN-SEG-k (the QFN-44 canon), so the quarter of that segment's kingdom takes the pair.")
	lines.append("Ours: which number picks each other form (Qingdom: the bank's number mod 6, or mod 3 for the machines), which kingdom sits on which bank, the scale (12.8 m to one unit of the drawing), and how each form becomes relief (QingdomLand v%d, the same kernel as the site's lib/qingdom-land.js)." % QingdomLand.VERSION)
	lines.append("The Core plain is flat to 120 m; each quarter's chain of four units runs outward along its axis, each unit sized by one of the bank's pin levels; the land falls to 0 m at the border. Light: the night body, each quarter in its kingdom's tint, the ink lit by level, woodcut grain. (JuliaHeightfield v%d)" % JuliaHeightfield.VERSION)
	return "\n".join(lines)


## A neighbour's ground seen beyond the border (BorderRing): its own qingdom land
## at a low resolution, drawn as its own plate (its kingdoms, its laminate, its ink), no collider.
## `centre` is where this node sits in the world (the shader's pattern origin).
func build_distant(q: Dictionary, hf: JuliaHeightfield, centre: Vector3) -> void:
	params = DeepField.for_territory(q)
	heightfield = hf
	var cfg := _config()
	mesh_step = int(cfg.preset().get("nb_step", 1)) if cfg else 1  # 181² (4 m), or 91² on Potato/Low
	_build_material()
	set_plate(q)
	set_edo(q)
	set_habitat(Habitat.of(q))  # a neighbour's land shows its own habitat (its state, not ours)
	material.set_shader_parameter("centre", Vector2(centre.x, centre.z))
	material.set_shader_parameter("detail_strength", 0.5)
	material.set_shader_parameter("grain_strength", 0.6)
	_build_mesh(false)
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A neighbour's land tipped up about the shared border (BorderRing.LIFT), display only: the shader shows it lifted and
## draws it flat (the plate, ink and contours stay on the land). `hinge` and `axis` are in this node's space.
func set_lift(angle: float, hinge: Vector3, axis: Vector3) -> void:
	if material == null:
		return
	material.set_shader_parameter("lift", angle)
	material.set_shader_parameter("lift_hinge", hinge)
	material.set_shader_parameter("lift_axis", axis.normalized())
	# seen from afar and at a slant: her ink drawn wider and brighter so the specimen reads through the wall
	material.set_shader_parameter("ink_px", 1.6 if angle != 0.0 else 0.9)
	material.set_shader_parameter("glow", 1.3 if angle != 0.0 else 1.0)
	if _mesh_instance:
		# the lifted far side rises up to SIZE_M · sin(angle) above the flat mesh's bounds
		_mesh_instance.extra_cull_margin = JuliaHeightfield.SIZE_M * absf(sin(angle)) + 20.0


## Preview camera (--view=relief): from the highest ground, looking back over
## the terraces toward the Core.
func frame_relief(cam: Camera3D) -> void:
	var hf := heightfield
	var best := 0
	for k in hf.heights.size():
		if hf.heights[k] > hf.heights[best]:
			best = k
	var sp := JuliaHeightfield.sample_spacing(hf.n)
	var half := JuliaHeightfield.SIZE_M * 0.5
	var top := Vector3(-half + (best % hf.n) * sp, 0.0, -half + (best / hf.n) * sp)
	var back := Vector2(top.x, top.z).normalized() * 30.0
	var at := Vector3(top.x + back.x, 0.0, top.z + back.y)
	cam.position = Vector3(at.x, height_at(at.x, at.z) + 22.0, at.z)
	cam.look_at(Vector3(0.0, hf.core_height + 4.0, 0.0))
	cam.fov = 70.0


func height_at(x: float, z: float) -> float:
	return heightfield.height_at(x, z) if heightfield else 0.0


## The player controller's height query.
func get_height_at(x: float, z: float) -> float:
	return height_at(x, z)


func _build_material() -> void:
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("half_size", JuliaHeightfield.SIZE_M * 0.5)
	material.set_shader_parameter("core_h", JuliaHeightfield.PLATEAU_M)
	material.set_shader_parameter("contour_step", QingdomLand.TERRACE)
	material.set_shader_parameter("ink_m", QingdomLand.INK_M)
	var rd := "res://assets/textures/polyhaven/moon_dusted_02/moon_dusted_02_"
	material.set_shader_parameter("regolith_albedo", load(rd + "diff_1k.jpg"))
	material.set_shader_parameter("regolith_normal", load(rd + "nor_gl_1k.jpg"))
	material.set_shader_parameter("regolith_rough", load(rd + "rough_1k.jpg"))


## Her plate on this ground, from the territory's own record: the four kingdoms' night tints on their quarters
## (Qingdom: which kingdom sits on which bank is ours), the die's laminate for the organism's ink (QfnPackage), and
## the ink field baked with the heights (JuliaHeightfield.ink).
func set_plate(q: Dictionary) -> void:
	if material == null:
		return
	for side in ["north", "east", "south", "west"]:
		var c: Color = Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]].night
		material.set_shader_parameter("k_" + side, c)
	material.set_shader_parameter("laminate", LAMINATE.get(String(QfnPackage.of(q).material), LAMINATE["gold"]))
	var img := heightfield.ink_image() if heightfield else null
	material.set_shader_parameter("has_ink", img != null)
	if img != null:
		material.set_shader_parameter("ink_field", ImageTexture.create_from_image(img))
		material.set_shader_parameter("ink_texel", JuliaHeightfield.SIZE_M / heightfield.ink_n)
	material.set_shader_parameter("organism_k", float(heightfield.plan.get("k", 0)) if heightfield else 0.0)


## Her organism's habitat and the latitude's climate (Habitat, LEARNINGS §69): the night body's colours, the surface
## pattern, the specks and the ice sheet. An unread habitat keeps her book's night body.
var habitat: Dictionary = {}


func set_habitat(hb: Dictionary) -> void:
	habitat = hb
	if material == null:
		return
	var h: Dictionary = hb.get("habitat", {})
	if h.is_empty():
		return
	material.set_shader_parameter("night_hi", h["ground"][0])
	material.set_shader_parameter("night_lo", h["ground"][1])
	material.set_shader_parameter("hab_pattern", int(h["pattern"]))
	material.set_shader_parameter("hab_pattern_k", float(h["pattern_k"]))
	material.set_shader_parameter("hab_tint", h["tint"])
	material.set_shader_parameter("hab_motes", h["motes"])
	material.set_shader_parameter("hab_mote_d", float(h["mote_d"]))
	material.set_shader_parameter("ice_cover", float(hb.get("ice", 0.0)))


## WP 10.6: the plateau's contour lines take her EDO-22 colour (folio 193) at this territory's detent (Waat mod 22,
## QfnPackage). No Waat read: the lines keep the Deep Field tint. Territory state only, the same for every viewer.
func set_edo(q: Dictionary) -> void:
	if material == null:
		return
	var c = QfnPackage.edo_color(QfnPackage.of(q))
	material.set_shader_parameter("edo_on", c != null)
	if c != null:
		material.set_shader_parameter("edo_tint", Vector3((c as Color).r, (c as Color).g, (c as Color).b))


## Shared state hooks (WP 2.5): brightness and lit escape bands.
## Development tier and energy (Development.gd): city lights and roads.
func set_development(tier: int, energy: float) -> void:
	if material:
		material.set_shader_parameter("dev_tier", tier)
		material.set_shader_parameter("engrave", engrave_for(tier))
		material.set_shader_parameter("engrave_strokes", float(ENGRAVE_STROKES[engrave_for(tier)]))
		material.set_shader_parameter("dev_energy", energy)


func set_activity(glow: float, lit_bands: float) -> void:
	if material:
		material.set_shader_parameter("glow", glow)
		material.set_shader_parameter("lit_bands", lit_bands)


## The Config autoload, also from a node not yet in the tree (tests, tools); null when absent.
static func _config() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Config") if tree else null


func _step_for_level() -> int:
	var cfg := _config()
	return int(cfg.preset().get("mesh_step", 2)) if cfg else 2


func _shadow_for_level() -> bool:
	var cfg := _config()
	return bool(cfg.preset().get("shadows", true)) if cfg else true


## Starts computing the ground's mesh arrays (and its shadow proxy's, where the level casts
## sun shadows) on a worker thread; _process adds the mesh when they're done.
func _start_mesh() -> void:
	if _mesh_thread != null:
		return
	_mesh_has_shadow = _shadow_for_level()
	var hf := heightfield
	var step := mesh_step
	_thread_step = step
	var shadow := _mesh_has_shadow
	_mesh_thread = Thread.new()
	_mesh_thread.start(func() -> Array:
		return [grid_arrays(hf, step), grid_arrays(hf, step * 2) if shadow else []])
	set_process(true)


## True once the ground is drawn (its mesh computed and added).
func mesh_ready() -> bool:
	return _mesh_thread == null and _mesh_instance != null


## Waits for the mesh thread and adds the mesh now (non-staged builds, tools).
func finish_mesh() -> void:
	if _mesh_thread != null:
		_collect_mesh()


func _process(_delta: float) -> void:
	if _mesh_thread == null:
		set_process(false)
		return
	if not _mesh_thread.is_alive():
		_collect_mesh()


func _collect_mesh() -> void:
	var res: Array = _mesh_thread.wait_to_finish()
	_mesh_thread = null
	var mesh := _mesh_from(res[0])
	mesh.surface_set_material(0, material)
	var shadow: ArrayMesh = _mesh_from(res[1]) if not (res[1] as Array).is_empty() else null
	_set_meshes(mesh, shadow)
	LoadProfile.mark("ground mesh")
	# The level changed while this mesh was being computed (_start_mesh ignores a second
	# start): build again at the level now in force.
	if _is_main and (_thread_step != _step_for_level() or _mesh_has_shadow != _shadow_for_level()):
		mesh_step = _step_for_level()
		_start_mesh()


## The level changed: a coarser or finer ground, with or without its shadow proxy.
func _on_config() -> void:
	if not _is_main or heightfield == null:
		return
	if _step_for_level() != mesh_step or _shadow_for_level() != _mesh_has_shadow:
		mesh_step = _step_for_level()
		_start_mesh()  # the old mesh stays until the new one is ready


func _exit_tree() -> void:
	if _mesh_thread != null and _mesh_thread.is_started():
		_mesh_thread.wait_to_finish()
		_mesh_thread = null


func _set_meshes(mesh: ArrayMesh, shadow: ArrayMesh) -> void:
	if _mesh_instance:
		_mesh_instance.queue_free()
	if _shadow_instance:
		_shadow_instance.queue_free()
		_shadow_instance = null
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "GroundMesh"
	_mesh_instance.mesh = mesh
	add_child(_mesh_instance)
	# The ground's shadow caster is a half-resolution copy (perf 2026-11-24): the sun draws a
	# caster once per cascade, and the full ground (0.26 M triangles) was ~1 M of each frame's
	# shadow primitives. Hills and terraces still shade; only the shadow maps see the proxy.
	# Levels without sun shadows (Potato, Low) build none.
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadow:
		_shadow_instance = MeshInstance3D.new()
		_shadow_instance.name = "GroundShadow"
		_shadow_instance.mesh = shadow
		_shadow_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		# Sunk a little so its coarser facets never poke above the drawn ground (acne blotches).
		_shadow_instance.position.y = -SHADOW_SINK_M
		add_child(_shadow_instance)


func _build_mesh(shadow_proxy: bool = true) -> void:
	var mesh := _grid_mesh(mesh_step)
	mesh.surface_set_material(0, material)
	_set_meshes(mesh, _grid_mesh(mesh_step * 2) if shadow_proxy else null)


func _grid_mesh(step: int) -> ArrayMesh:
	return _mesh_from(grid_arrays(heightfield, step))


static func _mesh_from(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The ground's surface arrays at every `step`-th sample. Pure (thread-safe: reads `hf` only).
static func grid_arrays(hf: JuliaHeightfield, step: int) -> Array:
	var n := hf.n
	var m := (n - 1) / step + 1  # vertices per side
	var sp := JuliaHeightfield.sample_spacing(n) * step
	var half := JuliaHeightfield.SIZE_M * 0.5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(m * m)
	normals.resize(m * m)
	uvs.resize(m * m)
	var h := hf.heights
	for r in m:
		for col in m:
			var hr := mini(r * step, n - 1)
			var hc := mini(col * step, n - 1)
			var k := r * m + col
			verts[k] = Vector3(-half + col * sp, h[hr * n + hc], -half + r * sp)
			var hl := h[hr * n + maxi(hc - step, 0)]
			var hx := h[hr * n + mini(hc + step, n - 1)]
			var hu := h[maxi(hr - step, 0) * n + hc]
			var hd := h[mini(hr + step, n - 1) * n + hc]
			normals[k] = Vector3(hl - hx, 2.0 * sp, hu - hd).normalized()
			uvs[k] = Vector2(float(col) / (m - 1), float(r) / (m - 1))
	var idx := PackedInt32Array()
	idx.resize((m - 1) * (m - 1) * 6)
	var w := 0
	for r in m - 1:
		for col in m - 1:
			var a := r * m + col
			var b := a + 1
			var cc := a + m
			var d := cc + 1
			idx[w] = a
			idx[w + 1] = b
			idx[w + 2] = cc
			idx[w + 3] = b
			idx[w + 4] = d
			idx[w + 5] = cc
			w += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


func _build_collider() -> void:
	var hf := heightfield
	var shape := HeightMapShape3D.new()
	shape.map_width = hf.n
	shape.map_depth = hf.n
	shape.map_data = hf.heights
	if _body:
		_body.queue_free()
	_body = StaticBody3D.new()
	_body.name = "GroundBody"
	var cs := CollisionShape3D.new()
	cs.shape = shape  # 1 m spacing (SAMPLES = SIZE_M + 1): no scaling needed, centred on the origin
	_body.add_child(cs)
	add_child(_body)
