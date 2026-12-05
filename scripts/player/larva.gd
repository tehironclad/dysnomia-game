class_name Larva
extends Node3D
## Her YUE-bound larva (WP 12.9, 2026-12-05; study item 2). Her Principia plate 33, "[LARVA-33] ANIMATRONIC LARVA (YUE):
## Aurelia-Ephyra strobilata, 8-Armed Pulsing Strobila-Ephyra Larva", prints a lifetime growth E0 → E1 → E2 → E3 → E4
## → E5 (ROM), with counters 64 → 16 → 4 → 2 → 0, and is drawn, like every plate of hers, in beads of water along
## curves (cyan arms with magenta tips round a pale gold core).
##
## Here it is your companion: it floats at your shoulder once your YUE exists, and grows a stage at real thresholds of
## your YUE mints (PlayerRecord.reactions, read from the logs; a scan that stopped early is a floor, so a stage is only
## ever claimed, never guessed). The thresholds are ours, on her fourfold steps: 0, 1, 4, 16, 64, 256 mints. It shows
## only on your own avatar (others' mint counts would need their logs read). One MultiMesh of beads and a core.

const STAGES := [0, 1, 4, 16, 64, 256]  ## mints for E0…E5 (ours, her ×4 steps)
const ARMS := [0, 2, 4, 6, 8, 8]  ## arms per stage (the ephyra's eight at E4)
const BEADS := 9  ## beads per arm
const CYAN := Color("#5ee9f5")
const MAGENTA := Color("#ec4ed0")
const CORE := Color("#ffe6a8")
const AT := Vector3(-0.75, 2.05, -0.2)  ## by the wearer's right shoulder (the avatar faces +Z, its right is −X)

var stage := -1  ## -1: none (no YUE, or nothing read)
var _preview := -1  ## screenshot.gd --larva=N (PREVIEW, tool runs only)
var _beads: MultiMesh
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _t := 0.0
var _home := Vector3.ZERO
var _pos := Vector3.ZERO


## Pure: the stage for a mint count (null = not read → -1); `complete` false means the count is a floor.
static func stage_for(mints, has_yue: bool) -> int:
	if not has_yue or mints == null:
		return -1
	var s := 0
	for i in STAGES.size():
		if int(mints) >= STAGES[i]:
			s = i
	return s


## Pure: mints still to the next stage, or -1 at E5.
static func to_next(mints: int) -> int:
	for t in STAGES:
		if mints < t:
			return t - mints
	return -1


## Pure: the identity card's line. "—" until the record is read; a stopped scan says "at least".
static func describe(mints, complete: bool, has_yue: bool, block: int) -> String:
	if not has_yue:
		return "larva  — (it hatches with your YUE)"
	if mints == null:
		return "larva  —"
	var s := stage_for(mints, true)
	var n := to_next(int(mints))
	return "larva  E%d%s · %s%d YUE mints%s, block %d" % [s, " (ROM)" if s == 5 else "", "" if complete else "at least ",
		int(mints), (" · %d to E%d" % [n, s + 1]) if n > 0 else "", block]


func _ready() -> void:
	var bead := SphereMesh.new()
	bead.radius = 0.028
	bead.height = 0.056
	bead.radial_segments = 8
	bead.rings = 4
	_beads = MultiMesh.new()
	_beads.transform_format = MultiMesh.TRANSFORM_3D
	_beads.use_colors = true
	_beads.mesh = bead
	_beads.instance_count = 8 * BEADS
	_beads.visible_instance_count = 0
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _beads
	mmi.material_override = bm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_core = MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.07
	cm.height = 0.12
	_core.mesh = cm
	var core_m := StandardMaterial3D.new()
	core_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_m.albedo_color = CORE
	_core.material_override = core_m
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	_ring = MeshInstance3D.new()  # E5: her ROM ring
	var tm := TorusMesh.new()
	tm.inner_radius = 0.3
	tm.outer_radius = 0.33
	_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(MAGENTA, 0.9)
	_ring.material_override = rm
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	top_level = true  # it trails its owner a little instead of being welded to them
	if Levels.tool_run():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--larva="):
				_preview = clampi(int(a.substr(8)), 0, STAGES.size() - 1)
	set_stage(stage)


func set_stage(s: int) -> void:
	if _preview >= 0:
		s = _preview  # a tool's PREVIEW (--larva=N): never in play
	stage = s
	visible = s >= 0
	if _core == null:
		return
	_ring.visible = s >= 5
	_core.scale = Vector3.ONE * (0.8 + 0.12 * maxi(s, 0))


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var owner3d := get_parent() as Node3D
	if owner3d:
		_home = owner3d.global_transform * AT
		_pos = _pos.lerp(_home, clampf(delta * 3.0, 0.0, 1.0)) if _pos != Vector3.ZERO else _home
		global_position = _pos + Vector3(0, sin(_t * 1.7) * 0.06, 0)
		global_rotation = Vector3(0, owner3d.global_rotation.y + _t * 0.4, 0)
	_core.position = Vector3.ZERO
	_ring.rotation = Vector3(PI * 0.5 + sin(_t * 0.7) * 0.2, 0, 0)
	# The arms: beads along curves that pulse (her strobila), cyan to magenta at the tips.
	var n: int = ARMS[clampi(stage, 0, ARMS.size() - 1)]
	var reach := 0.12 + 0.05 * maxi(stage, 0)
	var k := 0
	for a in n:
		var ang := TAU * a / maxf(n, 1)
		var pulse := sin(_t * 2.6 + a * 0.8) * 0.35
		for b in BEADS:
			var u := float(b + 1) / BEADS
			var r := reach * u
			var lift := sin(u * PI) * (0.06 + 0.05 * pulse) - u * u * 0.04
			var bend := ang + u * pulse * 0.6
			var p := Vector3(cos(bend) * r, lift, sin(bend) * r)
			var sz := lerpf(1.0, 0.6, u) * (1.2 if b == BEADS - 1 else 1.0)
			_beads.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * sz), p))
			_beads.set_instance_color(k, CYAN.lerp(MAGENTA, u * u))
			k += 1
	_beads.visible_instance_count = k
