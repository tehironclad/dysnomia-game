class_name BearFigure
extends Node3D
## A bear waking (WP 20.4, LEARNINGS §123; the rules in BearWake): on a HumanAvatar, the right paw traces its YI figure
## once while the same figure is drawn in the air before it in step (a hairline in her colour for the LAU), and its three
## notes sound at the bear; unread registers: one plain tone, no paw, no figure. Child of the avatar; frees itself.
## Your own (the territory) and others' (RemotePlayer, on the server's "arrive") wake the same way. Nothing is read or
## written here: the design is TardigradeBook's, at its block.

signal note(k: int)
signal finished

const FADE_S := 0.9
const DB := -6.0

static var _notes := {}  ## "tonic|step" → AudioStreamWAV (her 22 has 22 steps a tonic: a small cache)

var avatar: HumanAvatar
var p := {}
var tonic := Edo22.A1
var s := 0.0
var frozen := -1.0       ## tools: hold the wake at this many seconds (a still)
var _mesh: ImmediateMesh
var _mi: MeshInstance3D
var _mat: StandardMaterial3D
var _player: AudioStreamPlayer3D
var _u_last := -1.0


## Starts a wake on `av` (a plan from BearWake.plan; {} does nothing). Returns the node, or null.
static func start(av: HumanAvatar, plan: Dictionary, p_tonic: float, at_s: float = -1.0) -> BearFigure:
	if av == null or plan.is_empty() or not is_instance_valid(av):
		return null
	for c in av.get_children():
		if c is BearFigure:
			c.queue_free()  # one wake at a time
	var f := BearFigure.new()
	f.name = "BearFigure"
	f.avatar = av
	f.p = plan
	f.tonic = p_tonic
	f.frozen = at_s
	av.add_child(f)
	return f


static func note_wav(p_tonic: float, step: int) -> AudioStreamWAV:
	var k := "%.3f|%d" % [p_tonic, step]
	if not _notes.has(k):
		_notes[k] = BearWake.note_stream(p_tonic, step)
	return _notes[k]


func _ready() -> void:
	_player = AudioStreamPlayer3D.new()
	_player.bus = "SFX"
	_player.unit_size = 6.0
	_player.max_distance = 90.0
	_player.max_polyphony = 3
	_player.volume_db = DB
	_player.position = Vector3(0, 1.3, 0.3)
	add_child(_player)
	if String(p.get("kind", "")) == "tone":
		_play(BearWake.tone_stream(tonic))
		return
	var col: Color = Tardigrade.her_color(String(avatar.tardigrade.get("lau", ""))) if avatar.tardigrade.has("lau") else DeepFieldTheme.ICE
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.no_depth_test = false
	_mat.albedo_color = col.lightened(0.25)
	_mesh = ImmediateMesh.new()
	_mi = MeshInstance3D.new()
	_mi.mesh = _mesh
	_mi.material_override = _mat
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi)
	if frozen >= 0.0:
		s = frozen
		_step(0.0)


func _play(w: AudioStreamWAV) -> void:
	if DisplayServer.get_name() == "headless" or w == null:
		return
	if _player.playing:
		var extra := AudioStreamPlayer3D.new()  # a note still ringing: the next on its own player
		extra.bus = _player.bus
		extra.unit_size = _player.unit_size
		extra.max_distance = _player.max_distance
		extra.volume_db = DB
		extra.position = _player.position
		extra.stream = w
		add_child(extra)
		extra.play()
		extra.finished.connect(extra.queue_free)
		return
	_player.stream = w
	_player.play()


func _process(delta: float) -> void:
	if frozen >= 0.0:
		_step(0.0)  # held: the paw at its point every frame (the clip moves the arm back otherwise)
		return
	s += delta
	_step(delta)


func _step(_delta: float) -> void:
	if not is_instance_valid(avatar):
		queue_free()
		return
	if String(p.get("kind", "")) == "tone":
		if s > BearWake.TONE_S + 0.2:
			_end()
		return
	var u := BearWake.loop_u(s)
	var k := BearWake.note_between(_u_last, minf(u, 1.0)) if u >= 0.0 and frozen < 0.0 else -1
	if k >= 0:
		_play(note_wav(tonic, int(p["notes"][k])))
		note.emit(k)
	_u_last = minf(u, 1.0) if u >= 0.0 else -1.0
	var w := BearWake.paw_weight(s)
	avatar.paw_w = w
	avatar.paw_target = BearWake.paw_point(BearWake.figure(p, clampf(u, 0.0, 1.0)))
	_draw(clampf(u, 0.0, 1.0) if u >= 0.0 else 0.0)
	var end_s := BearWake.PAW_IN_S * 2.0 + BearWake.LOOP_S
	if s > end_s:
		_mat.albedo_color.a = clampf(1.0 - (s - end_s) / FADE_S, 0.0, 1.0)
		if s > end_s + FADE_S:
			_end()


## The figure so far, before the bear (avatar space), and a bright point where the paw is now.
func _draw(u: float) -> void:
	_mesh.clear_surfaces()
	if u <= 0.0:
		return
	var n := maxi(2, int(240.0 * u))
	_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in n + 1:
		_mesh.surface_add_vertex(BearWake.show_point(BearWake.figure(p, u * i / n)))
	_mesh.surface_end()
	var at := BearWake.show_point(BearWake.figure(p, u))
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for d in [Vector3(0.05, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.05)]:
		_mesh.surface_add_vertex(at - d)
		_mesh.surface_add_vertex(at + d)
	_mesh.surface_end()


func _end() -> void:
	if is_instance_valid(avatar):
		avatar.paw_w = 0.0
	finished.emit()
	queue_free()
