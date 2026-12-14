class_name CrestTextures
extends RefCounted
## A side's coat of arms as a texture for 3-D (WP 34.2: the town standards' cloth). Drawn once into its own SubViewport
## (UPDATE_ONCE) and shared, keyed by the side; the viewports live under one node on the tree's root (as PlateTextures).
## Headless the texture stays blank; nothing depends on it.

const PX := Vector2i(200, 240)

static var _cache := {}  ## side key → SubViewport
static var _holder: Node = null


static func texture(side: String) -> Texture2D:
	if _cache.has(side) and is_instance_valid(_cache[side]):
		return (_cache[side] as SubViewport).get_texture()
	var vp := SubViewport.new()
	vp.name = "Crest%d" % (side.hash() & 0x7fffffff)
	vp.size = PX
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var v := CrestView.new()
	v.size = Vector2(PX)
	v.edge_px = 5.0
	v.show_side(side)
	vp.add_child(v)
	var tree := Engine.get_main_loop() as SceneTree
	if _holder == null or not is_instance_valid(_holder):
		_holder = Node.new()
		_holder.name = "CrestTextures"
		if tree != null:
			tree.root.add_child.call_deferred(_holder)
	_holder.add_child(vp)
	_cache[side] = vp
	return vp.get_texture()
