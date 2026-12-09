class_name CelMarks
extends Node3D
## Where your cels lie (WP 20.11, CelDrop): a small card turning in the air for each cel you put down in this town (a
## child of the Core: the record is Core-relative) or this place (a child of the place: its own frame). This computer
## only: nobody else sees them, and they are never a chain fact. `refresh()` (group "cel_marks") after a put or a take.

const CARD := Vector3(0.34, 0.46, 0.02)
const LIFT := 1.05
const SPIN := 0.9  ## rad/s
const GOLD := Color("#ffd36b")

var qing := ""
var place := "town"
var _cards: Array = []


func setup(p_qing: String, p_place: String) -> void:
	name = "CelMarks"
	qing = p_qing.to_lower()
	place = p_place
	add_to_group("cel_marks")
	refresh()


func refresh() -> void:
	for c in _cards:
		(c as Node).queue_free()
	_cards.clear()
	for e in CelDrop.lying_in(CelDrop.load_left(Session.wallet), qing, place):
		_cards.append(_card(e))


func _card(e: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Cel%d" % int(e["n"])
	add_child(root)
	root.position = Vector3(float(e["x"]), float(e.get("y", 0.0)) + LIFT, float(e["z"]))
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = CARD
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#1b1a22")
	m.metallic = 0.6
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = GOLD
	m.emission_energy_multiplier = 0.35
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var rim := MeshInstance3D.new()  # a hairline frame: her cel's border, lit
	var rb := BoxMesh.new()
	rb.size = CARD + Vector3(0.03, 0.03, -0.012)
	rim.mesh = rb
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = GOLD * 0.8
	rim.material_override = rm
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)
	var l := Label3D.new()
	l.text = String(e["name"])
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.004
	l.outline_size = 10
	l.modulate = GOLD
	l.position = Vector3(0, CARD.y * 0.5 + 0.22, 0)
	l.visibility_range_end = 18.0
	root.add_child(l)
	return root


func _process(delta: float) -> void:
	for c in _cards:
		(c as Node3D).rotate_y(SPIN * delta)
