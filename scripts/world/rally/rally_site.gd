class_name RallySite
extends Node3D
## Regolith Rally at the vehicle pad (RallyPlan; LEARNINGS §61): drive through the start arch and press Use to start.
## Each checkpoint stands as a beam of light you can see across the land (the next bright, the one after faint), with
## its name and distance on the compass; through every one in order and home through the arch. A timer, a chime at
## each checkpoint, your best per vehicle on this machine, a fanfare for a new one. Free, nothing on chain. Getting out
## abandons the run. Your best run drives again beside you as a ghost, with your split against it at each checkpoint
## (RallyGhost).

signal changed  ## the next checkpoint moved (the compass refreshes)
signal finished(ms: int, kind: String)  ## a run home through the arch (an expedition may want one)

const ARCH_W := 10.0
const ARCH_H := 6.5
const REACH := 14.0
const BEAM_H := 90.0

var qing := ""
var running := false
var cps: Array = []          ## RallyPlan.course: [{name, at}] Core-relative
var idx := 0
var _t_ms := 0.0
var _splits: Array = []
var _garage: GarageSite
var _core: Node3D
var _hud
var _player: Node3D
var _h: Callable             ## Core-relative (x, z) → height (Core-relative)
var _start := Vector2.ZERO   ## the arch, Core-relative
var _arch_label: Label3D
var _beams: Array = []       ## [root] per checkpoint
var _timer: Label
var _layer: CanvasLayer
var _howto: GameHowto
var _near := false
var _course_key := ""
var _rec := PackedFloat32Array()  ## this run's path (RallyGhost samples)
var _ghost: Dictionary = {}       ## the kept ghost for this course and vehicle, {} none
var _ghost_node: Node3D
var _ghost_body: Node3D
var _last_split := ""


func setup(p_qing: String, garage: GarageSite, core: Node3D, hud, player: Node3D, height_fn: Callable, places: Array) -> void:
	name = "RallySite"
	qing = p_qing
	_garage = garage
	_core = core
	_hud = hud
	_player = player
	_h = height_fn
	var pad := Vector2(garage.global_position.x - core.global_position.x, garage.global_position.z - core.global_position.z)
	var out := pad.normalized() if pad.length() > 1.0 else Vector2(0, 1)
	_start = pad + out * (GarageSite.RADIUS + 9.0)
	cps = RallyPlan.course(_start, places)
	_course_key = RallyGhost.course_key(cps)
	_build_arch(out)
	for i in cps.size() - 1:
		_beams.append(_build_beam(i))
	_show_beams()
	garage.driving_changed.connect(func(on): if not on and running: _abandon("you got out"))
	_layer = CanvasLayer.new()
	_layer.layer = 12
	add_child(_layer)
	_timer = Label.new()
	_timer.theme = DeepFieldTheme.get_theme()
	_timer.theme_type_variation = "DisplayLabel"
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer.offset_left = -360
	_timer.offset_right = 360
	_timer.offset_top = 104
	_timer.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_timer.add_theme_constant_override("outline_size", 8)
	_timer.visible = false
	_layer.add_child(_timer)


func _at(rel: Vector2, lift: float = 0.0) -> Vector3:
	return _core.global_position + Vector3(rel.x, float(_h.call(rel.x, rel.y)) + lift, rel.y)


func _build_arch(out: Vector2) -> void:
	var root := Node3D.new()
	root.name = "RallyArch"
	add_child(root)
	root.global_position = _at(_start)
	root.rotation.y = atan2(out.x, out.y)  # spans across the way out from the pad
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.165, 0.18)
	steel.metallic = 0.85
	steel.roughness = 0.3
	for sx in [-1.0, 1.0]:
		StorefrontKit.box(root, Vector3(0.6, ARCH_H, 0.6), Vector3(sx * ARCH_W * 0.5, ARCH_H * 0.5, 0), steel)
		StorefrontKit.box(root, Vector3(0.08, ARCH_H - 0.6, 0.08), Vector3(sx * ARCH_W * 0.5, ARCH_H * 0.5, 0.33), StorefrontKit.glow(Color("#ffd27a"), 2.0))
	StorefrontKit.box(root, Vector3(ARCH_W + 0.6, 1.1, 0.6), Vector3(0, ARCH_H + 0.55, 0), steel)
	# The chequered start line on the ground.
	for k in 10:
		var c := Color(0.92, 0.92, 0.95) if k % 2 == 0 else Color(0.05, 0.05, 0.06)
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.6
		StorefrontKit.box(root, Vector3(ARCH_W / 10.0, 0.04, 0.8), Vector3(-ARCH_W * 0.5 + (k + 0.5) * ARCH_W / 10.0, 0.05, 0), m)
	_arch_label = Label3D.new()
	_arch_label.font = DeepFieldTheme.display_font()
	_arch_label.font_size = 64
	_arch_label.pixel_size = 0.012
	_arch_label.outline_size = 10
	_arch_label.modulate = Color("#ffd27a")
	_arch_label.position = Vector3(0, ARCH_H + 0.6, 0.35)
	_arch_label.double_sided = false  # each face its own sign, never the other's mirrored through it
	root.add_child(_arch_label)
	var back := _arch_label.duplicate() as Label3D
	back.rotation.y = PI
	back.position.z = -0.35
	root.add_child(back)
	_arch_label.set_meta("back", back)
	_refresh_arch()


func _refresh_arch() -> void:
	var kind := String(_garage.driving.kind) if _garage and _garage.driving else ""
	var b := RallyPlan.best(qing, kind) if kind != "" else -1
	var t := "REGOLITH RALLY · %d checkpoints · %.1f km" % [cps.size() - 1, RallyPlan.length_m(_start, cps) / 1000.0]
	if kind != "":
		t += "\nyour best in the %s: %s" % [VehicleSpecs.display_name(kind), RallyPlan.time_text(b)]
		if not RallyGhost.load_ghost(qing, kind, _course_key).is_empty():
			t += " · its ghost drives with you"
	_arch_label.text = t
	(_arch_label.get_meta("back") as Label3D).text = t


func _build_beam(i: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Checkpoint%d" % (i + 1)
	add_child(root)
	root.global_position = _at(cps[i]["at"])
	var c := Color("#ffd27a")
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.4
	cm.bottom_radius = 1.4
	cm.height = BEAM_H
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	beam.material_override = StorefrontKit.cone_material(c, 0.35)
	beam.position.y = BEAM_H * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RallyPlan.PASS_M - 0.6
	t.outer_radius = RallyPlan.PASS_M
	t.rings = 48
	t.ring_segments = 4
	ring.mesh = t
	ring.scale = Vector3(1, 0.3, 1)
	ring.position.y = 0.3
	ring.material_override = StorefrontKit.glow(c, 2.0)
	root.add_child(ring)
	var lab := Label3D.new()
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font = DeepFieldTheme.display_font()
	lab.font_size = 56
	lab.pixel_size = 0.02
	lab.outline_size = 10
	lab.modulate = c
	lab.position.y = 9.0
	lab.text = "%d · %s" % [i + 1, cps[i]["name"]]
	root.add_child(lab)
	root.set_meta("parts", [beam, ring, lab])
	return root


## Only the next checkpoint (bright) and the one after (faint) stand while running; none before a start.
func _show_beams() -> void:
	for i in _beams.size():
		var r: Node3D = _beams[i]
		r.visible = running and (i == idx or i == idx + 1)
		var bright := i == idx
		var parts: Array = r.get_meta("parts")
		(parts[0] as MeshInstance3D).material_override.set_shader_parameter("strength", 0.35 if bright else 0.08)
		(parts[2] as Label3D).modulate.a = 1.0 if bright else 0.45


## Tools' still (--view=rally): the beams as a run shows them, the clock stopped.
func preview() -> void:
	running = true
	idx = 0
	_show_beams()
	set_process(false)


## Tools' still (--view=rally --rally-ghost=<kind>): a PREVIEW ghost just out past the arch (nothing kept, nothing read).
func preview_ghost(kind: String) -> void:
	var dir := ((cps[0]["at"] as Vector2) - _start).normalized()
	var s := PackedFloat32Array()
	for i in 2:
		var p := _start + dir * (18.0 + i * 10.0)
		RallyGhost.push(s, i * 1000.0, _at(p) - _core.global_position, atan2(-dir.x, -dir.y), 0.0, 0.0)
	_ghost = {"samples": s, "ms": -1, "splits": []}
	_t_ms = 0.0
	_spawn_ghost(kind)


## What the compass shows: the next checkpoint while running.
func places() -> Array:
	if not running or idx >= cps.size():
		return []
	var c := Vector2(_core.global_position.x, _core.global_position.z)
	var nm := "FINISH" if idx == cps.size() - 1 else "CP %d/%d" % [idx + 1, cps.size() - 1]
	return [{"name": nm, "at": c + (cps[idx]["at"] as Vector2)}]


func _rel(p: Vector3) -> Vector2:
	return Vector2(p.x - _core.global_position.x, p.z - _core.global_position.z)


func _process(delta: float) -> void:
	if _garage == null or _core == null:
		return
	var v: MoonVehicle = _garage.driving
	if not running:
		var near := v != null and _rel(v.global_position).distance_to(_start) < REACH
		if near != _near:
			_near = near
			_refresh_arch()
			if near and _hud:
				_hud.show_prompt("%s  start the Regolith Rally (%d checkpoints)" % [ControlsHelp.key_of("interact"), cps.size() - 1])
			elif _hud:
				_hud.hide_prompt()
		return
	_t_ms += delta * 1000.0
	_drive_ghost()
	if v == null:
		return
	_record(v)
	var cp: Dictionary = cps[idx]
	var d := _rel(v.global_position).distance_to(cp["at"])
	_timer.text = "%s · %s  %s · %d m%s" % [RallyPlan.time_text(int(_t_ms)), "FINISH" if idx == cps.size() - 1 else "CP %d/%d" % [idx + 1, cps.size() - 1],
		String(cp["name"]), int(d), ("   %s vs your best" % _last_split) if _last_split != "" else ""]
	if d < RallyPlan.PASS_M:
		_splits.append(int(_t_ms))
		_last_split = RallyGhost.split_text(int(_t_ms), _ghost.get("splits", []), idx)
		idx += 1
		if idx >= cps.size():
			_finish(v)
			return
		FairSfx.play(_player, "streak", 1.0 + 0.06 * idx, -4.0)
		if _hud:
			var vs := (" · %s vs your best" % _last_split) if _last_split != "" else ""
			_hud.ticker("RALLY · checkpoint %d of %d · %s%s" % [idx, cps.size() - 1, RallyPlan.time_text(int(_t_ms)), vs],
				Color("#7dffb0") if _last_split.begins_with("−") else (Color("#ff8a7a") if _last_split.begins_with("+") else Color("#ffd27a")), 4.0)
		_show_beams()
		changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if running or not _near or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_begin()


func _begin() -> void:
	var v: MoonVehicle = _garage.driving
	if v == null:
		return
	running = true
	idx = 0
	_t_ms = 0.0
	_splits.clear()
	_last_split = ""
	_rec = PackedFloat32Array()
	_record(v)
	_ghost = RallyGhost.load_ghost(qing, String(v.kind), _course_key)
	_spawn_ghost(String(v.kind))
	if _hud:
		_hud.hide_prompt()
	_timer.visible = true
	_show_beams()
	changed.emit()
	if _howto == null:
		_howto = GameHowto.new()
		_howto.name = "RallyHowTo"
		add_child(_howto)
	_howto.setup({"title": "Regolith Rally", "tag": "the vehicle pad · this territory", "accent": Color("#ffd27a"),
		"rules": ["Drive through every checkpoint in order: each stands as a beam of light, its name and distance on the compass.",
			"Out to each quarter's far land and past this territory's places, then home through the arch. The clock is running.",
			"Your best in each vehicle is kept on this machine, and drives again beside you as a ghost: your split against it at each checkpoint. Getting out ends the run."],
		"controls": GarageSite.controls(String(v.kind)), "verb": "drive"})
	_howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0, false)
	FairSfx.play(_player, "bell", 1.0, -4.0)


func _finish(v: MoonVehicle) -> void:
	running = false
	_timer.visible = false
	var ms := int(_t_ms)
	var was := RallyPlan.best(qing, String(v.kind))
	var new_best := RallyPlan.record(qing, String(v.kind), ms)
	_record(v)
	var kept := RallyGhost.keeps(new_best, _ghost, ms) and RallyGhost.save_ghost(qing, String(v.kind), _course_key, ms, _splits, _rec)
	_clear_ghost()
	finished.emit(ms, String(v.kind))
	FairSfx.play(_player, "fanfare" if new_best else "bell", 1.0, -2.0)
	if _hud:
		_hud.ticker("RALLY FINISHED · %s in the %s · %s" % [RallyPlan.time_text(ms), VehicleSpecs.display_name(String(v.kind)),
			"a new best!" if new_best and was >= 0 else ("your first time here" if new_best else "best %s" % RallyPlan.time_text(was))]
			+ (" · next time this run drives with you as a ghost" if kept else ""), Color("#ffd27a"), 12.0)
	_show_beams()
	_refresh_arch()
	if _howto:
		_howto.end()
	changed.emit()


func _abandon(why: String) -> void:
	running = false
	_timer.visible = false
	_clear_ghost()
	_show_beams()
	if _hud:
		_hud.ticker("RALLY ABANDONED · %s" % why, DeepFieldTheme.MUTED, 5.0)
	if _howto:
		_howto.end()
	changed.emit()


# --- The ghost (RallyGhost) ----------------------------------------------------------------------------------------------

func _record(v: MoonVehicle) -> void:
	var e := v.body.transform.basis.get_euler() if v.body else Vector3.ZERO
	RallyGhost.push(_rec, _t_ms, v.global_position - _core.global_position, v.rotation.y, e.x, e.z)


## Your kept run as light: the same vehicle's shape, see-through, waiting at the arch for the clock.
func _spawn_ghost(kind: String) -> void:
	_clear_ghost()
	if _ghost.is_empty():
		return
	var parts := VehicleModels.build(kind, DeepFieldTheme.ICE)
	_ghost_node = Node3D.new()
	_ghost_node.name = "RallyGhost"
	add_child(_ghost_node)
	_ghost_body = parts["body"]
	_ghost_node.add_child(_ghost_body)
	for w in parts["wheels"]:
		_ghost_node.add_child(w["node"])
	for f in parts["flames"]:
		(f as Node3D).visible = false
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/rally_ghost.gdshader")
	for n in _ghost_node.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lab := Label3D.new()
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font = DeepFieldTheme.mono_font()
	lab.font_size = 28
	lab.pixel_size = 0.01
	lab.outline_size = 6
	lab.modulate = Color(0.6, 0.85, 1.0, 0.85)
	lab.position.y = 3.2
	var ms := int(_ghost.get("ms", -1))
	lab.text = "YOUR BEST · %s" % (RallyPlan.time_text(ms) if ms >= 0 else "PREVIEW")
	lab.visibility_range_end = 90.0
	_ghost_node.add_child(lab)
	_drive_ghost()


func _drive_ghost() -> void:
	if _ghost_node == null or _ghost.is_empty():
		return
	var s := RallyGhost.sample(_ghost.samples, _t_ms)
	if s.is_empty():
		return
	_ghost_node.visible = not bool(s.done)  # home: it has nothing more to show
	_ghost_node.global_position = _core.global_position + (s.at as Vector3)
	_ghost_node.rotation = Vector3(0, float(s.yaw), 0)
	if _ghost_body:
		_ghost_body.transform.basis = Basis.from_euler(Vector3(float(s.pitch), 0.0, float(s.roll)))


func _clear_ghost() -> void:
	if _ghost_node:
		_ghost_node.queue_free()
	_ghost_node = null
	_ghost_body = null


## The start arch, Core-relative (the console walks you there, WP 17.5).
func start_at() -> Vector2:
	return _start
