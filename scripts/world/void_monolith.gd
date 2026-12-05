class_name VoidMonolith
extends Node3D
## The Void's monolith (WP 5.4): a black slab standing in every territory.
## The Void is one board for everyone: Fomalhaute's LogEvent lines (from block
## 21,000,000), written through LAU.Chat. Its face shows the latest line.
##
## Her bare die (WP 12.4, 2026-12-05): the Void is where identity begins, so the slab is ORIGO, the die before any
## package: both faces drawn by bare_die.gdshader (silicon blocks, the seal ring, bond pads, a bare wafer's thin-film
## sheen inside her holo bounds), and sixteen gold bond wires (her QFN-16's count) arcing from its side pads down to
## a lead frame of sixteen fingers on the ground, in the territory's laminate. Territory state only.

const BARE_DIE := "res://assets/shaders/bare_die.gdshader"
const W := 2.4
const H := 6.0
const WIRES_PER_SIDE := 8

var face: Label3D


## `record`: the territory's registry record (its laminate for the pads, wires and lead frame); {} = gold.
func build(record: Dictionary = {}) -> void:
	var lam := Color(0.79, 0.59, 0.17)
	if String(record.get("entropy", "")) != "":
		lam = PlayerSpecimen.metal_color(String(QfnPackage.of(record).material))
	var slab := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(2.4, 6.0, 0.5)
	slab.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.005, 0.006, 0.01)
	m.metallic = 0.9
	m.roughness = 0.08
	m.rim_enabled = true
	m.rim = 0.6
	slab.material_override = m
	slab.position.y = 3.0
	Solid.box(self, Vector3(2.4, 6.0, 0.5), Vector3(0.0, 3.0, 0.0))
	add_child(slab)
	_die_faces(lam, record)
	_bond_wires(lam)
	var edge := MeshInstance3D.new()
	var e := BoxMesh.new()
	e.size = Vector3(2.5, 0.04, 0.55)
	edge.mesh = e
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = DeepFieldTheme.ICE
	em.emission_enabled = true
	em.emission = DeepFieldTheme.ICE
	em.emission_energy_multiplier = 2.0
	edge.material_override = em
	edge.position.y = 6.02
	add_child(edge)
	var title := Label3D.new()
	title.font = DeepFieldTheme.mono_font()
	title.font_size = 48
	title.pixel_size = 0.01
	title.text = "THE VOID"
	title.modulate = DeepFieldTheme.ICE
	title.position = Vector3(0.0, 5.3, 0.27)
	add_child(title)
	face = Label3D.new()
	face.font = DeepFieldTheme.mono_font()
	face.font_size = 26
	face.pixel_size = 0.01
	face.width = 210.0
	face.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	face.modulate = DeepFieldTheme.MUTED
	face.text = "Fomalhaute's log\n—"
	face.position = Vector3(0.0, 3.6, 0.27)
	add_child(face)


## Both broad faces are the bare die.
func _die_faces(lam: Color, record: Dictionary) -> void:
	var dm := ShaderMaterial.new()
	dm.shader = load(BARE_DIE)
	dm.set_shader_parameter("col_metal", lam)
	dm.set_shader_parameter("seed", float(String(record.get("address", "0x0")).right(4).hex_to_int() % 97))
	for back in [false, true]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(W, H)
		q.mesh = qm
		q.material_override = dm
		q.position = Vector3(0, H * 0.5, -0.252 if back else 0.252)
		if back:
			q.rotation_degrees.y = 180.0
		add_child(q)


## Pure: the sixteen bond wires, each [from (a side pad on the die's edge), to (its finger on the ground)], in this
## node's space: eight a side, from the pads along the die's lower edge (0.35–1.9 m up), short loops landing 0.7–1.5 m
## out on the lead frame round its foot.
static func wires() -> Array:
	var out := []
	for side in [-1.0, 1.0]:
		for i in WIRES_PER_SIDE:
			var y := lerpf(0.35, 1.9, (i + 0.5) / float(WIRES_PER_SIDE))
			var a := Vector3(side * (W * 0.5 + 0.02), y, 0.0)
			var fan := lerpf(-0.9, 0.9, (i + 0.5) / float(WIRES_PER_SIDE))
			var b := Vector3(side * (W * 0.5 + 0.7 + 0.8 * (i + 0.5) / float(WIRES_PER_SIDE)), 0.05, fan)
			out.append([a, b])
	return out


func _bond_wires(lam: Color) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = lam
	gold.metallic = 0.7
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = lam * 0.45  # thin gold under a black sky: give it its own light
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fingers := SurfaceTool.new()
	fingers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in wires():
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		# A bond wire's loop: up and out from the pad, then down to the finger (a quadratic curve).
		var ctrl := Vector3(lerpf(a.x, b.x, 0.3), a.y + 0.28, lerpf(a.z, b.z, 0.5))
		var prev := a
		for k in range(1, 15):
			var t := k / 14.0
			var p := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
			_tube(st, prev, p, 0.018)
			prev = p
		# Its lead finger on the ground, pointing outward.
		var out := Vector3(b.x, 0.0, b.z).normalized() if Vector2(b.x, b.z).length() > 0.01 else Vector3.RIGHT
		_tube(fingers, b - out * 0.25 + Vector3(0, 0.02, 0), b + out * 0.55 + Vector3(0, 0.02, 0), 0.07)
	var wm := MeshInstance3D.new()
	wm.name = "BondWires"
	st.generate_normals()
	wm.mesh = st.commit()
	wm.material_override = gold
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	var fm := MeshInstance3D.new()
	fm.name = "LeadFrame"
	fingers.generate_normals()
	fm.mesh = fingers.commit()
	fm.material_override = gold
	add_child(fm)


## A square tube from a to b (four sides).
static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized() * r
	var z := y.cross(x).normalized() * r
	var ring := [x + z, x - z, -x - z, -x + z]
	for i in 4:
		var p0: Vector3 = a + ring[i]
		var p1: Vector3 = a + ring[(i + 1) % 4]
		var q0: Vector3 = b + ring[i]
		var q1: Vector3 = b + ring[(i + 1) % 4]
		for v in [p0, q1, q0, p0, p1, q1]:
			st.add_vertex(v)


func show_line(l: Dictionary) -> void:
	if face:
		face.text = "%s:\n%s\nblock %d" % [l["name"] if l["name"] != "" else "?", String(l["text"]).left(90), l["block"]]
