class_name ArcadeFront
extends Node3D
## The arcade's storefront in a territory, across the plaza from the Void
## monolith. Its door leads inside: the mall arcade (cabinets at 1 Ⓐ a play,
## paid to this QING, plus the pool and card tables). In TehSunFlowrScioety
## QING the same door is Sunny's Pub. Which one depends only on the territory.

const SUNFLOWER_QING := "0x2b78b345880807ac9be28c1309ab55d6fa8796de"
const AT := Vector2(26.0, 18.0)  # relative to the Core; mirrors the monolith
const DOOR_REACH := 3.2

var is_pub := false
var door_local := Vector3(0.0, 0.0, 4.2)  # in this node's space, in front of the door
var door: PassDoor  ## sliding doors in the doorway (open as you come near; DoorSequence)


static func pub_for(address: String) -> bool:
	return address.to_lower() == SUNFLOWER_QING


## `record`: the territory's registry record (its package dresses the block); {} = an unread plate. (Not read from
## Registry here: tools parse this class before the autoloads exist.)
func build(address: String, accent: Color, record: Dictionary = {}) -> void:
	is_pub = pub_for(address)
	var size := Vector3(11.0, 6.0, 7.0)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.18, 0.12, 0.08) if is_pub else Color(0.32, 0.33, 0.37)
	trim.metallic = 0.3 if is_pub else 0.85
	trim.roughness = 0.45 if is_pub else 0.28
	var sign_col := Color(1.0, 0.78, 0.25) if is_pub else accent.lerp(Color(1.0, 0.3, 0.8), 0.5)
	var glow := _glow(sign_col, 3.0)
	# The block: her moulded package body (StorefrontKit; warm brown for Sunny's), on a plinth with a lit groove.
	var body_col := Color(0.2, 0.12, 0.08) if is_pub else Color(0.06, 0.065, 0.095)
	# Upstairs her package's moulded body; the ground floor's core steps back behind the kit storefront (KitFacade).
	var upper := Vector3(size.x, size.y - KitFacade.GROUND_H, size.z)
	_box(upper, Vector3(0.0, KitFacade.GROUND_H + upper.y * 0.5, -3.5), StorefrontKit.wall_material(upper, body_col, sign_col.lerp(accent, 0.4), 3.0 if is_pub else 7.0))
	var core := Vector3(size.x, KitFacade.GROUND_H, size.z - KitFacade.SET_BACK)
	_box(core, Vector3(0.0, core.y * 0.5, -3.5 - KitFacade.SET_BACK * 0.5), StorefrontKit.wall_material(core, body_col, sign_col.lerp(accent, 0.4), 4.0))
	StorefrontKit.plinth(self, size, Vector3(0.0, -0.3, -3.5), sign_col)
	# The block wears her package (WP 12.4, PackageShell): an Abzu-DIP40, or Sunny's a Śruti-PLL44; the door keeps its gap.
	var shell := PackageShell.new()
	shell.name = "Package"
	add_child(shell)
	# The DIP's legs march down the two side walls; the shop front is its notched end (pin 1's).
	shell.dress("pll44" if is_pub else "dip40", Vector3(0.0, 0.0, -3.5), size, record,
		[[-5.2, 5.2]] if is_pub else [[-1.3, 1.3]], true, [1, 3])
	# The ground floor: a storefront of modelled kit pieces (KitFacade), rooms you can see into behind the glass (her
	# cabinets; Sunny's bottles), the door between wall columns.
	KitFacade.storefront(self, size.x, 1 if is_pub else 0, sign_col, 2.0, 3.0 if is_pub else 7.0)
	door = PassDoor.make("slide", 2.0, 2.7, sign_col)
	door.position = Vector3(0.0, 0.0, 0.12)
	add_child(door)
	StorefrontKit.canopy(self, 3.6, 1.7, 3.3, sign_col)
	for sx in [-1.0, 1.0]:  # on the pilasters CoreDressing stands at ±5.65
		StorefrontKit.sconce(self, Vector3(sx * 5.65, 3.4, 0.35), Color(1.0, 0.85, 0.6))
	# The sign, on a framed box with a neon outline.
	StorefrontKit.sign_box(self, Vector2(6.6, 1.25), Vector3(0.0, 4.75, 0.0), sign_col)
	var sign := Label3D.new()
	sign.text = "SUNNY'S PUB" if is_pub else "ARCADE"
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 100
	sign.pixel_size = 0.0095
	sign.outline_size = 14
	sign.outline_modulate = Color(sign_col, 0.35)
	sign.modulate = sign_col.lerp(Color.WHITE, 0.25)
	sign.position = Vector3(0.0, 4.75, 0.26)
	add_child(sign)
	var sub := Label3D.new()
	sub.text = "arcade · pool · cards · a drink with Sunny" if is_pub else "%s · paid to this QING · pool & cards in the back" % Prices.menu_line()
	sub.font = DeepFieldTheme.mono_font()
	sub.font_size = 30
	sub.pixel_size = 0.0068
	sub.modulate = Color(1, 1, 1, 0.85)
	sub.outline_size = 6
	sub.outline_modulate = Color(0, 0, 0, 0.85)
	sub.position = Vector3(0.0, 3.9, 0.08)
	add_child(sub)
	if is_pub:
		_sun_sign(Vector3(-4.75, 4.75, 0.15))
		_sun_sign(Vector3(4.75, 4.75, 0.15))
	StorefrontKit.roof_gear(self, Vector3(4.0, 0.0, 2.2), Vector3(-3.0, 6.4, -6.0), 0xa1c)
	var lamp := OmniLight3D.new()
	lamp.light_color = sign_col
	lamp.light_energy = 1.6
	lamp.omni_range = 9.0
	lamp.position = Vector3(0.0, 4.4, 2.2)
	add_child(lamp)
	# Walls you can't walk through.
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector3(0.0, 3.0, -3.5)
	body.add_child(cs)


## A little neon sun: a disc and its rays.
func _sun_sign(at: Vector3) -> void:
	var gold := _glow(Color(1.0, 0.8, 0.2), 3.0)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.42
	cm.height = 0.05
	disc.mesh = cm
	disc.material_override = gold
	disc.rotation_degrees.x = 90.0
	disc.position = at
	add_child(disc)
	for i in 12:
		var a := TAU * i / 12.0
		var ray := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.32, 0.04)
		ray.mesh = bm
		ray.material_override = gold
		ray.position = at + Vector3(cos(a) * 0.68, sin(a) * 0.68, 0.0)
		ray.rotation.z = a - PI * 0.5
		add_child(ray)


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
	return m


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
