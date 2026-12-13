class_name PostWall
extends Node3D
## Her HOUDINI MAIL wall (WP 20.10, LEARNINGS §126; rules in PostBoxes): 704 brass box doors in her 11 strata of 64, in two
## banks of 32 either side of the post office's front door (read left to right from inside: slots 1–32 on the left bank,
## 33–64 on the right). One MultiMesh for the doors, one for their keyholes; your box is lit apart (gold with letters,
## a dim lavender when read and quiet), every other box dark: unread is dark, never "empty". Over the left bank her
## heading and your box's lines; over the right bank the till (Till.board_text). Built facing −Z (into the hall); its
## z = 0 is 6 cm in front of the wall it hangs on.

const TILL_ROWS := 4  ## the till board's rows (the rest: "… and N more"; all of them in the Venue's "The till…")
const PITCH := 0.1875      ## m a box (6 m a bank / 32)
const DOOR := 0.17
const BANK_X0 := 1.5       ## inner edge of each bank (the doorway is ±1.1)
const Y0 := 0.62           ## the lowest stratum's bottom
const BRASS := Color(0.42, 0.33, 0.18)
const GOLD := Color("#e7c36b")
const LAVENDER := Color("#c9b8ea")

var model: Dictionary = {}      ## PostBoxes.open(…)
var _doors: MultiMeshInstance3D
var _holes: MultiMeshInstance3D
var _mine: MeshInstance3D
var _mine_mat: StandardMaterial3D
var _mine_label: Label3D
var _box_board: Label3D
var _till_board: Label3D
var _t := 0.0


func build() -> void:
	for side in [1.0, -1.0]:
		_cabinet(side)
	_doors = _multi(BoxMesh.new(), Vector3(DOOR, DOOR, 0.02), _mat(BRASS, 0.5, 0.35))
	_holes = _multi(BoxMesh.new(), Vector3(0.022, 0.05, 0.012), _mat(Color(0.04, 0.03, 0.05), 0.6, 0.2))
	for n in PostBoxes.BOXES:
		var p := box_pos(n)
		_doors.multimesh.set_instance_transform(n, Transform3D(Basis(), p))
		_holes.multimesh.set_instance_transform(n, Transform3D(Basis(), p + Vector3(0.05, -0.02, -0.014)))
	_mine_mat = StandardMaterial3D.new()
	_mine_mat.emission_enabled = true
	_mine_mat.albedo_color = GOLD
	_mine_mat.emission = GOLD
	_mine_mat.emission_energy_multiplier = 1.4
	var bm := BoxMesh.new()
	bm.size = Vector3(DOOR + 0.006, DOOR + 0.006, 0.028)
	_mine = MeshInstance3D.new()
	_mine.name = "YourBox"
	_mine.mesh = bm
	_mine.material_override = _mine_mat
	_mine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mine.visible = false
	add_child(_mine)
	_mine_label = _label("", 22, Vector3.ZERO, GOLD.lightened(0.3), 0.0032)
	_mine_label.visible = false
	# Her strata, numbered at the outer ends of the banks.
	for s in PostBoxes.STRATA:
		var y := Y0 + (PostBoxes.STRATA - 1 - s) * PITCH + PITCH * 0.5
		_label(str(s + 1), 16, Vector3(BANK_X0 + 32 * PITCH + 0.12, y, -0.03), BRASS.lightened(0.5), 0.0035)
		_label(str(s + 1), 16, Vector3(-(BANK_X0 + 32 * PITCH + 0.12), y, -0.03), BRASS.lightened(0.5), 0.0035)
	# Her heading over the left bank (as read from inside: +X), your box's lines under it.
	var top := Y0 + PostBoxes.STRATA * PITCH
	_label("HOUDINI MAIL 0x0770", 44, Vector3(BANK_X0 + 16 * PITCH, top + 0.42, -0.03), GOLD.lightened(0.2), 0.005, true)
	_label("704 BOXES · 11 STRATA × 64 · 768 REG", 22, Vector3(BANK_X0 + 16 * PITCH, top + 0.2, -0.03), BRASS.lightened(0.55), 0.004)
	_box_board = _board(Vector3(BANK_X0 + 16 * PITCH, top + 1.95, -0.03))
	_label("THE TILL", 44, Vector3(-(BANK_X0 + 16 * PITCH), top + 0.42, -0.03), GOLD.lightened(0.2), 0.005, true)
	_label("withdrawals from this QING, from its own logs", 22, Vector3(-(BANK_X0 + 16 * PITCH), top + 0.2, -0.03), BRASS.lightened(0.55), 0.004)
	_till_board = _board(Vector3(-(BANK_X0 + 16 * PITCH), top + 1.95, -0.03))
	show_model({})
	set_till("THE TILL\nreading the QING's Withdrawal logs…")


## Box n's centre in the wall's frame (x across, y up; the cabinet's face at z −0.025, the doors just proud of it).
static func box_pos(n: int) -> Vector3:
	var c := PostBoxes.cell(n)
	var col := c.x
	var x: float
	if col < 32:
		x = BANK_X0 + 32 * PITCH - (col * PITCH + PITCH * 0.5)  # the left bank from inside is +X; slot 1 at its outer end
	else:
		x = -(BANK_X0 + (col - 32) * PITCH + PITCH * 0.5)
	var y := Y0 + (PostBoxes.STRATA - 1 - c.y) * PITCH + PITCH * 0.5
	return Vector3(x, y, -0.035)


func show_model(m: Dictionary) -> void:
	model = m
	var box := int(m.get("box", -1))
	var glow := PostBoxes.glow_of(box, m)
	_mine.visible = glow > 0
	_mine_label.visible = box >= 0
	if box >= 0:
		var p := box_pos(box)
		_mine.position = p + Vector3(0, 0, -0.006)
		_mine_label.position = p + Vector3(0, PITCH * 0.5 + 0.09, -0.04)
		var n := (m.get("letters", []) as Array).size() + int(m.get("more", 0))
		_mine_label.text = "№ %d%s" % [box, (" · %d letter%s" % [n, "" if n == 1 else "s"]) if glow == 2 else ""]
		_mine_label.modulate = GOLD.lightened(0.3) if glow == 2 else LAVENDER
	var col := GOLD if glow == 2 else LAVENDER
	_mine_mat.albedo_color = col
	_mine_mat.emission = col
	_mine_mat.emission_energy_multiplier = 1.4 if glow == 2 else 0.35
	var lines: Array = [PostBoxes.status_line(m)]
	for l in (m.get("letters", []) as Array).slice(0, 4):
		lines.append("  " + PostBoxes.letter_line(l))
	if box >= 0:
		lines.append("Use here to open it (%s)." % PostBoxes.label(box))
	_box_board.text = "\n".join(lines)


func set_till(text: String) -> void:
	_till_board.text = text


func _process(delta: float) -> void:
	if _mine == null or not _mine.visible or PostBoxes.glow_of(int(model.get("box", -1)), model) != 2:
		return
	_t += delta
	_mine_mat.emission_energy_multiplier = 1.1 + 0.5 * (0.5 + 0.5 * sin(_t * 2.4))


func _cabinet(side: float) -> void:
	var w := 32 * PITCH + 0.16
	var h := PostBoxes.STRATA * PITCH + 0.16
	var cx := side * (BANK_X0 + 16 * PITCH)
	var cy := Y0 + PostBoxes.STRATA * PITCH * 0.5
	GamesPlace.box(self, Vector3(w, h, 0.05), Vector3(cx, cy, 0.0), _mat(Color(0.1, 0.08, 0.07), 0.7, 0.3))
	for dy in [-h * 0.5, h * 0.5]:
		GamesPlace.box(self, Vector3(w + 0.04, 0.03, 0.06), Vector3(cx, cy + dy, -0.02), GamesPlace.glow(GOLD, 0.9))


func _multi(mesh: BoxMesh, size: Vector3, mat: Material) -> MultiMeshInstance3D:
	mesh.size = size
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = PostBoxes.BOXES
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _board(at: Vector3) -> Label3D:
	GamesPlace.box(self, Vector3(6.1, 1.9, 0.04), at + Vector3(0, -0.35, 0.03), GamesPlace.mat(Color(0.07, 0.05, 0.1), 0.6))
	var l := Label3D.new()
	l.font = DeepFieldTheme.mono_font()
	l.font_size = 28
	l.pixel_size = 0.0048
	l.modulate = Color(1, 1, 1, 0.94)
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.width = 1200.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = at + Vector3(2.95, 0.5, 0.0)
	l.rotation.y = PI
	add_child(l)
	return l


func _label(text: String, size: int, at: Vector3, col: Color, px: float, display := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = DeepFieldTheme.display_font() if display else DeepFieldTheme.mono_font()
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0.04, 0.02, 0.08, 0.9)
	l.position = at
	l.rotation.y = PI
	add_child(l)
	return l
