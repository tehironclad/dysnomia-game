class_name LedgerFront
extends Node3D
## The Ledger Quarter's building at the Core (2026-12-06): her Post Office. Hers: the GASP IV repro proof's panel 19,
## "A POST OFFICE QUEUEING SITUATION": a lavender booth "POST OFFICE / CTC", a gold counter rail, JOE at the window, the
## customers' yellow-tabbed letters, "THE END OF SPOOL IS BACK THERE (NNQ=7, N=32)"; her Akiko layer L3 is the
## "VSEn CTC-28" package, which the block wears (PackageShell). Ours: the building, where it stands (east of the Core),
## the crossed tally sticks over the door. Territory state only (the package of the land).

## Relative to the Core: due east, facing the Cone pylon. Not (26, −18), the arcade's mirror: the players' skyline towers
## stand on an arc behind the Room (BarColumns, 200°–340° at 36–43 m) that a building there would cut into.
const AT := Vector2(32.0, 0.0)
const DOOR_REACH := 3.2
const LAVENDER := Color("#c9b8ea")
const BOOTH := Color("#7f8fe8")
const GOLD := Color("#e7c36b")

var door_local := Vector3(0.0, 0.0, 4.2)
var door: PassDoor


## `record`: the territory's registry record (its package dresses the block); {} = an unread plate.
func build(record: Dictionary = {}) -> void:
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.16, 0.13, 0.24)
	wall.roughness = 0.55
	wall.metallic = 0.3
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.24, 0.2, 0.34)
	trim.metallic = 0.6
	trim.roughness = 0.4
	_box(Vector3(10.0, 5.6, 7.0), Vector3(0.0, 2.8, -3.5), wall)
	var shell := PackageShell.new()
	shell.name = "Package"
	add_child(shell)
	shell.dress("ctc28", Vector3(0.0, 0.0, -3.5), Vector3(10.0, 5.6, 7.0), record, [[-1.3, 1.3]], true, [1, 3])
	# Her lavender booth windows either side of the door, the gold counter rail under them.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(LAVENDER, 0.85)
	glass.emission_enabled = true
	glass.emission = LAVENDER
	glass.emission_energy_multiplier = 0.75
	for sx in [-1.0, 1.0]:
		_box(Vector3(2.8, 2.6, 0.1), Vector3(sx * 3.2, 2.1, 0.02), glass)
		_box(Vector3(3.0, 0.1, 0.3), Vector3(sx * 3.2, 0.85, 0.12), _glow(GOLD, 2.2))
		for k in 3:
			_box(Vector3(0.06, 2.6, 0.12), Vector3(sx * 3.2 + (k - 1) * 0.93, 2.1, 0.06), _flat(Color(BOOTH, 1.0).darkened(0.35)))
	_box(Vector3(2.0, 3.0, 0.1), Vector3(0.0, 1.5, 0.03), _flat(Color(0.02, 0.02, 0.04)))
	_box(Vector3(2.3, 0.12, 0.2), Vector3(0.0, 3.06, 0.06), _glow(BOOTH, 2.6))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.12, 3.0, 0.2), Vector3(sx * 1.08, 1.5, 0.06), _glow(BOOTH, 2.6))
	door = PassDoor.make("slide", 2.0, 2.94, BOOTH)
	door.position = Vector3(0.0, 0.0, 0.12)
	add_child(door)
	# The sign: hers, then ours.
	var sign := Label3D.new()
	sign.text = "POST OFFICE / CTC"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 96
	sign.pixel_size = 0.0085
	sign.modulate = LAVENDER.lerp(Color.WHITE, 0.3)
	sign.outline_size = 14
	sign.outline_modulate = Color(0.05, 0.03, 0.1, 0.9)
	sign.position = Vector3(0.0, 4.55, 0.08)
	add_child(sign)
	var sub := Label3D.new()
	sub.text = "THE LEDGER · every write, simulated · signed · received · re-read"
	sub.font = DeepFieldTheme.mono_font()
	sub.font_size = 40
	sub.pixel_size = 0.0055
	sub.modulate = GOLD
	sub.outline_size = 8
	sub.outline_modulate = Color(0, 0, 0, 0.85)
	sub.position = Vector3(0.0, 3.75, 0.08)
	add_child(sub)
	# Two split tally sticks crossed over the door (hers: the Exchequer stock and foil).
	for sx in [-1.0, 1.0]:
		var stick := MeshInstance3D.new()
		stick.mesh = TallyMesh.stick(TallyStick.notches("12340000000000000000"), true)
		stick.material_override = TallyMesh.material()
		stick.position = Vector3(sx * 0.0, 3.3, 0.18)
		stick.rotation = Vector3(0, 0, sx * 0.55)
		add_child(stick)


func near_door(player_global: Vector3) -> bool:
	var d := to_global(door_local)
	return Vector2(player_global.x - d.x, player_global.z - d.z).length() < DOOR_REACH


func _box(size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	add_child(mi)


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
