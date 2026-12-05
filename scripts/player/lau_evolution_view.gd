class_name LauEvolutionView
extends Node3D
## Her YI → LAU → tardigrade timeline in the world (LauEvolution): your LAU's three curves hang in the dark at chest
## height and turn at her camera's rate while the YI Lissajous becomes the LAU's hypotrochoid; in her last stage the
## lines fade as the body forms. Used in the Nothing when the forge's LAU is read for the first time this visit.
## Lines in her colour for the LAU, going to the cuticle as the morph runs (ours, as the tile).

signal finished

const N := 300
const CUTICLE := Color("#e9e1cf")

var seconds := 12.0
var size_m := 1.7
var t_fixed := -1.0  ## previews: hold one point of the timeline
var _des := {}
var _secs := 0.0
var _mesh := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()
var _done := false


func _init() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.no_depth_test = false
	mi.material_override = _mat
	add_child(mi)


## Starts the timeline for a Tardigrade design.
func play(des: Dictionary, secs: float = 12.0) -> void:
	_des = des
	seconds = secs
	_secs = 0.0
	_done = false
	_rebuild(0.0)


func t_now() -> float:
	return t_fixed if t_fixed >= 0.0 else clampf(_secs / seconds, 0.0, 1.0)


func _process(delta: float) -> void:
	if _des.is_empty():
		return
	_secs += delta
	var t := t_now()
	_rebuild(t)
	if t >= 1.0 and not _done and t_fixed < 0.0:
		_done = true
		finished.emit()


func _rebuild(t: float) -> void:
	_mesh.clear_surfaces()
	if _des.is_empty():
		return
	var m := LauEvolution.morph(t)
	var fade := 1.0 - clampf((t - 0.92) / 0.08, 0.0, 1.0)  # the lines give way to the body at the very end
	var her: Color = _des.get("color", Color.WHITE)
	var reach := float(_des["R"]) - float(_des["r"]) + float(_des["d"]) * 1.3
	var k := size_m * 0.5 / maxf(LauEvolution.YI_AMP * (1.0 - m) + reach * m, 1.0)
	var breathe := LauEvolution.breathe(_des, _secs) if LauEvolution.warp(t) > 0.0 else 1.0
	# Her camera turns round the curve; here the curve turns (yaw at her rate, her pitch as a tilt).
	var cam := LauEvolution.camera(t if t_fixed < 0.0 else t_fixed)
	rotation = Vector3(float(cam["pitch"]) * 0.5, float(cam["yaw"]) * 0.35, 0.0)
	for layer in 3:
		var pts := LauEvolution.points(_des, t, layer, N)
		var a := (0.55 if layer != 1 else 1.0) * fade
		var c := her.lerp(CUTICLE, m * 0.7)
		_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _mat)
		for i in pts.size() + 1:
			var p: Vector3 = pts[i % pts.size()] * breathe
			_mesh.surface_set_color(Color(c.r, c.g, c.b, a))
			# Her plane (x, y) stands upright; her z (80 cos 5θ) is depth.
			_mesh.surface_add_vertex(Vector3(p.x, p.y, p.z * 0.6) * k)
		_mesh.surface_end()
