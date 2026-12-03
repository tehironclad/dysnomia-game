class_name PlateTextures
extends RefCounted
## Phase 11 (plates): her specimen plate (or the die banner) as a texture for 3-D (the Core's Rod and Cone, the
## room's floor inlay). A SpecimenPlate is drawn once into its own SubViewport (UPDATE_ONCE: no cost after the first
## frame) and its texture is shared: the cache is keyed by what the plate shows (package, options, size), so the
## same plate is never drawn twice, and the oldest is let go past MAX. The viewports live under one node on the
## tree's root, so a texture survives a scene change. Headless (no renderer) the texture stays blank; nothing
## else depends on it.

const MAX := 24

static var _cache := {}  ## key → SubViewport
static var _order: Array = []  ## keys, oldest first
static var _holder: Node = null


## The key: what the plate shows, never who looks at it.
static func key_of(k, opts: Dictionary, px: int, mode: String) -> String:
	var n := PlateDraw.normalize(k)
	var shown := []
	if not n.is_empty():
		var d: Dictionary = n.d
		var lv := []
		for b in d.banks:
			lv.append(b.get("levels"))
		var fs := []
		for q in n.quarters:
			fs.append([q.side, q.kingdom, q.form.id if q.form is Dictionary else null])
		shown = [d.get("id"), d.get("material"), d.get("gwat"), d.get("measured", true), lv, fs]
	return "%s|%d|%s|%s" % [mode, px, var_to_str(opts), var_to_str(shown)]


## A texture of the plate for `k` at `px` square ("plate") or the die banner ("banner").
static func texture(k, opts: Dictionary = {}, px: int = 1024, mode: String = "plate") -> Texture2D:
	var key := key_of(k, opts, px, mode)
	if _cache.has(key) and is_instance_valid(_cache[key]):
		_order.erase(key)
		_order.append(key)
		return (_cache[key] as SubViewport).get_texture()
	var vp := SubViewport.new()
	vp.name = "Plate%d" % (key.hash() & 0x7fffffff)
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var plate := SpecimenPlate.new()
	plate.mode = mode
	plate.custom_minimum_size = Vector2.ZERO
	plate.size = Vector2(px, px)
	plate.apply(k, opts)
	vp.add_child(plate)
	_hold(vp)
	_cache[key] = vp
	_order.append(key)
	while _order.size() > MAX:
		var old: String = _order.pop_front()
		if _cache.has(old) and is_instance_valid(_cache[old]):
			(_cache[old] as Node).queue_free()
		_cache.erase(old)
	return vp.get_texture()


static func _hold(vp: SubViewport) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if _holder == null or not is_instance_valid(_holder):
		_holder = Node.new()
		_holder.name = "PlateTextures"
		if tree != null:
			tree.root.add_child.call_deferred(_holder)
	_holder.add_child(vp)


## A material for a quad that shows a plate: unshaded, lit by its own colours (`glow` × emission).
static func material(tex: Texture2D, glow: float = 1.0, alpha: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.3
	m.emission_enabled = glow > 0.0
	m.emission_texture = tex
	m.emission_energy_multiplier = glow
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
