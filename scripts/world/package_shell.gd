class_name PackageShell
extends Node3D
## Her packages as buildings (WP 12.4, 2026-12-05). Her tsfi2 notebook stacks the Dysnomia VM's Akiko layers on chip
## packages, L1 QFN-64 · L2 LFBGA-256 · L3 VSEn CTC-28 · L4 TSSOP-56 · L5 QSOP-28 · L6 Motrox-16 · L7 Abzu-DIP40 ·
## L8 Śruti-PLL44 · L9 Ge'ez-CBGA361; a building here wears one of them round its own box:
##
##   roof    the moulded body's top: her night ground with the Dysnomia-cyan rim, the pin-1 dot, a DIP's notch, and
##           her plate of THIS territory (qfn_badge.gdshader: its organism's die, its sixteen pads lit by level) as
##           the marking, with the package's name. Seen from the air and from the towers.
##   leads   her pins in the territory's laminate, as a colonnade: gull-wing legs (out from the wall, down to the
##           ground, a foot), J-leads (down the face, tucked under) or flush pads, along two sides or all four, at
##           the package's own count (a DIP-40 has twenty a side). A doorway or a window keeps its gap.
##   feet    each lead's foot lit by a pin level of the territory (its sixteen, in her order, round and round) in its
##           bank colour; a bank with no number is unlit. Territory state only, the same for every viewer.
##
## Which building wears which package is ours (the arcade a DIP-40, Sunny's pub a PLL-44). Decoration only: no
## collision (the building's own box keeps you out); two MultiMeshes and three meshes a building.

const KINDS := {
	"qfn64": {"name": "QFN-64", "layer": 1, "sides": 4, "per": 16, "lead": "flush"},
	"ctc28": {"name": "VSEn CTC-28", "layer": 3, "sides": 4, "per": 7, "lead": "j"},
	"tssop56": {"name": "TSSOP-56", "layer": 4, "sides": 2, "per": 28, "lead": "gull"},
	"qsop28": {"name": "QSOP-28", "layer": 5, "sides": 2, "per": 14, "lead": "gull"},
	"motrox16": {"name": "Motrox-16", "layer": 6, "sides": 4, "per": 4, "lead": "gull"},
	"dip40": {"name": "Abzu-DIP40", "layer": 7, "sides": 2, "per": 20, "lead": "gull", "notch": true},
	"pll44": {"name": "Śruti-PLL44", "layer": 8, "sides": 4, "per": 11, "lead": "j"},
}
const LEAD_W := 0.14
const LEAD_T := 0.12
const ROOF_T := 0.4
const OVERHANG := 0.6

const FEET_SHADER := """shader_type spatial;
render_mode cull_back;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.35;
	EMISSION = COLOR.rgb * COLOR.a * 2.2;
}
"""
static var _feet_shader: Shader

var kind := ""
var package: Dictionary = {}
var leads: MultiMesh
var feet: MultiMesh


## Pure: the lead positions for `kind` round a body of `size` (x wide, z deep; the front face at +Z), each
## {side (0 front +Z, 1 right +X, 2 back −Z, 3 left −X), along (m, centred, along the side's own +X), pin (0-based,
## her counter-clockwise order from pin 1 at the front-left corner)}. `gaps`: [[x0, x1], …] on the front face where no lead stands.
## `long_sides`: where a two-sided package's leads stand ([0, 2] front and back, or [1, 3] the side walls, the front
## then being the package's notched end).
static func layout(p_kind: String, size: Vector3, gaps: Array = [], long_sides: Array = [0, 2]) -> Array:
	var k: Dictionary = KINDS.get(p_kind, {})
	if k.is_empty():
		return []
	var per: int = k["per"]
	var sides: Array = long_sides if int(k["sides"]) == 2 else [0, 1, 2, 3]
	var out := []
	var pin := 0
	# Her order: pin 1 at the front-left corner, then counter-clockwise seen from above (front, right, back, left).
	# `along` is along each side's own +X (_side_xf turns the side), which is that walk's direction on every side.
	for side in sides:
		var length: float = size.x if side in [0, 2] else size.z
		var pitch := length / float(per + 1)
		for i in per:
			var along := -length * 0.5 + pitch * (i + 1)
			var skip := false
			if side == 0:
				for g in gaps:
					if along > float(g[0]) - LEAD_W and along < float(g[1]) + LEAD_W:
						skip = true
			if not skip:
				out.append({"side": side, "along": along, "pin": pin})
			pin += 1
	return out


## Wears `p_kind` round a box `size` whose base centre is `base` (this node's space; the box's front face at
## base.z + size.z / 2 faces +Z). `territory`: the registry record (its package: laminate and pin levels).
## `roof` false: a building with a roof of its own (the swap hall's wing) keeps it; place the marking with add_marking.
func dress(p_kind: String, base: Vector3, size: Vector3, territory: Dictionary, gaps: Array = [], label: bool = true,
		long_sides: Array = [0, 2], roof: bool = true) -> void:
	kind = p_kind
	var k: Dictionary = KINDS.get(kind, {})
	if k.is_empty():
		return
	package = QfnPackage.of(territory) if String(territory.get("entropy", "")) != "" else {}
	var metal_c := PlayerSpecimen.metal_color(String(package.get("material", ""))) if not package.is_empty() else Color(0.6, 0.6, 0.62)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = metal_c.lerp(Color(0.85, 0.86, 0.88), 0.35)  # her laminate over tin plating
	metal.metallic = 1.0
	metal.roughness = 0.2
	metal.rim_enabled = true
	metal.rim = 0.8
	metal.rim_tint = 0.6
	metal.emission_enabled = true
	metal.emission = metal_c * 0.1  # a little of its own: a mirror under a black sky reads black
	if roof:
		_roof(base, size, k, territory, long_sides)
	# The leads and their lit feet.
	var lead_mesh := _lead_mesh(String(k["lead"]), size.y)
	var foot_mesh := _foot_mesh(String(k["lead"]))
	var spots := layout(kind, size, gaps, long_sides)
	leads = _multimesh(lead_mesh, metal, spots.size(), false)
	if _feet_shader == null:
		_feet_shader = Shader.new()
		_feet_shader.code = FEET_SHADER
	var fm := ShaderMaterial.new()
	fm.shader = _feet_shader
	feet = _multimesh(foot_mesh, fm, spots.size(), true)
	for i in spots.size():
		var s: Dictionary = spots[i]
		var xf := _side_xf(int(s.side), float(s.along), base, size)
		leads.set_instance_transform(i, xf)
		feet.set_instance_transform(i, xf)
		feet.set_instance_color(i, foot_color(package, int(s.pin)))
	if label:
		_name_plate(base, size, k)


## Pure: a lead's foot, lit by the territory's pin level (her sixteen, round and round) in its bank colour; alpha =
## glow. No package or no number: the dim pin colour, unlit.
static func foot_color(pkg: Dictionary, pin: int) -> Color:
	if pkg.is_empty():
		return Color(PlayerSpecimen.PIN_DIM, 0.0)
	var b: Dictionary = pkg.banks[(pin / 4) % 4]
	if b.levels == null:
		return Color(PlayerSpecimen.PIN_DIM, 0.0)
	var lv := int(b.levels[pin % 4])
	# QfnBody.lit's colour (not named here: QfnBody uses an autoload, and tools parse this class before they exist)
	var c := (QfnPackage.BODY[0] as Color).lerp(QfnPackage.BANK_NEON[String(b.side)], 0.22 + 0.26 * clampi(lv, 0, 3))
	return Color(c, 0.15 + 0.25 * lv)


## The transform that stands a lead (authored for the front face at the origin, out +Z) on `side` at `along`.
static func _side_xf(side: int, along: float, base: Vector3, size: Vector3) -> Transform3D:
	var half := Vector2(size.x * 0.5, size.z * 0.5)
	match side:
		0:
			return Transform3D(Basis(), base + Vector3(along, 0, half.y))
		1:
			return Transform3D(Basis(Vector3.UP, PI * 0.5), base + Vector3(half.x, 0, -along))
		2:
			return Transform3D(Basis(Vector3.UP, PI), base + Vector3(-along, 0, -half.y))
		_:
			return Transform3D(Basis(Vector3.UP, -PI * 0.5), base + Vector3(-half.x, 0, along))


func _multimesh(mesh: Mesh, mat: Material, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mm


## A lead for the front face (the wall at z = 0, out +Z), from the ground up to `h` (the wall's height).
static func _lead_mesh(lead: String, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match lead:
		"gull":
			# Out from the wall at half height, down to the ground: a gull-wing. A real lead's shape (2026-12-06: they read
			# as a fence): a wide shoulder where it leaves the body, narrowing to a thin pin, a bend at the knee.
			var y0 := h * 0.5
			_box(st, Vector3(0, y0, 0.2), Vector3(LEAD_W * 2.2, LEAD_T, 0.4))         # the shoulder
			_box(st, Vector3(0, y0, 0.62), Vector3(LEAD_W * 1.2, LEAD_T, 0.5))        # the arm
			_box(st, Vector3(0, y0 - 0.12, 0.9), Vector3(LEAD_W, 0.3, LEAD_T))        # the knee
			_box(st, Vector3(0, (y0 - 0.27) * 0.5, 0.9), Vector3(LEAD_W * 0.7, y0 - 0.27, LEAD_T * 0.8))  # the pin
		"j":
			# Down the face from under the roof, tucked under at the foot: a J.
			_box(st, Vector3(0, h * 0.5 + 0.1, 0.32), Vector3(LEAD_W, h - 0.2, LEAD_T))
			_box(st, Vector3(0, h - 0.06, 0.16), Vector3(LEAD_W, LEAD_T, 0.34))
		_:
			pass  # flush: the foot is the whole lead
	st.generate_normals()
	return st.commit()


static func _foot_mesh(lead: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match lead:
		"gull":
			_box(st, Vector3(0, 0.05, 1.12), Vector3(LEAD_W + 0.06, 0.1, 0.5))
		"j":
			_box(st, Vector3(0, 0.08, 0.22), Vector3(LEAD_W + 0.04, 0.16, 0.4))
		_:
			_box(st, Vector3(0, 0.14, 0.06), Vector3(0.5, 0.28, 0.14))
	st.generate_normals()
	return st.commit()


## The body's top: her night ground with the cyan rim, the pin-1 dot, a DIP's notch, and the territory's plate.
func _roof(base: Vector3, size: Vector3, k: Dictionary, territory: Dictionary, long_sides: Array = [0, 2]) -> void:
	var top := base.y + size.y
	var body := StandardMaterial3D.new()
	body.albedo_color = QfnPackage.BODY[0]
	body.roughness = 0.6
	body.emission_enabled = true
	body.emission = (QfnPackage.BODY[0] as Color) * 0.25
	_mesh_box(Vector3(size.x + OVERHANG, ROOF_T, size.z + OVERHANG), Vector3(base.x, top + ROOF_T * 0.5, base.z), body)
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = QfnPackage.RUBY if package.get("pkg", {}).get("foil", false) else QfnPackage.EDGE
	for side in 4:
		var horiz := side % 2 == 0
		var len := (size.x if horiz else size.z) + OVERHANG
		var sz := Vector3(len, 0.08, 0.08) if horiz else Vector3(0.08, 0.08, len)
		var off := Vector3(0, 0, (size.z + OVERHANG) * 0.5 * (1 if side == 0 else -1)) if horiz else Vector3((size.x + OVERHANG) * 0.5 * (1 if side == 1 else -1), 0, 0)
		_mesh_box(sz, Vector3(base.x, top + ROOF_T, base.z) + off, rim)
	# Pin 1: her HASP-yellow dot at the front-left corner; a DIP's notch at its left end.
	var pin1 := StandardMaterial3D.new()
	pin1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pin1.albedo_color = QfnPackage.PIN1
	var dot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32
	cm.bottom_radius = 0.32
	cm.height = 0.04
	dot.mesh = cm
	dot.material_override = pin1
	dot.position = Vector3(base.x - size.x * 0.5 + 0.7, top + ROOF_T + 0.02, base.z + size.z * 0.5 - 0.7)
	add_child(dot)
	if k.get("notch", false):
		var notch := MeshInstance3D.new()
		var nm := CylinderMesh.new()
		nm.top_radius = 0.9
		nm.bottom_radius = 0.9
		nm.height = 0.05
		notch.mesh = nm
		var dark := StandardMaterial3D.new()
		dark.albedo_color = QfnPackage.BODY[1]
		notch.material_override = dark
		# at the end where pin 1 is: the left end, or the front when the leads run down the side walls
		notch.position = Vector3(base.x, top + ROOF_T + 0.01, base.z + size.z * 0.5 + OVERHANG * 0.5) if 1 in long_sides \
			else Vector3(base.x - size.x * 0.5 - OVERHANG * 0.5, top + ROOF_T + 0.01, base.z)
		notch.scale = Vector3(1.0, 1.0, 1.0)
		add_child(notch)
	# The marking: her plate of this territory, flat on the roof.
	add_marking(Vector3(base.x + size.x * 0.12, top + ROOF_T + 0.03, base.z), minf(size.x, size.z) * 0.62, territory)


## Her plate of `territory` lying flat at `at` (facing up), `side_m` square, under `parent` (this node by default): the
## package's marking. Returns the mesh, or null with no package to draw.
func add_marking(at: Vector3, side_m: float, territory: Dictionary, parent: Node3D = null) -> MeshInstance3D:
	var spec := PlayerSpecimen.for_territory(territory)
	if spec.is_empty():
		return null
	var plate := MeshInstance3D.new()
	plate.name = "Marking"
	var q := QuadMesh.new()
	q.size = Vector2(side_m, side_m)
	plate.mesh = q
	var pm := ShaderMaterial.new()
	pm.shader = load("res://assets/shaders/qfn_badge.gdshader")
	var sp := PlayerSpecimen.shader_params(spec)
	sp["motif_atlas"] = SpecimenMotif.atlas()
	for key in sp:
		pm.set_shader_parameter(key, sp[key])
	pm.set_shader_parameter("col_metal", PlayerSpecimen.metal_color(String(spec.material)))
	plate.material_override = pm
	plate.rotation_degrees.x = -90.0
	plate.position = at
	(parent if parent else self).add_child(plate)
	return plate


## The package's name and the territory's organism, along the roof's front edge (read from above and the plaza).
func _name_plate(base: Vector3, size: Vector3, k: Dictionary) -> void:
	var l := Label3D.new()
	var org := ("%s %s" % [package.id, String(package.pkg.name).to_upper()]) if not package.is_empty() else ""
	l.text = "%s · L%d   %s" % [String(k["name"]).to_upper(), int(k["layer"]), org]
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 40
	l.pixel_size = 0.01
	l.modulate = Color(QfnPackage.EDGE, 0.85)
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.position = Vector3(base.x, base.y + size.y + ROOF_T + 0.25, base.z + size.z * 0.5 + 0.2)
	add_child(l)


func _mesh_box(size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	add_child(mi)


static func _box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cc := c + n * (absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z)
		var hu := absf(u.x) * h.x + absf(u.y) * h.y + absf(u.z) * h.z
		var hv := absf(v.x) * h.x + absf(v.y) * h.y + absf(v.z) * h.z
		var p := [cc - u * hu - v * hv, cc + u * hu - v * hv, cc + u * hu + v * hv, cc - u * hu + v * hv]
		for i in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(p[i])
