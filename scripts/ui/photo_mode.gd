class_name PhotoMode
extends Node
## Photo mode (IDEAS 2026-11-29 §3 #15): F10 frees the camera, hides the HUD and
## frames the picture with the territory's name, its c, the block and the time;
## E saves a PNG to user://photos. Nothing in the picture is invented: the frame's
## numbers are the ones the HUD already shows. The body stays where it was; the
## world keeps living (visitors, weather, the towers' pulse).
##
## Controls: WASD fly · mouse look · Space up · Ctrl down · Shift fast · wheel zoom
## · F depth of field · Z frame on/off · E take the photo · F10 or Esc leave.

signal left
signal saved(path: String)

const LAYER := 40
const DIR := "user://photos"
const SPEED := 9.0
const FAST := 28.0
const LOOK := 0.0025

var cam: Camera3D
var _prev_cam: Camera3D
var _player: Node
var _hidden: Array = []        ## CanvasLayers/Controls we hid, to show again
var _layer: CanvasLayer
var _frame: Control
var _strip: Control
var _note: Label
var _caption: Label
var _yaw := 0.0
var _pitch := 0.0
var _dof := false
var _attrs: CameraAttributesPractical
var _info := {}
var _note_t := 0.0
var _n := 0
var _busy := false
var active := false


## `info`: {name, c: [re, im], block_fn: Callable -> int, time_fn: Callable -> String}
func enter(host: Node, player: Node, info: Dictionary) -> void:
	if active:
		return
	active = true
	_info = info
	_player = player
	var vp := host.get_viewport()
	_prev_cam = vp.get_camera_3d()
	cam = Camera3D.new()
	cam.name = "PhotoCamera"
	host.add_child(cam)
	if _prev_cam:
		cam.global_transform = _prev_cam.global_transform
		cam.fov = _prev_cam.fov
		cam.far = _prev_cam.far
	_attrs = CameraAttributesPractical.new()
	_attrs.dof_blur_far_enabled = false
	_attrs.dof_blur_far_distance = 18.0
	_attrs.dof_blur_far_transition = 24.0
	_attrs.dof_blur_near_enabled = false
	cam.attributes = _attrs
	var e := cam.global_transform.basis.get_euler()
	_yaw = e.y
	_pitch = e.x
	cam.current = true
	if _player:
		_player.process_mode = Node.PROCESS_MODE_DISABLED
	_hide_ui(host.get_tree().root)
	_build_overlay(host)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func exit() -> void:
	if not active:
		return
	active = false
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	if _prev_cam and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if cam:
		cam.queue_free()
		cam = null
	if _layer:
		_layer.queue_free()
		_layer = null
	if _player:
		_player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	left.emit()


func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is Viewport:
			continue
		if c is CanvasLayer and c.visible:
			c.visible = false
			_hidden.append(c)
		elif c is CanvasLayer:
			pass
		else:
			_hide_ui(c)


func _build_overlay(host: Node) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	host.add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = DeepFieldTheme.get_theme()
	_layer.add_child(root)
	# The frame: a hairline border and the caption.
	_frame = Control.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_frame)
	var border := ReferenceRect.new()
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.offset_left = 18
	border.offset_top = 18
	border.offset_right = -18
	border.offset_bottom = -18
	border.editor_only = false
	border.border_color = Color(DeepFieldTheme.ICE, 0.55)
	border.border_width = 1.0
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(border)
	_caption = Label.new()
	_caption.theme_type_variation = "MonoLabel"
	_caption.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_caption.add_theme_color_override("font_color", DeepFieldTheme.INK)
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.position = Vector2(34, -104)  # two lines, clear of the controls strip
	_frame.add_child(_caption)
	var brand := Label.new()
	brand.theme_type_variation = "DisplayLabel"
	brand.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	brand.add_theme_color_override("font_color", Color(DeepFieldTheme.ICE, 0.85))
	brand.text = "DYSNOMIA · PULSECHAIN"
	brand.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	brand.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	brand.position = Vector2(-34, 30)
	_frame.add_child(brand)
	# The controls strip (hidden in the saved picture).
	_strip = HBoxContainer.new()
	_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.position = Vector2(0, -26)
	_strip.add_theme_constant_override("separation", 8)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_strip)
	for r in controls():
		_strip.add_child(DeepFieldTheme.key_chip(String(r[0])))
		var l := Label.new()
		l.theme_type_variation = "MutedLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		l.text = String(r[1]) + "  "
		_strip.add_child(l)
	_note = Label.new()
	_note.theme_type_variation = "MonoLabel"
	_note.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_note.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_note.add_theme_constant_override("outline_size", 6)
	_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.position = Vector2(0, 40)
	_note.visible = false
	root.add_child(_note)
	_update_caption()


## [[key, words]] for the strip and the Esc menu.
static func controls() -> Array:
	return [[ControlsHelp.key_of("move_forward") + ControlsHelp.key_of("move_left") + ControlsHelp.key_of("move_back") + ControlsHelp.key_of("move_right"), "fly"],
		["Mouse", "look"], [ControlsHelp.key_of("jump"), "up"], [ControlsHelp.key_of("crouch_descend"), "down"],
		[ControlsHelp.key_of("sprint"), "fast"], ["Wheel", "zoom"], [ControlsHelp.key_of("flashlight"), "depth of field"],
		[ControlsHelp.key_of("toggle_camera"), "frame"], [ControlsHelp.key_of("interact"), "take the photo"],
		[ControlsHelp.key_of("photo_mode"), "leave"]]


func _update_caption() -> void:
	if _caption == null:
		return
	var c: Array = _info.get("c", [0.0, 0.0])
	var blk := int(_info["block_fn"].call()) if _info.has("block_fn") and (_info["block_fn"] as Callable).is_valid() else -1
	var t := String(_info["time_fn"].call()) if _info.has("time_fn") and (_info["time_fn"] as Callable).is_valid() else ""
	_caption.text = "%s\nc = %.5f %+.5fi · %s%s" % [String(_info.get("name", "")).to_upper(), float(c[0]), float(c[1]),
		("block %s" % TokenFormat.group(str(blk))) if blk > 0 else "block —", (" · " + t) if t != "" else ""]


func _unhandled_input(event: InputEvent) -> void:
	if not active or _busy:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * LOOK
		_pitch = clampf(_pitch - event.relative.y * LOOK, -1.5, 1.5)
		cam.global_transform.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.fov = clampf(cam.fov - 3.0, 15.0, 110.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.fov = clampf(cam.fov + 3.0, 15.0, 110.0)
		elif event.button_index == MOUSE_BUTTON_LEFT and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("photo_mode") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		exit()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		take()
	elif event.is_action_pressed("flashlight"):
		get_viewport().set_input_as_handled()
		_dof = not _dof
		_attrs.dof_blur_far_enabled = _dof
		_attrs.dof_blur_near_enabled = _dof
		_attrs.dof_blur_near_distance = 2.0
		_attrs.dof_blur_near_transition = 3.0
		_show_note("depth of field " + ("on" if _dof else "off"))
	elif event.is_action_pressed("toggle_camera"):
		get_viewport().set_input_as_handled()
		_frame.visible = not _frame.visible


func _process(delta: float) -> void:
	if not active or cam == null:
		return
	_update_caption()
	if _note_t > 0.0:
		_note_t -= delta
		if _note_t <= 0.0:
			_note.visible = false
	if _busy:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	var up := (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if Input.is_action_pressed("crouch_descend") else 0.0)
	var speed := FAST if Input.is_action_pressed("sprint") else SPEED
	var b := cam.global_transform.basis
	var move := (-b.z * dir.y + b.x * dir.x + Vector3.UP * up)
	if move.length() > 0.001:
		cam.global_position += move.normalized() * speed * delta


func _show_note(text: String) -> void:
	_note.text = text
	_note.visible = true
	_note_t = 4.0


## Saves the picture (the strip and the note hidden; the frame as shown).
func take() -> void:
	if _busy:
		return
	_busy = true
	_strip.visible = false
	_note.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(DIR)
	_n += 1
	var blk := int(_info["block_fn"].call()) if _info.has("block_fn") else 0
	var path := "%s/%s-%d-%d.png" % [DIR, slug(String(_info.get("name", "dysnomia"))), blk, _n]
	var err := img.save_png(path)
	_strip.visible = true
	_busy = false
	if err == OK:
		_show_note("saved  %s" % ProjectSettings.globalize_path(path))
		saved.emit(path)
	else:
		_show_note("could not save the photo (%d)" % err)


## Pure: a file-safe name.
static func slug(name: String) -> String:
	var out := ""
	for ch in name.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	out = out.trim_prefix("-").trim_suffix("-")
	return out if out != "" else "dysnomia"
