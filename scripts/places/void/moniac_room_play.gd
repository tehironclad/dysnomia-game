class_name MoniacRoomPlay
extends CanvasLayer
## Working the MONIAC on its deck (WP 26.4, LEARNINGS §157). The camera settles off the deck's front edge (TableSeat's
## glide) over her six chambers on the Antikythera's arbors; the run is MoniacPanel's (MoniacPuzzle at 10 Hz), its card
## shrunk to a strip (`compact`); the machine draws it (AntikytheraMachine.show_moniac): the water in the glass against
## each chamber's lit head, the four valve wheels turning, the one in hand lit. A/D pick a wheel, W/S open or shut it; Esc.
## For two (`match_id` set): MoniacNetRun in lockstep over the game server: player 0 holds the two valves out of income
## (savings, tax), player 1 the two that return it (interest, spending); A/D pick between your own two. Both machines post
## their "final"; the match record says how long they held the balance together.

signal closed(score: int)

var machine: AntikytheraMachine
var panel: MoniacPanel
var hide_layers: Array = []
var seat: TableSeat
var match_id := ""
var ghost: Dictionary = {}  ## WP 27.1: a run with a ghost partner (GhostPartner: its half is the other player's keys)
var gp: GhostPartner
var run: MoniacNetRun
var me := -1
var sel := 0
var auto_key := false       ## tools in a live run (screenshot.gd --invite=moniac2): this side's hands are the demo's
var _queue: Array = []
var _final_sent := false
var _leaving := false
var _strip: Label


func _ready() -> void:
	layer = 24
	seat = TableSeat.new()
	seat.name = "MoniacSeat"
	machine.add_child(seat)
	if match_id != "" or not ghost.is_empty():
		_start_net()
		return
	panel.compact = true
	add_child(panel)
	panel.closed.connect(_on_closed)
	seat.title.text = "THE MONIAC · under the Antikythera"
	seat.enter(machine.deck_view(), 68.0, null, hide_layers)
	seat.set_badge("PRACTICE · on this computer only: nothing is posted. Bring the six chambers to their lit heads and hold them.", false)


func _start_net() -> void:
	var m := {}
	if not ghost.is_empty():
		gp = GhostPartner.new(ghost)
		run = gp.run
		me = run.me
	else:
		m = Invites.match_dict(match_id)
		me = (m.get("players", []) as Array).find(Invites.me())
		if m.is_empty():
			me = 0  # a tool's preview (PREVIEW: no match, nothing sent)
		else:
			Invites.sat_down(match_id)
			if get_node_or_null("/root/Net") and Net.ghosts_here():
				Invites.send_move(match_id, "variant", [0])  # WP 27.1: the server keeps this run's halves as ghosts
		run = MoniacNetRun.new(match_id, me)
	sel = MoniacNetRun.ROLE_VALVES[maxi(me, 0)][0]
	var box := PanelContainer.new()
	box.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#5fd3ff"))
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.82)
	for side in ["left", "right", "top", "bottom"]:
		sb.set("content_margin_" + side, 10)
	box.add_theme_stylebox_override("panel", sb)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_bottom = -64.0
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(box)
	_strip = Label.new()
	_strip.theme_type_variation = "MonoLabel"
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.custom_minimum_size = Vector2(760, 0)
	box.add_child(_strip)
	var them := Invites.display(String(m["players"][1 - me])) if me >= 0 and not m.is_empty() else "the other player"
	seat.title.text = "THE MONIAC FOR TWO"
	seat.enter(machine.deck_view(), 68.0, null, hide_layers)
	if gp:
		seat.set_badge("WITH A GHOST · you hold %s, %s's ghost holds %s · its half of a run kept by the game server: it plays what it played" % [
			MoniacNetRun.ROLES[me], gp.who(), MoniacNetRun.ROLES[1 - me]], true)
	else:
		seat.set_badge(("PREVIEW · the demo's hands on both sides, nothing sent" if m.is_empty() else "LIVE RUN #%s" % match_id) + " · you hold %s, %s holds %s · one economy together; your turns go to their machine and theirs come here" % [
			MoniacNetRun.ROLES[maxi(me, 0)], them, MoniacNetRun.ROLES[1 - maxi(me, 0)]], true)
	seat.howto.setup(_howto_net())
	if not auto_key:
		seat.howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0)  # never waits on one player's card
	seat.set_controls(_controls())


func _howto_net() -> Dictionary:
	return {"title": "The MONIAC for two", "tag": "the chambers under the Antikythera", "accent": Color("#5fd3ff"),
		"rules": PackedStringArray(["One economy, two pairs of hands. All the water starts in the Income Reservoir Y; bring every chamber to its lit head: Y 600 mm, C 450, S 150, I 150, G 100, T 100.",
			"One of you holds the valves out of income (the savings rate, the tax rate), the other the two that return it (the interest throttle from S into I, the spending tap from T into G).",
			("You hold %s. Shocks come from the seed: say what you need in the chat (T)." % MoniacNetRun.ROLES[maxi(me, 0)]) if gp == null else
			("You hold %s; %s's ghost turns the other two as it once turned them: it can't hear you, so work to its hands." % [MoniacNetRun.ROLES[me], gp.who()]),
			"Both machines run the same water from both players' turns; both post their end, and the run counts only when they agree. No stake." if gp == null else
			"At the end your half goes to the game server; it replays the run, and only if its replay agrees is your half kept for the next player."]),
		"controls": _controls(), "verb": "open the header", "esc": "leave (ends the run)"}


func _controls() -> Array:
	return [["%s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")], "pick a valve" if run == null else "pick one of your two valves"],
		["%s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_back")], "open / shut it"]]


func _unhandled_input(event: InputEvent) -> void:
	if run == null:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not run.finished and gp == null:
			Invites.send_move(match_id, "concede")
		_on_closed(0)
		return
	var mine: Array = MoniacNetRun.ROLE_VALVES[maxi(me, 0)]
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		sel = mine[1] if sel == mine[0] else mine[0]
	elif event.is_action_pressed("move_forward"):
		_queue.append(MoniacNetRun.code_of(sel, 1))
	elif event.is_action_pressed("move_back"):
		_queue.append(MoniacNetRun.code_of(sel, -1))
	else:
		return
	get_viewport().set_input_as_handled()


func _my_code() -> int:
	if auto_key:
		return run.demo_code()
	return int(_queue.pop_front()) if not _queue.is_empty() else 0


func _net_process(delta: float) -> void:
	if gp == null:
		for body in Invites.ssang_take(match_id):
			run.receive(body)
	run.tick(delta, _my_code, (func(_b): pass) if gp else func(b): Invites.ssang_send(match_id, b))
	_show_net()
	if run.finished and not _final_sent:
		_final_sent = true
		get_tree().call_group("pair_board", "refresh_soon")  # WP 27.2: the season's board may have moved
		if gp:
			gp.hand_in(get_tree())
		else:
			Invites.send_move(match_id, "final", run.final_args)


func _show_net() -> void:
	var s := run.sim
	machine.show_moniac(s.lv, s.valve, sel, MoniacNetRun.ROLE_VALVES[maxi(me, 0)])
	seat.stats.text = "%d s left · held %d s%s" % [(MoniacPuzzle.TICKS - s.t) / 10, s.held / 10,
		"\nwaiting for the other machine…" if run.stalled() else ""]
	_strip.text = "%s · %s · %s" % ["BALANCED" if s.balanced() else "off the heads", s.last_shock if s.last_shock != "" else "no shock yet", _verdict()]


func _verdict() -> String:
	if gp and run.finished:
		return gp.verdict() + " · %s: leave" % ControlsHelp.key_of("ui_cancel")
	if not run.finished:
		return "held at the balance %d s of 120" % (run.sim.held / 10)
	var m := Invites.match_dict(match_id)
	if m.is_empty() or String(m.get("status", "")) != "over":
		return "your run ended at %d s held: waiting for the other machine's end…" % (run.sim.held / 10)
	if m.get("no_result", false):
		return "no result: the two machines' runs ended differently"
	return String((m.get("events", []) as Array).back()) + " · %s: leave" % ControlsHelp.key_of("ui_cancel")


func _process(d: float) -> void:
	if run != null:
		_net_process(d)
		return
	if panel and is_instance_valid(panel) and panel.sim:
		var s := panel.sim
		machine.show_moniac(s.lv, s.valve, panel.sel)
		seat.stats.text = "%d s left · held %d s%s" % [(MoniacPuzzle.TICKS - s.t) / 10, s.held / 10, "\nBALANCED" if s.balanced() else ""]


## Previews (tools): a net run played by the demo's hands on both sides, `ticks` engine ticks in, frozen.
func preview_net(ticks: int) -> void:
	if run == null:
		return
	var other := MoniacNetRun.new(match_id, 1 - me)
	var n := 0
	var wire := func(to: MoniacNetRun, by: int, b: Dictionary):  # what the relay adds
		var d := b.duplicate()
		d["match"] = match_id
		d["by"] = by
		to.receive(d)
	while n < ticks * MoniacNetRun.SUB and not run.finished:
		run.tick(MoniacNetRun.DT, run.demo_code, func(b): wire.call(other, me, b))
		other.tick(MoniacNetRun.DT, other.demo_code, func(b): wire.call(run, 1 - me, b))
		n += 1
	set_process(false)
	_show_net()


func _on_closed(score: int) -> void:
	if run != null and run.finished:
		get_tree().call_group("pair_board", "refresh_soon")
	if _leaving:
		return
	_leaving = true
	machine.clear_moniac()
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(score)
	queue_free()
