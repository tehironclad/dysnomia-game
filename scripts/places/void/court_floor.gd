class_name CourtFloor
extends Node3D
## The Court's dance floor (WP 26.5, LEARNINGS §159): the clockwork bears' dance (BearDance) played in the world. A glass
## stage at the platform's level runs from the bears' dais to the platform; on it four lanes of tiles, one a singing bear
## (BearDance.LANES: Juror 1, Witness A, Witness B, Juror 2, left to right as they sit), each lane in its bear's colour.
## A note leaves its bear and slides down its lane to the strike line on the platform, where the dancers stand; the lane's
## tiles light as it passes. A strike flashes the lane's pad and the bear bobs, its key spinning (AuncientCourt.strike).
## A child of the Court (its local units: the Court is scaled); `floor_y` = the platform's level in them.
## The stage, the tiles and where the lanes run are ours; the bears, their colours and their pitches are Maria's.

const LANE_X := [-1.65, -0.55, 0.55, 1.65]
const LANE_W := 0.92
const HEAD_Z := -1.5      ## where a note leaves (in front of the dais)
const LINE_Z := 2.25      ## the strike line (on the platform)
const STAND_Z := 2.95     ## where the dancers stand
const TILES := 8
const LOOK_S := 2.0       ## a note is on its lane this long before the line
const MAX_NOTES := 48

var floor_y := 0.0
var court: AuncientCourt
var _tiles: MultiMeshInstance3D
var _notes: MultiMeshInstance3D
var _pads: Array = []     ## MeshInstance3D, one a lane
var _pad_mats: Array = []
var _keys: Array = []     ## Label3D over each pad: its key
var _judge: Label3D
var _flash := [0.0, 0.0, 0.0, 0.0]
var _idle_t := 0.0
var showing := false


static func lane_color(i: int) -> Color:
	return Color(String(AuncientCourt.BEARS[BearDance.LANES[i]]["color"]))


## Pure: a note's place along its lane (local z) `ahead` seconds before the line; < HEAD_Z means not on the floor yet.
static func note_z(ahead: float) -> float:
	return LINE_Z - ahead / LOOK_S * (LINE_Z - HEAD_Z)


## Pure: where dancer k of n stands (local x): one in the middle, two over their two lanes each.
static func stand_x(k: int, n: int) -> float:
	if n <= 1:
		return 0.0
	return -1.1 if k == 0 else 1.1


func build(p_court: AuncientCourt) -> void:
	court = p_court
	floor_y = -court.position.y / maxf(court.scale.y, 0.01)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.16, 0.12, 0.3, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.6
	glass.roughness = 0.15
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.22, 0.6)
	glass.emission_energy_multiplier = 0.25
	var stage := MeshInstance3D.new()
	stage.name = "Stage"
	var bm := BoxMesh.new()
	bm.size = Vector3(4.6, 0.08, LINE_Z - HEAD_Z + 0.6)
	stage.mesh = bm
	stage.material_override = glass
	stage.position = Vector3(0, floor_y - 0.06, (HEAD_Z + LINE_Z) * 0.5 - 0.1)
	add_child(stage)
	# The lanes' tiles: one MultiMesh, a colour each, lit as notes pass.
	var tile_mat := StandardMaterial3D.new()
	tile_mat.vertex_color_use_as_albedo = true
	tile_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tile_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tm := BoxMesh.new()
	var tile_len := (LINE_Z - HEAD_Z) / TILES
	tm.size = Vector3(LANE_W - 0.08, 0.02, tile_len - 0.06)
	tm.material = tile_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tm
	mm.instance_count = 4 * TILES
	for i in 4:
		for k in TILES:
			mm.set_instance_transform(i * TILES + k, Transform3D(Basis(), Vector3(LANE_X[i], floor_y - 0.005, HEAD_Z + tile_len * (k + 0.5))))
			mm.set_instance_color(i * TILES + k, Color(lane_color(i), 0.1))
	_tiles = MultiMeshInstance3D.new()
	_tiles.name = "Tiles"
	_tiles.multimesh = mm
	add_child(_tiles)
	# The notes: slabs in their bear's colour.
	var note_mat := StandardMaterial3D.new()
	note_mat.vertex_color_use_as_albedo = true
	note_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var nm := BoxMesh.new()
	nm.size = Vector3(LANE_W - 0.12, 0.1, 0.26)
	nm.material = note_mat
	var nmm := MultiMesh.new()
	nmm.transform_format = MultiMesh.TRANSFORM_3D
	nmm.use_colors = true
	nmm.mesh = nm
	nmm.instance_count = MAX_NOTES
	nmm.visible_instance_count = 0
	_notes = MultiMeshInstance3D.new()
	_notes.name = "Notes"
	_notes.multimesh = nmm
	add_child(_notes)
	# The strike line: a pad a lane, its key over it.
	for i in 4:
		var pad := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(LANE_W - 0.04, 0.04, 0.34)
		pad.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = lane_color(i).darkened(0.4)
		m.emission_enabled = true
		m.emission = lane_color(i)
		m.emission_energy_multiplier = 0.4
		pad.material_override = m
		pad.position = Vector3(LANE_X[i], floor_y + 0.02, LINE_Z)
		add_child(pad)
		_pads.append(pad)
		_pad_mats.append(m)
		var k := Label3D.new()
		k.font = DeepFieldTheme.mono_font()
		k.font_size = 40
		k.pixel_size = 0.006
		k.outline_size = 8
		k.outline_modulate = Color(0, 0, 0, 0.85)
		k.modulate = lane_color(i).lerp(Color.WHITE, 0.4)
		k.rotation.x = -PI * 0.5
		k.position = Vector3(LANE_X[i], floor_y + 0.05, LINE_Z + 0.42)
		k.visible = false
		add_child(k)
		_keys.append(k)
	_judge = Label3D.new()
	_judge.font = DeepFieldTheme.display_font()
	_judge.font_size = 54
	_judge.pixel_size = 0.008
	_judge.outline_size = 10
	_judge.outline_modulate = Color(0, 0, 0, 0.85)
	_judge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_judge.position = Vector3(0, floor_y + 1.5, HEAD_Z + 0.6)
	_judge.text = ""
	add_child(_judge)


## The keys over the pads (the controls of whoever plays here; "" = none shown).
func set_keys(keys: Array) -> void:
	for i in 4:
		var k: Label3D = _keys[i]
		k.text = String(keys[i]) if i < keys.size() else ""
		k.visible = k.text != ""


## A strike on lane `i` ("" = nothing there): the pad flashes, and a hit makes its bear bob and wind.
func strike(i: int, judge: String) -> void:
	if i < 0 or i > 3:
		return
	_flash[i] = 1.0
	if judge != "" and court:
		court.strike(BearDance.LANES[i])


## Draws a run: its notes at song time `now`, the last word (PERFECT / GOOD / MISS), whose lanes are whose (`mine`: lane
## indexes this player strikes; [] = all; the others' pads dim).
func show_run(sim: BearDance, now: float, word: String, mine: Array = []) -> void:
	showing = true
	var mm := _notes.multimesh
	var n := 0
	var lit := []
	lit.resize(4 * TILES)
	lit.fill(0.0)
	var tile_len := (LINE_Z - HEAD_Z) / TILES
	for note in sim.notes:
		if n >= MAX_NOTES:
			break
		if String(note.judged) != "":
			continue
		var ahead := float(note.t) - now
		if ahead > LOOK_S or ahead < -0.25:
			continue
		var i := int(note.lane)
		var z := note_z(ahead)
		mm.set_instance_transform(n, Transform3D(Basis(), Vector3(LANE_X[i], floor_y + 0.06, z)))
		mm.set_instance_color(n, lane_color(i).lerp(Color.WHITE, 0.25))
		n += 1
		var k := clampi(int((z - HEAD_Z) / tile_len), 0, TILES - 1)
		lit[i * TILES + k] = 1.0
	mm.visible_instance_count = n
	var tmm := _tiles.multimesh
	for i in 4:
		var dim := 1.0 if mine.is_empty() or i in mine else 0.45
		for k in TILES:
			var a: float = (0.12 + 0.75 * float(lit[i * TILES + k]) + 0.25 * _flash[i]) * dim
			tmm.set_instance_color(i * TILES + k, Color(lane_color(i), a))
		(_pad_mats[i] as StandardMaterial3D).emission_energy_multiplier = (0.5 + 3.0 * _flash[i]) * dim
	_judge.text = word
	_judge.modulate = Color("#7dffb0") if word == "PERFECT" else (Color("#ffd27a") if word == "GOOD" else Color("#ff8a8a"))


func clear() -> void:
	showing = false
	_notes.multimesh.visible_instance_count = 0
	_judge.text = ""
	set_keys([])


func _process(delta: float) -> void:
	for i in 4:
		_flash[i] = maxf(0.0, _flash[i] - delta * 4.0)
	if showing:
		return
	# Idle: the tiles breathe with the Court's hum, the leading bear's lane a little brighter.
	_idle_t += delta
	var tmm := _tiles.multimesh
	var lead := AuncientCourt.speaker_at(_idle_t)
	for i in 4:
		var on: bool = BearDance.LANES[i] == lead
		for k in TILES:
			var a := 0.08 + (0.18 * (0.5 + 0.5 * sin(_idle_t * 2.0 - k * 0.6)) if on else 0.0)
			tmm.set_instance_color(i * TILES + k, Color(lane_color(i), a))


## The camera over the dancers' shoulders, looking down the lanes at the bears (world).
func view() -> Transform3D:
	var eye := global_transform * Vector3(0.0, floor_y + 2.6, STAND_Z + 3.4)
	var at := global_transform * Vector3(0.0, floor_y + 0.5, HEAD_Z - 0.4)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)


## Where dancer k of n stands (world), and the point they face (the Judge).
func stand(k: int, n: int) -> Vector3:
	return global_transform * Vector3(stand_x(k, n), floor_y, STAND_Z)


func facing() -> Vector3:
	return global_transform * Vector3(0.0, floor_y, HEAD_Z - 1.5)
