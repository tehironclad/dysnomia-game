class_name EngineRoomPlay
extends CanvasLayer
## Running the engine inside its house (WP 26.3, LEARNINGS §155). The camera settles inside the door (TableSeat's glide)
## and the run is EnginePanel's, as before (EngineSim at 10 Hz, practice or a paid run with its ledger and its room
## line), its card shrunk to a strip (`compact`); the house's machinery draws the run (EngineHouse.show_sim): the dials of
## her three interlocks, the sight glass, the firebox, the throttle lever, the inflow wheel, the bypass handle, the work
## board, the trip lamp, the flywheel outside. W/S throttle, A/D inflow, Space bypass; Esc leaves.
## For two (WP 26.3b): `match_id` set = a run over the game server (EngineNetRun in lockstep): player 0 drives (W/S), player
## 1 stokes (A/D, Space); one run, shared; both machines post their "final" and the match record says what they made.

signal closed(score: int)

var house: EngineHouse
var panel: EnginePanel
var hide_layers: Array = []
var seat: TableSeat
var _leaving := false
var match_id := ""          ## a run for two over the game server ("" = an EnginePanel run here)
var ghost: Dictionary = {}  ## WP 27.1: a run with a ghost partner (GhostPartner: its half is the other player's keys)
var gp: GhostPartner
var run: EngineNetRun
var me := -1
var auto_key := false       ## tools in a live run (screenshot.gd --invite=engine2): this side's hands are the demo's
var _queue: Array = []      ## my controls pressed since the lockstep last read one (op codes)
var _final_sent := false
var _strip: Label


func _ready() -> void:
	layer = 24
	seat = TableSeat.new()
	seat.name = "EngineSeat"
	house.add_child(seat)
	if match_id != "" or not ghost.is_empty():
		_start_net()
		return
	panel.compact = true
	add_child(panel)
	panel.closed.connect(_on_closed)
	seat.title.text = "ENGINE HOUSE · " + String(EngineSim.ENGINES[panel.engine_i].name).to_upper()
	seat.enter(house.room_view(), 62.0, null, hide_layers)
	seat.set_badge("PAID RUN · its ledger is posted with your score as one room line" if panel.paid else
		"PRACTICE · on this computer only: nothing is posted. A paid run is bought at the furnace's desk by the door.", panel.paid)


func _start_net() -> void:
	var m := {}
	if not ghost.is_empty():
		gp = GhostPartner.new(ghost)
		run = gp.run
		me = run.me
	else:
		m = Invites.match_dict(match_id)
		me = (m.get("players", []) as Array).find(Invites.me())
		Invites.sat_down(match_id)
		run = EngineNetRun.new(match_id, me, house.engine_i)
		if get_node_or_null("/root/Net") and Net.ghosts_here():
			Invites.send_move(match_id, "variant", [house.engine_i])  # WP 27.1: the server's replay of this run needs it
	var box := PanelContainer.new()
	box.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#ffb347"))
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
	var them := Invites.display(String(m["players"][1 - me])) if me >= 0 and not m.is_empty() else "—"
	seat.title.text = "ENGINE HOUSE FOR TWO · " + String(EngineSim.ENGINES[run.sim.engine_i].name).to_upper()
	seat.enter(house.room_view(), 62.0, null, hide_layers)
	if gp:
		seat.set_badge("WITH A GHOST · you %s, %s's ghost %s · its half of a run kept by the game server: it plays what it played" % [
			"DRIVE (the throttle)" if me == 0 else "STOKE (the inflow and the bypass)", gp.who(), "stokes" if me == 0 else "drives"], true)
	else:
		seat.set_badge("LIVE RUN #%s · you %s, %s %s · one run together; your controls go to their machine and theirs come here" % [
			match_id, "DRIVE (the throttle)" if me == 0 else "STOKE (the inflow and the bypass)", them, "stokes" if me == 0 else "drives"], true)
	seat.howto.setup(_howto_net())
	if not auto_key:
		seat.howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0)  # never waits on one player's card
	seat.set_controls(_controls_net())


func _howto_net() -> Dictionary:
	return {"title": "The engine house for two", "tag": String(EngineSim.ENGINES[house.engine_i].name), "accent": Color("#ffb347"),
		"rules": PackedStringArray(["One engine, two pairs of hands: the driver works the throttle, the stoker the inflow valve and the bypass.",
			"Deliver the card's 6,500,000 μJ in 60 seconds without tripping the interlocks: 12 MPa, 1.1 m of head, 2 g of condensate. A dry boiler arcs.",
			("You are the %s. Say what you need in the chat (T): the other's hands are theirs." % ("DRIVER" if me == 0 else "STOKER")) if gp == null else
			("You are the %s; %s's ghost plays the other half as it once played it: it can't hear you, so work to its hands." % ["DRIVER" if me == 0 else "STOKER", gp.who()]),
			"Both machines run the same engine from both players' controls; both post their end, and the run counts only when they agree. No stake." if gp == null else
			"At the end your half goes to the game server; it replays the run, and only if its replay agrees is your half kept for the next player."]),
		"controls": _controls_net(), "verb": "fire it up", "esc": "leave (ends the run)"}


func _controls_net() -> Array:
	if me == 0:
		return [["%s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_back")], "throttle up / down"]]
	return [["%s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")], "inflow shut / open"],
		[ControlsHelp.key_of("jump"), "bypass open / shut"]]


func _unhandled_input(event: InputEvent) -> void:
	if run == null:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not run.finished and gp == null:
			Invites.send_move(match_id, "concede")
		_on_closed(0)
		return
	var op := ""
	if me == 0:
		if event.is_action_pressed("move_forward"):
			op = "T"
		elif event.is_action_pressed("move_back"):
			op = "t"
	else:
		if event.is_action_pressed("move_right"):
			op = "I"
		elif event.is_action_pressed("move_left"):
			op = "i"
		elif event.is_action_pressed("jump"):
			op = "B"
	if op != "":
		get_viewport().set_input_as_handled()
		_queue.append(EngineNetRun.code_of(op))


func _my_code() -> int:
	if auto_key:
		return run.demo_code()
	return int(_queue.pop_front()) if not _queue.is_empty() else 0


func _net_process(delta: float) -> void:
	if gp == null:
		for body in Invites.ssang_take(match_id):
			run.receive(body)
	run.tick(delta, _my_code, (func(_b): pass) if gp else func(b): Invites.ssang_send(match_id, b))
	house.show_sim(run.sim)
	var e := run.sim
	seat.stats.text = "%d s left%s" % [(EngineSim.TICKS - e.t) / 10, "\nwaiting for the other machine…" if run.stalled() else ""]
	var last := String(e.trips[-1].what) if not e.trips.is_empty() else "running"
	_strip.text = "%s · %s · %s" % ["YOU DRIVE" if me == 0 else "YOU STOKE", last, _verdict()]
	if run.finished and not _final_sent:
		_final_sent = true
		get_tree().call_group("pair_board", "refresh_soon")  # WP 27.2: the season's board may have moved
		if gp:
			gp.hand_in(get_tree())
		else:
			Invites.send_move(match_id, "final", run.final_args)


func _verdict() -> String:
	if gp and run.finished:
		return gp.verdict() + " · %s: leave" % ControlsHelp.key_of("ui_cancel")
	if not run.finished:
		return "work %s of 6,500,000 μJ" % TokenFormat.group(str(run.sim.score()))
	var m := Invites.match_dict(match_id)
	if m.is_empty() or String(m.get("status", "")) != "over":
		return "your engine stopped at %s mJ: waiting for the other machine's end…" % TokenFormat.group(str(run.sim.score_mj()))
	if m.get("no_result", false):
		return "no result: the two machines' runs ended differently"
	return String((m.get("events", []) as Array).back()) + " · %s: leave" % ControlsHelp.key_of("ui_cancel")


func _process(_d: float) -> void:
	if run != null:
		_net_process(_d)
		return
	if panel and is_instance_valid(panel) and panel.sim:
		house.show_sim(panel.sim)
		seat.stats.text = "%d s left\nledger %d / %d" % [(EngineSim.TICKS - panel.sim.t) / 10, panel.sim.ledger_left(), EngineSim.MAX_EVENTS] \
			if panel.paid else "%d s left" % ((EngineSim.TICKS - panel.sim.t) / 10)


func _on_closed(score: int) -> void:
	if run != null and run.finished:
		get_tree().call_group("pair_board", "refresh_soon")
	if _leaving:
		return
	_leaving = true
	house.show_sim(null)
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(score)
	queue_free()
