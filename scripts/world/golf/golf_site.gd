class_name GolfSite
extends Node3D
## GALACTIC GOLF on the sky deck of the skyline landmark (LEARNINGS §36): a neon sign, CADDIE-9000, a
## kiosk with the price, the room board, and the lane (GolfLane) whose far edge is the roof's edge.
## Use at the tee offers a round: 1 Ⓐ to this QING (ArcadePay.buy, item TicketCode.GOLF: simulated,
## signed, the receipt checked, the QING re-read), or practice (no wallet, on no board). A round is
## GolfSim (pure, seeded by the ticket); the player putts seated in first person (TableSeat), the aim
## with the mouse or the move keys, the one button at the power meter. The result screen shows the
## room's verified board (FairBoard, game "golf": room lines replayed from their tickets) and this
## computer's (ArcadeScores); `fair_post` posts the round as one room line.

signal closed(score: int)

const REACH := 2.4
const AIM_SENS := 1.3
const KEY_AIM := 520.0
const MAX_STEPS := 8
const CELEBRATE_T := 3.2
const GOLD := Color("#ffd27a")

var lane: GolfLane
var sim: GolfSim
var seat: TableSeat
var phase := ""               ## "" idle | intro | play | celebrate | result | leaving
var paid := false
var note := ""
var ticket := {}
var hold := false
var posted := {}
var rank := 0
var howto: GameHowto
var board_sign: Label3D
var caddie_sign: Label3D
var kiosk_sign: Label3D
var place := "the sky deck"   ## where this course stands (the arcade's roof sets its own)

var _qing := ""
var _hud: Node
var _player: CharacterBody3D
var _near := false
var _paying := false
var _acc := 0.0
var _aim := Vector2.ZERO
var _seen_presses := 0
var _seen_last := -1
var _seen_note := -1
var _seen_event_tick := -1
var _frenzy_shown := false
var _overlay_key := -1
var _celebrate_t := 0.0
var _posting := false
var _panel: PanelContainer
var _p_title: Label
var _p_prize: Label
var _p_room: Label
var _p_local: Label
var _p_source: Label
var _p_status: Label
var _p_hint: Label
var _shake := 0.0
var _stop_t := 0.0
var _preview := false


func setup(qing: String, hud: Node, player: CharacterBody3D) -> void:
	_qing = qing.to_lower()
	_hud = hud
	_player = player
	lane = GolfLane.new()
	lane.name = "Lane"
	add_child(lane)
	lane.build()
	_build_dressing()
	set_process(true)
	_read_board()


func _build_dressing() -> void:
	var tee_z := GolfSim.TEE_Z * GolfLane.MU
	var w := GolfLane.HALF_W_M()
	# The neon sign on two posts behind the tee
	var post := FairKit.paint(Color(0.2, 0.21, 0.24), 0.5, 0.8)
	for sx in [-1.0, 1.0]:
		FairKit.cyl(self, 0.04, 0.04, 2.3, Vector3(sx * (w + 0.4), 1.15, tee_z + 1.2), post, 8)
	FairKit.box(self, Vector3(w * 2.0 + 1.0, 0.5, 0.05), Vector3(0, 2.25, tee_z + 1.2), FairKit.paint(Color(0.04, 0.04, 0.07), 0.7, 0.2))
	var title := FairKit.label(self, "GALACTIC GOLF", Vector3(0, 2.25, tee_z + 1.16), 64, Color(0.6, 1.0, 0.8) * 1.6, PI, Color(0.0, 0.05, 0.03), 0.004)
	title.outline_size = 10
	FairKit.label(self, "six holes · one tee · the course moves, not the golfer", Vector3(0, 2.0, tee_z + 1.16), 22, Color(0.8, 0.95, 1.0), PI, Color(0.01, 0.01, 0.02), 0.0032)
	FairKit.mesh(self, FairKit.torus_mesh(0.1, 0.14, 24, 4), Vector3(-w - 0.4, 2.52, tee_z + 1.2), FairKit.glow(Color(0.75, 0.45, 1.0), 3.0, 1.5), Vector3(PI * 0.5, 0, 0), false)
	FairKit.mesh(self, FairKit.sphere_mesh(0.06, 10), Vector3(w + 0.4, 2.52, tee_z + 1.2), FairKit.glow(Color(1.0, 1.0, 0.9), 3.0, 1.5), Vector3.ZERO, false)
	# CADDIE-9000: a robot on a post beside the tee, a visor, an antenna, and its tip
	var body := FairKit.paint(Color(0.78, 0.8, 0.86), 0.35, 0.85)
	var cx := -w - 0.55
	FairKit.cyl(self, 0.05, 0.07, 1.0, Vector3(cx, 0.5, tee_z + 0.2), post, 8)
	FairKit.box(self, Vector3(0.34, 0.3, 0.26), Vector3(cx, 1.15, tee_z + 0.2), body)
	FairKit.box(self, Vector3(0.26, 0.07, 0.02), Vector3(cx + 0.14, 1.2, tee_z + 0.2), FairKit.glow(Color(0.5, 1.0, 0.7), 4.0, 2.0), Vector3(0, PI * 0.5, 0))
	FairKit.cyl(self, 0.008, 0.008, 0.3, Vector3(cx, 1.45, tee_z + 0.2), post, 6)
	FairKit.mesh(self, FairKit.sphere_mesh(0.03, 8), Vector3(cx, 1.62, tee_z + 0.2), FairKit.glow(Color(1.0, 0.4, 0.4), 4.0, 2.0), Vector3.ZERO, false)
	FairKit.label(self, "CADDIE-9000", Vector3(cx, 0.98, tee_z + 0.34), 16, Color(0.9, 0.95, 1.0), 0.0, Color(0.02, 0.02, 0.04), 0.0032)
	caddie_sign = FairKit.label(self, "", Vector3(cx, 1.78, tee_z + 0.2), 18, Color(0.8, 1.0, 0.85), 0.0, Color(0.0, 0.03, 0.02), 0.003)
	caddie_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(int(_qing.right(6).hex_to_int()), 0)
	# The kiosk: the price and the plays, on the other side of the tee
	var kx := w + 0.55
	FairKit.box(self, Vector3(0.5, 1.05, 0.4), Vector3(kx, 0.52, tee_z + 0.2), FairKit.paint(Color(0.12, 0.13, 0.17), 0.6, 0.4))
	FairKit.box(self, Vector3(0.56, 0.04, 0.46), Vector3(kx, 1.07, tee_z + 0.2), FairKit.paint(Color(0.5, 0.42, 0.36), 0.8, 0.1))
	kiosk_sign = FairKit.label(self, "", Vector3(kx, 1.3, tee_z + 0.2), 14, Color(0.9, 0.95, 1.0), 0.0, Color(0.02, 0.02, 0.04), 0.0028)
	kiosk_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kiosk_sign.text = "A ROUND · %s to this QING\npractice: free, no board\nsix holes · three putts each" % Prices.play_text()
	# The room board: a panel on the sign's left post, facing the tee
	FairKit.box(self, Vector3(1.3, 0.9, 0.04), Vector3(-w - 0.4, 1.3, tee_z + 1.18), FairKit.paint(Color(0.03, 0.03, 0.05), 0.7, 0.2))
	board_sign = FairKit.label(self, "", Vector3(-w - 0.4, 1.3, tee_z + 1.15), 14, Color(0.85, 0.95, 1.0), PI, Color(0.01, 0.01, 0.02), 0.0024)
	board_sign.text = FairBoard.sign_text("golf", {})


func _read_board() -> void:
	await FairBoard.read(_qing)
	if not is_inside_tree():
		return
	board_sign.text = FairBoard.sign_text("golf", FairBoard.state_of(_qing))
	if _panel and _panel.visible:
		refresh_boards()


## The tee in world space.
func tee_global() -> Vector3:
	return lane.to_global(GolfLane.at(0, GolfSim.TEE_Z, 0.0))


func is_playing() -> bool:
	return phase != ""


# --- Standing at the tee ------------------------------------------------------------------------

func _process(delta: float) -> void:
	if phase != "":
		_play_tick(delta)
		return
	if _player == null or _hud == null or _paying or not _player.is_physics_processing():
		_set_near(false)
		return
	var p := _player.global_position
	var t := tee_global()
	var near := Vector2(p.x - t.x, p.z - t.z).length() < REACH and absf(p.y - t.y) < 2.5
	_set_near(near)


func _set_near(near: bool) -> void:
	if near == _near:
		return
	_near = near
	if near:
		var what := ("a round · %s to this QING (scored)" % Prices.play_text()) if Wallet.address != "" else "practice round (no wallet: on no board)"
		_hud.show_prompt("%s  GALACTIC GOLF · %s" % [ControlsHelp.key_of("interact"), what])
	else:
		_hud.hide_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if phase != "":
		_play_input(event)
		return
	if not _near or _paying or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_hud.hide_prompt()
	if Wallet.address == "":
		_play(_practice_seed(), false, "practice round · no wallet · on no board", {})
		return
	TicketChoice.popup(self, "GALACTIC GOLF · a round", "Paid to this QING: AFFECTION.transfer, simulated from your wallet, signed once, checked in the receipt. The round is seeded by the ticket, so the room can replay it.", [
		{"text": "%s · one round (six holes)" % Prices.play_button(), "note": "Scored: this computer's board, and the room's once you post it.", "do": _buy},
		{"text": "Practice (free)", "note": "Seeded here, on no board.", "do": func(): _play(_practice_seed(), false, "practice round · on no board", {})},
	])


static func _practice_seed() -> int:
	return (Time.get_ticks_msec() * 2654435761 + int(Time.get_unix_time_from_system())) & 0x7fffffff


func _buy() -> void:
	if _paying or phase != "":
		return
	_paying = true
	var price := Prices.text(Prices.price(TicketCode.GOLF, 1))
	_hud.show_prompt("TICKET · approve %s to this QING in your wallet window…" % price)
	var res: Dictionary = await ArcadePay.buy(_qing, "Galactic Golf · one round (%s)" % price, TicketCode.GOLF, 1)
	_paying = false
	_hud.hide_prompt()
	if not res.get("ok", false):
		var msg := "Ticket not bought (%s): %s" % [res.get("stage", "?"), res.get("message", "cancelled")]
		if AccessSteps.goal_for_failure(res, "fair_ticket") != "":
			AccessSteps.popup(self, "fair_ticket", {"qing": _qing, "fee_wei": Prices.ticket_wei(TicketCode.GOLF, 1), "title": "Buy a round (%s)" % price})
		print("[Golf] ", msg)
		_hud.ticker(msg, Color("#ff8fa0"), 14.0)
		return
	print("[Golf] round ticket verified · %s · block %d" % [res["hash"], int(res["block"])])
	var tk := {"hash": String(res["hash"]), "block": int(res["block"]), "index": -1, "plays": 1}
	_play(MidwayGame.seed_from_tx(String(res["hash"])), true, "ticket %s · block %s" % [ArcadeScores.short(String(res["hash"])), ArcadeScores.grouped(int(res["block"]))], tk)


# --- A round -------------------------------------------------------------------------------------

func _play(seed_v: int, p_paid: bool, p_note: String, p_ticket: Dictionary) -> void:
	if phase != "":
		return
	_set_near(false)
	paid = p_paid
	note = p_note
	ticket = p_ticket
	posted = {}
	rank = 0
	_aim = Vector2.ZERO
	_acc = 0.0
	_seen_presses = 0
	_seen_last = -1
	_seen_note = -1
	_frenzy_shown = false
	_overlay_key = -1
	_shake = 0.0
	_stop_t = 0.0
	sim = GolfSim.new(seed_v)
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	seat = TableSeat.new()
	add_child(seat)
	_build_panel()
	seat.title.text = "GALACTIC GOLF · %s" % place
	seat.set_badge(note, paid)
	seat.headline.text = "SCORE 0"
	seat.status.text = ""
	seat.source.text = _source_line()
	seat.hint.text = ""
	howto = seat.howto
	howto.setup(howto_spec())
	howto.dismissed.connect(_on_howto_dismissed)
	howto.open_card(GameHowto.Mode.KEY)
	phase = "intro"
	lane.fx.set_mode("idle")
	lane.render(sim, 0.0)
	caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(sim.seed_v, 0)
	var model: Node3D = _player.get_node_or_null("PlayerModel")
	seat.enter(lane.global_transform * lane.eye_for(sim), 58.0, model, [_hud] if _hud is CanvasLayer else [])


func howto_spec() -> Dictionary:
	return {"title": "GALACTIC GOLF", "tag": "%s · %s" % [place, note],
		"rules": PackedStringArray([
			"Six holes, one tee: every hole the roof re-dresses itself from your ticket.",
			"The cup is a BLACK HOLE: it takes the ball at any speed. On hole 6 it drifts.",
			"Planets PULL. Brush one and you bounce off, slower. A close pass is a SLINGSHOT: +50 when the putt holes.",
			"Asteroids bounce you. The wormhole (from hole 3) keeps your speed: in one end, out the other.",
			"The far edge is the roof. Over it the Void gives the ball back to the tee, and the putt counts.",
			"Three putts a hole: ACE 300 · ORBITAL BIRDIE 150 · PAR-SEC 60. Holes in a row ×2, ×3; hole 6 is ×2.",
			"The dots show the putt at this power. CADDIE-9000's tips do not.",
		]), "controls": play_controls(), "strip": play_controls(), "accent": Color(0.6, 1.0, 0.8), "verb": "tee off",
		"esc": "leave (in play: the round is forfeit)"}


func play_controls() -> Array:
	var go := "%s / %s" % [ControlsHelp.key_of("interact"), ControlsHelp.key_of("table_shoot")]
	var lr := "Mouse / %s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")]
	return [[lr, "aim (the dots bend with gravity)"], [go, "putt at the power you want"], ["Esc", "leave"]]


func _source_line() -> String:
	var s := "Rules: GolfSim v%d · %d ticks a second · integer physics · " % [GolfSim.VERSION, GolfSim.HZ]
	if paid:
		s += "seeded by ticket %s (block %s): anyone can replay this round from it" % [ArcadeScores.short(String(ticket.get("hash", ""))), ArcadeScores.grouped(int(ticket.get("block", 0)))]
	else:
		s += "practice seed from this computer: on no board"
	return s


func _on_howto_dismissed(mode: int) -> void:
	if mode == GameHowto.Mode.KEY and phase == "intro":
		if not seat.is_inside():
			await seat.entered
		if phase == "intro":
			begin_play()


func begin_play() -> void:
	phase = "play"
	seat.status.text = ""
	howto.close_card(false)
	howto.set_strip(play_controls())
	howto.show_strip(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func set_aim(v: Vector2) -> void:
	_aim = v


func press() -> bool:
	if phase != "play":
		return false
	return sim.press(int(round(_aim.x)), 0)


func _play_tick(delta: float) -> void:
	if seat == null or not seat.is_active():
		return
	seat.target = lane.global_transform * (lane.cheer_eye() if phase == "celebrate" else lane.eye_for(sim))
	seat.target_fov = 55.0 if phase == "celebrate" else 58.0
	_apply_shake(delta)
	match phase:
		"play":
			var reading := howto.is_card_open()
			if not reading:
				var kx := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
				_aim.x = clampf(_aim.x + kx * KEY_AIM * delta, -GolfSim.AIM, GolfSim.AIM)
			if _stop_t > 0.0:
				_stop_t -= delta
			elif not hold and not reading:
				_acc = minf(_acc + delta, float(MAX_STEPS) / GolfSim.HZ)
				var n := 0
				while _acc >= 1.0 / GolfSim.HZ and n < MAX_STEPS and not sim.done:
					sim.step()
					_acc -= 1.0 / GolfSim.HZ
					n += 1
			lane.render(sim, _aim.x)
			_juice()
			_overlay()
			if sim.done:
				_finish()
		"celebrate":
			lane.render(sim, 0.0)
			if not hold:
				_celebrate_t -= delta
				if _celebrate_t <= 0.0:
					_end_celebration()
		"result":
			lane.render(sim, 0.0)


func _overlay() -> void:
	seat.set_meter(sim.meter / 1000.0 if sim.phase == "ready" else -1.0, "POWER" if sim.phase == "ready" else "")
	var key := sim.score * 1000003 + sim.hole * 1009 + sim.strokes * 101 + (7 if sim.phase == "show" else 0) + sim.streak * 13
	if key == _overlay_key:
		return
	_overlay_key = key
	seat.headline.text = "SCORE %d" % sim.score
	var t := "HOLE %d / %d · putt %d of %d" % [mini(sim.hole + 1, GolfSim.HOLES), GolfSim.HOLES, mini(sim.strokes + 1, GolfSim.STROKES), GolfSim.STROKES]
	if sim.streak >= 2 and not sim.done:
		t += "\nSTREAK %d · next ×%d" % [sim.streak, sim.next_mult()]
	elif not sim.done:
		t += "\nnext ×%d" % sim.next_mult()
	if sim.frenzy_now():
		t += "\nTHE FINAL FRONTIER: ×2 · the hole drifts"
	seat.stats.text = t


func _result_color() -> Color:
	if sim.last_bonus:
		return Color("#ffe45c")
	if sim.last_near:
		return Color("#ffb347")
	if sim.last_points > 0:
		return Color("#7dffb0")
	return Color("#8e97a9")


func _juice() -> void:
	if sim.events.size() != _seen_presses:
		_seen_presses = sim.events.size()
		FairSfx.play(self, "whoosh", randf_range(0.95, 1.1))
		FairFx.squash(lane._ball, 0.3, Vector3.UP)
	if sim.last_event == "bounce" or sim.last_event == "rail":
		FairSfx.play(self, "clack", randf_range(0.9, 1.15), -4.0)
		lane.fx.sparks(lane.ball_pos(), Color(0.8, 0.9, 1.0), 0.5)
	if sim.note_tick != _seen_note and sim.note_tick >= 0:
		_seen_note = sim.note_tick
		seat.call_out(sim.note, Color(0.9, 0.7, 1.0) if sim.note.begins_with("WORM") else Color("#ffb347"), 1.3)
		if sim.note.begins_with("WORM"):
			FairSfx.play(self, "whoosh", 0.6)
			lane.fx.burst(lane.ball_pos(), Color(0.7, 0.5, 1.0), 0.8)
		else:
			FairSfx.play(self, "buzz", 0.8)
			kick(0.05, 0.0)
	if sim.last_tick != _seen_last and sim.last_tick >= 0:
		_seen_last = sim.last_tick
		_on_result()
	if not _frenzy_shown and sim.frenzy_now() and sim.phase == "ready":
		_frenzy_shown = true
		seat.call_out("THE FINAL FRONTIER! ×2", Color("#ff5cc8"), 1.6)
		FairSfx.play(self, "fanfare", 1.25, -4.0)
		lane.fx.set_mode("win")
	if sim.phase == "ready" and sim.strokes == 0 and sim.phase_t == 0:
		caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(sim.seed_v, sim.hole)


func _on_result() -> void:
	var pts := sim.last_points
	var pos := lane.cup_pos() + Vector3(0, 0.1, 0) if sim.holed else lane.ball_pos() + Vector3(0, 0.1, 0)
	seat.call_out(sim.last_text, _result_color(), 1.2)
	if pts > 0:
		var big := sim.last_bonus or sim.last_mult >= 3
		FairSfx.play(self, "coin" if not big else "bell", 1.0 if not big else 1.2)
		lane.fx.burst(pos, Color(0.75, 0.45, 1.0), 1.6 if big else 0.9)
		lane.fx.popup(pos, "+%d" % pts, _result_color(), 1.4 if big else 1.0)
		if sim.last_bonus:
			lane.fx.confetti(pos + Vector3(0, 0.8, 0))
			lane.fx.sparks(pos, Color(1.0, 0.9, 0.5), 2.0)
			kick(0.1, 0.12)
		else:
			kick(0.03, 0.0)
	else:
		FairSfx.play(self, "buzz" if not sim.last_near else "pop", 0.9)
		lane.fx.popup(pos, sim.last_text, _result_color(), 0.9)


func kick(shake: float, stop: float = 0.0) -> void:
	_shake = maxf(_shake, shake)
	_stop_t = maxf(_stop_t, stop)


func _apply_shake(delta: float) -> void:
	if seat.cam == null:
		return
	if _shake > 0.0005:
		_shake *= exp(-9.0 * delta)
		seat.cam.h_offset = randf_range(-1.0, 1.0) * _shake
		seat.cam.v_offset = randf_range(-1.0, 1.0) * _shake
	elif seat.cam.h_offset != 0.0 or seat.cam.v_offset != 0.0:
		_shake = 0.0
		seat.cam.h_offset = 0.0
		seat.cam.v_offset = 0.0


func _play_input(event: InputEvent) -> void:
	if seat == null or phase == "leaving" or not seat.is_active():
		return
	if howto and howto.wants(event):
		return
	if event is InputEventMouseMotion:
		if phase == "play" and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			_aim.x = clampf(_aim.x + event.relative.x * AIM_SENS, -GolfSim.AIM, GolfSim.AIM)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
		return
	if event.is_echo():
		return
	if event.is_action_pressed("fair_post"):
		get_viewport().set_input_as_handled()
		if phase == "result":
			post()
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("table_shoot")):
		return
	get_viewport().set_input_as_handled()
	match phase:
		"intro":
			if seat.is_inside():
				begin_play()
		"play":
			press()
		"celebrate":
			_end_celebration()
		"result":
			if not _posting:
				leave()


# --- The end of a round ----------------------------------------------------------------------------

func _finish() -> void:
	_overlay_key = -1
	_overlay()  # the final score on the headline (previews step the sim without the per-frame overlay)
	seat.set_meter(-1.0)
	howto.show_strip(false)
	if sim.score > 0 and GolfSim.prize(sim.score) != "":
		phase = "celebrate"
		_celebrate_t = CELEBRATE_T
		lane.fx.set_mode("win")
		lane.fx.confetti(lane.cup_pos() + Vector3(0, 1.0, 0))
		FairSfx.play(self, "fanfare", 1.0)
		seat.call_out("%d · %s" % [sim.score, GolfSim.prize(sim.score)], GOLD, CELEBRATE_T)
		if paid:
			_record()
		return
	_show_result()


func _end_celebration() -> void:
	if phase != "celebrate":
		return
	_show_result()


func _record() -> void:
	rank = ArcadeScores.record(_qing, "golf", {"score": sim.score, "wallet": Wallet.address, "tx": String(ticket.get("hash", "")),
		"block": int(ticket.get("block", 0)), "at": int(Time.get_unix_time_from_system())})


func _show_result() -> void:
	phase = "result"
	if paid and rank == 0 and sim.score > 0 and GolfSim.prize(sim.score) == "":
		_record()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	lane.fx.set_mode("still")
	_panel.visible = true
	_p_title.text = "GALACTIC GOLF · %d" % sim.score
	var t := ""
	var prize := GolfSim.prize(sim.score)
	if prize != "":
		t = "You win %s" % prize
		if not paid:
			t += " · practice: a ticket takes it home"
	else:
		t = "No prize this round (the moon keeps the ball)"
	t += "   ·   best streak %d · %d holes" % [sim.best_streak, GolfSim.HOLES]
	_p_prize.text = t
	refresh_boards()
	_hint_text()


func refresh_boards() -> void:
	if _panel == null or not _panel.visible:
		return
	var st := FairBoard.state_of(_qing)
	var room := "ROOM BOARD · verified on chain\n"
	if st.is_empty():
		room += "reading this QING's room lines…"
	else:
		var b := FairBoard.compile(st.get("rows", []), "golf")
		var rows := FairBoard.lines(b["top"])
		if not st.get("ok", false) and st.get("rows", []).is_empty():
			room += "—"
		elif rows.is_empty():
			room += "no verified rounds yet: post yours"
		else:
			room += "\n".join(rows)
		_p_source.text = FairBoard.source_text(st, b)
	var local := "THIS COMPUTER (not on chain)\n"
	var lb := ArcadeScores.board(_qing, "golf")
	if lb.is_empty():
		local += "no paid rounds here yet"
	else:
		local += "\n".join(ArcadeScores.lines(lb, 10))
	if paid:
		local += "\n" + (("this round: #%d" % rank) if rank > 0 else "this round: off the top %d" % ArcadeScores.KEEP)
	else:
		local += "\npractice round: on no board"
	_p_room.text = room
	_p_local.text = local


func _hint_text() -> void:
	var parts := PackedStringArray()
	if can_post():
		parts.append("%s: post this round to the room (one approval; a room line also adds Ω Hypobar to this QING)" % ControlsHelp.key_of("fair_post"))
	parts.append("%s / Esc: leave" % ControlsHelp.key_of("interact"))
	_p_hint.text = "\n".join(parts)


func can_post() -> bool:
	return paid and sim.score > 0 and posted.is_empty() and not _posting


## Posts the round to the room: 🎪 golf <score> <ticket> v1:<log>, through TableBook.post
## (Wallet.send simulates, signs, waits for the receipt; the line is read back from its block).
func post() -> void:
	if not can_post():
		return
	var blocker := ChatController._signer_blocker()
	if blocker == "":
		blocker = ChatController._identity_blocker()
	if blocker != "":
		_p_status.text = blocker
		AccessSteps.popup(self, "fair_post", {"qing": _qing, "room_name": String(Registry.get_territory(_qing).get("name", ""))})
		return
	var text := FairBoard.line_text("golf", sim.score, String(ticket["hash"]), sim.events, -1)
	if text.length() > FairBoard.MAX_LEN:
		_p_status.text = "This round's line is %d characters; a room line takes %d. Not posted." % [text.length(), FairBoard.MAX_LEN]
		return
	_posting = true
	_hint_text()
	_p_status.text = "Approve the room line in your wallet window… (simulate → sign → receipt → read back)"
	var res: Dictionary = await TableBook.post(_qing, text, "Galactic Golf · post score %d" % sim.score)
	_posting = false
	if not res.get("ok", false):
		_p_status.text = "Not posted (%s): %s" % [res.get("stage", "?"), res.get("message", "cancelled")]
		_hint_text()
		if AccessSteps.goal_for_failure(res, "fair_post") != "" or String(res.get("message", "")).contains("Admitted") or String(res.get("message", "")).contains("cover"):
			AccessSteps.popup(self, "fair_post", {"qing": _qing, "room_name": String(Registry.get_territory(_qing).get("name", ""))})
		return
	posted = res
	_p_status.text = "Posted in block %s and read back from the chain. Checking the board…" % ArcadeScores.grouped(int(res["block"]))
	_hint_text()
	await FairBoard.read(_qing)
	board_sign.text = FairBoard.sign_text("golf", FairBoard.state_of(_qing))
	refresh_boards()
	var b := FairBoard.compile(FairBoard.state_of(_qing).get("rows", []), "golf")
	var mine: Array = b["top"].filter(func(r): return r["line_tx"] == String(res["hash"]))
	_p_status.text = ("Posted in block %s: verified, #%d on the room board." % [ArcadeScores.grouped(int(res["block"])), b["top"].find(mine[0]) + 1]) if not mine.is_empty() \
		else "Posted in block %s. Not in the room's top %d (or still being checked)." % [ArcadeScores.grouped(int(res["block"])), FairBoard.TOP]


func leave() -> void:
	if phase == "leaving" or phase == "" or _posting:
		return
	var forfeit := phase not in ["result", "celebrate"]
	phase = "leaving"
	if howto:
		howto.end()
	_shake = 0.0
	if seat.cam:
		seat.cam.h_offset = 0.0
		seat.cam.v_offset = 0.0
	if _panel:
		_panel.visible = false
	seat.set_meter(-1.0)
	seat.leave()
	await seat.exited
	lane.fx.set_mode("still")
	seat.queue_free()
	seat = null
	var sc := -1 if forfeit else sim.score
	phase = ""
	_player.set_physics_process(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if paid and sc >= 0:
		_hud.ticker("GALACTIC GOLF · %d · on this computer's board%s" % [sc, "" if not posted.is_empty() else "; post it to the room from the result screen"], GOLD, 8.0)
	closed.emit(sc)


# --- The result panel ---------------------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color = Color(0.02, 0.025, 0.05, 1.0)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -560
	_panel.offset_right = 560
	_panel.offset_top = -230
	_panel.offset_bottom = 270
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	seat.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	_p_title = _lab(col, "DisplayLabel", 30, GOLD)
	_p_prize = _lab(col, "", 18, DeepFieldTheme.INK)
	_p_prize.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	col.add_child(row)
	_p_room = _lab(row, "MonoLabel", 14, DeepFieldTheme.ICE)
	_p_room.custom_minimum_size = Vector2(560, 250)
	_p_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_room.clip_text = true
	_p_local = _lab(row, "MonoLabel", 14, DeepFieldTheme.MUTED)
	_p_local.custom_minimum_size = Vector2(480, 250)
	_p_local.clip_text = true
	_p_source = _lab(col, "MonoLabel", 12, DeepFieldTheme.DIM)
	_p_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_p_status = _lab(col, "MonoLabel", 14, GOLD)
	_p_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_p_hint = _lab(col, "MonoLabel", 15, Color("#7fe9ff"))
	_p_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _lab(parent: Control, variation: String, size: int, c: Color) -> Label:
	var l := Label.new()
	if variation != "":
		l.theme_type_variation = variation
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


# --- Previews (screenshot.gd --golf=aim|roll|hole|result|howto|wide) ------------------------------------

## A scripted practice round held at `p_phase` (nothing paid or posted): aim (the dots at the tee),
## roll (mid-putt), hole (the celebration of a hole-out), result (the screen), howto (the card),
## wide (the lane from the side, idle).
func preview(p_phase: String) -> void:
	_preview = true
	if p_phase == "wide":
		var cam := Camera3D.new()
		add_child(cam)
		cam.global_transform = lane.global_transform * lane.cheer_eye()
		cam.fov = 60.0
		cam.current = true
		lane.render(GolfSim.new(0x2b1c0de5), 0.0)
		return
	# A seed the auto putter scores on (pure: a few replays), so the result screen has something to show
	var seed_v := 0x2b1c0de5
	for k in 8:
		var s := GolfSim.new(seed_v)
		while not s.done and s.tick < GolfSim.MAX_TICKS:
			var c = GolfSim.auto(s)
			if c is Array:
				s.press(int(c[0]), 0)
			s.step()
		if s.score >= GolfSim.PAR * 3 / 10:
			break
		seed_v += 1
	_play(seed_v, false, "PREVIEW · practice round · nothing paid or posted", {})
	await get_tree().create_timer(1.3).timeout
	if p_phase == "howto":
		return
	begin_play()
	hold = true
	match p_phase:
		"aim":
			_aim = Vector2(180, 0)
			while sim.tick < 30:
				sim.step()
		"roll":
			_run_to(func(s: GolfSim): return s.phase == "roll" and s.roll_t == 40)
		"hole":
			_run_to(func(s: GolfSim): return s.holed and s.phase == "show" and s.phase_t == 6)
		"result":
			_run_to(func(s: GolfSim): return s.done)
			hold = false
			_finish()
			if phase == "celebrate":
				_end_celebration()
			return
	lane.render(sim, _aim.x)
	_juice()
	_overlay()


func _run_to(stop: Callable) -> void:
	while not sim.done and not stop.call(sim) and sim.tick < GolfSim.MAX_TICKS:
		var c = GolfSim.auto(sim)
		if c is Array:
			_aim = Vector2(c[0], 0)
			press()
		sim.step()
