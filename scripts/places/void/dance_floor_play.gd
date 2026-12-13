class_name DanceFloorPlay
extends CanvasLayer
## Dancing for the Court (WP 26.5, LEARNINGS §159). You stand on the strike line of the Court's floor (CourtFloor) and
## your avatar dances (the rig's Dance clip, held: others online see it); the camera settles over your shoulder (TableSeat's
## glide) down the lanes at the bears. Alone, the song is BearPanel's as before (BearDance; your Beat holdings' wound
## singers score double), its card a strip (`compact`); for two (`match_id` set), DanceNetRun in lockstep over the game
## server: player 0 the two left lanes, player 1 the two right, one score together.
## Keys: alone A S W D strike the four lanes (as the panel); for two, A or S your left lane, W or D your right.

signal closed(score: int)

var place: Node            ## the Void (start_dancing / stop_dancing)
var floor3: CourtFloor
var panel: BearPanel
var hide_layers: Array = []
var seat: TableSeat
var match_id := ""
var ghost: Dictionary = {}  ## WP 27.1: a dance with a ghost partner (GhostPartner: its half is the other dancer's strikes)
var gp: GhostPartner
var edo = null
var run: DanceNetRun
var me := -1
var auto_key := false      ## tools in a live run (screenshot.gd --invite=dance2): this side's feet are the demo's
var _queue := 0            ## lane bits pressed since the lockstep last read one
var _final_sent := false
var _leaving := false
var _strip: Label
var _word := ""
var _word_t := 0.0


func _ready() -> void:
	layer = 24
	seat = TableSeat.new()
	seat.name = "DanceSeat"
	floor3.add_child(seat)
	if match_id != "" or not ghost.is_empty():
		_start_net()
		return
	panel.compact = true
	add_child(panel)
	panel.closed.connect(_on_closed)
	panel.struck.connect(func(lane: int, word: String):
		floor3.strike(lane, word)
		if word != "":
			_say(word.to_upper()))
	floor3.set_keys([ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_back"), ControlsHelp.key_of("move_forward"),
		ControlsHelp.key_of("move_right")])
	seat.title.text = "THE COURT'S DANCE FLOOR"
	seat.enter(floor3.view(), 62.0, null, hide_layers)
	seat.set_badge("PRACTICE · on this computer only: nothing is posted. Strike each bear's note as it reaches your line.", false)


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
				Invites.send_move(match_id, "variant", [GhostBook.dance_variant(edo)])  # WP 27.1: for the server's replay
		run = DanceNetRun.new(match_id, me, edo)
	var box := PanelContainer.new()
	box.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#ef4444"))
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
	var keys := ["", "", "", ""]
	var lanes: Array = DanceNetRun.ROLE_LANES[maxi(me, 0)]
	keys[lanes[0]] = "%s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_back")]
	keys[lanes[1]] = "%s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_right")]
	floor3.set_keys(keys)
	var them := Invites.display(String(m["players"][1 - me])) if me >= 0 and not m.is_empty() else "the other dancer"
	seat.title.text = "THE COURT'S DANCE FLOOR FOR TWO"
	seat.enter(floor3.view(), 62.0, null, hide_layers)
	if gp:
		seat.set_badge("WITH A GHOST · you strike the %s lanes, %s's ghost the %s · its half of a dance kept by the game server: it strikes what it struck" % [
			"left" if me == 0 else "right", gp.who(), "right" if me == 0 else "left"], true)
	else:
		seat.set_badge(("PREVIEW · the demo's feet on both sides, nothing sent" if m.is_empty() else "LIVE DANCE #%s" % match_id) +
			" · you strike the %s lanes, %s the %s · one song, one score together" % ["left" if me == 0 else "right", them,
			"right" if me == 0 else "left"], true)
	seat.howto.setup(_howto_net())
	if not auto_key:
		seat.howto.open_card(GameHowto.Mode.COUNTDOWN, 6.0)  # never waits on one player's card
	seat.set_controls(_controls_net())


func _howto_net() -> Dictionary:
	return {"title": "The Court's dance for two", "tag": "the clockwork bears", "accent": Color("#ef4444"),
		"rules": PackedStringArray(["The Judge keeps the beat; the Witnesses and the Jurors sing. Each note slides down its bear's lane to your line: strike it there.",
			"You strike the %s two lanes, the other dancer the %s. Right on the line is PERFECT, near it GOOD; a note let by breaks the combo for both of you." % [
				"left" if me == 0 else "right", "right" if me == 0 else "left"],
			"Each strike counts at the moment you pressed it, whatever the network's delay.",
			"Both machines dance the same song from both players' strikes; both post the end, and it counts only when they agree. No stake." if gp == null else
			"The other lanes are %s's ghost: a dance it once danced, struck as it struck them. At the end your half goes to the game server, which replays the dance; only if it agrees is your half kept for the next dancer." % gp.who()]),
		"controls": _controls_net(), "verb": "wind them up", "esc": "leave (ends the dance)"}


func _controls_net() -> Array:
	return [["%s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_back")], "your left lane"],
		["%s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_right")], "your right lane"]]


func _unhandled_input(event: InputEvent) -> void:
	if run == null:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not run.finished and gp == null:
			Invites.send_move(match_id, "concede")
		_on_closed(0)
		return
	var lanes: Array = DanceNetRun.ROLE_LANES[maxi(me, 0)]
	var lane := -1
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_back"):
		lane = int(lanes[0])
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("move_right"):
		lane = int(lanes[1])
	if lane >= 0:
		get_viewport().set_input_as_handled()
		_queue |= 1 << lane
		floor3.strike(lane, "")  # the pad answers at once; the word comes when the step is played


func _my_code() -> int:
	if auto_key:
		return run.demo_code()
	var q := _queue
	_queue = 0
	return q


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
	for s in run.take_struck():
		if int(s[0]) >= 0:
			floor3.strike(int(s[0]), String(s[1]))
		if String(s[1]) != "":
			_say(String(s[1]).to_upper())
	var sim := run.sim
	floor3.show_run(sim, run.now(), _word, DanceNetRun.ROLE_LANES[maxi(me, 0)])
	seat.stats.text = "combo %d · %s%s" % [sim.combo, TokenFormat.group(str(sim.score())), "\nwaiting for the other machine…" if run.stalled() else ""]
	_strip.text = "%s · perfect %d · good %d · missed %d · %s" % [("YOU: LEFT LANES" if me == 0 else "YOU: RIGHT LANES"),
		int(sim.counts.perfect), int(sim.counts.good), int(sim.counts.miss), _verdict()]


func _verdict() -> String:
	if gp and run.finished:
		return gp.verdict() + " · %s: leave" % ControlsHelp.key_of("ui_cancel")
	if not run.finished:
		return "%d s left" % maxi(0, int(BearDance.SONG_S - maxf(run.now(), 0.0)))
	var m := Invites.match_dict(match_id)
	if m.is_empty() or String(m.get("status", "")) != "over":
		return "your dance ended at %s points: waiting for the other machine's end…" % TokenFormat.group(str(run.sim.score()))
	if m.get("no_result", false):
		return "no result: the two machines' dances ended differently"
	return String((m.get("events", []) as Array).back()) + " · %s: leave" % ControlsHelp.key_of("ui_cancel")


func _say(word: String) -> void:
	_word = word
	_word_t = 0.6


func _process(d: float) -> void:
	_word_t -= d
	if _word_t <= 0.0:
		_word = ""
	if run != null:
		_net_process(d)
		return
	if panel and is_instance_valid(panel) and panel.sim:
		floor3.show_run(panel.sim, panel.song_t, _word)
		seat.stats.text = "combo %d · %s" % [panel.sim.combo, TokenFormat.group(str(panel.sim.score()))]


## Previews (tools): a run for two danced by the demo's feet on both sides, `ticks` steps in, frozen.
func preview_net(ticks: int) -> void:
	if run == null:
		return
	var other := DanceNetRun.new(match_id, 1 - me, edo)
	var wire := func(to: DanceNetRun, by: int, b: Dictionary):  # what the relay adds
		var d := b.duplicate()
		d["match"] = match_id
		d["by"] = by
		to.receive(d)
	var n := 0
	while n < ticks and not run.finished:
		run.tick(DanceNetRun.DT, run.demo_code, func(b): wire.call(other, me, b))
		other.tick(DanceNetRun.DT, other.demo_code, func(b): wire.call(run, 1 - me, b))
		n += 1
	set_process(false)
	_word = "PERFECT"
	_show_net()


func _on_closed(score: int) -> void:
	if run != null and run.finished:
		get_tree().call_group("pair_board", "refresh_soon")
	if _leaving:
		return
	_leaving = true
	floor3.clear()
	if place and place.has_method("stop_dancing"):
		place.stop_dancing()
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(score)
	queue_free()
