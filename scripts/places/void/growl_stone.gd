class_name GrowlStone
extends Node3D
## The growl stone (WP 26.7, LEARNINGS §161): a standing stone on the Void's platform where bears growl aloud. Its face
## carries the lesson of the hour (one of the Growl Teacher's nine, by the head block: `lesson_at`, the same for everyone;
## "—" while the head is unread); two plinths either side are for a duet's pair. Use opens the Growl Teacher on that
## lesson with "Growl aloud here": your bear growls where it stands and, over the game server, everyone in the Void hears
## it at your bear (NetGrowl). Two of you growling the same lesson within NetGrowl.DUET_S, both passing, is a duet: the ring
## at its foot lights and the feed says so. The board lists what was heard here, newest first (this visit).
## The stone, the plinths and the hour are ours; the lessons and their sound are Maria's (growl_teacher.html).

const HOUR_BLOCKS := 360               ## a lesson an hour at the chain's ≈ 10 s blocks
const REACH := 2.6
const PLINTH_DX := 1.7
const KEEP := 4

var lesson := -1                       ## the lesson of the hour (−1: the head unread)
var heard: Array = []                  ## [{n, lesson, acc, duet: bool}] newest first
var duet_line := ""
var _face: Label3D
var _board: Label3D
var _ring_mat: StandardMaterial3D
var _flash := 0.0
var _poll := 0.0


## Pure: the lesson of the hour at block `head` (−1 unread).
static func lesson_at(head: int) -> int:
	if head < 0:
		return -1
	return (head / HOUR_BLOCKS) % GrowlLessons.LESSONS.size()


func build() -> void:
	name = "GrowlStone"
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color("#5a4d6e")
	rock.roughness = 0.85
	rock.metallic = 0.1
	rock.emission_enabled = true  # the Void has no sun: the stone keeps a faint glow of its own
	rock.emission = Color("#3a2440")
	rock.emission_energy_multiplier = 0.6
	var stone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.7
	cm.height = 2.7
	cm.radial_segments = 6
	cm.rings = 1
	stone.mesh = cm
	stone.material_override = rock
	stone.position.y = 1.35
	stone.rotation.y = 0.3
	add_child(stone)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.65
	sh.height = 2.7
	cs.shape = sh
	cs.position.y = 1.35
	body.add_child(cs)
	add_child(body)
	var seam := MeshInstance3D.new()  # a lit seam up its face, where the growl comes out
	var sm := BoxMesh.new()
	sm.size = Vector3(0.05, 2.2, 0.02)
	seam.mesh = sm
	var seam_m := StandardMaterial3D.new()
	seam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seam_m.albedo_color = GrowlPanel.ACCENT
	seam.material_override = seam_m
	seam.position = Vector3(0, 1.25, 0.6)
	seam.rotation.x = -0.1
	add_child(seam)
	var glow := OmniLight3D.new()
	glow.light_color = GrowlPanel.ACCENT
	glow.light_energy = 1.4
	glow.omni_range = 4.5
	glow.shadow_enabled = false
	glow.position = Vector3(0, 1.6, 1.4)
	add_child(glow)
	_face = Label3D.new()
	_face.font = DeepFieldTheme.display_font()
	_face.font_size = 34
	_face.pixel_size = 0.0042
	_face.outline_size = 8
	_face.outline_modulate = Color(0, 0, 0, 0.9)
	_face.modulate = GrowlPanel.ACCENT.lerp(Color.WHITE, 0.25)
	_face.position = Vector3(0, 2.0, 0.66)
	_face.width = 420.0
	_face.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_face)
	for sx in [-1.0, 1.0]:
		var pl := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.38
		pm.bottom_radius = 0.44
		pm.height = 0.22
		pl.mesh = pm
		pl.material_override = rock
		pl.position = Vector3(sx * PLINTH_DX, 0.11, 0.9)
		add_child(pl)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.25
	tm.outer_radius = 2.35
	tm.rings = 48
	ring.mesh = tm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = GrowlPanel.ACCENT.darkened(0.5)
	ring.material_override = _ring_mat
	ring.position = Vector3(0, 0.03, 0.5)
	add_child(ring)
	_board = Label3D.new()
	_board.font = DeepFieldTheme.mono_font()
	_board.font_size = 26
	_board.pixel_size = 0.0038
	_board.outline_size = 8
	_board.outline_modulate = Color(0, 0, 0, 0.85)
	_board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_board.modulate = Color("#ffe3f0")
	_board.position = Vector3(0, 3.2, 0)
	add_child(_board)
	_refresh()


## A growl heard in the Void (Net.growl_heard, cleaned and named), or your own that stayed on this computer.
func hear(n: String, lesson_id: String, acc: int, partner: Dictionary = {}) -> void:
	heard.push_front({"n": n, "lesson": lesson_id, "acc": acc, "duet": not partner.is_empty()})
	if heard.size() > KEEP:
		heard.resize(KEEP)
	if not partner.is_empty():
		duet_line = "DUET · %s & %s · %s %d %%" % [String(partner.get("n", "")), n, NetGrowl.title(lesson_id), mini(acc, int(partner.get("acc", 0)))]
		_flash = 4.0
	_refresh()


func _refresh() -> void:
	if _face == null:
		return
	_face.text = "GROWL STONE\nthis hour: %s" % (String(GrowlLessons.LESSONS[lesson]["title"]) if lesson >= 0 else "—")
	var lines: Array = []
	if duet_line != "":
		lines.append(duet_line)
	for h in heard:
		lines.append("%s%s · %s %d %%" % ["♫ " if h["duet"] else "", h["n"], NetGrowl.title(String(h["lesson"])), int(h["acc"])])
	if lines.is_empty():
		lines.append("Two of you, one lesson, within %d s, both ≥ %d %%: a duet." % [int(NetGrowl.DUET_S), GrowlLessons.PASS])
	_board.text = "\n".join(lines)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 5.0
		var chain := get_node_or_null("/root/Chain")
		var head: int = int(chain.get("head_block")) if chain != null and chain.get("head_block") != null else -1
		var l := lesson_at(head)
		if l != lesson:
			lesson = l
			_refresh()
	_flash = maxf(0.0, _flash - delta)
	_ring_mat.albedo_color = GrowlPanel.ACCENT.darkened(0.5).lerp(Color.WHITE, clampf(_flash, 0.0, 1.0) * (0.6 + 0.4 * sin(_flash * 12.0)))


## Where the duet's pair stand (world): the plinths.
func plinth(k: int) -> Vector3:
	return global_transform * Vector3(-PLINTH_DX if k == 0 else PLINTH_DX, 0.0, 0.9)
