class_name SpeakerEchoes
extends Node3D
## Echoes: translucent holograms of the last few people who spoke on a board
## (room lines or Void lines read from the chain). Each wears the head its
## username asks for (AvatarHeads, name only: the log has no LAU name or
## symbol) and carries its last line and block above it. They are history made
## visible, not live players: the label says when they spoke.

const MAX := 6
## The echo's label: its speaker, block and the start of the line (the board above carries the whole line). Short,
## and low in front of the figure's shins, so it never lies over the board's bottom lines (2026-12-04).
const LABEL_CHARS := 40
const LABEL_AT := Vector3(0, 0.55, 0.4)

var spots: Array = []  # [Transform3D] where echoes stand, filled in order
var _figures := {}  # speaker key → {node, label}
var _holo: StandardMaterial3D


func _ready() -> void:
	_holo = StandardMaterial3D.new()
	_holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_holo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_holo.cull_mode = BaseMaterial3D.CULL_DISABLED
	_holo.albedo_color = Color(0.35, 0.8, 1.0, 0.28)
	_holo.emission_enabled = true
	_holo.emission = Color(0.3, 0.75, 1.0)
	_holo.emission_energy_multiplier = 0.6


static func speaker_key(l: Dictionary) -> String:
	return "%s|%s" % [String(l.get("name", "")), String(l.get("aura", ""))]


## Rebuilds from the board (chain order): the latest MAX distinct speakers.
func update_from(lines: Array) -> void:
	if spots.is_empty():
		return  # a place with no echo spots (the Post Office: its queue is the speakers)
	var latest := {}  # key → line (their newest)
	var order: Array = []
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		var k := speaker_key(l)
		if not latest.has(k):
			latest[k] = l
			order.append(k)
			if order.size() >= mini(MAX, spots.size()):
				break
	for k in _figures.keys():
		if not latest.has(k):
			(_figures[k]["node"] as Node).queue_free()
			_figures.erase(k)
	for i in order.size():
		var k: String = order[i]
		var l: Dictionary = latest[k]
		if not _figures.has(k):
			_figures[k] = _make(l)
		var f: Dictionary = _figures[k]
		(f["node"] as Node3D).transform = spots[i]
		(f["node"] as Node3D).set_meta("home", spots[i].basis)  # where it faces when nobody is speaking (turn_to)
		var nm: String = l["name"] if l["name"] != "" else "?"
		var badge := " ✓" if l.get("badge", "") == "og" else (" ⚠" if l.get("badge", "") == "imposter" else "")
		(f["label"] as Label3D).text = "%s%s · block %d\n%s" % [nm, badge, l["block"], ChatLines.clean_text(String(l["text"]), LABEL_CHARS)]


## WP 15.4: the other echoes turn to look at this line's speaker for `secs`, then back to the board. Nothing when the
## speaker has no echo here.
func turn_to(l: Dictionary, secs: float) -> void:
	var who := figure_for(l)
	if who == null:
		return
	for k in _figures:
		var n: Node3D = _figures[k]["node"]
		if n == who:
			continue
		var home: Basis = n.get_meta("home", n.basis)
		var old = n.get_meta("turn", null)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()  # a second line mid-turn: start again from here, home stays the spot's
		var from := n.basis
		var d := who.position - n.position
		d.y = 0.0
		if d.length() < 0.01:
			continue
		var look := Basis.looking_at(d, Vector3.UP, true)  # +Z toward the speaker, as the spots face the room
		var tw := n.create_tween()
		n.set_meta("turn", tw)
		tw.tween_method(func(t): n.basis = from.slerp(look, t), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(maxf(0.0, secs - 0.9))
		tw.tween_method(func(t): n.basis = look.slerp(home, t), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)


## The echo standing for this line's speaker (after update_from), or null.
func figure_for(l: Dictionary) -> Node3D:
	var f: Dictionary = _figures.get(speaker_key(l), {})
	return f.get("node") if not f.is_empty() else null


func _make(l: Dictionary) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var av := HumanAvatar.new()
	av.civilian = true  # a hologram needs no armour: 16 meshes, not 55
	av.name = "Avatar"
	root.add_child(av)
	var nm := String(l.get("name", ""))
	av.set_head(AvatarHeads.kind_for(nm, "", ""), AvatarHeads.accessories_for(nm, "", ""))
	for mi in av.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.material_override = _holo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	av.extras.visible = false
	Stumble.attach(av)  # even an echo can be bumped over
	var lab := Label3D.new()
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 26
	lab.pixel_size = 0.0042
	lab.width = 380.0
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.modulate = Color(0.75, 0.92, 1.0)
	lab.outline_size = 6
	lab.outline_modulate = Color(0, 0, 0, 0.8)
	lab.position = LABEL_AT  # the figure's +Z faces the room, so this stands just in front of it
	root.add_child(lab)
	return {"node": root, "label": lab}
