class_name FirstLanding
extends Node
## The first landing (IDEAS 2026-11-29 §1): on a player's first ever arrival the
## game walks them to the three spots that matter (a pylon, the Room's door, the
## Heart) and the Steward, one card each, then stops for good. Any key moves on,
## Esc skips the rest; the Esc menu's "Show me around" plays it again. The body
## walks for real (auto_walk_to: gravity, collisions, the walk clip); nothing is
## read or signed. Flag: Acts "toured" (this machine).
##
## Preview (tools): `--tour=N` stands at step N with its card.

signal finished

const WALK_SPEED := 2.8
const ARRIVE_M := 1.1
const WALK_TIMEOUT_S := 14.0
const CARD_S := 9.0           ## a card waits this long for a key before moving on
const STAND_BACK_M := 2.2     ## stop this far short of the spot, facing it

var player: Node3D
var core: Node3D
var hud: HudV2
var _layer: CanvasLayer
var _card: PanelContainer
var _title: Label
var _line: Label
var _foot: Label
var _steps: Array = []
var _i := -1
var _phase := ""              ## walk | card | done
var _t := 0.0
var _running := false


## Pure: the steps, Core-local (x, z) spots and plain words. `keys` = the key names to show.
static func steps(use_key: String, chat_key: String, field_key: String) -> Array:
	return [
		{"key": "pylon", "at": Vector2(-TerritoryCore.PYLON_GAP, 0.0), "title": "A PYLON",
			"line": "%s here is Su: the town and your bar here grow, and enough Su raises the town (the ▲ line says how many). It needs a wallet; looking never does." % use_key},
		{"key": "door", "at": Vector2(0.0, TerritoryCore.ROOM_RADIUS), "title": "THE ROOM",
			"line": "This QING's room. Everything said in it is written on the chain, by name. %s speaks from anywhere; walk in through the door to read the wall." % chat_key},
		{"key": "heart", "at": Vector2(0.0, 0.0), "title": "THE HEART",
			"line": "The land's heartbeat. Beat here when you hold what it asks (the Steward knows); the rings are its tier, a tick is a block read."},
		{"key": "steward", "at": Vector2(ActLoop.STEWARD_AT.x, ActLoop.STEWARD_AT.z), "title": "THE STEWARD",
			"line": "Ask the Steward what this land asks of you. The arcade, the fair and the pad are down the roads; %s is the Field, every QING; Esc is the menu." % field_key},
	]


func setup(p_player: Node3D, p_core: Node3D, p_hud: HudV2) -> void:
	player = p_player
	core = p_core
	hud = p_hud
	_steps = steps(ControlsHelp.key_of("interact"), ControlsHelp.key_of("chat"), ControlsHelp.key_of("open_field"))
	_build_card()


static func toured() -> bool:
	return bool(Acts.flags_for("").get("toured", false))


## Starts the tour (a replay ignores the flag).
func start() -> void:
	if _running or player == null:
		return
	_running = true
	_i = -1
	_next_step()


func is_running() -> bool:
	return _running


func _build_card() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 22
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = DeepFieldTheme.get_theme()
	_layer.add_child(root)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", DeepFieldTheme.accent_style(DeepFieldTheme.ICE, 0.9))
	_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_top = -(HudLayout.PROMPT_BOTTOM + 70)
	_card.offset_bottom = -(HudLayout.PROMPT_BOTTOM + 70)
	_card.custom_minimum_size = Vector2(640, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	root.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_card.add_child(col)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	col.add_child(_title)
	_line = Label.new()
	_line.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(600, 0)
	col.add_child(_line)
	_foot = Label.new()
	_foot.theme_type_variation = "MutedLabel"
	_foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	col.add_child(_foot)


func _world_at(step: Dictionary) -> Vector3:
	var at: Vector2 = step["at"]
	var w := core.global_position + Vector3(at.x, 0.0, at.y)
	w.y = player.global_position.y
	return w


func _next_step() -> void:
	_i += 1
	if _i >= _steps.size():
		_finish()
		return
	var step: Dictionary = _steps[_i]
	var spot := _world_at(step)
	# Stand a little short of the spot, on the player's side of it.
	var from := player.global_position
	var dir := Vector3(spot.x - from.x, 0.0, spot.z - from.z)
	var stand := spot - dir.normalized() * STAND_BACK_M if dir.length() > STAND_BACK_M + 0.5 else from
	_phase = "walk"
	_t = 0.0
	_card.visible = true
	_title.text = "WALKING TO %s" % String(step["title"])
	_line.text = "%d of %d · the land computes itself from its numbers; these spots are where you act on it." % [_i + 1, _steps.size()]
	_foot.text = "Esc  skips the tour"
	if stand.distance_to(from) > 0.5 and player.has_method("auto_walk_to"):
		player.auto_walk_to(stand, WALK_SPEED)
	else:
		_arrive()


func _arrive() -> void:
	if player.has_method("auto_walk_stop"):
		player.auto_walk_stop()
	var step: Dictionary = _steps[_i]
	_face(_world_at(step))
	_phase = "card"
	_t = 0.0
	_card.visible = true
	_title.text = String(step["title"])
	_line.text = String(step["line"])
	_foot.text = "%d of %d  ·  any key: next  ·  Esc: skip" % [_i + 1, _steps.size()]
	if hud:
		hud.hide_prompt()
	if String(step["key"]) == "steward":
		var loop = get_parent().get("act_loop") if get_parent() else null
		if loop and loop.has_method("say_line"):
			loop.say_line("tour")


## Turns the body to the spot (the third-person camera keeps its own yaw).
func _face(spot: Vector3) -> void:
	var d := spot - player.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		player.rotation.y = atan2(-d.x, -d.z)


func _process(delta: float) -> void:
	if not _running:
		return
	_t += delta
	match _phase:
		"walk":
			var step: Dictionary = _steps[_i]
			var spot := _world_at(step)
			var d := Vector2(spot.x - player.global_position.x, spot.z - player.global_position.z).length()
			if d <= STAND_BACK_M + ARRIVE_M or _t > WALK_TIMEOUT_S:
				_arrive()
		"card":
			if _t > CARD_S:
				_next_step()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventMouseMotion or event is InputEventJoypadMotion:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		_finish()
	elif _phase == "card":
		_next_step()
	elif _phase == "walk":
		_arrive()


func _finish() -> void:
	if player and player.has_method("auto_walk_stop"):
		player.auto_walk_stop()
	_running = false
	_phase = "done"
	_card.visible = false
	Acts.set_flag("", "toured")
	finished.emit()


## A tool's picture: stand at step N with its card (no walking).
func preview(n: int) -> void:
	_i = clampi(n, 0, _steps.size() - 1)
	_running = true
	var step: Dictionary = _steps[_i]
	var spot := _world_at(step)
	player.global_position = spot + Vector3(0.0, 0.0, STAND_BACK_M)
	_arrive()
	_t = -1e9  # the card stays
