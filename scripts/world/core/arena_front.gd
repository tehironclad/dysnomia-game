class_name ArenaFront
extends Node3D
## Her bear arena's building at the Core (WP 17.3, LEARNINGS §104): the door to her tournament (ArenaPlace). Hers: her
## `teddy_bear_tournament_3d.html` ("TOURNAMENT BRACKET · STAGE A", her bears two at a time, "Initiate Arena Match"), her
## five Court bears (AuncientCourt.BEARS: the house's colours on the corner posts). Ours: the building, where it stands
## (due west of the Core, the Post Office's mirror), which of her packages it wears (her Akiko L6, the Motrox-16: four
## sides of four leads, sixteen bears' worth of posts). Territory state only (the land's package, its tier, its sign).

## Relative to the Core: due west, facing the Rod pylon; the Post Office's mirror (LedgerFront.AT). Clear of the skyline
## towers' arc (BarColumns, 200°–340°, behind the Room), the monolith (−26, 18) and the embryo (−15.5, −15.5).
const AT := Vector2(-32.0, 0.0)
const DOOR_REACH := 3.2
const AMBER := Color("#f6a04d")   ## ours: her arena's warm stage light
const RING := Color("#ef4444")    ## her Judge Bear's colour (AuncientCourt.BEARS[0]): the ring's ropes
const CANVAS := Color("#e9dcc4")  ## the ring's canvas

var door_local := Vector3(0.0, 0.0, 4.2)
var door: PassDoor
var camp := false  ## WP 13.7's rule: a roped ring on planks below Outpost (Wild or unmeasured), the arena hall from Outpost
var _built: Node3D
var _record := {}
var _tint := AMBER
var _dress := {}


## `record`: the territory's registry record (its package dresses the hall); `tier`: its Development tier (−1 unmeasured).
func build(record: Dictionary = {}, tier := -1, tint := AMBER) -> void:
	_record = record
	_tint = tint
	_dress = TownDress.of(record)
	set_tier(tier)


func set_tier(t: int) -> void:
	var c := Development.is_camp(t)
	if _built and c == camp:
		return
	camp = c
	if _built:
		remove_child(_built)
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "Ring" if camp else "Hall"
	add_child(_built)
	if camp:
		_build_ring()
	else:
		_build_hall()


## Below Outpost: her arena open to the sky on a plank deck: a roped ring beside a curtained tent that holds the door.
func _build_ring() -> void:
	CampKit.deck(_built, Vector3(10.6, 0.16, 4.4), Vector3(1.9, 0.08, -1.5))
	_ring(_built, Vector3(4.7, 0.16, -1.6), 3.2, 0.8)
	var canvas := CampKit.canvas(Habitat.of(_record) if not _record.is_empty() else {})
	CampKit.tent(_built, 3.2, 2.6, 2.2, 2.9, 0.0, canvas)
	door = PassDoor.make("curtain", 1.4, 2.1, AMBER)
	door.position = Vector3(0.0, 0.16, 0.04)
	_built.add_child(door)
	StorefrontKit.sign_box(_built, Vector2(4.8, 0.7), Vector3(0.0, 3.55, -0.3), AMBER)
	_sign("TOURNAMENT · STAGE A", 0.0052, Vector3(0.0, 3.55, 0.06), 96, true)
	_sign("HER BEAR ARENA · the hall is built with this QING's first bars", 0.0036, Vector3(0.0, 2.45, 0.08), 30, false)
	CampKit.lantern(_built, Vector3(-2.4, 0.0, 0.6), 2.2, true)
	CampKit.lantern(_built, Vector3(2.4, 0.0, 0.6), 2.2, false)
	TownBanners.blade(_built, Vector3(-1.8, 2.0, 0.1), _dress, _tint)
	Solid.box(_built, Vector3(3.2, 2.9, 2.6), Vector3(0.0, 1.45, -1.3))


## From Outpost: the arena hall, her Motrox-16 round its block, a storefront (the stage lights behind the glass), her
## sign, and a small roped ring on the forecourt with the house's five colours on its corner posts.
func _build_hall() -> void:
	var size := Vector3(10.0, 6.2, 7.0)
	var upper := Vector3(size.x, size.y - KitFacade.GROUND_H, size.z)
	var body := Color(0.1, 0.06, 0.05)
	_box(upper, Vector3(0.0, KitFacade.GROUND_H + upper.y * 0.5, -3.5), StorefrontKit.wall_material(upper, body, AMBER, 17.0))
	var core := Vector3(size.x, KitFacade.GROUND_H, size.z - KitFacade.SET_BACK)
	_box(core, Vector3(0.0, core.y * 0.5, -3.5 - KitFacade.SET_BACK * 0.5), StorefrontKit.wall_material(core, body, AMBER, 18.0))
	StorefrontKit.plinth(_built, size, Vector3(0.0, -0.3, -3.5), AMBER)
	var shell := PackageShell.new()
	shell.name = "Package"
	_built.add_child(shell)
	shell.dress("motrox16", Vector3(0.0, 0.0, -3.5), size, _record, [[-4.6, 4.6]], true, [1, 3])
	KitFacade.storefront(_built, size.x, 0, AMBER, 2.0, 17.0)
	door = PassDoor.make("slide", 2.0, 2.7, AMBER)
	door.position = Vector3(0.0, 0.0, 0.12)
	_built.add_child(door)
	StorefrontKit.canopy(_built, 3.4, 1.6, 3.3, AMBER)
	for sx in [-1.0, 1.0]:
		StorefrontKit.sconce(_built, Vector3(sx * 4.75, 3.65, 0.0), Color(1.0, 0.86, 0.66))
	StorefrontKit.sign_box(_built, Vector2(7.8, 1.05), Vector3(0.0, 4.95, 0.0), AMBER)
	_sign("TOURNAMENT · STAGE A", 0.0075, Vector3(0.0, 4.95, 0.26), 96, true)
	_sign("HER BEAR ARENA · eight bears, one bracket, settled by the bars here", 0.006, Vector3(0.0, 4.1, 0.08), 30, false)
	StorefrontKit.roof_gear(_built, Vector3(4.0, 0.0, 2.0), Vector3(-2.6, 6.6, -6.0), 0xbea2)
	# The forecourt's little ring, to the door's right: her arena, told from the plaza.
	_ring(_built, Vector3(6.6, 0.0, 2.4), 2.4, 0.7)
	var lamp := OmniLight3D.new()
	lamp.light_color = AMBER
	lamp.light_energy = 1.4
	lamp.omni_range = 9.0
	lamp.position = Vector3(0.0, 4.2, 2.2)
	_built.add_child(lamp)
	Solid.box(_built, Vector3(size.x, size.y, size.z), Vector3(0.0, size.y * 0.5, -3.5))
	TownBanners.blade(_built, Vector3(-5.2, 2.9, 0.0), _dress, _tint)


## A roped ring `w` metres square at `at` (its floor's centre): a canvas on an apron, four corner posts in her house's
## colours (the Judge's red, the Witnesses', a Juror's), three ropes a side in the Judge's red.
func _ring(parent: Node3D, at: Vector3, w: float, post_h: float) -> void:
	var apron := StorefrontKit.box(parent, Vector3(w + 0.5, 0.3, w + 0.5), at + Vector3(0.0, 0.15, 0.0), _flat(Color(0.16, 0.08, 0.06)))
	apron.name = "Apron"
	StorefrontKit.box(parent, Vector3(w, 0.04, w), at + Vector3(0.0, 0.32, 0.0), _flat(CANVAS, 0.85))
	StorefrontKit.box(parent, Vector3(w * 0.36, 0.012, w * 0.36), at + Vector3(0.0, 0.345, 0.0), StorefrontKit.glow(AMBER, 0.6))
	var half := w * 0.5
	var corners := [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for i in 4:
		var c: Vector2 = corners[i]
		var col := Color(String(AuncientCourt.BEARS[[0, 1, 2, 3][i]]["color"]))
		StorefrontKit.box(parent, Vector3(0.12, post_h + 0.3, 0.12), at + Vector3(c.x, 0.32 + (post_h + 0.3) * 0.5, c.y), _flat(col.darkened(0.25), 0.4))
		StorefrontKit.box(parent, Vector3(0.16, 0.08, 0.16), at + Vector3(c.x, 0.32 + post_h + 0.34, c.y), StorefrontKit.glow(col, 1.4))
	var rope := StorefrontKit.glow(RING, 0.9)
	for k in 3:
		var y := 0.32 + post_h * (0.35 + 0.3 * k)
		for s in 4:
			var a: Vector2 = corners[s]
			var b: Vector2 = corners[(s + 1) % 4]
			var mid := (a + b) * 0.5
			var horiz := absf(a.y - b.y) < 0.01
			StorefrontKit.box(parent, Vector3(w if horiz else 0.04, 0.04, 0.04 if horiz else w), at + Vector3(mid.x, y, mid.y), rope)


func _sign(text: String, px: float, at: Vector3, size: int, display: bool) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.display_font() if display else DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = px
	l.modulate = AMBER.lerp(Color.WHITE, 0.4) if display else Color("#ffd9a8")
	l.outline_size = 12 if display else 6
	l.outline_modulate = Color(AMBER, 0.35) if display else Color(0, 0, 0, 0.85)
	l.position = at
	_built.add_child(l)


func near_door(player_global: Vector3) -> bool:
	var d := to_global(door_local)
	return Vector2(player_global.x - d.x, player_global.z - d.z).length() < DOOR_REACH


func _box(size: Vector3, at: Vector3, mat: Material) -> void:
	StorefrontKit.box(_built, size, at, mat)


static func _flat(c: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
