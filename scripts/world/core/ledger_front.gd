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
var camp := false  ## WP 13.7: her booth (Wild or unmeasured) or the office (Outpost up)
var _built: Node3D
var _record := {}
var _tint := LAVENDER
var _dress := {}  ## WP 13.8: the town's sign and name (TownDress), on a blade sign by the door


## `record`: the territory's registry record (its package dresses the block); {} = an unread plate. `tier`: its
## Development tier (−1 unmeasured): below Outpost the office is her booth alone (WP 13.7), as in her panel.
func build(record: Dictionary = {}, tier := -1, tint := LAVENDER) -> void:
	_record = record
	_tint = tint
	_dress = TownDress.of(record)
	set_tier(tier)


## Booth or office for this tier; rebuilt only when that changes.
func set_tier(t: int) -> void:
	var c := Development.is_camp(t)
	if _built and c == camp:
		return
	camp = c
	if _built:
		remove_child(_built)
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "Booth" if camp else "Office"
	add_child(_built)
	if camp:
		_build_booth()
	else:
		_build_office()


## Her booth (her panel 19 is a booth: "POST OFFICE / CTC", JOE at the window, the gold counter rail): a lavender kiosk
## on a plank step, a window each side of the door, her sign on its roof, the crossed tally sticks over it.
func _build_booth() -> void:
	var w := 5.4
	var h := 3.0
	var d := 3.2
	CampKit.deck(_built, Vector3(w + 0.8, 0.16, d + 1.4), Vector3(0.0, 0.08, -d * 0.5 + 0.3))
	_box(Vector3(w, h, d), Vector3(0.0, h * 0.5 + 0.16, -d * 0.5 - 0.05), StorefrontKit.wall_material(Vector3(w, h, d), Color(0.11, 0.09, 0.16), LAVENDER, 9.0))
	_box(Vector3(w + 0.6, 0.18, d + 0.7), Vector3(0.0, h + 0.25, -d * 0.5 + 0.2), _flat(BOOTH.darkened(0.45)))  # the roof's overhang
	_box(Vector3(w + 0.62, 0.04, 0.05), Vector3(0.0, h + 0.17, 0.56), _glow(LAVENDER, 1.6))
	for sx in [-1.0, 1.0]:  # her windows: a lit pane, the gold counter rail under it
		_box(Vector3(1.3, 1.0, 0.06), Vector3(sx * 1.85, 1.75, 0.0), _glow(Color(1.0, 0.9, 0.7), 0.9))
		_box(Vector3(1.5, 0.08, 0.22), Vector3(sx * 1.85, 1.2, 0.1), _glow(GOLD, 2.0))
	door = PassDoor.make("curtain", 1.5, 2.3, BOOTH)
	door.position = Vector3(0.0, 0.16, 0.04)
	_built.add_child(door)
	StorefrontKit.sign_box(_built, Vector2(5.0, 0.8), Vector3(0.0, h + 0.85, -0.2), LAVENDER)
	var sign := Label3D.new()
	sign.text = "POST OFFICE / CTC"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 96
	sign.pixel_size = 0.0052
	sign.modulate = LAVENDER.lerp(Color.WHITE, 0.4)
	sign.outline_size = 12
	sign.outline_modulate = Color(LAVENDER, 0.35)
	sign.position = Vector3(0.0, h + 0.85, 0.06)
	_built.add_child(sign)
	var sub := Label3D.new()
	sub.text = "THE LEDGER · her booth · the office is built with this QING's first bars"
	sub.font = DeepFieldTheme.mono_font()
	sub.font_size = 30
	sub.pixel_size = 0.0046
	sub.modulate = GOLD
	sub.outline_size = 6
	sub.outline_modulate = Color(0, 0, 0, 0.85)
	sub.position = Vector3(0.0, 2.75, 0.06)
	_built.add_child(sub)
	for sx in [-1.0, 1.0]:
		var stick := MeshInstance3D.new()
		stick.mesh = TallyMesh.stick(TallyStick.notches("12340000000000000000"), sx > 0.0)
		stick.material_override = TallyMesh.material()
		stick.position = Vector3(sx * 3.0, h + 0.85, -0.1)
		stick.rotation = Vector3(0, 0, sx * 0.9)
		stick.scale = Vector3.ONE * 1.1
		_built.add_child(stick)
	CampKit.lantern(_built, Vector3(-w * 0.5 - 0.7, 0.0, 0.8), 2.2, true)
	TownBanners.blade(_built, Vector3(w * 0.5 + 0.15, 2.2, 0.0), _dress, _tint)
	Solid.box(_built, Vector3(w, h + 0.2, d), Vector3(0.0, (h + 0.2) * 0.5, -d * 0.5 - 0.05))


func _build_office() -> void:
	var record := _record
	var size := Vector3(10.0, 5.6, 7.0)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.36, 0.33, 0.46)
	trim.metallic = 0.85
	trim.roughness = 0.28
	# Her moulded body in a deep lavender-black, on a plinth with a lit groove.
	var upper := Vector3(size.x, size.y - KitFacade.GROUND_H, size.z)
	_box(upper, Vector3(0.0, KitFacade.GROUND_H + upper.y * 0.5, -3.5), StorefrontKit.wall_material(upper, Color(0.075, 0.06, 0.11), LAVENDER, 11.0))
	var core := Vector3(size.x, KitFacade.GROUND_H, size.z - KitFacade.SET_BACK)
	_box(core, Vector3(0.0, core.y * 0.5, -3.5 - KitFacade.SET_BACK * 0.5), StorefrontKit.wall_material(core, Color(0.075, 0.06, 0.11), LAVENDER, 12.0))
	StorefrontKit.plinth(_built, size, Vector3(0.0, -0.3, -3.5), LAVENDER)
	var shell := PackageShell.new()
	shell.name = "Package"
	_built.add_child(shell)
	# Her J-leads on the sides and back; the front keeps its windows clear (leads only at its corners).
	shell.dress("ctc28", Vector3(0.0, 0.0, -3.5), size, record, [[-4.6, 4.6]], true, [1, 3])
	# Her booth windows either side of the door: the pigeonholes behind the counter, letters in them.
	KitFacade.storefront(_built, size.x, 2, LAVENDER, 2.0, 11.0)
	for sx in [-1.0, 1.0]:
		_box(Vector3(2.9, 0.08, 0.22), Vector3(sx * 3.33, 0.9, 0.16), _glow(GOLD, 2.0))  # her gold counter rail
	door = PassDoor.make("slide", 2.0, 2.7, BOOTH)
	door.position = Vector3(0.0, 0.0, 0.12)
	_built.add_child(door)
	StorefrontKit.canopy(_built, 3.4, 1.6, 3.3, LAVENDER)
	for sx in [-1.0, 1.0]:
		StorefrontKit.sconce(_built, Vector3(sx * 4.75, 3.65, 0.0), Color(1.0, 0.88, 0.7))
	# The sign: hers, on a framed box with a lavender neon outline; ours under it.
	StorefrontKit.sign_box(_built, Vector2(7.6, 1.05), Vector3(0.0, 4.75, 0.0), LAVENDER)
	var sign := Label3D.new()
	sign.text = "POST OFFICE / CTC"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 96
	sign.pixel_size = 0.0075
	sign.modulate = LAVENDER.lerp(Color.WHITE, 0.4)
	sign.outline_size = 12
	sign.outline_modulate = Color(LAVENDER, 0.35)
	sign.position = Vector3(0.0, 4.75, 0.26)
	_built.add_child(sign)
	var sub := Label3D.new()
	sub.text = "THE LEDGER · every write, simulated · signed · received · re-read"
	sub.font = DeepFieldTheme.mono_font()
	sub.font_size = 30
	sub.pixel_size = 0.0062
	sub.modulate = GOLD
	sub.outline_size = 6
	sub.outline_modulate = Color(0, 0, 0, 0.85)
	sub.position = Vector3(0.0, 3.9, 0.08)
	_built.add_child(sub)
	# Two split tally sticks crossed over the sign (hers: the Exchequer stock and foil).
	for sx in [-1.0, 1.0]:
		var stick := MeshInstance3D.new()
		stick.mesh = TallyMesh.stick(TallyStick.notches("12340000000000000000"), sx > 0.0)
		stick.material_override = TallyMesh.material()
		stick.position = Vector3(sx * 4.35, 4.75, 0.3)
		stick.rotation = Vector3(0, 0, sx * 0.9)
		stick.scale = Vector3.ONE * 1.4
		_built.add_child(stick)
	StorefrontKit.roof_gear(_built, Vector3(4.0, 0.0, 2.0), Vector3(2.6, 6.0, -6.0), 0x1ed)
	var lamp := OmniLight3D.new()
	lamp.light_color = LAVENDER
	lamp.light_energy = 1.4
	lamp.omni_range = 9.0
	lamp.position = Vector3(0.0, 4.2, 2.2)
	_built.add_child(lamp)
	Solid.box(_built, Vector3(10.0, 5.6, 7.0), Vector3(0.0, 2.8, -3.5))
	TownBanners.blade(_built, Vector3(5.2, 2.9, 0.0), _dress, _tint)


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
	_built.add_child(mi)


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
