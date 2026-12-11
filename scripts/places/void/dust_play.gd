class_name DustPlay
extends CanvasLayer
## Playing the Dust Arena (WP 26.2, LEARNINGS §153). At the lectern: pick two lines of the Void's board (◀ ▶), as the
## breeder does; their first 32 bytes are the parents' DNA, the later line's block the seed. Fight: the camera settles over
## the floor (TableSeat's glide) and you walk the attractor: W/S/A/D move it (her mouse, made keys: DnaArena.drive), hold
## Use to pull harder; your bear walks with it. Alone it is her rule: one attractor pulls both colours, and you choose
## which dust meets which. When one colour is gone the child takes 85 % after the survivor: its line rises on the pillar
## with her bear and her sigil. Keep it (this computer: LitterBook) or post it on the Void's board as your line. Free.

signal closed(score: int)

const KEYS := {"move_forward": DnaArena.AY_PLUS, "move_back": DnaArena.AY_MINUS, "move_left": DnaArena.AX_MINUS,
	"move_right": DnaArena.AX_PLUS, "interact": DnaArena.HOLD}

var place: Node3D                ## the Void (PlaceBase): its player, room feed and board
var floor3: DustFloor
var preview := false             ## tools' stills: the demo's hands, nothing kept, no sound
var lines: Array = []
var ia := 0
var ib := 1
var a := {}
var b := {}
var seed := 0
var arena: DnaArena
var dna := PackedByteArray()
var child_text := ""
var winner := ""
var kept := false
var seat: TableSeat
var _acc := 0.0
var _picker: PanelContainer
var _pa: Label
var _pb: Label
var _pick_status: Label
var _result: PanelContainer
var _result_l: Label
var _keep_b: Button
var _post_b: Button
var _fight_b: Button
var _prev_pos := Vector3.ZERO
var _leaving := false


func _ready() -> void:
	layer = 25
	seat = TableSeat.new()
	seat.name = "DustSeat"
	place.add_child(seat)
	_build_picker()
	_build_result()
	_gather()
	var feed: RoomFeed = place.call("room_feed") if place.has_method("room_feed") else null
	if feed and not feed.lines_changed.is_connected(_on_lines):
		feed.lines_changed.connect(_on_lines)
	_pick()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _panel(accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(accent)
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.9)
	for side in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + side, 12)
	p.add_theme_stylebox_override("panel", sb)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -330
	p.offset_right = 330
	p.offset_bottom = -70
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)
	return p


func _build_picker() -> void:
	_picker = _panel(DnaBreeder.CYAN)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_picker.add_child(v)
	var t := GrowlPanel._label(v, DeepFieldTheme.FS_LEAD, DnaBreeder.CYAN)
	t.text = "THE DUST ARENA · two lines of the Void's board, one child"
	_pa = _parent_row(v, "A · CYAN", DnaBreeder.CYAN)
	_pb = _parent_row(v, "B · MAGENTA", DnaBreeder.MAGENTA)
	_pick_status = GrowlPanel._label(v, DeepFieldTheme.FS_SMALL, DeepFieldTheme.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_fight_b = GrowlPanel._button(row, "Fight on the floor", fight)
	GrowlPanel._button(row, "Leave (%s)" % ControlsHelp.key_of("ui_cancel"), stand_up)


func _parent_row(parent: Control, which: String, col: Color) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	parent.add_child(h)
	var l := GrowlPanel._label(h, DeepFieldTheme.FS_SMALL, col)
	l.text = which
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(110, 0)
	var w := which.substr(0, 1)
	GrowlPanel._button(h, "◀", func(): _step(w, 1))
	GrowlPanel._button(h, "▶", func(): _step(w, -1))
	var body := GrowlPanel._label(h, DeepFieldTheme.FS_SMALL, DeepFieldTheme.INK)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return body


func _build_result() -> void:
	_result = _panel(DnaBreeder.MAGENTA)
	_result.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_result.add_child(v)
	_result_l = GrowlPanel._label(v, DeepFieldTheme.FS_BODY, DeepFieldTheme.INK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_keep_b = GrowlPanel._button(row, "Keep it (this computer)", keep)
	_post_b = GrowlPanel._button(row, "Post it on the board…", post)
	GrowlPanel._button(row, "Again", func():
		_result.visible = false
		_begin())
	GrowlPanel._button(row, "Other lines", func():
		_result.visible = false
		_back_to_picker())
	GrowlPanel._button(row, "Leave", stand_up)


# --- The parents ---------------------------------------------------------------------------------

func _gather() -> void:
	lines.clear()
	var feed: RoomFeed = place.call("room_feed") if place.has_method("room_feed") else null
	if feed:
		for i in range(feed.lines.size() - 1, -1, -1):
			var l: Dictionary = feed.lines[i]
			if ChatLines.is_chain_shaped(l) and String(l.get("text", "")).strip_edges() != "":
				lines.append(l)
			if lines.size() >= 80:
				break


func _on_lines(_ls: Array) -> void:
	var had := lines.size()
	_gather()
	if had < 2 and lines.size() >= 2:
		_pick()


func _step(which: String, d: int) -> void:
	if lines.size() < 2:
		return
	if which == "A":
		ia = posmod(ia + d, lines.size())
	else:
		ib = posmod(ib + d, lines.size())
	_pick()


func _pick() -> void:
	if lines.size() < 2:
		a = {}
		b = {}
		_pa.text = "—"
		_pb.text = "—"
		_pick_status.text = "Fewer than two lines of the Void's board were read yet: —"
		_fight_b.disabled = true
		return
	ia = clampi(ia, 0, lines.size() - 1)
	ib = clampi(ib, 0, lines.size() - 1)
	a = DnaBreeder.parent_of(lines[ia])
	b = DnaBreeder.parent_of(lines[ib])
	seed = DnaBreeder.seed_of(a, b)
	_pa.text = "“%s” · block %d" % [DnaBreeder.cut16(String(a["text"]), 64), int(a["block"])]
	_pb.text = "“%s” · block %d" % [DnaBreeder.cut16(String(b["text"]), 64), int(b["block"])]
	_fight_b.disabled = ia == ib
	_pick_status.text = "Both the same line: pick another." if ia == ib else \
		"Seed: block %d (the later line). The child takes 85 %% after the colour that survives." % seed
	dna = DnaBreeder.child(a["text"], b["text"], seed)["dna"]
	floor3.draw_arena(null, dna)
	floor3.set_child("pick two lines, then fight")


# --- The fight -----------------------------------------------------------------------------------

func fight() -> void:
	if a.is_empty() or ia == ib:
		return
	_picker.visible = false
	var v := place.global_transform * DustFloor.view_local()
	seat.title.text = "THE DUST ARENA"
	seat.enter(v, 58.0, null, [place.get("hud_layer")] if place.get("hud_layer") else [])
	seat.howto.setup(howto_spec())
	if not preview:
		seat.howto.open_card(GameHowto.Mode.KEY)
	seat.set_controls(controls())
	_begin()


func _begin() -> void:
	arena = DnaArena.new(DnaBreeder.dna_of(a["text"]), DnaBreeder.dna_of(b["text"]), seed)
	var c := DnaBreeder.child(a["text"], b["text"], seed)
	dna = c["dna"]
	child_text = c["text"]
	winner = ""
	kept = false
	_acc = 0.0
	_prev_pos = _avatar_at()
	_place_avatar(0.0)
	seat.set_badge("ALONE · the original rule: one attractor pulls both colours. Free; nothing is posted unless you post the child.", false)


func howto_spec() -> Dictionary:
	return {"title": "The Dust Arena", "tag": "the Void", "rules": PackedStringArray([
		"Cyan dust is parent A's, magenta is parent B's. Your attractor (the ring you walk) pulls ALL the dust: where they meet, they fight.",
		"Two motes that touch fight: speed × size × strength; the stronger takes the other and grows. A tie goes to the other.",
		"When one colour is gone, the child takes 85 % after the survivor: a line from both parents' words, a bear and a sigil.",
		"Keep the child on this computer, or post it on the Void's board as your own line. Nothing else is sent."]),
		"controls": controls(), "accent": TableSeat.ICE, "verb": "fight", "esc": "leave"}


func controls() -> Array:
	return [["%s %s %s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_back"), ControlsHelp.key_of("move_right")], "walk the attractor"],
		["hold %s" % ControlsHelp.key_of("interact"), "pull harder"]]


## Your byte for this step: the keys held (or, in a tool's still, the demo's hands: toward the thicker enemy dust).
func _bits() -> int:
	if preview:
		return _demo_bits()
	var out := 0
	for k in KEYS:
		if InputMap.has_action(k) and Input.is_action_pressed(k):
			out |= int(KEYS[k])
	return out


func _demo_bits() -> int:
	var tx := 300.0
	var ty := 160.0
	if arena.count_a > 0 and arena.count_b > 0:
		var sx := 0.0
		var sy := 0.0
		var n := 0
		for p in arena.dust:
			if p["team"] == 1:
				sx += p["x"]
				sy += p["y"]
				n += 1
		if n > 0:
			tx = sx / n
			ty = sy / n
	var out := 0
	if tx > arena.mx + 4.0:
		out |= DnaArena.AX_PLUS
	elif tx < arena.mx - 4.0:
		out |= DnaArena.AX_MINUS
	if ty > arena.my + 4.0:
		out |= DnaArena.AY_PLUS
	elif ty < arena.my - 4.0:
		out |= DnaArena.AY_MINUS
	return out | (DnaArena.HOLD if arena.steps % 90 < 30 else 0)


func _process(delta: float) -> void:
	if arena == null or not seat.is_active():
		return
	if seat.howto.is_card_open():
		return
	_acc += delta
	var n := 0
	while _acc >= 1.0 / DnaArena.STEP_HZ and n < 4 and not arena.over:
		_acc -= 1.0 / DnaArena.STEP_HZ
		n += 1
		tick()
	_acc = minf(_acc, 0.1)
	_place_avatar(delta)


## One step of the battle (tools call it directly).
func tick() -> void:
	arena.drive(0, _bits())
	var ended := arena.step()
	if not arena.over:
		child_text = DnaBreeder.story(a["text"], b["text"], seed, arena.bias_a)
	floor3.draw_arena(arena, dna)
	floor3.set_hud("CYAN %d %%  ·  MAGENTA %d %%" % [roundi(arena.bias_a * 100.0), 100 - roundi(arena.bias_a * 100.0)])
	floor3.set_child(child_text)
	seat.stats.text = "A (cyan) %d · B (magenta) %d\nstep %d" % [arena.count_a, arena.count_b, arena.steps]
	if ended:
		_ended()


func _ended() -> void:
	winner = arena.winner
	var c := DnaBreeder.child(a["text"], b["text"], seed, winner)
	dna = c["dna"]
	child_text = c["text"]
	floor3.draw_arena(arena, dna)
	floor3.set_child(child_text, "🔥 ")
	floor3.set_hud("%s SURVIVED" % ("CYAN" if winner == "A" else "MAGENTA"))
	seat.call_out("%s SURVIVED" % ("CYAN (A)" if winner == "A" else "MAGENTA (B)"), DnaBreeder.CYAN if winner == "A" else DnaBreeder.MAGENTA, 3.0)
	_result_l.text = "The child, 85 %% after parent %s:\n“%s”\n%s" % [winner, child_text, DnaBreeder.traits_line(dna)]
	_keep_b.disabled = preview
	_post_b.disabled = preview
	_result.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _avatar_at() -> Vector3:
	var pl: Node3D = place.get("player")
	return pl.global_position if pl else Vector3.ZERO


## Your bear walks with the attractor: placed on it, facing the way it moves, its walk clip from the speed.
func _place_avatar(delta: float) -> void:
	var pl: Node3D = place.get("player")
	if pl == null or arena == null:
		return
	var to := place.global_transform * (floor3.position + DustFloor.to_local3(arena.mx, arena.my))
	to.y = pl.global_position.y
	pl.global_position = to
	var vel := (to - _prev_pos) / maxf(delta, 0.001) if delta > 0.0 else Vector3.ZERO
	_prev_pos = to
	var model: Node3D = pl.get_node_or_null("PlayerModel")
	if model:
		if vel.length() > 0.3:
			model.global_rotation.y = atan2(vel.x, vel.z)
		if model.has_method("update_movement"):
			model.update_movement(Vector3(vel.x, 0, vel.z), true, false)


# --- After ---------------------------------------------------------------------------------------

func keep() -> void:
	if preview or kept:
		return
	var w := winner if winner in ["A", "B"] else ""
	if LitterBook.keep(Session.wallet, LitterBook.entry(a, b, seed, w, child_text)):
		kept = true
		_result_l.text += "\nKept on this computer: your litter holds %d." % LitterBook.load_for(Session.wallet).size()
	_keep_b.disabled = true


## The Void's board opens with "🧬 <child>" written: you send it (LAU.Chat), or not.
func post() -> void:
	if preview or child_text == "":
		return
	var line := DnaBreeder.say_line(child_text)
	var ctl = place.get("chat_ctl")
	stand_up()
	if ctl:
		ctl.open()
		ctl.chat.prefill(line)


func _back_to_picker() -> void:
	arena = null
	floor3.draw_arena(null, dna)
	if seat.is_active():
		seat.leave()
	_picker.visible = true
	_pick()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if arena != null and not arena.over:
			_back_to_picker()
		else:
			stand_up()


func stand_up() -> void:
	if _leaving:
		return
	_leaving = true
	arena = null
	if floor3:
		floor3.draw_arena(null, PackedByteArray())
		floor3.set_child("pick two lines, then fight")
		floor3.set_hud("")
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	var feed: RoomFeed = place.call("room_feed") if place and place.has_method("room_feed") else null
	if feed and feed.lines_changed.is_connected(_on_lines):
		feed.lines_changed.disconnect(_on_lines)
	closed.emit(0)
	queue_free()


## Tools: run `steps` steps on the demo's hands (or to the end), then hold the still.
func preview_fight(steps: int) -> void:
	fight()
	for i in steps:
		if arena.over:
			break
		tick()
	_place_avatar(0.0)
