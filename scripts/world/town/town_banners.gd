class_name TownBanners
extends Node3D
## The town's banners (WP 13.8): a cloth banner hung from each of the plaza's eight lamps (PlazaProps), facing the Heart,
## bearing the town's sign (TownDress: its token's picture, or a letter of its own script) and its name as written, in
## the territory's tint. The same for every viewer; nothing is hung for an unread name. `blade` is the same dressing as a
## projecting shop sign (the arcade and the post office). Ours: the banners, the blades; theirs (chain): what is on them.

const W := 1.3
const H := 2.8
const HANG_Y := 4.3          ## the banner's top, under the lamp's arm (4.7)
const OUT := 0.8             ## off the pole, to the side

var dress := {}


func build(d: Dictionary, tint: Color) -> void:
	name = "TownBanners"
	dress = d
	if d.is_empty():
		return
	var cloth: Array = []
	var bars: Array = []
	var i := 0
	for a_deg in PlazaProps.LAMP_ANGLES:
		var a := deg_to_rad(a_deg)
		var at := Vector3(cos(a), 0.0, sin(a)) * PlazaProps.LAMP_R
		var root := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), at)  # as PlazaProps: local −Z toward the Heart
		var side := 1.0 if i % 2 == 0 else -1.0
		var c := root * Vector3(side * OUT, HANG_Y - H * 0.5, 0.0)
		cloth.append(Transform3D(root.basis * Basis.from_scale(Vector3(W, H, 0.03)), c))
		bars.append(Transform3D(root.basis * Basis.from_scale(Vector3(OUT + W * 0.5, 0.05, 0.05)), root * Vector3(side * (OUT + W * 0.5) * 0.5, HANG_Y + 0.03, 0.0)))
		bars.append(Transform3D(root.basis * Basis.from_scale(Vector3(W + 0.1, 0.04, 0.04)), root * Vector3(side * OUT, HANG_Y - H, 0.0)))
		var face := root.basis * Basis(Vector3.UP, PI)  # Label3D reads along +Z: turn it to face the Heart (−Z)
		_face(c, face, root.basis.z * -0.02, true, tint)
		_face(c, root.basis, root.basis.z * 0.02, false, tint)  # the back, seen from the ring road: the sign alone
		i += 1
	_multi(cloth, cloth_material(tint), true)
	_multi(bars, FairKit.paint(Color(0.2, 0.205, 0.22), 0.3, 0.85), false)


func _face(c: Vector3, b: Basis, off: Vector3, front: bool, tint: Color) -> void:
	var g := sign_label(dress, tint, 0.75 if front else 0.8)
	g.transform = Transform3D(b, c + off + Vector3(0, 0.5 if front else 0.2, 0))
	add_child(g)
	if front:
		var t := title_label(dress, W * 0.9)
		t.font_size = 56
		t.transform = Transform3D(b, c + off + Vector3(0, -0.75, 0))
		add_child(t)


func _multi(xs: Array, mat: Material, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = FairKit.box_mesh(Vector3.ONE)
	mm.instance_count = xs.size()
	for k in xs.size():
		mm.set_instance_transform(k, xs[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func cloth_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint.darkened(0.62)
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission = tint
	m.emission_energy_multiplier = 0.08
	return m


## The town's sign as a Label3D about `h` metres tall: a picture in its own colours, a letter in the tint.
static func sign_label(d: Dictionary, tint: Color, h: float) -> Label3D:
	var l := Label3D.new()
	l.text = String(d.get("glyph", ""))
	l.font = DeepFieldTheme.display_font() if not d.get("picture", false) else DeepFieldTheme.body_font()
	l.font_size = 160
	l.pixel_size = h / 160.0 * 1.25
	l.double_sided = false
	l.modulate = Color.WHITE if d.get("picture", false) else tint.lerp(Color.WHITE, 0.45)
	l.outline_size = 0 if d.get("picture", false) else 10
	l.outline_modulate = Color(0, 0, 0, 0.7)
	return l


## The name as written (its own script, its own case), wrapped to `width` metres.
static func title_label(d: Dictionary, width: float) -> Label3D:
	var l := Label3D.new()
	l.text = String(d.get("title", ""))
	l.font = DeepFieldTheme.body_font()
	l.font_size = 44
	l.pixel_size = 0.0042
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = width / l.pixel_size
	l.double_sided = false
	l.modulate = Color(1, 1, 1, 0.92)
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.85)
	return l


## A projecting shop sign ("blade") on `parent` at `at` (its local frame, +Z out of the facade): a board standing out
## from the wall, the town's sign and name on both faces (read from either way along the street). Nothing for an unread
## name.
static func blade(parent: Node3D, at: Vector3, d: Dictionary, tint: Color) -> Node3D:
	if d.is_empty():
		return null
	var n := Node3D.new()
	n.name = "TownBlade"
	n.position = at
	n.rotation.y = 0.7 * signf(at.x)  # angled 40° to the front: read from the plaza as well as along the street
	parent.add_child(n)
	var steel := FairKit.paint(Color(0.2, 0.205, 0.22), 0.3, 0.85)
	FairKit.box(n, Vector3(0.05, 0.05, 1.45), Vector3(0.0, 0.78, 0.72), steel)  # the bracket out of the wall
	var board := FairKit.box(n, Vector3(0.07, 1.5, 1.05), Vector3(0.0, 0.0, 0.85), cloth_material(tint))
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FairKit.box(n, Vector3(0.09, 0.025, 1.07), Vector3(0.0, -0.76, 0.85), StorefrontKit.glow(tint, 1.6))
	for s in [1.0, -1.0]:
		var b := Basis(Vector3.UP, s * PI * 0.5)  # Label3D reads along +Z: turn to face ±X
		var g := sign_label(d, tint, 0.42)
		g.transform = Transform3D(b, Vector3(s * 0.045, 0.28, 0.85))
		n.add_child(g)
		var t := title_label(d, 0.95)
		t.font_size = 40
		t.transform = Transform3D(b, Vector3(s * 0.045, -0.4, 0.85))
		n.add_child(t)
	return n
