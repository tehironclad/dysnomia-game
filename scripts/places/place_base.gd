class_name PlaceBase
extends Node3D
## Shared by the places you visit to talk (the QING hall, the Void): the
## player on flat ground, a small HUD (title, facts, hints, prompt), the chat
## controller (T opens it), a speaker-echo ring, and an exit back to the
## territory you came from.

var player: CharacterBody3D
var chat_ctl: ChatController
var echoes: SpeakerEchoes
var hud_layer: CanvasLayer
var title_label: Label
var info_label: Label
var prompt_label: Label
var exit_at := Vector3.ZERO
var exit_radius := 2.5
var floor_y := 0.0
var _near_exit := false
## The entrance (add_door): a door on the +Z side, the way in and out.
var door: PassDoor
var _spawn := Vector3.ZERO
var help: ControlsHelp  ## F1 (the hint promises it)
var pause: PauseMenu    ## Esc with nothing open: resume, leave, controls, settings, front door, quit
## F1/F2 panels: their own layer above the chat dock and the wallet chip; F2 settings
## were missing in places (F1 lists them; audit 2026-11-25).
var _panels: CanvasLayer
var _settings: PanelContainer
var activity_feed: ActivityFeed  ## online players' actions (setup_hud)
var presence: NetPresence  ## the other players here, online (_start_presence)
var place_search: PlaceSearch  ## WP 18.4: the things in here you can search (PlaceObjects), her verbs on them
var _search_tried := false


## Flat floor for the player controller's height queries.
func get_height_at(_x: float, _z: float) -> float:
	return floor_y


func setup_player(spawn: Vector3, yaw: float) -> void:
	player = $Player
	player.position = spawn
	player.rotation.y = yaw
	_spawn = spawn
	# Came in through a door: walk in from the entrance (once the door is built).
	if Travel.take_door(true) != "":
		_arrive.call_deferred()
	if player.has_method("set_terrain_generator"):
		player.set_terrain_generator(self)
	var pc: Camera3D = player.get_node_or_null("CameraRig/SpringArm3D/Camera3D")
	if pc:
		pc.current = true


func setup_hud(title: String) -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = DeepFieldTheme.get_theme()
	hud_layer.add_child(root)
	# Where you are, top-left (HudLayout's corner), in the place's own panel.
	var where := PanelContainer.new()
	where.name = "Where"
	where.position = Vector2(HudLayout.MARGIN, HudLayout.MARGIN)
	where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where.add_theme_stylebox_override("panel", DeepFieldTheme.accent_style(place_tint(), 0.92))  # solid: world text never shows through
	root.add_child(where)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	where.add_child(box)
	title_label = Label.new()
	title_label.theme_type_variation = "DisplayLabel"
	title_label.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title_label.add_theme_color_override("font_color", place_tint().lerp(Color.WHITE, 0.35))
	title_label.text = title
	box.add_child(title_label)
	info_label = Label.new()
	info_label.theme_type_variation = "MutedLabel"
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(560, 0)
	box.add_child(info_label)
	prompt_label = Label.new()
	prompt_label.theme_type_variation = "MonoLabel"
	prompt_label.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	prompt_label.add_theme_color_override("font_color", DeepFieldTheme.ICE)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-400, -110)
	prompt_label.size = Vector2(800, 30)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	prompt_label.add_theme_constant_override("outline_size", 6)
	root.add_child(prompt_label)
	# The keys, bottom-right (HudLayout's corner), as chips.
	var hint := HBoxContainer.new()
	hint.name = "Keys"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_left = -HudLayout.MARGIN
	hint.offset_right = -HudLayout.MARGIN
	hint.offset_top = -HudLayout.MARGIN
	hint.offset_bottom = -HudLayout.MARGIN
	hint.alignment = BoxContainer.ALIGNMENT_END
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_constant_override("separation", 6)
	root.add_child(hint)
	var keys := [[ControlsHelp.key_of("chat"), "speak"], [ControlsHelp.key_of("interact"), "at the exit: leave"], [ControlsHelp.key_of("controls_help"), "controls"],
		[ControlsHelp.key_of("settings"), "settings"]]
	for i in keys.size():
		hint.add_child(DeepFieldTheme.key_chip(String(keys[i][0])))
		var kl := Label.new()
		kl.theme_type_variation = "MutedLabel"
		kl.text = String(keys[i][1]) + ("" if i == keys.size() - 1 else "   ")
		kl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))  # readable over the floor rings
		kl.add_theme_constant_override("outline_size", 6)
		hint.add_child(kl)
	var feed := ActivityFeed.new()  # online players' actions, under the place's card (HudLayout "activity")
	root.add_child(feed)
	feed.follow(where)
	_panels = CanvasLayer.new()
	_panels.name = "Panels"
	_panels.layer = 26
	add_child(_panels)
	activity_feed = feed
	var steps := player.get_node_or_null("Footsteps") if player else null
	if steps:
		steps.surface_fn = func() -> String: return "metal"  # every place has a metal floor
	pause = PauseMenu.new()
	_panels.add_child(pause)
	pause.build(["resume", "games", "leave", "controls", "settings", "front_door", "quit"])
	pause.resumed.connect(_pause_resume)
	pause.picked.connect(_on_pause_pick)
	help = ControlsHelp.new()
	help.position = Vector2(20, 130)
	_panels.add_child(help)
	add_child(NotificationPanel.new())  # invites, stakes, wagers: above a seated table too
	_announce_place.call_deferred()
	# This room's verbs (RoomVerbs, WP 13.5), over the key row and typed in the chat bar.
	var rv := room_verbs()
	if rv != "":
		var vl := Label.new()
		vl.name = "Verbs"
		vl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		vl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		vl.grow_vertical = Control.GROW_DIRECTION_BEGIN
		vl.offset_right = -HudLayout.MARGIN
		vl.offset_bottom = -HudLayout.MARGIN - HudLayout.KEYS_H
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vl.theme_type_variation = "MutedLabel"
		vl.add_theme_color_override("font_color", place_tint().lerp(Color.WHITE, 0.45))
		vl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		vl.add_theme_constant_override("outline_size", 6)
		vl.text = RoomVerbs.line(rv, Callable(ControlsHelp, "key_of")) + "   ·   or /verb in the chat bar"
		root.add_child(vl)
		ChatFeed.set_verbs(rv, _do_verb)


func _join_typed() -> void:
	var why: String = await ChatFeed.join()  # the same Join as the chat bar's button: simulated, then the wallet asks
	if is_instance_valid(info_label) and why != "":
		info_label.text = why


## The place's verb table (RoomVerbs.TABLES key); "" = none. Each place names its own.
func room_verbs() -> String:
	return ""


## A typed verb here (ChatFeed.run_verb): "" when done, else why not / where to go to do it.
func _do_verb(verb: String, _noun: String) -> String:
	match verb:
		"go":
			_leave()
			return ""
		"join":
			_join_typed()
			return ""
	var v := {}
	for x in RoomVerbs.table(room_verbs()):
		if String(x["id"]) == verb:
			v = x
	var k := String(v.get("key", ""))
	return ("Walk up to it and press %s: %s." % [ControlsHelp.key_of(k), String(v.get("words", verb))]) if k != "" else "Not here."


## Online: tell the players in this QING's territory that we walked in here (NetEvents.PLACES).
func _announce_place() -> void:
	var place := place_key()
	var q = get("qing")
	var qing := String(q) if q is String and String(q) != "" else String(GameManager.territory_address)
	var net := get_node_or_null("/root/Net")
	if place != "" and net and qing != "":
		net.announce_place(place, qing.to_lower())
	_start_presence(place, qing)


## Which place this is (NetEvents.PLACES, PlaceObjects): arcade, pub, hall, void, post, arena; "" otherwise.
func place_key() -> String:
	match scene_file_path:
		Travel.ARCADE_SCENE: return "arcade"
		Travel.PUB_SCENE: return "pub"
		Travel.HALL_SCENE: return "hall"
		Travel.VOID_SCENE: return "void"
		Travel.LEDGER_SCENE: return "post"
		Travel.ARENA_SCENE: return "arena"
	return ""


# --- The things in here (WP 18.4, PlaceObjects + PlaceSearch) -------------------------------------------------------

## Where this place's things stand: {id: Vector3 (x, the mote's height, z)}. Places name theirs; {} = none.
func search_anchors() -> Dictionary:
	return {}


## A thing's own line here ({text, source, block}; {} = PlaceSearch's shared facts answer).
func place_fact(_key: String) -> Dictionary:
	return {}


## A thing's action here (the panel or seat Use opens at it, walked up to first): "" when on the way, else why not.
func place_act(_key: String) -> String:
	return "Walk up to it and press %s." % ControlsHelp.key_of("interact")


## look / exits / who in here (ChatFeed.say_room fills the board and the doors).
func room_snapshot() -> Dictionary:
	var s := {"place": place_key(), "name": title_label.text if title_label else ""}
	if place_search:
		s["things"] = PlaceObjects.names(place_search.place, place_search.present_ids())
		s["unseen"] = place_search.unseen()
	var f := room_feed()
	if f != null and f.is_loaded():  # this place's own board (the hall's, the Void's), not the HUD's current room
		s["board"] = {"count": f.chain_count(), "last_block": int(f.last_chain_line().get("block", -1)), "head": f.head_seen}
	return s


## The room feed this place shows (its ChatController's), else the HUD's current room; null = none.
func room_feed() -> RoomFeed:
	if chat_ctl != null and chat_ctl.feed != null:
		return chat_ctl.feed
	return ChatFeed.current


## Tools (--search=<thing>[:<typed line>] in a place): stand 2.4 m from the thing, on the room's side, facing it, so it
## is in focus; a typed line then runs as the chat bar would. Nothing is written (a tool run).
func preview_search(id: String, line: String = "") -> String:
	for i in 30:
		if place_search != null or _search_tried:
			break
		await get_tree().process_frame
	if place_search == null or player == null:
		return "no things in this place"
	var i := place_search.present_ids().find(id)
	if i < 0:
		return "no %s here (%s)" % [id, ", ".join(place_search.present_ids())]
	var at: Vector2 = place_search.spots[i]["at"]
	var away := (Vector2(_spawn.x, _spawn.z) * 0.3 - at).normalized()
	var stand := at + away * 2.4
	player.global_position = Vector3(stand.x, floor_y + 0.1, stand.y)
	var look := (at - stand).normalized()
	player.rotation.y = atan2(-look.x, -look.y)
	var rig = player.get_node_or_null("CameraRig")
	if rig:
		rig.set("_yaw", player.rotation.y)
		rig.set("_pitch", -0.1)
	for k in 8:
		await get_tree().process_frame
	if line != "":
		return ChatFeed.run_verb(line)
	return ""


func _build_search() -> void:
	_search_tried = true
	var key := place_key()
	if PlaceObjects.objects(key).is_empty() or hud_layer == null:
		return
	var anchors := search_anchors()
	if anchors.is_empty():
		return
	var q = get("qing")
	var qing := String(q) if q is String and String(q) != "" else String(GameManager.territory_address)
	place_search = PlaceSearch.new()
	add_child(place_search)
	place_search.setup(self, key, qing, anchors)
	var marks := CelMarks.new()  # WP 20.11: your cels put down in this place (this computer)
	add_child(marks)
	marks.setup(qing, key)


func _search_step() -> void:
	if not _search_tried and player != null:
		_build_search()
	if place_search == null or player == null:
		return
	var blocked: bool = (chat_ctl != null and chat_ctl.is_open()) or panel_open() or DoorSequence.active_in(self) \
		or player.process_mode == Node.PROCESS_MODE_DISABLED or not _lib_walk.is_empty() or (has_method("_any_open") and call("_any_open"))
	place_search.set_line_visible(not blocked)
	if blocked:
		return
	var cam := get_viewport().get_camera_3d()
	var f := -cam.global_basis.z if cam else -player.global_basis.z
	place_search.update_focus(Vector2(player.global_position.x, player.global_position.z), Vector2(f.x, f.z),
		prompt_label != null and prompt_label.text != "")


## Online: the other players in this same place see you, and you them (NetPresence on the
## room "<qing>/<place>"; the Void is one room for everyone, whichever QING they came from).
## Free chat ("say") and voice reach the players in this place.
func _start_presence(place: String, qing: String) -> void:
	if place == "" or player == null or get_node_or_null("/root/Net") == null:
		return
	var room := NetProto.clean_room((Contracts.VOID if place == "void" else qing.to_lower()) + "/" + place)
	if room == "":
		return
	presence = NetPresence.new()
	presence.name = "NetPresence"
	add_child(presence)
	presence.setup(room, player, null, activity_feed)


## The place's colour on its HUD: the QING's own hue when the place belongs to one.
func place_tint() -> Color:
	var q = get("territory")
	return ChatFeedPanel.room_tint(q) if q is Dictionary else DeepFieldTheme.ICE


func setup_chat(mode: String, q: Dictionary, history: int = 80) -> void:
	chat_ctl = ChatController.new()
	chat_ctl.name = "Chat"
	chat_ctl.history_limit = history
	add_child(chat_ctl)
	chat_ctl.setup(mode, q)
	chat_ctl.opened.connect(func(): player.process_mode = Node.PROCESS_MODE_DISABLED)
	chat_ctl.closed.connect(func(): player.process_mode = Node.PROCESS_MODE_INHERIT)
	echoes = SpeakerEchoes.new()
	echoes.name = "Echoes"
	add_child(echoes)
	chat_ctl.lines_changed.connect(func(ls, fresh):
		echoes.update_from(ls)
		on_lines(ls, fresh))


## The entrance: `style` "slide" or "curtain" (round = a disc), its threshold
## middle at `at` on the floor, facing ±Z. The player arrives through it and
## leaves through it (DoorSequence).
func add_door(style: String, width: float, height: float, at: Vector3, color := DeepFieldTheme.ICE, round := false, camera_stop := true) -> PassDoor:
	door = PassDoor.make(style, width, height, color, round)
	add_child(door)
	door.position = at
	if camera_stop:
		_camera_stop(width, height, at)
	return door


## A body in the doorway that only the camera's spring arm hits (never the player):
## behind a player who has just walked in, the arm would otherwise pass out through
## the gap in the wall and show the back of the shut door instead of the room.
const CAMERA_ONLY_LAYER := 1 << 15


func _camera_stop(width: float, height: float, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "DoorCameraStop"
	body.collision_layer = CAMERA_ONLY_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 0.4, height + 0.4, 0.3)
	cs.shape = shape
	cs.position = Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	body.position = at
	add_child(body)
	var arm: SpringArm3D = player.get_node_or_null("CameraRig/SpringArm3D") if player else null
	if arm:
		arm.collision_mask |= CAMERA_ONLY_LAYER


func _door_at() -> Vector3:
	return door.position if door else Vector3(exit_at.x, floor_y, exit_at.z + 0.7)


func _arrive() -> void:
	if player == null or not is_instance_valid(player):
		return
	var d := _door_at()
	if door:
		door.open = 1.0
	_near_exit = true  # no exit prompt flash on the way in
	DoorSequence.arrive(self, player, Vector3(d.x, _spawn.y, d.z - 0.35), _spawn, door)


## Use at the exit: walk out through the door, then back to the territory.
func _leave() -> void:
	if DoorSequence.active_in(self):
		return
	prompt_label.text = ""
	var d := _door_at()
	var kind := Travel.door_of_scene(scene_file_path)
	DoorSequence.enter(self, player, Vector3(d.x, floor_y, d.z + 0.25), door,
		func(): Travel.out_door(get_tree(), kind))


# --- The console (WP 17.5, GameLibrary): Go inside a place walks you to the game ---

var _lib_walk := {}       ## {legs, act, near, t}: walking to a game's spot round the room's furniture (the console's Go)
var _lib_settle := 0.0


## Where you are, for the console: this place's door, and the QING whose territory it opens on.
func library_here() -> Dictionary:
	var q := String(GameManager.territory_address).to_lower()
	var f := GameLibrary.facts_for(q, ConsoleGo.tier_of(q), String(GameManager.territory_name)) if q != "" else {}
	return {"here": {"territory": false, "door": Travel.door_of_scene(scene_file_path), "qing": q}, "facts": f}


## The console's Go here: walk to the row's spot in this place ("" on the way, else why not).
func library_go(e: Dictionary) -> String:
	if player == null or DoorSequence.active_in(self):
		return "Still arriving: —"
	var sp := library_spot(String(e["spot"]))
	if sp.is_empty():
		return "%s is not in this room." % String(e["title"])
	walk_then(sp["at"], float(sp.get("near", 1.0)), sp.get("act", Callable()), String(e["title"]))
	return ""


## Walk to `to` round the room's furniture (GameLibrary.detour), then `act` on arriving; any move key stops it (and the
## act). The console's Go and her verbs on the things here (WP 18.4) both walk this way.
func walk_then(to: Vector3, near: float, act: Callable, what: String) -> void:
	var legs := GameLibrary.detour(Vector2(player.global_position.x, player.global_position.z), Vector2(to.x, to.z), library_obstacles())
	_lib_walk = {"legs": legs, "act": act, "near": near, "t": 0.0}
	PromptFade.set_text(prompt_label, "walking to %s · any move key stops" % what)
	_lib_leg()


## What the walk keeps off ({a, b: Vector2 (x, z), r}, a capsule; a == b is round): every solid box or cylinder in the
## place at body height (a long one, a wall or a partition, as its long axis), never a floor or a step. Places add theirs.
func library_obstacles() -> Array:
	var out: Array = []
	var feet := player.global_position.y if player else floor_y
	for n in find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.disabled or not (cs.get_parent() is StaticBody3D) or cs.shape == null:
			continue
		var ext := Vector3.ZERO
		if cs.shape is BoxShape3D:
			ext = (cs.shape as BoxShape3D).size * 0.5
		elif cs.shape is CylinderShape3D:
			var cy := cs.shape as CylinderShape3D
			ext = Vector3(cy.radius, cy.height * 0.5, cy.radius)
		else:
			continue
		var xf := cs.global_transform
		var half_h := absf(xf.basis.y.y) * ext.y
		if xf.origin.y + half_h < feet + 0.3 or xf.origin.y - half_h > feet + 1.7:
			continue  # under the feet (a floor, a step) or over the head
		var ax := Vector2(xf.basis.x.x, xf.basis.x.z) * ext.x
		var az := Vector2(xf.basis.z.x, xf.basis.z.z) * ext.z
		var long := ax if ax.length() >= az.length() else az
		var short := az if ax.length() >= az.length() else ax
		var r := maxf(short.length(), 0.15)
		var c := Vector2(xf.origin.x, xf.origin.z)
		var reach := long.normalized() * maxf(long.length() - r, 0.0)
		out.append({"a": c - reach, "b": c + reach, "r": r})
	return out


func _lib_leg() -> void:
	var p: Vector2 = (_lib_walk["legs"] as Array)[0]
	if player.has_method("auto_walk_to"):
		player.auto_walk_to(Vector3(p.x, player.global_position.y, p.y), 2.8)


## Out of this place's door (the console's Go to a game elsewhere).
func library_leave() -> void:
	_leave()


## A row's spot here: {at: Vector3, near: m, act: Callable (on arriving)}; {} = not in this place. Places override.
func library_spot(_spot: String) -> Dictionary:
	return {}


func _library_step(delta: float) -> void:
	if player == null:
		return
	if not _lib_walk.is_empty():
		_lib_walk["t"] = float(_lib_walk["t"]) + delta
		var legs: Array = _lib_walk["legs"]
		var flat := Vector2(player.global_position.x, player.global_position.z).distance_to(legs[0])
		var moved := Input.is_action_pressed("move_forward") or Input.is_action_pressed("move_back") \
			or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right")
		var last := legs.size() == 1
		var arrived := flat <= (float(_lib_walk["near"]) if last else 0.5)
		if arrived and not last:
			legs.pop_front()  # on to the next leg
			_lib_leg()
		elif arrived or moved or float(_lib_walk["t"]) > 14.0:
			var act: Callable = _lib_walk["act"] if arrived else Callable()  # a stopped walk does nothing more
			_lib_walk = {}
			if player.has_method("auto_walk_stop"):
				player.auto_walk_stop()
				player.velocity = Vector3.ZERO
			if act.is_valid():
				act.call()
		return
	if GameLibrary.pending.is_empty() or DoorSequence.active_in(self):
		_lib_settle = 0.0
		return
	_lib_settle += delta
	if _lib_settle < 0.4:
		return
	_lib_settle = 0.0
	var e := GameLibrary.take(String(GameManager.territory_address), Travel.door_of_scene(scene_file_path), Time.get_ticks_msec())
	if not e.is_empty():
		var why := library_go(e)
		if why != "":
			PromptFade.set_text(prompt_label, why)


## Places draw their board here.
func on_lines(_lines: Array, _fresh: Array) -> void:
	pass


func _process(_delta: float) -> void:
	_library_step(_delta)
	_search_step()
	if player == null or chat_ctl == null or chat_ctl.is_open() or DoorSequence.active_in(self):
		return
	var near := Vector2(player.global_position.x - exit_at.x, player.global_position.z - exit_at.z).length() < exit_radius
	if near != _near_exit:
		_near_exit = near
		PromptFade.set_text(prompt_label, ("%s  leave, back to %s" % [ControlsHelp.key_of("interact"), GameManager.territory_name]) if near else "")
	if player.global_position.y < floor_y - 25.0:  # fell off the edge of the Void
		player.global_position = exit_at + Vector3(0, 1.5, -2.0)
		player.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if chat_ctl == null or chat_ctl.is_open() or DoorSequence.active_in(self):
		return
	if event.is_action_pressed("chat") and not (_settings != null and _settings.visible):
		get_viewport().set_input_as_handled()
		chat_ctl.open()
	elif event.is_action_pressed("interact") and _near_exit and not panel_open():
		get_viewport().set_input_as_handled()
		_leave()
	elif event.is_action_pressed("interact") and place_search and place_search.focus >= 0 and not panel_open() \
			and prompt_label != null and prompt_label.text == "":
		get_viewport().set_input_as_handled()  # WP 18.4: nothing else here took Use: look at what you face
		place_search.do_verb("look_at", place_search.focus)
	elif event.is_action_pressed("controls_help") and help:
		get_viewport().set_input_as_handled()
		_close_settings()
		help.toggle()
	elif event.is_action_pressed("settings"):
		get_viewport().set_input_as_handled()
		_toggle_settings()
	elif event.is_action_pressed("ui_cancel") and ((help and help.visible) or (_settings and _settings.visible)):
		get_viewport().set_input_as_handled()
		if help and help.visible:
			help.toggle()
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_close_settings()
	elif event.is_action_pressed("ui_cancel") and pause != null:
		get_viewport().set_input_as_handled()
		if pause.is_open():
			pause.close()
			_pause_resume()
		else:
			pause.open(GameManager.territory_name, PauseMenu.sub_line("", "", PlayPath.line(PlayPath.now()) if Session.wallet != "" else ""))
			player.process_mode = Node.PROCESS_MODE_DISABLED


func _pause_resume() -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_pause_pick(what: String) -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT
	match what:
		"leave":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			_leave()
		"controls":
			if help:
				help.toggle()
		"settings":
			_toggle_settings()
		"front_door":
			get_tree().change_scene_to_file("res://scenes/ui/front_door.tscn")
		"games":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			ConsoleGo.open(get_tree())


## F2: the same settings as in the territory, here too.
func _toggle_settings() -> void:
	if _settings != null and _settings.visible:
		_close_settings()
		return
	if help and help.visible:
		help.toggle()
	if _settings == null:
		_settings = PanelContainer.new()
		_settings.set_script(load("res://scripts/ui/settings_menu.gd"))
		_settings.visible = false
		_panels.add_child(_settings)
		_settings.settings_closed.connect(_close_settings)
	_settings.show_menu()
	player.process_mode = Node.PROCESS_MODE_DISABLED


## F2 or F1 is open: Use and the place's own keys wait (Esc/F1/F2 still reach PlaceBase).
func panel_open() -> bool:
	return (_settings != null and _settings.visible) or (help != null and help.visible) or (pause != null and pause.is_open())


func _close_settings() -> void:
	if _settings == null or not _settings.visible:
		return
	_settings.hide_menu()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


static func load_piece(name: String) -> Node3D:
	return KitPieces.load_piece(name)
