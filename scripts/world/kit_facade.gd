class_name KitFacade
extends RefCounted
## Shopfronts from modelled pieces (2026-12-06, "top tier, not prototype"): the CC0 Sci-Fi MegaKit (Quaternius,
## assets/buildings/scifi, the same kit as the QING hall) instead of code boxes. Bevelled panels with trim-sheet
## textures, window walls with real glass, wall columns. The kit's walls are interior modules: a 4 m cell with the panel
## on its −x edge and its detailed face toward the cell's centre (+x); a front turns each to face out (+Z) with its plain
## back hidden in the building, and fits three cells to the front's width.
##
## A storefront: window · door · window on the ground floor (3 m), a lit room behind each window's glass
## (shop_window.gdshader), wall columns either side of the door, a steel cornice over it all. The building's own block
## steps back behind the ground floor (its caller makes it so), so the glass shows the rooms, not the block.

const KIT_CELL := 4.0
const GROUND_H := 3.0
## Each piece's outer face: its largest local x (the detailed side), from the glTF bounds.
const FACE_X := {"WallAstra_Straight_Window": -2.0, "WallAstra_Straight": -1.56, "WallWindow_Straight": -1.88, "WallBand_Straight": -1.99}
const SET_BACK := 0.6  ## how far behind the front the building's block starts on the ground floor


## A storefront across `width` at z = 0 (facing +Z), the door in the middle `door_w` wide. `kind`: the room behind the
## glass (0 arcade, 1 pub, 2 post office, 3 exchange); `tint` its light. Returns the door cell's centre x (0).
static func storefront(parent: Node3D, width: float, kind: int, tint: Color, door_w: float = 2.0, seed: float = 0.0) -> void:
	var cell := width / 3.0
	var s := cell / KIT_CELL
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.22, 0.225, 0.24)
	steel.metallic = 0.85
	steel.roughness = 0.32
	for i in 3:
		var cx := -width * 0.5 + cell * (i + 0.5)
		if i == 1:
			_door_cell(parent, cx, cell, door_w, steel)
			continue
		piece(parent, "WallAstra_Straight_Window", Vector3(cx, 0.0, 0.03), s)
		# The room behind the glass, inside the set-back.
		var q := QuadMesh.new()
		q.size = Vector2(cell - 0.2, GROUND_H - 0.25)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = StorefrontKit.WINDOW_SHADER
		m.set_shader_parameter("pane", q.size)
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("seed", seed + float(i))
		m.set_shader_parameter("depth", 3.6)
		mi.material_override = m
		mi.position = Vector3(cx, GROUND_H * 0.5, -SET_BACK + 0.02)
		parent.add_child(mi)
		# Its ceiling's light falls out through the glass onto the paving.
		StorefrontKit.light_pool(parent, Vector3(cx, 0.04, 1.2), Vector2(cell * 0.9, 2.6), tint.lerp(Color(1.0, 0.85, 0.6), 0.5), 0.22)
	# The cornice over the ground floor: steel, its underside lit.
	StorefrontKit.box(parent, Vector3(width + 0.3, 0.24, 0.7), Vector3(0.0, GROUND_H + 0.12, 0.0), steel)
	StorefrontKit.box(parent, Vector3(width + 0.3, 0.03, 0.04), Vector3(0.0, GROUND_H - 0.01, 0.34), StorefrontKit.glow(tint.lerp(Color.WHITE, 0.6), 1.6))


## The door's cell: a wall column either side, a lintel, the door's recess.
static func _door_cell(parent: Node3D, cx: float, cell: float, door_w: float, steel: Material) -> void:
	for sx in [-1.0, 1.0]:
		var col := KitPieces.load_piece("Column_Astra")
		col.position = Vector3(cx + sx * (door_w * 0.5 + 0.28), 0.0, 0.05)
		col.scale = Vector3(1.0, GROUND_H / 3.02, 0.6)
		parent.add_child(col)
		# The panel between the column and the window cell.
		var side_w := (cell - door_w) * 0.5 - 0.1
		if side_w > 0.1:
			piece(parent, "WallAstra_Straight", Vector3(cx + sx * (door_w * 0.5 + side_w * 0.5 + 0.1), 0.0, 0.03), side_w / KIT_CELL)
	StorefrontKit.box(parent, Vector3(door_w + 0.4, 0.3, SET_BACK + 0.1), Vector3(cx, GROUND_H - 0.15, -SET_BACK * 0.5 + 0.05), steel)
	StorefrontKit.box(parent, Vector3(door_w + 0.2, 0.03, 0.04), Vector3(cx, GROUND_H - 0.31, 0.05), StorefrontKit.glow(Color(1.0, 0.85, 0.6), 2.2))
	# Through the open door: the room.
	var q := QuadMesh.new()
	q.size = Vector2(door_w + 0.3, GROUND_H - 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = StorefrontKit.WINDOW_SHADER
	m.set_shader_parameter("pane", q.size)
	m.set_shader_parameter("kind", 0)
	m.set_shader_parameter("depth", 5.0)
	mi.material_override = m
	mi.position = Vector3(cx, (GROUND_H - 0.3) * 0.5, -SET_BACK + 0.02)
	mi.set_meta("door_room", true)
	parent.add_child(mi)


## One kit wall piece standing on the front at `at` (its outer face at at.z, facing +Z), its 4 m span scaled by `s`.
static func piece(parent: Node3D, name: String, at: Vector3, s: float = 1.0) -> Node3D:
	var n := KitPieces.load_piece(name)
	n.rotation.y = -PI * 0.5  # the piece's +x (its detailed face) → +Z
	n.scale = Vector3(1.0, 1.0, s)
	n.position = Vector3(at.x, at.y, at.z - float(FACE_X.get(name, -2.0)))
	parent.add_child(n)
	clear_glass(n)
	return n


static var _glass: StandardMaterial3D


## The kit's glass is nearly opaque (it was made for interiors lit from inside): clear it, so the rooms behind show.
static func clear_glass(root: Node) -> void:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.75, 0.85, 1.0, 0.1)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.roughness = 0.03
		_glass.metallic = 0.2
		_glass.specular = 0.8
		_glass.rim_enabled = true
		_glass.rim = 0.4
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			if mat and String(mat.resource_name).contains("Glass"):
				(mi as MeshInstance3D).set_surface_override_material(i, _glass)
