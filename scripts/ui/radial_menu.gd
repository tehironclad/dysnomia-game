class_name RadialMenu
extends Control
## One-handed play (WP 15.10, LEARNINGS §91; ideas §5 #25). Hold the right mouse button (or the pad's right trigger)
## and a ring opens: Use, the Field, the Guide, the levels, the menu, and this place's verbs (RoomVerbs). Move the
## mouse (or the right stick) toward a slot and let go: it does that. A tap leaves the ring open: point and click.
## Every slot is an existing action (ControlsHelp.ACTIONS, remapped as the player set them) or a room verb, so nothing
## new happens here: the slot sends the action's press, or runs the verb as the chat bar would ("/su"). A key the first
## hour still hides (FirstHour) is no slot. Owned by ChatFeed's overlay, so it is the same in every place.

const FIXED := [["interact", "Use"], ["open_field", "The Field"], ["guide", "Guide"], ["levels", "Levels"], ["ui_cancel", "Menu"]]
const MAX_SLOTS := 10
const DEAD := 28.0       ## px of pointer travel before a slot is picked
const TAP_S := 0.25      ## a shorter hold leaves the ring open
const R_IN := 96.0
const R_OUT := 290.0

static var is_open := false  ## the camera's stick look waits while the ring is open

var place := ""          ## the RoomVerbs place in play ("" = only the fixed slots)
var slots: Array = []    ## [{id, words, action, verb}]
var picked := -1
var _held_s := 0.0
var _sticky := false
var _vec := Vector2.ZERO
var _mouse_was := Input.MOUSE_MODE_VISIBLE
var _labels: Array[Label] = []


## Pure: the ring's slots for a place. `allowed(action)` says whether a key may be used now (FirstHour).
static func slots_for(p_place: String, allowed: Callable = Callable()) -> Array:
	var out: Array = []
	var seen := {}
	for f in FIXED:
		if allowed.is_valid() and not bool(allowed.call(f[0])):
			continue
		out.append({"id": f[0], "words": f[1], "action": f[0], "verb": ""})
		seen[f[0]] = true
	for v in RoomVerbs.table(p_place):
		if out.size() >= MAX_SLOTS:
			break
		var key := String(v.get("key", ""))
		if not (v.get("nouns", []) as Array).is_empty() and key == "":
			continue  # "go <where>" needs a word: the chat bar's verb, not a slot
		if key != "" and (seen.has(key) or (allowed.is_valid() and not bool(allowed.call(key)))):
			continue
		var words := String(v["words"])
		out.append({"id": String(v["id"]), "words": words.get_slice(":", 0).get_slice("(", 0).strip_edges().left(26),
			"action": key, "verb": "" if key != "" else String(v["id"])})
		if key != "":
			seen[key] = true
	return out


## Pure: which of `n` slots a pointer offset `v` points at (slot 0 at the top, clockwise); -1 inside the dead zone.
static func pick(v: Vector2, n: int, dead: float = DEAD) -> int:
	if n <= 0 or v.length() < dead:
		return -1
	var a := fposmod(atan2(v.x, -v.y), TAU)  # 0 = up, clockwise
	return int(floor(a / TAU * n + 0.5)) % n


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


## WP 17.2: what you face in the town turns the ring into her verbs on it (TownSearch.ring_slots) and Menu.
var title := ""


func open(p_place: String) -> void:
	place = p_place
	slots = slots_for(place, func(a): return FirstHour.allows(a))
	title = ""
	var sc := get_tree().current_scene if is_inside_tree() else null
	var ts = sc.get("town_search") if sc != null else null
	if ts == null and sc != null:
		ts = sc.get("place_search")  # WP 18.4: the things inside a place
	if ts != null and ts.focus >= 0:
		var her: Array = ts.ring_slots()
		if not her.is_empty():
			slots = her.slice(0, MAX_SLOTS - 1) + [{"id": "ui_cancel", "words": "Menu", "action": "ui_cancel", "verb": ""}]
			title = String(ts.focused_name()) if ts is PlaceSearch else String(TownObjects.entry(String(ts.focused()["id"]))["name"])
	picked = -1
	_held_s = 0.0
	_sticky = false
	_vec = Vector2.ZERO
	_mouse_was = Input.get_mouse_mode()
	for l in _labels:
		l.queue_free()
	_labels.clear()
	for s in slots:
		var l := Label.new()
		l.text = String(s["words"])
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
		l.add_theme_color_override("font_color", DeepFieldTheme.INK)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_labels.append(l)
	visible = true
	is_open = true
	_layout()
	queue_redraw()


func close() -> void:
	visible = false
	is_open = false
	if _sticky and _mouse_was == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _centre() -> Vector2:
	return size * 0.5


func _layout() -> void:
	var n := slots.size()
	for i in n:
		var a := TAU * i / n
		var at := _centre() + Vector2(sin(a), -cos(a)) * (R_IN + R_OUT) * 0.5
		var l := _labels[i]
		var key := ControlsHelp.key_of(String(slots[i]["action"])) if String(slots[i]["action"]) != "" and slots[i]["action"] != "ui_cancel" else ("Esc" if slots[i]["action"] == "ui_cancel" else "/" + String(slots[i]["verb"]))
		if slots[i].has("line"):
			key = HerVerbs.OGHAM[HerVerbs.VERBS.find(String(slots[i]["id"]).trim_prefix("her_"))]  # her letter, by name
		l.text = "%s\n%s" % [String(slots[i]["words"]), key]
		l.size = Vector2(140, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = at - Vector2(70, 24)


func _process(delta: float) -> void:
	if not visible:
		return
	_held_s += delta
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() > 0.4:
		_vec = stick * 100.0
	var p := pick(_vec, slots.size())
	if p != picked:
		picked = p
		queue_redraw()
	if not _sticky and not Input.is_action_pressed("radial"):
		_release()


func _release() -> void:
	if picked >= 0:
		_fire(slots[picked])
		close()
	elif _held_s < TAP_S:
		_sticky = true  # a tap: point and click
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		Input.warp_mouse(get_viewport_rect().size * 0.5)
	else:
		close()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_vec = (event.position - _centre()) if _sticky else (_vec + event.relative).limit_length(R_OUT)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if _sticky and event.button_index == MOUSE_BUTTON_LEFT:
			if picked >= 0:
				_fire(slots[picked])
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Does the slot: the action's press and release (remapped keys follow), or the room's verb as the chat bar runs it.
func _fire(s: Dictionary) -> void:
	var a := String(s.get("action", ""))
	if a != "":
		_send(a)
	elif s.has("line"):  # her verb on what you face: as the chat bar runs "> open the …"
		var why := String(ChatFeed.run_verb(String(s["line"])))
		var sc := get_tree().current_scene
		var hud = sc.get("hud") if sc else null
		if why != "" and hud != null and hud.has_method("ticker"):
			hud.ticker(why)
	elif String(s.get("verb", "")) != "":
		var why := String(ChatFeed.run_verb("/" + String(s["verb"])))
		var sc := get_tree().current_scene
		var hud = sc.get("hud") if sc else null
		if why != "" and hud != null and hud.has_method("ticker"):
			hud.ticker(why)


func _send(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _draw() -> void:
	var c := _centre()
	var n := slots.size()
	draw_circle(c, R_OUT, Color(0.02, 0.025, 0.04, 0.78))
	draw_circle(c, R_IN - 6.0, Color(0.0, 0.0, 0.0, 0.5))
	draw_arc(c, R_OUT, 0, TAU, 96, Color(DeepFieldTheme.ICE, 0.6), 1.5, true)
	draw_arc(c, R_IN - 6.0, 0, TAU, 64, Color(DeepFieldTheme.ICE, 0.35), 1.0, true)
	for i in n:
		var a := TAU * (i + 0.5) / n
		draw_line(c + Vector2(sin(a), -cos(a)) * (R_IN - 6.0), c + Vector2(sin(a), -cos(a)) * R_OUT, Color(DeepFieldTheme.ICE, 0.18), 1.0)
	if picked >= 0 and n > 0:
		var a0 := TAU * (picked - 0.5) / n
		var a1 := TAU * (picked + 0.5) / n
		var pts := PackedVector2Array()
		for k in 17:
			var a := lerpf(a0, a1, k / 16.0)
			pts.append(c + Vector2(sin(a), -cos(a)) * R_OUT)
		for k in 17:
			var a := lerpf(a1, a0, k / 16.0)
			pts.append(c + Vector2(sin(a), -cos(a)) * (R_IN - 6.0))
		draw_colored_polygon(pts, Color(DeepFieldTheme.ICE, 0.22))
	if _vec.length() > 2.0:
		draw_line(c, c + _vec.limit_length(R_IN - 10.0), Color(DeepFieldTheme.ICE, 0.8), 2.0, true)
	if title != "":
		draw_string(get_theme_default_font(), c + Vector2(-R_IN + 8.0, 6.0), title, HORIZONTAL_ALIGNMENT_CENTER, (R_IN - 8.0) * 2.0, DeepFieldTheme.FS_BODY, DeepFieldTheme.INK)
	var hint := "let go to choose · a tap: point and click" if not _sticky else "click a slot · Esc closes"
	draw_string(get_theme_default_font(), c + Vector2(-R_OUT, R_OUT + 24.0), hint, HORIZONTAL_ALIGNMENT_CENTER, R_OUT * 2.0, DeepFieldTheme.FS_MIN)
