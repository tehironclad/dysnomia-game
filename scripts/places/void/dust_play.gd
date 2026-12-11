class_name DustPlay
extends CanvasLayer
## Playing the Dust Arena (WP 26.2, LEARNINGS §153). At the lectern: pick two lines of the Void's board (◀ ▶), as the
## breeder does; their first 32 bytes are the parents' DNA, the later line's block the seed. Fight: the camera settles over
## the floor (TableSeat's glide) and you walk the attractor: W/S/A/D move it (her mouse, made keys: DnaArena.drive), hold
## Use to pull harder; your bear walks with it. Alone it is her rule: one attractor pulls both colours, and you choose
## which dust meets which. When one colour is gone the child takes 85 % after the survivor: its line rises on the pillar
## with her bear and her sigil. Keep it (this computer: LitterBook) or post it on the Void's board as your line. Free.
## For two (WP 26.2b): a live "dust" match here (Invites.dust_match) is played instead: player 0 names the parents at the
## lectern (the "parents" move), both machines play DnaArena in lockstep (DustNetRun; each colour its own player's
## attractor, the bell at 90 s), and both post their "final"; the match record says who won.

signal closed(score: int)

const KEYS := {"move_forward": DnaArena.AY_PLUS, "move_back": DnaArena.AY_MINUS, "move_left": DnaArena.AX_MINUS,
	"move_right": DnaArena.AX_PLUS, "interact": DnaArena.HOLD}

var place: Node3D                ## the Void (PlaceBase): its player, room feed and board
var floor3: DustFloor
var preview := false             ## tools' stills: the demo's hands, nothing kept, no sound
var auto_key := false            ## tools in a live match (screenshot.gd --invite=dust): this side's keys are the demo's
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
var _again_b: Button
var _other_b: Button
var _prev_pos := Vector3.ZERO
var _leaving := false
var match_id := ""               ## a match over the game server ("" = alone)
var me := -1                     ## 0 cyan / 1 magenta in the match
var run: DustNetRun
var _final_sent := false
var _named := false
var _other: DustNetRun           ## tools' net preview: the other machine, her demo's hands, here
var _wire: Array = []
var _frame := 0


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
	var m := Invites.dust_match(String(GameManager.territory_address))
	if not m.is_empty():
		match_id = String(m["id"])
		me = (m.get("players", []) as Array).find(Invites.me())
		Invites.sat_down(match_id)
		if not Invites.match_changed.is_connected(_on_match):
			Invites.match_changed.connect(_on_match)
	_pick()
	if match_id != "":
		_on_match(match_id)  # the parents may be named already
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
	_again_b = GrowlPanel._button(row, "Again", func():
		_result.visible = false
		_begin())
	_other_b = GrowlPanel._button(row, "Other lines", func():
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
	if match_id != "" and run == null:
		_on_match(match_id)  # the named lines may have just been read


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
		"Seed: block %d (the later line). The child takes 85 %% after the colour that survives. For two: invite a player online (%s → Dust)." % [
			seed, ControlsHelp.key_of("notifications")]
	if match_id != "":
		_net_picker()
	dna = DnaBreeder.child(a["text"], b["text"], seed)["dna"]
	floor3.draw_arena(null, dna)
	floor3.set_child("pick two lines, then fight")


# --- The fight -----------------------------------------------------------------------------------

## A match: player 0 names the parents here; player 1 waits for them (the log's "parents" move).
func _net_picker() -> void:
	var m := Invites.match_dict(match_id)
	var them := Invites.display(String(m["players"][1 - me])) if not m.is_empty() and me >= 0 else "—"
	_fight_b.text = "Name these parents and start" if me == 0 else "Waiting…"
	_fight_b.disabled = me != 0 or ia == ib or _named or a.is_empty()
	_pick_status.text = ("YOUR MATCH vs %s · you name the two lines (A cyan, B magenta); the next block's hash decides who plays which." % them) if me == 0 \
		else ("YOUR MATCH vs %s · %s names the two lines; the next block's hash decides who plays which colour." % [them, them])


func _on_match(id: String) -> void:
	if id != match_id or run != null:
		return
	var m := Invites.match_dict(id)
	if m.is_empty() or (m.get("parents", []) as Array).is_empty() or int(m.get("cyan", -1)) < 0:
		return
	var pa: Array = m["parents"]
	print("[Dust] #%s: the parents named %s; %d board lines read here" % [id, str(pa), lines.size()])
	var la := DustNetRun.find_line(lines, int(pa[0]), int(pa[1]))
	var lb := DustNetRun.find_line(lines, int(pa[2]), int(pa[3]))
	if la.is_empty() or lb.is_empty():
		_pick_status.text = "The two lines named aren't in this computer's read of the board yet: —"
		return
	a = DnaBreeder.parent_of(la)
	b = DnaBreeder.parent_of(lb)
	seed = DnaBreeder.seed_of(a, b)
	run = DustNetRun.new(match_id, me, a["text"], b["text"], seed, int(m["cyan"]))
	arena = run.arena
	print("[Dust] #%s: playing as %s (block %d's hash), seed %d" % [match_id, "cyan" if run.team == 0 else "magenta", int(m.get("sides_block", -1)), seed])
	_start_seat("LIVE MATCH #%s · you are %s (block %d's hash decided) · your keys go to the other machine and theirs come here." % [
		match_id, "CYAN" if run.team == 0 else "MAGENTA", int(m.get("sides_block", -1))])


func _start_seat(badge: String) -> void:
	_picker.visible = false
	var c := DnaBreeder.child(a["text"], b["text"], seed)
	dna = c["dna"]
	child_text = c["text"]
	winner = ""
	_prev_pos = _avatar_at()
	seat.title.text = "THE DUST ARENA · FOR TWO"
	seat.enter(place.global_transform * DustFloor.view_local(), 58.0, null, [place.get("hud_layer")] if place.get("hud_layer") else [])
	seat.howto.setup(howto_spec())
	if not preview and not auto_key:
		seat.howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0)  # a match never waits on one player's card
	seat.set_controls(controls())
	seat.set_badge(badge, true)


func fight() -> void:
	if a.is_empty() or ia == ib:
		return
	if match_id != "":
		if me == 0 and not _named:
			_named = true
			Invites.send_move(match_id, "parents", DustNetRun.parents_args(lines[ia], lines[ib]))
			_fight_b.disabled = true
			_pick_status.text = "Named: waiting for the game server's log…"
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
	if match_id != "" or run != null:
		return {"title": "The Dust Arena for two", "tag": "the Void", "rules": PackedStringArray([
			"You are %s. Your ring pulls only YOUR colour's dust; the other player's ring pulls theirs." % ("CYAN (parent A)" if run == null or run.team == 0 else "MAGENTA (parent B)"),
			"Two motes that touch fight: speed × size × strength; the stronger takes the other and grows. Lead yours into theirs where you are stronger.",
			"One colour gone wins. At 90 s the bell: the colour with more dust wins; level is a draw. The child takes 85 % after the winner.",
			"Both machines play the same battle from both players' keys; both post their end, and only an end both agree on counts. No stake."]),
			"controls": controls(), "accent": TableSeat.ICE, "verb": "fight", "esc": "concede and leave"}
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
	if run != null and seat.howto.is_card_open() and not auto_key:
		return 0
	if auto_key and run != null:
		return run.demo_bits()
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
	if run != null:
		_net_process(delta)
		return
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


func _net_process(delta: float) -> void:
	if preview:
		_preview_frame()
	else:
		for body in Invites.ssang_take(match_id):
			run.receive(body)
		run.tick(delta, _bits, func(bd): Invites.ssang_send(match_id, bd))  # the lockstep never pauses: keys are none while the card shows
	floor3.draw_arena(arena, dna)
	if not arena.over:
		child_text = DnaBreeder.story(a["text"], b["text"], seed, arena.bias_a)
		floor3.set_child(child_text)
	floor3.set_hud("CYAN %d %%  ·  MAGENTA %d %%  ·  %d s" % [roundi(arena.bias_a * 100.0), 100 - roundi(arena.bias_a * 100.0),
		maxi(0, (DnaArena.BELL - arena.steps) / 60)])
	seat.stats.text = "cyan %d · magenta %d\nstep %d%s" % [arena.count_a, arena.count_b, arena.steps, "\nwaiting for the other machine…" if run.stalled() else ""]
	_place_avatar(delta)
	if run.finished and not _final_sent:
		_final_sent = true
		if not preview:
			Invites.send_move(match_id, "final", run.final_args)
		_ended()
	if _final_sent and _result.visible:
		var v := _net_verdict()
		if v != "":
			_result_l.text = "%s\n“%s”\n%s" % [v, child_text, DnaBreeder.traits_line(dna)]


## What the match record says (both machines' finals), or "" while the other's end hasn't come.
func _net_verdict() -> String:
	if preview:
		return "PREVIEW: %s" % ("cyan survived" if arena.winner == "A" else ("magenta survived" if arena.winner == "B" else "a draw at the bell"))
	var m := Invites.match_dict(match_id)
	if m.is_empty() or String(m.get("status", "")) != "over":
		return "Your battle ended. Waiting for the other machine's end…"
	if m.get("no_result", false):
		return "No result: the two machines' battles ended differently."
	if m.get("push", false):
		return "A draw."
	return "You won." if String(m.get("winner", "")) == Invites.me() else "%s won." % Invites.display(String(m.get("winner", "")))


## Tools: both machines on this one, over a pretend wire four frames long; her demo's hands for both (nothing sent).
func _preview_frame() -> void:
	_frame += 1
	for pr in [[run, 1], [_other, 0]]:
		var r: DustNetRun = pr[0]
		var to: int = pr[1]
		r.tick(1.0 / 60.0, r.demo_bits, func(bd):
			var body: Dictionary = bd.duplicate()
			body["match"] = match_id
			body["by"] = 1 - to
			_wire.append([_frame + 4, to, body]))
	var keep: Array = []
	for w in _wire:
		if int(w[0]) <= _frame:
			(run if int(w[1]) == 0 else _other).receive(w[2])
		else:
			keep.append(w)
	_wire = keep


## Tools (--dust=net[:steps]): a match against the demo on this machine, PREVIEW.
func preview_net(steps: int) -> void:
	if lines.size() < 2:
		return
	match_id = "d0preview"
	me = 0
	a = DnaBreeder.parent_of(lines[0])
	b = DnaBreeder.parent_of(lines[1])
	seed = DnaBreeder.seed_of(a, b)
	run = DustNetRun.new(match_id, 0, a["text"], b["text"], seed)
	_other = DustNetRun.new(match_id, 1, a["text"], b["text"], seed)
	arena = run.arena
	_start_seat("LIVE MATCH · PREVIEW: the other machine is the demo on this computer; nothing is sent.")
	for i in steps:
		_preview_frame()
		if run.finished:
			break
	_net_process(0.0)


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
	var said := {"A": "CYAN SURVIVED", "B": "MAGENTA SURVIVED"}.get(winner, "THE BELL: A DRAW") as String
	floor3.set_hud(said)
	seat.call_out(said, DnaBreeder.CYAN if winner == "A" else (DnaBreeder.MAGENTA if winner == "B" else TableSeat.GOLD), 3.0)
	_result_l.text = ("The child, 85 %% after parent %s:\n“%s”\n%s" % [winner, child_text, DnaBreeder.traits_line(dna)]) if winner in ["A", "B"] \
		else "A draw at the bell: the even child.\n“%s”\n%s" % [child_text, DnaBreeder.traits_line(dna)]
	_keep_b.disabled = preview
	_post_b.disabled = preview
	_again_b.visible = run == null  # a match is played once
	_other_b.visible = run == null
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
	var mine := arena.split and run != null and run.team == 1
	var to := place.global_transform * (floor3.position + DustFloor.to_local3(arena.mx2 if mine else arena.mx, arena.my2 if mine else arena.my))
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
		if run != null:
			if not run.finished and not preview:
				Invites.send_move(match_id, "concede")  # leaving a live match concedes it
			stand_up()
		elif arena != null and not arena.over:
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
	if Invites.match_changed.is_connected(_on_match):
		Invites.match_changed.disconnect(_on_match)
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
