class_name QuarterSteles
extends Node3D
## Her segments, marked on the land (2026-12-06, "better designs, more from the files"): in each quarter shaped by one of
## her segment packages or machines, a dark stele stands where the land becomes the quarter's (past
## SpecimenBook.QUARTER_FROM_M, a little off the road out), lit in the kingdom's colour: her kingdom sigil, the segment's
## name, her ID and her words for it, a ring of light at its foot and a faint beam to find it from afar. Once the segment
## is in your book the stele says so. What stands where is the territory's own (Qingdom.of), the same for everyone; only
## the ✓ is yours.

const AT_M := 165.0
const OFF_ROAD_M := 14.0
const H := 4.6
const PLAQUE_Y := 1.9  ## the plaque's centre above the plinth

var _steles := {}  ## side → {root, label, glyph, id}


## `finds` = SpecimenBook.finds_of(territory); `height_fn(x, z)` Core-relative; `road_dist(x, z)` Core-relative → metres.
func build(finds: Dictionary, core: Node3D, height_fn: Callable, road_dist: Callable) -> void:
	name = "QuarterSteles"
	var dirs := {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}
	for side in finds.get("quarters", {}):
		var id := String(finds.quarters[side])
		if id == "":
			continue
		var d: Vector2 = dirs[side]
		var perp := Vector2(-d.y, d.x)
		var a := d * AT_M + perp * OFF_ROAD_M
		var b := d * AT_M - perp * OFF_ROAD_M
		var at := a if float(road_dist.call(a.x, a.y)) >= float(road_dist.call(b.x, b.y)) else b
		_steles[side] = _stele(side, id, at, core, height_fn, -d)


func _stele(side: String, id: String, at: Vector2, core: Node3D, height_fn: Callable, face: Vector2) -> Dictionary:
	var e := SpecimenBook.entry(id)
	var kd: Dictionary = Qingdom.KINGDOMS[Qingdom.BANK_KINGDOM[side]]
	var c: Color = kd.night
	var root := Node3D.new()
	root.name = "Stele_" + side
	add_child(root)
	root.global_position = core.global_position + Vector3(at.x, float(height_fn.call(at.x, at.y)) - 0.15, at.y)
	root.rotation.y = atan2(face.x, face.y)  # its face toward the Core: you meet it walking out
	var stone := CoreDressing.pbr("metal_plate_02", Color(0.08, 0.08, 0.1), 0.5, 0.4, 0.55)
	StorefrontKit.box(root, Vector3(3.2, 0.35, 2.2), Vector3(0, 0.175, 0), stone)
	StorefrontKit.box(root, Vector3(2.4, 0.3, 1.5), Vector3(0, 0.5, 0), stone)
	StorefrontKit.box(root, Vector3(2.1, H, 0.45), Vector3(0, 0.65 + H * 0.5, 0), stone)
	# The lit inset on its face (the plaque) and a hairline over and under it, in the kingdom's colour.
	StorefrontKit.box(root, Vector3(1.8, 2.3, 0.04), Vector3(0, 0.65 + PLAQUE_Y, 0.235), CoreDressing.glow_dim(c, 0.16))
	for y in [0.65 + PLAQUE_Y - 1.17, 0.65 + PLAQUE_Y + 1.17]:
		StorefrontKit.box(root, Vector3(1.84, 0.025, 0.05), Vector3(0, y, 0.24), StorefrontKit.glow(c, 1.6))
	var glyph := Label3D.new()
	glyph.text = String(kd.sigil)
	glyph.font_size = 160
	glyph.pixel_size = 0.006
	glyph.modulate = c
	glyph.outline_size = 0
	glyph.double_sided = false
	glyph.position = Vector3(0, 0.65 + H - 0.62, 0.26)  # her kingdom's sigil over the plaque
	root.add_child(glyph)
	var lab := Label3D.new()
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 30
	lab.pixel_size = 0.0045
	lab.modulate = Color(0.92, 0.92, 0.98)
	lab.outline_size = 6
	lab.outline_modulate = Color(0, 0, 0, 0.8)
	lab.double_sided = false
	lab.width = 360
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.position = Vector3(0, 0.65 + PLAQUE_Y, 0.26)
	root.add_child(lab)
	# The ring at its foot and a faint beam to find it from afar.
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 5.6
	t.outer_radius = 5.85
	t.rings = 48
	t.ring_segments = 4
	ring.mesh = t
	ring.scale = Vector3(1, 0.2, 1)
	ring.position.y = 0.2
	ring.material_override = CoreDressing.glow_dim(c, 0.55)
	root.add_child(ring)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 60.0
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	beam.material_override = StorefrontKit.cone_material(c, 0.1)
	beam.position.y = 0.65 + H + 30.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = c
	light.light_energy = 1.2
	light.omni_range = 9.0
	light.position = Vector3(0, 3.0, 2.2)
	root.add_child(light)
	var s := {"root": root, "label": lab, "glyph": glyph, "id": id, "entry": e, "kingdom": kd, "side": side}
	_text(s, false)
	return s


func _text(s: Dictionary, have: bool) -> void:
	var e: Dictionary = s.entry
	var kd: Dictionary = s.kingdom
	(s.label as Label3D).text = "%s QUARTER · %s\n\n%s\n%s\n\n%s\n\n%s" % [String(s.side).to_upper(), kd.name.to_upper(),
		String(e.get("name", "")).to_upper(), String(e.get("note", "")), String(e.get("what", "")),
		"✓ IN YOUR BOOK" if have else "◆ walk past: it goes in your book (F6)"]


## Your book changed (a find): each stele says whether its segment is in it.
func refresh(found: Dictionary) -> void:
	for side in _steles:
		var s: Dictionary = _steles[side]
		_text(s, found.has(String(s.id)))
