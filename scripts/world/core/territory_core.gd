class_name TerritoryCore
extends Node3D
## The Core at a territory's centre (WP 2.4), built from its numbers:
## - Rod & Cone: twin pylons (the Rod/Cone pairing that must mirror or a reaction
##   reverts). Phase 11: the Rod carries her specimen plate of this territory (its
##   QFN-16 package, night book), the Cone its organism's die on her paper proof
##   with the four quarters' forms (PlateTextures; ours: the banner). Inscribed.
## - The Room: a ring wall between them with a door (the QING's chat room;
##   admission rules bind to the door in WP 5.3).
## - The Heart: floating above, where Beat happens.
## - Three wells: what the territory itself holds of Fornax (Hypobar per Su),
##   Eris (Charge base) and Tethys (VITUS per future Code). Levels are Facts.

const DOOR_SHADER := preload("res://assets/shaders/door_field.gdshader")
const PYLON_GAP := 9.0
const ROOM_RADIUS := 6.0
const RISE_Y := 8.4  ## the rising sign, under the Heart (at 11 m) and over the Room's crown
const RISE_NEAR_M := 22.0  ## closer than this the rising sign fades (WP 22.5): the HUD's NOW line says it there
const PLAQUE_DEG := 54.0  ## the risings plaque: the wall panel right of the door (the door faces +Z, 90°)
const SEASON_DEG := 126.0  ## the season's board: the wall panel left of the door
const PENNANT_DEG := 18.0  ## the last season's winner's pennant: on the rim past the plaque, seen from the plaza
const SIGN_OUT := 0.62  ## the boards stand this far out from the wall (past the panels' centre struts)
const SIGN_TOP := 3.1  ## their top edge, above the Core's floor
const SIGN_SIZE := Vector2(3.5, 2.1)  ## ≈ 44 characters × 13 lines of 22 px at 0.006 m a pixel
const WELL_RADIUS := 17.0
const WELLS := [
	{"key": "fornax", "label": "FORNAX", "what": "Hypobar per Su (Ω)", "color": Color("#ffb070"), "angle": 210.0},
	{"key": "eris", "label": "ERIS", "what": "Charge base (QI)", "color": Color("#e9edf4"), "angle": 270.0},
	{"key": "tethys", "label": "TETHYS", "what": "VITUS per Code (Dione)", "color": Color("#64e3a8"), "angle": 330.0},
]

var params: Dictionary = {}
var territory: Dictionary = {}
var base_y := 0.0
var heart: HeartOrrery
var _rise_sign: Label3D  ## WP 21.1: the town's next rising (set_rising)
var _rise_sub: Label3D
var _plaque: Label3D  ## WP 21.3: the town's risings (set_plaque)
var _motto: Label3D  ## WP 23.1: the town's standing motto over the door (set_motto)
var _motto_sub: Label3D
var _season_board: Label3D  ## WP 21.4: the season's race (set_season_board)
var _pennant: Node3D  ## WP 21.4: an ended season's winner (set_pennant)
var door_material: ShaderMaterial
var _wells := {}  # key → {column: MeshInstance3D, label: Label3D, mat: StandardMaterial3D}
var _t := 0.0
var _pulse := 0.0
var _sparks: Array = []  # [{node, t, from, to}] cascade sparks in flight
var _wall_lines: Array = []  # Label3D etched on the Room's back wall, newest first
const WALL_LINES := 6


func build(p: Dictionary, q: Dictionary, ground_y: float) -> void:
	params = p
	territory = q
	base_y = ground_y
	position = Vector3(0.0, ground_y, 0.0)
	var col := DeepField.to_color(p["color"])
	var col2 := DeepField.to_color(p["color2"])
	_build_pylon("Rod", Vector3(-PYLON_GAP, 0, 0), false, col)
	_build_pylon("Cone", Vector3(PYLON_GAP, 0, 0), true, col2)
	_build_room(col)
	var dressing := CoreDressing.new()
	dressing.name = "Dressing"
	add_child(dressing)
	dressing.build(col, ROOM_RADIUS)
	_build_heart(col)
	for w in WELLS:
		_build_well(w)
	var kq := Qingdom.of(q)
	Inspector.register(self, "The Core",
		("Rod plate: %s\nCone plate (ours, from the parts): the die of %s as Maria describes it (%s), on the paper proof, with the four " +
		"quarters' forms (Qingdom: %s).\nPylon height from log10(Entropy) = %.2f; %d-sided (the Deep Field arm count, kept for the " +
		"pylons' shape).\nWells: Fornax, Eris and Tethys held by this QING (balanceOf(QING)); '—' until read.") % [
			SpecimenPlate.how(kq, "This territory", "QING.Entropy() = %s" % String(q.get("entropy", "—"))), SpecimenPlate.short_line(kq),
			Qingdom.ORGANISMS[int(kq.pkg.get("k", 0))][1], SpecimenPlate.quarters_line(kq), _log_entropy(), _sides()])


func _log_entropy() -> float:
	return BigInt.log10(BigInt.from_decimal(String(territory.get("entropy", "1"))))


func _sides() -> int:
	return clampi(int(params.get("arms", 0)), 3, 9) if int(params.get("arms", 0)) > 0 else 6


static func _glass(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.025, 0.04)
	m.metallic = 0.6
	m.roughness = 0.18
	m.rim_enabled = true
	m.rim = 0.35
	m.emission_enabled = true
	m.emission = tint * 0.08
	return m


static func _glow(tint: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tint
	m.emission_enabled = true
	m.emission = tint
	m.emission_energy_multiplier = energy
	return m


func _label(text: String, size: int = 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = DeepFieldTheme.INK
	l.outline_size = maxi(6, size / 6)  # readable over bright towers and the sky
	l.outline_modulate = Color(0.01, 0.015, 0.03, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	return l


func _build_pylon(pname: String, at: Vector3, mirror: bool, tint: Color) -> void:
	var height := clampf(10.0 + (_log_entropy() - 11.0) * 2.5, 10.0, 22.0)
	var root := Node3D.new()
	root.name = pname
	root.position = at
	add_child(root)
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.radial_segments = _sides()
	cyl.rings = 1
	cyl.top_radius = 0.55
	cyl.bottom_radius = 1.1
	cyl.height = height
	body.mesh = cyl
	body.material_override = _glass(tint)
	body.position.y = height * 0.5
	root.add_child(body)
	Solid.cylinder(root, 0.95, height, Vector3.ZERO)
	# Edge light running up the pylon.
	var seam := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.06, height, 0.06)
	seam.mesh = bx
	seam.material_override = _glow(tint, 3.0)
	seam.position = Vector3(0.0, height * 0.5, 0.95 if not mirror else -0.95)
	root.add_child(seam)
	# The monument's base: two stepped plinths of the same polygon, a lit trim
	# between them, and two collars up the shaft (detail only; the numbers are
	# the height, the sides and the plate).
	var metal := CoreDressing.dark_metal()
	var step1 := MeshInstance3D.new()
	step1.mesh = CoreDressing._cyl(1.95, 2.1, 0.32, _sides())
	step1.material_override = metal
	step1.position.y = 0.16
	root.add_child(step1)
	var step2 := MeshInstance3D.new()
	step2.mesh = CoreDressing._cyl(1.45, 1.6, 0.36, _sides())
	step2.material_override = metal
	step2.position.y = 0.5
	root.add_child(step2)
	var trim := MeshInstance3D.new()
	trim.mesh = CoreDressing._cyl(1.62, 1.62, 0.05, _sides())
	trim.material_override = _glow(tint, 1.8)
	trim.position.y = 0.345
	root.add_child(trim)
	for f in [0.38, 0.72]:
		var r := lerpf(1.1, 0.55, f) + 0.06
		var collar := MeshInstance3D.new()
		collar.mesh = CoreDressing._cyl(r, r + 0.05, 0.22, _sides())
		collar.material_override = metal
		collar.position.y = height * f
		root.add_child(collar)
	# The plate (Phase 11): her specimen plate of this territory on the Rod (her night book), its organism's die on
	# the Cone (her paper proof; the banner is ours). Drawn once into a cached texture (PlateTextures).
	var kq := Qingdom.of(territory)
	var tex := PlateTextures.texture(kq, {"ground": true}, 1024, "plate") if not mirror \
		else PlateTextures.texture(kq, {"theme": "ink"}, 1024, "banner")
	var plate := MeshInstance3D.new()
	plate.name = "Plate"
	var quad := QuadMesh.new()
	quad.size = Vector2(5.0, 5.0)
	plate.mesh = quad
	var pmat := PlateTextures.material(tex, 1.0, false)
	if mirror:
		pmat.albedo_color = Color(0.78, 0.78, 0.8)  # her paper, not a lamp: keep it under the night's brightest
	plate.material_override = pmat
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.position = Vector3(0.0, height + 3.4, 0.0)
	plate.rotation_degrees.y = 18.0 if not mirror else -18.0  # face the approach (+Z), turned slightly inward
	root.add_child(plate)
	var pkg: Dictionary = kq.pkg
	var tag := ("ROD · %s %s\nher plate" % [kq.id, String(pkg.name).to_upper()]) if not mirror \
		else ("CONE · THE DIE\n%s" % String(Qingdom.ORGANISMS[int(pkg.get("k", 0))][0]))
	var lab := _label(tag, 72)
	lab.position = Vector3(0.0, height + 6.4, 0.0)
	root.add_child(lab)


func _build_room(tint: Color) -> void:
	var room := Node3D.new()
	room.name = "Room"
	add_child(room)
	# The building: a ring of sci-fi wall panels with top sections (Modular
	# Sci-Fi MegaKit, Quaternius, CC0), 10 around, the one facing +Z left open
	# for the door frame. A panel's decorated face looks along local +X and sits
	# ~2.17 m from its origin along -X; facing outward: yaw = −angle and
	# origin = (R + 2.17)·dir.
	var door_half := deg_to_rad(16.0)
	for i in 10:
		var a_deg := 90.0 + 36.0 * i
		if i == 0:
			continue
		var a := deg_to_rad(a_deg)
		var dir := Vector3(cos(a), 0.0, sin(a))
		for piece in ["WallAstra_Straight", "TopAstra_Straight"]:
			var n := KitPieces.load_piece(piece)
			n.position = dir * (ROOM_RADIUS + 2.17)
			n.rotation_degrees.y = -a_deg
			n.scale = Vector3(1.0, 0.9, 1.0)
			room.add_child(n)
			if piece == "WallAstra_Straight":
				Solid.wrap(n, 1.0)  # the walls are solid; the doorway (+Z) stays open
	var frame := KitPieces.load_piece("Door_Frame_Square")
	frame.position = Vector3(0.0, 0.0, ROOM_RADIUS + 0.1)
	frame.scale = Vector3(0.8, 0.8, 0.8)
	room.add_child(frame)
	# Crown light ring above the panels.
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = ROOM_RADIUS + 0.5
	tor.outer_radius = ROOM_RADIUS + 0.62
	tor.rings = 64
	ring.mesh = tor
	ring.material_override = _glow(tint, 1.5)
	ring.position.y = 4.6
	room.add_child(ring)
	# The door field.
	var door := MeshInstance3D.new()
	door.name = "Door"
	var q := QuadMesh.new()
	q.size = Vector2(2.0 * ROOM_RADIUS * sin(door_half), 2.8)
	door.mesh = q
	door_material = ShaderMaterial.new()
	door_material.shader = DOOR_SHADER
	door_material.set_shader_parameter("color", Vector3(tint.r, tint.g, tint.b))
	door.material_override = door_material
	door.position = Vector3(0.0, 1.4, ROOM_RADIUS * cos(door_half))
	room.add_child(door)
	var sign := _label(String(territory.get("name", "")).to_upper(), 56)
	sign.name = "RoomSign"
	sign.position = Vector3(0.0, 5.3, ROOM_RADIUS + 0.4)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	room.add_child(sign)
	# Under the name: what the building is, and how it is talking (ChatLife keeps it).
	var tag := _label("THE ROOM", 30)
	tag.name = "RoomTag"
	tag.modulate = tint.lerp(DeepFieldTheme.ICE, 0.5)
	tag.position = Vector3(0.0, 4.86, ROOM_RADIUS + 0.42)  # under the name: above it, the beacons speak
	tag.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	room.add_child(tag)


## The town's next rising, hung under the Heart (WP 21.1): TownRise.sign_title (80 px: LegibleLabels keeps it to ≈ 53 m)
## and its numbers with their block (read up close). Territory state only, the same for every viewer. "" hides it.
func set_rising(text: String, sub: String, tint: Color) -> void:
	if _rise_sign == null:
		_rise_sign = _label("", 80)
		_rise_sign.name = "RisingSign"
		_rise_sign.position = Vector3(0.0, RISE_Y, 0.0)
		add_child(_rise_sign)
		_rise_sub = _label("", 26)
		_rise_sub.name = "RisingSub"
		_rise_sub.modulate = DeepFieldTheme.MUTED
		_rise_sub.position = Vector3(0.0, RISE_Y - 0.72, 0.0)
		add_child(_rise_sub)
		# WP 22.5 ("one sign at a time"): read from the plaza's edge; at the Core itself the sign hangs overhead behind
		# the HUD's top band, where the NOW line already says it, so it fades out inside RISE_NEAR_M.
		for l in [_rise_sign, _rise_sub]:
			l.visibility_range_begin = RISE_NEAR_M
			l.visibility_range_begin_margin = 4.0
			l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_rise_sign.text = "▲ " + text if text != "" else ""
	_rise_sign.modulate = tint
	_rise_sub.text = sub if text != "" else ""
	_rise_sign.visible = text != ""
	_rise_sub.visible = text != ""


## The town's motto (WP 23.1, Motto) over the Room's door, under its name: the standing words in quotes and who stands
## behind them since which block. Read from the room's own lines (the same for every viewer). "" takes it down; "—"
## says the read failed.
func set_motto(words: String, sub: String) -> void:
	if _motto == null:
		_motto = _label("", 40)
		_motto.name = "Motto"
		_motto.position = Vector3(0.0, 3.55, ROOM_RADIUS + 0.45)
		_motto.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM  # a second line grows up, toward the name, never onto the door
		_motto.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_motto.modulate = DeepFieldTheme.INK.lerp(ActTracker.RISE_COLOR, 0.55)
		_motto.width = 900.0
		_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(_motto)
		_motto_sub = _label("", 22)
		_motto_sub.name = "MottoBy"
		_motto_sub.position = Vector3(0.0, 3.3, ROOM_RADIUS + 0.45)
		_motto_sub.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_motto_sub.modulate = DeepFieldTheme.MUTED
		add_child(_motto_sub)
	_motto.text = words
	_motto_sub.text = sub if words != "" else ""
	_motto.visible = words != ""
	_motto_sub.visible = words != ""


## A house's hall (WP 37.1, HouseHalls): its arms on two banners flanking the Room's door and its name over the town's;
## {} takes them down. From the houses' room lines and the bars here: the same for every viewer.
var _hall_node: Node3D


func set_hall(h: Dictionary) -> void:
	if _hall_node != null and is_instance_valid(_hall_node):
		_hall_node.queue_free()
	_hall_node = null
	if h.is_empty():
		return
	var side := String(h["side"])
	var col := SideWar.color_of(side)
	_hall_node = Node3D.new()
	_hall_node.name = "Hall"
	add_child(_hall_node)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.205, 0.22)
	steel.metallic = 0.85
	steel.roughness = 0.3
	for sx in [-1.0, 1.0]:
		var at := Vector3(sx * 3.1, 0.0, ROOM_RADIUS + 1.1)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.05
		pm.bottom_radius = 0.08
		pm.height = 5.2
		pole.mesh = pm
		pole.material_override = steel
		pole.position = at + Vector3(0, 2.6, 0)
		_hall_node.add_child(pole)
		var bar := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(1.7, 0.06, 0.06)
		bar.mesh = bx
		bar.material_override = steel
		bar.position = at + Vector3(0, 5.0, 0)
		_hall_node.add_child(bar)
		var arms := WorldLattice.crest_holo(side, 1.5)
		arms.position = at + Vector3(0, 5.0 - 0.75 * Crest.H - 0.05, 0)
		_hall_node.add_child(arms)
		var tip := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		tip.mesh = sm
		tip.material_override = _glow(col, 3.0)
		tip.position = at + Vector3(0, 5.25, 0)
		_hall_node.add_child(tip)
	# the words under the banners: clear of the name over the door and the Heart's signs behind (the count: the houses panel)
	for k in 2:
		var l := _label("HALL OF\n" + String(h["name"]).to_upper(), 30)
		l.name = "HallTitle%d" % k
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.modulate = DeepFieldTheme.INK.lerp(col, 0.7)
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.position = Vector3((-1.0 if k == 0 else 1.0) * 3.1, 2.95, ROOM_RADIUS + 1.2)
		_hall_node.add_child(l)


## The town's risings (WP 21.3) on a plaque on the Room's wall right of the door: a fixed sign that belongs to the building
## (Risings.line each; the chain's history, the same for every viewer). [] shows the title and "—".
func set_plaque(lines: Array) -> void:
	if _plaque == null:
		_plaque = _wall_sign("RisingsPlaque", PLAQUE_DEG, ActTracker.RISE_COLOR)
		_plaque.modulate = DeepFieldTheme.INK.lerp(ActTracker.RISE_COLOR, 0.35)
	_plaque.text = "RISINGS\n" + ("\n".join(lines) if not lines.is_empty() else "—")
	_fit_sign(_plaque)


## The season's board (WP 21.4) on the Room's wall left of the door, mirroring the risings plaque: SeasonRace.title and
## board lines (the towns' Motivation this season, read at their blocks). A fixed sign; the same for every viewer.
func set_season_board(title: String, lines: Array) -> void:
	if _season_board == null:
		_season_board = _wall_sign("SeasonRaceBoard", SEASON_DEG, DeepFieldTheme.ICE)
		_season_board.modulate = DeepFieldTheme.INK.lerp(DeepFieldTheme.ICE, 0.35)
	_season_board.text = title + "\n" + ("\n".join(lines) if not lines.is_empty() else "—")
	_fit_sign(_season_board)


## A sign on its own board standing at the wall panel at `deg` (90° = the door), facing out: a dark lit slab (clear of
## the panel's centre strut) with a hairline in `tint` along its top, the text starting at its left edge.
func _wall_sign(nm: String, deg: float, tint: Color) -> Label3D:
	var a := deg_to_rad(deg)
	var dir := Vector3(cos(a), 0.0, sin(a))
	var along := Vector3(dir.z, 0.0, -dir.x)  # the board's own +X
	var board := Node3D.new()
	board.name = nm + "Board"
	board.position = dir * (ROOM_RADIUS + SIGN_OUT) + Vector3(0.0, SIGN_TOP, 0.0)  # its top edge; the slab hangs below
	board.rotation.y = atan2(dir.x, dir.z)
	add_child(board)
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(SIGN_SIZE.x, SIGN_SIZE.y, 0.05)
	slab.mesh = bm
	slab.name = "Slab"
	slab.position.y = -SIGN_SIZE.y * 0.5
	var sm := StandardMaterial3D.new()  # lit, not a flat unshaded sheet (LEARNINGS §59)
	sm.albedo_color = Color(0.035, 0.045, 0.065)
	sm.metallic = 0.35
	sm.roughness = 0.45
	slab.material_override = sm
	board.add_child(slab)
	var line := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(SIGN_SIZE.x, 0.018, 0.02)
	line.mesh = lm
	line.material_override = CoreDressing.glow_dim(tint, 0.8)
	line.position = Vector3(0.0, -0.01, 0.03)
	board.add_child(line)
	var l := _label("", 22)
	l.name = nm
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# A left-aligned, top-aligned Label3D starts at its position: the board's top-left corner, inset.
	l.position = dir * (ROOM_RADIUS + SIGN_OUT + 0.035) + Vector3(0.0, SIGN_TOP - 0.09, 0.0) - along * (SIGN_SIZE.x * 0.5 - 0.12)
	l.rotation.y = atan2(dir.x, dir.z)
	add_child(l)
	l.set_meta("slab", slab)
	return l


const SIGN_LINE := 0.18  ## one line of a wall sign's text (22 px at 0.006 m a pixel, with its spacing)
const SIGN_LINES := 10   ## the lines a wall sign's slab holds (sign_height reaches SIGN_SIZE.y), its title included


## Pure: a wall sign's slab height for `n` lines: the text's height, its inset top and bottom, at most SIGN_SIZE.y.
static func sign_height(n: int) -> float:
	return clampf(0.09 + n * SIGN_LINE + 0.12, 0.5, SIGN_SIZE.y)


## The slab under a wall sign fits its lines (a two-line plaque is no tall empty board).
func _fit_sign(l: Label3D) -> void:
	var slab := l.get_meta("slab", null) as MeshInstance3D
	if slab == null:
		return
	var h := sign_height(l.text.count("\n") + 1)
	(slab.mesh as BoxMesh).size.y = h
	slab.position.y = -h * 0.5


## The pennant of an ended season's winner (WP 21.4) over the Room: a pole and a lit pennant in the rising's gold, and
## its words ("WON season 281 · Quiet Lattice"). From the race's reads at their blocks; "" takes it down.
func set_pennant(words: String) -> void:
	if words == "":
		if _pennant:
			_pennant.queue_free()
			_pennant = null
		return
	if _pennant == null:
		_pennant = Node3D.new()
		_pennant.name = "SeasonPennant"
		var pd := Vector3(cos(deg_to_rad(PENNANT_DEG)), 0.0, sin(deg_to_rad(PENNANT_DEG)))
		_pennant.position = pd * (ROOM_RADIUS + 0.4) + Vector3(0.0, 4.6, 0.0)  # on the rim, clear of the Heart
		_pennant.rotation.y = -deg_to_rad(PENNANT_DEG)  # its flag flies outward, away from the Room
		add_child(_pennant)
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 0.05
		cyl.height = 4.2
		pole.mesh = cyl
		pole.position.y = 2.1
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.75, 0.78, 0.85)
		pm.metallic = 0.9
		pm.roughness = 0.3
		pole.material_override = pm
		_pennant.add_child(pole)
		var flag := MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(0.05, 4.1, 0.0), Vector3(0.05, 3.0, 0.0), Vector3(2.0, 3.55, 0.0)]:
			st.add_vertex(v)
		st.generate_normals()
		flag.mesh = st.commit()
		var fm := StandardMaterial3D.new()  # lit, not a flat unshaded sheet (LEARNINGS §59)
		fm.albedo_color = ActTracker.RISE_COLOR
		fm.emission_enabled = true
		fm.emission = ActTracker.RISE_COLOR
		fm.emission_energy_multiplier = 0.35
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.roughness = 0.6
		flag.material_override = fm
		_pennant.add_child(flag)
		var l := _label("", 48)  # read from the plaza: LegibleLabels ends it ≈ 32 m away
		l.name = "Words"
		l.modulate = ActTracker.RISE_COLOR
		l.position = Vector3(1.0, 4.55, 0.0)  # over the flag, which flies outward: clear of the Heart's rings
		l.visibility_range_begin = RISE_NEAR_M  # WP 22.5: overhead at the Core it crowds the HUD's top; the flag stays
		l.visibility_range_begin_margin = 4.0
		l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		_pennant.add_child(l)
	(_pennant.get_node("Words") as Label3D).text = words


## Door state from the room's admission rules (WP 5.3): closed when a cover applies.
func set_door_closed(closed: bool) -> void:
	if door_material:
		door_material.set_shader_parameter("closed", 1.0 if closed else 0.0)


func _build_heart(tint: Color) -> void:
	heart = HeartOrrery.new()
	heart.name = "Heart"
	heart.position = Vector3(0.0, 11.0, 0.0)
	add_child(heart)
	heart.build(params, tint, DeepField.to_color(params.get("color2", "#ffb070")))
	heart.set_hexagram(QfnPackage.of(territory).get("hexagram"))  # her six lines on its rings (WP 19.1)
	var inlay := HexagramInlay.new()  # her 64 on the Room's floor under the Heart, this land's ball lit (WP 20.12)
	inlay.name = "Her64"
	add_child(inlay)
	inlay.build(QfnPackage.of(territory) if String(territory.get("entropy", "")) != "" else {}, tint)


## Development (tier from the Hypobar total, energy from the Epibar total):
## the Heart's rings and their speed. Same for every viewer.
func set_development(tier: int, energy: float) -> void:
	if heart:
		heart.set_development(tier, energy)


## A new block was read here: the Heart ticks with the chain's clock.
func block_tick() -> void:
	if heart:
		heart.tick()


## A heartbeat (Beat confirmed): the Heart swells and fades.
func pulse() -> void:
	_pulse = 1.0
	if heart:
		heart.beat(1.0)


## Bars moved here (a Su or a CHOA.Chat landed): sparks run up both pylons
## and into the Heart, which swells a little. `strength` 0..1 from the size.
func cascade(strength: float = 0.5) -> void:
	var tint := DeepField.to_color(params.get("color", "#7fd3ff")) if not params.is_empty() else DeepFieldTheme.ICE
	for x in [-PYLON_GAP, PYLON_GAP]:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		s.mesh = sm
		s.material_override = _glow(tint.lerp(Color.WHITE, 0.5), 4.0)
		add_child(s)
		_sparks.append({"node": s, "t": 0.0, "from": Vector3(x, 0.3, 0.0), "mid": Vector3(x, 14.0, 0.0), "to": Vector3(0.0, 11.0, 0.0)})
	_pulse = maxf(_pulse, 0.25 + 0.35 * clampf(strength, 0.0, 1.0))
	if heart:
		heart.beat(0.35 + 0.35 * clampf(strength, 0.0, 1.0))


## A room line (LogEvent from this QING) etched on the Room's back wall.
func etch_line(text: String, block: int) -> void:
	var l := _label("%s  · %d" % [text.left(64), block], 28)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.modulate = Color(DeepFieldTheme.ICE, 0.0)
	l.position = Vector3(0.0, 2.45, -ROOM_RADIUS + 1.1)  # clear of the round wall at the long lines' ends (WP 15.3: the mark leads)
	add_child(l)
	_wall_lines.push_front(l)
	while _wall_lines.size() > WALL_LINES:
		(_wall_lines.pop_back() as Node).queue_free()
	for i in _wall_lines.size():
		var w: Label3D = _wall_lines[i]
		w.position.y = 2.45 - i * 0.32
		var a := 1.0 - i * 0.13
		var tw := create_tween()
		tw.tween_property(w, "modulate:a", a, 0.8 if i == 0 else 0.3)


func _build_well(w: Dictionary) -> void:
	var a := deg_to_rad(float(w["angle"]))
	var at := Vector3(cos(a) * WELL_RADIUS, 0.0, sin(a) * WELL_RADIUS)  # 270° = behind the Room (-Z)
	var root := Node3D.new()
	root.name = "Well_" + w["key"]
	root.position = at
	add_child(root)
	# A metal rim with a lit lip; the column inside is the well's level.
	var rim := MeshInstance3D.new()
	rim.mesh = CoreDressing._cyl(1.35, 1.5, 0.5, 24)
	rim.material_override = CoreDressing.dark_metal()
	rim.position.y = 0.25
	root.add_child(rim)
	var basin := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.05
	t.outer_radius = 1.3
	t.rings = 48
	basin.mesh = t
	basin.material_override = _glow(w["color"], 1.0)
	basin.position.y = 0.5
	basin.scale = Vector3(1.0, 0.4, 1.0)
	root.add_child(basin)
	var pool := MeshInstance3D.new()
	pool.mesh = CoreDressing._cyl(1.05, 1.05, 0.02, 24)
	pool.material_override = _glow(Color(w["color"]).darkened(0.7), 0.6)
	pool.position.y = 0.49
	root.add_child(pool)
	var column := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.35
	cyl.height = 1.0
	column.mesh = cyl
	var mat := _glow(w["color"], 2.2)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.75
	column.material_override = mat
	column.scale = Vector3(1, 0.05, 1)
	column.position.y = 0.025
	root.add_child(column)
	var lab := _label("%s\n—" % w["label"], 48)
	lab.position = Vector3(0.0, 2.2, 0.0)
	root.add_child(lab)
	_wells[w["key"]] = {"column": column, "label": lab, "def": w}


## Sets a well from a Fact holding a balance (wei, as a BigInt hex string or
## PackedInt64Array). Height is log-scaled; the label shows the token amount.
func set_well(key: String, f: Fact) -> void:
	if not _wells.has(key):
		return
	var w: Dictionary = _wells[key]
	var lab: Label3D = w["label"]
	var name: String = w["def"]["label"]
	if not f.has_value():
		lab.text = "%s\n%s" % [name, f.display()]
		_set_column(w["column"], 0.05)
		return
	var wei := BigInt.coerce(f.value)
	var tokens := TokenFormat.wei_to_tokens(wei)
	lab.text = "%s\n%s" % [name, tokens]
	var lg := BigInt.log10(wei) - 18.0  # log10(tokens)
	var h := 0.05 if is_inf(lg) else clampf(1.0 + (lg + 3.0) * 1.2, 0.2, 9.0)
	_set_column(w["column"], h)


func _set_column(col: MeshInstance3D, h: float) -> void:
	col.scale = Vector3(1.0, h, 1.0)
	col.position.y = h * 0.5


func _process(delta: float) -> void:
	_t += delta
	if heart:
		_pulse = maxf(0.0, _pulse - delta * 0.8)
		heart.position.y = 11.0 + 0.2 * sin(_t * 0.7)
	for i in range(_sparks.size() - 1, -1, -1):  # backwards: removal without a copy
		var sp: Dictionary = _sparks[i]
		sp["t"] += delta * 0.9
		var u: float = sp["t"]
		var n: MeshInstance3D = sp["node"]
		if u >= 1.0:
			n.queue_free()
			_sparks.remove_at(i)
			continue
		var a: Vector3 = sp["from"].lerp(sp["mid"], u)
		var b: Vector3 = sp["mid"].lerp(sp["to"], u)
		n.position = a.lerp(b, u)  # quadratic Bézier: up the pylon, then into the Heart
