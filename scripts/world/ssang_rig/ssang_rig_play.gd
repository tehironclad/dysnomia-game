class_name SsangRigPlay
extends CanvasLayer
## Playing Ssang on the rig (WP 26.1): the camera settles behind the stations (TableSeat's glide), and the rig stages the
## game. What Use plays, in this order: your live match here over the game server (SsangNetPanel in rig mode: its
## lockstep, its final and its result, the card shrunk to a strip), else a live match here you can watch (NetWatch: both
## players' keys from the server, replayed from the start), else practice: Ssang alone (her game, both keys yours) or, at
## the keeper's station, two players at one keyboard (ssang_two: D/→ pilot, A/← keeper). Practice is free and kept nowhere.
## Esc stands you back up (in a match: twice concedes, as on the card).

signal closed(score: int)

var rig: SsangRig
var qing := ""
var want := "auto"            ## "auto" (Use at the rail) | "duo" (Use at the keeper's station) | "net_preview" (tools)
var mode := ""                ## "net" | "watch" | "solo" | "duo"
var hide_layers: Array = []
var preview := false          ## tools' stills: practice runs on her demo's hands, nothing kept
var seat: TableSeat
var game: Node2D
var net: SsangNetPanel
var _best := 0
var _leaving := false


func _ready() -> void:
	layer = 23
	seat = TableSeat.new()
	seat.name = "RigSeat"
	rig.add_child(seat)
	mode = pick_mode()
	rig.busy = true
	seat.title.text = "SSANG · ON THE RIG"
	if mode in ["net", "net_preview", "watch"]:
		seat.title.text = ""  # the match's strip says it
	match mode:
		"net_preview":  # tools: a match against the demo on this machine, nothing sent (SsangNetPanel.bind_preview)
			net = SsangNetPanel.new(true)
			add_child(net)
			net.staged.connect(func(g): rig.show_game(g))
			net.closed.connect(_stand_up)
			net.bind_preview("play")
			rig.set_banner("a live match · PREVIEW")
		"net":
			net = SsangNetPanel.new(true)
			add_child(net)
			net.staged.connect(func(g): rig.show_game(g))
			net.closed.connect(_stand_up)
			net.bind(String(Invites.ssang_match(qing)["id"]))
			rig.set_banner("a live match · %s" % _players_line(Invites.ssang_match(qing)))
		"watch":
			_watch()
		_:
			_practice()
	seat.enter(rig.view_xf(), 50.0, null, hide_layers)
	if mode in ["solo", "duo"]:
		seat.howto.setup(howto_spec())
		if not preview:  # a tool's still shows the game, not the card
			seat.howto.open_card(GameHowto.Mode.KEY)
		seat.set_controls(_controls())
	await seat.entered
	if mode in ["solo", "duo"]:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


## Pure-ish: what Use here plays now.
func pick_mode() -> String:
	if want == "duo" or want == "net_preview":
		return want
	if not Invites.ssang_match(qing).is_empty():
		return "net"
	if not watchable().is_empty():
		return "watch"
	return "solo"


## A live Ssang match here that you are not in (the game server's tables), {} when none.
func watchable() -> Dictionary:
	var rows := SsangLadderPanel.live_rows(Invites.tables.get(qing, []), Invites.me())
	return rows[0] if not rows.is_empty() else {}


func _watch() -> void:
	var m := watchable()
	var why: String = Invites.watch(String(m["id"]))
	if why != "":
		mode = "solo"
		_practice()
		seat.show_toast("Couldn't watch: %s. Practice instead." % why)
		return
	net = SsangNetPanel.new(true)
	add_child(net)
	net.staged.connect(func(g): rig.show_game(g))
	net.closed.connect(_stand_up)
	rig.set_banner("a live match · watched here")
	var t0 := Time.get_ticks_msec()
	while Invites.match_dict(String(m["id"])).is_empty() and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	if Invites.match_dict(String(m["id"])).is_empty():
		Invites.unwatch()
		net.queue_free()
		net = null
		mode = "solo"
		_practice()
		seat.show_toast("The game server sent no record of that match: —. Practice instead.")
		return
	net.bind_watch(String(m["id"]))


## Practice: her Ssang alone, or two at one keyboard; free, on this computer only.
func _practice() -> void:
	if mode == "":
		mode = "solo"
	game = load("res://scripts/arcade/ssang_two.gd" if mode == "duo" else "res://scripts/arcade/ssang.gd").new()
	rig.adopt(game)
	if preview:
		game.attract()  # the demo's hands
	else:
		game.start(Time.get_ticks_usec() & 0x7fffffff)
	if game.has_signal("game_over"):
		game.game_over.connect(_on_over)
	rig.show_game(game)
	rig.set_banner("practice · %s" % ("two players at one keyboard" if mode == "duo" else "alone"))
	seat.set_badge("PRACTICE · on this computer only: nothing is posted, nothing is kept. A match for two starts from an invite (%s)." % ControlsHelp.key_of("notifications"), false)


func _on_over(score: int) -> void:
	_best = maxi(_best, score)
	seat.call_out("GAME OVER · %d" % score, TableSeat.GOLD, 3.0)
	seat.show_toast("%s: again · %s: stand up" % [ControlsHelp.key_of("interact"), ControlsHelp.key_of("ui_cancel")])


func howto_spec() -> Dictionary:
	var rules := PackedStringArray(["The Turtle carries water down the nozzle; the Zorse waits with a trap at the far end. " +
		"Keep water and get caught late but in time."])
	if mode == "duo":
		rules.append("Two players at one keyboard: the pilot jets the Turtle, the keeper holds the trap. Two legs, roles swapped.")
	else:
		rules.append("Alone: you jet the Turtle and hold the trap yourself.")
	rules.append("Practice: on this computer only, nothing is posted. A match over the game server starts from an invite and is played here, on this rig.")
	return {"title": "Ssang · the rig", "tag": "on the plaza", "rules": rules, "controls": _controls(), "accent": TableSeat.ICE,
		"verb": "play", "esc": "stand up"}


func _controls() -> Array:
	if rig and rig.stage:
		return rig.stage.controls_list()
	return []


func _process(_d: float) -> void:
	if mode in ["solo", "duo"] and game and is_instance_valid(game) and seat.is_inside():
		var h: Dictionary = rig.stage.hud()
		seat.stats.text = "\n".join(h.get("stats", PackedStringArray()))
		if game.get("over") and Input.is_action_just_pressed("interact"):
			game.start(Time.get_ticks_usec() & 0x7fffffff)


func _unhandled_input(event: InputEvent) -> void:
	if mode in ["solo", "duo"] and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_stand_up()


func _stand_up() -> void:
	if _leaving:
		return
	_leaving = true
	rig.show_game(null)
	rig.busy = false
	rig.set("_ask_t", 0.0)
	rig.set_banner(SsangRig.IDLE_LINE)
	if game and is_instance_valid(game):
		game.queue_free()
	if seat.is_active():
		seat.leave()
		await seat.exited
	seat.queue_free()
	closed.emit(_best)
	queue_free()


static func _players_line(m: Dictionary) -> String:
	var ps: Array = m.get("players", [])
	return " vs ".join(ps.map(func(w): return Invites.display(String(w)))) if not ps.is_empty() else "—"
