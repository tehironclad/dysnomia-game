class_name GolfSite
extends Node3D
## GALACTIC GOLF (LEARNINGS §36): the tee box on a roof (the landmark's sky deck, the arcade's roof), a
## neon sign, CADDIE-9000, a kiosk with the price, the room board, and the hole projected out from the
## tee as a hologram (GolfCourse). Use at the tee offers a round: one mint call, gas only (ArcadePay.buy, MintTicket,
## item TicketCode.GOLF: simulated, signed, the receipt checked, AFFECTION's reserve re-read), or practice (no wallet, on
## no board). A round is GolfSim (pure, seeded by the ticket); the player swings seated in first person
## (TableSeat): the aim with the mouse or A/D, the club with W/S, the one button three times (start the
## backswing · the power · the strike at the mark), the chase camera follows the ball. The result screen
## shows the room's verified board (FairBoard, game "golf": room lines replayed from their tickets) and
## this computer's (ArcadeScores); `fair_post` posts the round as one room line.
## `lane` (set before setup; WP 16.4): 0 the first lane, GolfSim.DARK the arcade roof's second, THE DARK SIDE: its own
## holes (GolfSim on that lane), its own ticket (TicketCode.GOLF_DARK), its own boards (game "dark").

signal closed(score: int)

const REACH := 2.4
const AIM_SENS := 0.9
const KEY_AIM := 420.0
const MAX_STEPS := 8
const CELEBRATE_T := 3.2
const GOLD := Color("#ffd27a")

var course: GolfCourse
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
var lane := 0                 ## which lane this tee plays (set before setup): its holes, ticket item and boards
var game := "golf"            ## this lane's room board (FairBoard / ArcadeScores game id)
var compact := false          ## one pylon beside the tee instead of the sign, caddie and kiosk (set before setup: a crowded roof)
var dressing: Node3D          ## the sign, caddie, kiosk and board (or the pylon): hidden while a round here, or one the place names, is played
var hide_dressing := false    ## the place's word: another tee's round is on (its seated camera would look through this one's sign)
var managed := false          ## the place decides when this tee's prompt shows (set_near), not this tee (ArcadeRoof: two tees and a lift)
var crowd: FairCrowd          ## onlookers, if the place gives this tee some (ArcadeRoof's RoofCrowd): they cheer a hole-out

var _qing := ""
var _hud: Node
var _player: CharacterBody3D
var _near := false
var _paying := false
var _acc := 0.0
var _aim := Vector2.ZERO
var _club := 0
var _club_set := false        ## the player picked a club this stroke (else the caddie's suggestion)
var _seen_presses := 0
var _seen_last := -1
var _seen_note := -1
var _seen_stroke := -1
var _frenzy_shown := false
var _overlay_key := -1
var _celebrate_t := 0.0
var _posting := false
var _bar: SwingBar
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
	lane = clampi(lane, 0, GolfSim.DARK)
	game = GolfSim.game_of(lane)
	course = GolfCourse.new()
	course.name = "Course"
	add_child(course)
	course.build()
	if compact:
		course.cheer_from = Vector3(0.6, 4.2, 3.4)   # higher and behind: the roof lift's head stands off this lane's right
		course.cheer_look = Vector3(0.0, 0.2, -16.0)
	_build_dressing()
	set_process(true)
	_read_board()


func _build_dressing() -> void:
	dressing = Node3D.new()
	dressing.name = "Dressing"
	add_child(dressing)
	if compact:
		_build_pylon()
		return
	# The neon sign on two posts behind the tee (the hologram runs out the other way)
	var post := FairKit.paint(Color(0.2, 0.21, 0.24), 0.5, 0.8)
	for sx in [-1.0, 1.0]:
		FairKit.cyl(dressing, 0.04, 0.04, 2.3, Vector3(sx * 1.9, 1.15, 1.2), post, 8)
	FairKit.box(dressing, Vector3(4.6, 0.5, 0.05), Vector3(0, 2.25, 1.2), FairKit.paint(Color(0.04, 0.04, 0.07), 0.7, 0.2))
	var dark := lane == GolfSim.DARK
	var title := FairKit.label(dressing, "THE DARK SIDE" if dark else "GALACTIC GOLF", Vector3(0, 2.25, 1.16), 64,
		(Color(0.78, 0.62, 1.0) if dark else Color(0.6, 1.0, 0.8)) * 1.6, PI, Color(0.03, 0.0, 0.06) if dark else Color(0.0, 0.05, 0.03), 0.004)
	title.outline_size = 10
	FairKit.label(dressing, "galactic golf · lane 2 · a moon on the line, heavier worlds" if dark else "six holes · one tee · the course is projected, the gravity is real",
		Vector3(0, 2.0, 1.16), 22, Color(0.8, 0.95, 1.0), PI, Color(0.01, 0.01, 0.02), 0.0032)
	FairKit.mesh(dressing, FairKit.torus_mesh(0.1, 0.14, 24, 4), Vector3(-1.9, 2.52, 1.2), FairKit.glow(Color(0.75, 0.45, 1.0), 3.0, 1.5), Vector3(PI * 0.5, 0, 0), false)
	FairKit.mesh(dressing, FairKit.sphere_mesh(0.06, 10), Vector3(1.9, 2.52, 1.2), FairKit.glow(Color(1.0, 1.0, 0.9), 3.0, 1.5), Vector3.ZERO, false)
	# CADDIE-9000: a robot on a post beside the tee, a visor, an antenna, and its tip
	var body := FairKit.paint(Color(0.78, 0.8, 0.86), 0.35, 0.85)
	var cx := -1.4
	FairKit.cyl(dressing, 0.05, 0.07, 1.0, Vector3(cx, 0.5, 0.2), post, 8)
	FairKit.box(dressing, Vector3(0.34, 0.3, 0.26), Vector3(cx, 1.15, 0.2), body)
	FairKit.box(dressing, Vector3(0.26, 0.07, 0.02), Vector3(cx + 0.14, 1.2, 0.2), FairKit.glow(Color(0.5, 1.0, 0.7), 4.0, 2.0), Vector3(0, PI * 0.5, 0))
	FairKit.cyl(dressing, 0.008, 0.008, 0.3, Vector3(cx, 1.45, 0.2), post, 6)
	FairKit.mesh(dressing, FairKit.sphere_mesh(0.03, 8), Vector3(cx, 1.62, 0.2), FairKit.glow(Color(1.0, 0.4, 0.4), 4.0, 2.0), Vector3.ZERO, false)
	FairKit.label(dressing, "CADDIE-9000", Vector3(cx, 0.98, 0.34), 16, Color(0.9, 0.95, 1.0), 0.0, Color(0.02, 0.02, 0.04), 0.0032)
	caddie_sign = FairKit.label(dressing, "", Vector3(cx, 1.78, 0.2), 18, Color(0.8, 1.0, 0.85), 0.0, Color(0.0, 0.03, 0.02), 0.003)
	caddie_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(int(_qing.right(6).hex_to_int()) + lane * 7, 0)
	# The kiosk: the price and the plays, on the other side of the tee
	var kx := 1.4
	FairKit.box(dressing, Vector3(0.5, 1.05, 0.4), Vector3(kx, 0.52, 0.2), FairKit.paint(Color(0.12, 0.13, 0.17), 0.6, 0.4))
	FairKit.box(dressing, Vector3(0.56, 0.04, 0.46), Vector3(kx, 1.07, 0.2), FairKit.paint(Color(0.5, 0.42, 0.36), 0.8, 0.1))
	kiosk_sign = FairKit.label(dressing, "", Vector3(kx, 1.3, 0.2), 14, Color(0.9, 0.95, 1.0), 0.0, Color(0.02, 0.02, 0.04), 0.0028)
	kiosk_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kiosk_sign.text = "%s · %s\npractice: free, no board\nsix holes · par 3, 4 and 5" % ["LANE 2 · A ROUND" if dark else "A ROUND", Prices.play_text()]
	# The room board: a panel on the sign's left post, facing the tee
	FairKit.box(dressing, Vector3(1.3, 0.9, 0.04), Vector3(-1.9, 1.3, 1.18), FairKit.paint(Color(0.03, 0.03, 0.05), 0.7, 0.2))
	board_sign = FairKit.label(dressing, "", Vector3(-1.9, 1.3, 1.15), 14, Color(0.85, 0.95, 1.0), PI, Color(0.01, 0.01, 0.02), 0.0024)
	board_sign.text = FairBoard.sign_text(game, {})


## The compact dressing (the arcade roof's second lane): one pylon at the tee's left, its face toward where you
## walk up from (+z): the title, the room board, the price, and CADDIE-9000's tip on top (the caddie is remote here).
func _build_pylon() -> void:
	var dark := lane == GolfSim.DARK
	var tint := Color(0.78, 0.62, 1.0) if dark else Color(0.6, 1.0, 0.8)
	var post := FairKit.paint(Color(0.2, 0.21, 0.24), 0.5, 0.8)
	var face := FairKit.paint(Color(0.03, 0.03, 0.05), 0.7, 0.2)
	var at := Vector3(-1.35, 0.0, 0.55)
	var pylon := dressing
	FairKit.cyl(pylon, 0.06, 0.08, 2.75, at + Vector3(0, 1.375, -0.06), post, 10)
	FairKit.box(pylon, Vector3(1.7, 2.05, 0.06), at + Vector3(0, 1.62, -0.02), face)
	FairKit.box(pylon, Vector3(1.74, 0.025, 0.08), at + Vector3(0, 2.66, -0.02), FairKit.glow(tint, 2.2, 1.0))   # a lit hairline on top
	var title := FairKit.label(pylon, "THE DARK SIDE" if dark else "GALACTIC GOLF", at + Vector3(0, 2.44, 0.02), 44, tint * 1.6, 0.0,
		Color(0.03, 0.0, 0.06) if dark else Color(0.0, 0.05, 0.03), 0.0034)
	title.outline_size = 10
	FairKit.label(pylon, "galactic golf · lane 2\na moon on the line · heavier worlds" if dark else "six holes · one tee",
		at + Vector3(0, 2.2, 0.02), 18, Color(0.8, 0.95, 1.0), 0.0, Color(0.01, 0.01, 0.02), 0.003)
	board_sign = FairKit.label(pylon, "", at + Vector3(0, 1.62, 0.02), 14, Color(0.85, 0.95, 1.0), 0.0, Color(0.01, 0.01, 0.02), 0.0024)
	board_sign.text = FairBoard.sign_text(game, {})
	kiosk_sign = FairKit.label(pylon, "", at + Vector3(0, 0.98, 0.02), 14, Color(0.9, 0.95, 1.0), 0.0, Color(0.02, 0.02, 0.04), 0.0026)
	kiosk_sign.text = "%s · %s · its own ticket\npractice: free, no board · six holes, par 3, 4 and 5" % ["LANE 2 · A ROUND" if dark else "A ROUND", Prices.play_text()]
	caddie_sign = FairKit.label(pylon, "", at + Vector3(0, 3.0, 0.0), 16, Color(0.8, 1.0, 0.85), 0.0, Color(0.0, 0.03, 0.02), 0.003)
	caddie_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caddie_sign.text = "CADDIE-9000, by radio: \"%s\"\n(do not trust)" % GolfSim.tip(int(_qing.right(6).hex_to_int()) + lane * 7, 0)
	FairKit.mesh(pylon, FairKit.sphere_mesh(0.05, 10), at + Vector3(0, 2.8, -0.06), FairKit.glow(Color(1.0, 0.4, 0.4), 4.0, 2.0), Vector3.ZERO, false)


func _read_board() -> void:
	await FairBoard.read(_qing)
	if not is_inside_tree():
		return
	board_sign.text = FairBoard.sign_text(game, FairBoard.state_of(_qing))
	if _panel and _panel.visible:
		refresh_boards()


## The tee in world space.
func tee_global() -> Vector3:
	return course.global_position


func is_playing() -> bool:
	return phase != ""


# --- Standing at the tee --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if dressing:
		var show := phase == "" and not hide_dressing  # a seated round's chase camera starts behind the tee: through the sign
		if dressing.visible != show:
			dressing.visible = show
	if phase != "":
		_play_tick(delta)
		return
	if managed:
		return
	if _player == null or _hud == null or _paying or not _player.is_physics_processing():
		_set_near(false)
		return
	_set_near(near_distance(_player.global_position) < INF)


## How far `p` (world) stands from the tee when it is in reach (INF out of reach, or while a round or a payment runs).
func near_distance(p: Vector3) -> float:
	if phase != "" or _paying:
		return INF
	var t := tee_global()
	var d := Vector2(p.x - t.x, p.z - t.z).length()
	return d if d < REACH and absf(p.y - t.y) < 2.5 else INF


## The place's word on this tee's prompt (`managed`): shows or hides it.
func set_near(near: bool) -> void:
	_set_near(near)


func is_near() -> bool:
	return _near


func _set_near(near: bool) -> void:
	if near == _near:
		return
	_near = near
	if near:
		var what := ("a round · %s (scored)" % Prices.play_text()) if Wallet.address != "" else "practice round (no wallet: on no board)"
		_hud.show_prompt("%s  %s · %s" % [ControlsHelp.key_of("interact"), GolfSim.title_of(lane), what])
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
	var options: Array = []
	var held := ArcadePay.credits(Wallet.address, _qing, [GolfSim.code_of(lane)])
	if held > 0:  # a round's ticket already minted (one whose check finished later, or claimed from the chain): play it first
		options.append({"text": "Play your ticket · %d round%s held" % [held, "" if held == 1 else "s"], "note": "Minted already and checked in its receipt: no new call.", "do": _play_held})
	options.append({"text": "%s · one round (six holes)" % Prices.play_button(), "note": "Scored: this computer's board, and the room's once you post it.", "do": _buy})
	options.append({"text": "Practice (free)", "note": "Seeded here, on no board.", "do": func(): _play(_practice_seed(), false, "practice round · on no board", {})})
	TicketChoice.popup(self, "%s · a round" % GolfSim.title_of(lane), ("Its own ticket and board: the Dark Side's holes come from its own ticket. " if lane == GolfSim.DARK else "") + "A ticket is a mint: AFFECTION.Upsilon from your wallet, %s; gas only, you keep your Ⓐ. Simulated, signed once, checked in the receipt. The round is seeded by the ticket, so the room can replay it." % Prices.mint_note(), options)


static func _practice_seed() -> int:
	return (Time.get_ticks_msec() * 2654435761 + int(Time.get_unix_time_from_system())) & 0x7fffffff


func _buy() -> void:
	if _paying or phase != "":
		return
	_paying = true
	var item := GolfSim.code_of(lane)
	var price := Prices.play_text()
	_hud.show_prompt("TICKET · confirm the mint call in your wallet window (gas only)…")
	var res: Dictionary = await ArcadePay.buy(_qing, "%s · one round (%s)" % [TicketCode.item_text(item), price], item, 1)
	_paying = false
	_hud.hide_prompt()
	if not res.get("ok", false):
		var msg := "Ticket not minted (%s): %s" % [res.get("stage", "?"), res.get("message", "cancelled")]
		if AccessSteps.goal_for_failure(res, "fair_ticket") != "":
			AccessSteps.popup(self, "fair_ticket", {"qing": _qing, "title": "Mint a round's ticket (%s)" % price})
		print("[Golf] ", msg)
		_hud.ticker(msg, Color("#ff8fa0"), 14.0)
		return
	print("[Golf] round ticket verified · %s · block %d" % [res["hash"], int(res["block"])])
	ArcadePay.use_credit(Wallet.address, _qing, [], String(res["hash"]))  # this round spends the ticket it bought
	var tk := {"hash": String(res["hash"]), "block": int(res["block"]), "index": -1, "plays": 1}
	_play(MidwayGame.seed_from_tx(String(res["hash"])), true, "ticket %s · block %s" % [ArcadeScores.short(String(res["hash"])), ArcadeScores.grouped(int(res["block"]))], tk)


## A round on a ticket already in the ledger (the oldest of this lane's): no new call.
func _play_held() -> void:
	if _paying or phase != "":
		return
	var c := ArcadePay.use_credit(Wallet.address, _qing, [GolfSim.code_of(lane)])
	if c.is_empty():
		_hud.ticker("No round's ticket held here.", Color("#ff8fa0"), 8.0)
		return
	var tx := String(c["tx"])
	var tk := {"hash": tx, "block": int(c.get("block", 0)), "index": int(c.get("index", -1)), "plays": int(c.get("plays", 1))}
	_play(MidwayGame.seed_from_tx(ArcadePay.seed_tx(c)), true, "ticket %s · block %s" % [ArcadeScores.short(tx), ArcadeScores.grouped(int(c.get("block", 0)))], tk)


# --- A round ----------------------------------------------------------------------------------------------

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
	_seen_stroke = -1
	_frenzy_shown = false
	_overlay_key = -1
	_shake = 0.0
	_stop_t = 0.0
	sim = GolfSim.new(seed_v, lane)
	_club = sim.club
	_club_set = false
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	seat = TableSeat.new()
	add_child(seat)
	_build_panel()
	_bar = SwingBar.new()
	seat.add_child(_bar)
	_bar.visible = false
	seat.title.text = "%s · %s" % [GolfSim.title_of(lane), place]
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
	course.fx.set_mode("idle")
	course.render(sim, 0.0, _club)
	caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(sim.seed_v, 0)
	var model: Node3D = _player.get_node_or_null("PlayerModel")
	seat.enter(course.global_transform * course.eye_for(sim), 62.0, model, [_hud] if _hud is CanvasLayer else [])


func howto_spec() -> Dictionary:
	var rules := PackedStringArray([
			"Six holes projected out from this roof: a fairway, a green, a BLACK HOLE for a cup (it takes the ball at any speed; on hole 6 it drifts).",
			"THE SWING, three presses: start the backswing · press at the POWER you want · press again as the meter sweeps back through the MARK. Early hooks, late slices.",
			"Clubs: DRIVER to WEDGE by carry (the HUD says how far each flies at full power), the PUTTER on the green. CADDIE-9000 picks one for you; its tips are another matter.",
			"Gravity is this moon's (3.2 m/s²): the ball hangs. No air: it never slows in flight. Bounces and rolls: fairway, green, ASTEROID FIELDS (slow, dead).",
			"Planets pull and bounce you. A close pass is a SLINGSHOT: +50 when that stroke holes. The WORMHOLE (from hole 3) keeps your speed: in one end, out the other.",
			"DUST POOLS and the hologram's edge: drop at the last lie, +1. Three over par and the ball is picked up.",
			"ACE 500 · ALBATROSS 400 · EAGLE 300 · BIRDIE 200 · PAR 100 · BOGEY 40. Par or better in a row ×2, ×3; hole 6 is THE FINAL FRONTIER (×2).",
		])
	if lane == GolfSim.DARK:
		rules.insert(0, "THE DARK SIDE, lane 2: its own six holes, ticket and board. From hole 2 a MOON sits on the line and pulls every drive: carry it, skirt it or sling round it. Heavier worlds by the green; the cup drifts on hole 3 too.")
	return {"title": GolfSim.title_of(lane), "tag": "%s · %s" % [place, note],
		"rules": rules, "controls": play_controls(), "strip": play_controls(), "accent": Color(0.6, 1.0, 0.8), "verb": "tee off",
		"esc": "leave (in play: the round is forfeit)"}


func play_controls() -> Array:
	var go := "%s / %s" % [ControlsHelp.key_of("interact"), ControlsHelp.key_of("table_shoot")]
	var lr := "Mouse / %s %s" % [ControlsHelp.key_of("move_left"), ControlsHelp.key_of("move_right")]
	var ud := "%s %s" % [ControlsHelp.key_of("move_forward"), ControlsHelp.key_of("move_back")]
	return [[lr, "aim (the dots: a full swing's flight)"], [ud, "club"], [go, "swing: start · power · strike at the mark"], ["Esc", "leave"]]


func _source_line() -> String:
	var s := "Rules: GolfSim v%d%s · %d ticks a second · integer physics · gravity 3.2 m/s² (the player's own) · " % [GolfSim.VERSION,
		" · lane 2, the Dark Side" if lane == GolfSim.DARK else "", GolfSim.HZ]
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


func set_club(i: int) -> void:
	_club = clampi(i, 0, GolfSim.CLUBS.size() - 1)
	_club_set = true


## The one button: press 1 carries the aim and the club; presses 2 and 3 the timing.
func press() -> bool:
	if phase != "play":
		return false
	if sim.phase == "ready":
		return sim.press(int(round(_aim.x)), _club)
	return sim.press(0, 0)


func _play_tick(delta: float) -> void:
	if seat == null or not seat.is_active():
		return
	seat.follow_rate = 7.0 if sim.phase == "fly" else 4.0
	seat.target = course.global_transform * (course.cheer_eye() if phase == "celebrate" else course.eye_for(sim))
	seat.target_fov = 55.0 if phase == "celebrate" else (66.0 if sim.phase == "fly" else 62.0)
	_apply_shake(delta)
	match phase:
		"play":
			var reading := howto.is_card_open()
			if sim.phase == "ready" and not reading:
				var kx := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
				_aim.x = clampf(_aim.x + kx * KEY_AIM * delta, -GolfSim.AIM, GolfSim.AIM)
				if sim.strokes != _seen_stroke or (sim.phase_t == 0 and not _club_set):
					_seen_stroke = sim.strokes
					if not _club_set:
						_club = sim.club  # the caddie's honest suggestion for this lie
			if _stop_t > 0.0:
				_stop_t -= delta
			elif not hold and not reading:
				_acc = minf(_acc + delta, float(MAX_STEPS) / GolfSim.HZ)
				var n := 0
				while _acc >= 1.0 / GolfSim.HZ and n < MAX_STEPS and not sim.done:
					sim.step()
					_acc -= 1.0 / GolfSim.HZ
					n += 1
			course.render(sim, _aim.x, _club)
			_juice()
			_overlay()
			if sim.done:
				_finish()
		"celebrate":
			course.render(sim, 0.0, _club)
			if not hold:
				_celebrate_t -= delta
				if _celebrate_t <= 0.0:
					_end_celebration()
		"result":
			course.render(sim, 0.0, _club)


func _overlay() -> void:
	seat.set_meter(-1.0)
	_bar.visible = sim.phase in ["ready", "back", "down"] and not sim.done
	if _bar.visible:
		_bar.set_state(sim.phase, sim.meter, sim.power)
	var key := sim.score * 1000003 + sim.hole * 1009 + sim.strokes * 101 + (7 if sim.phase == "show" else 0) + sim.streak * 13 + _club * 17 + (sim.to_pin_m() if sim.phase == "ready" else 0) * 23
	if key == _overlay_key:
		return
	_overlay_key = key
	seat.headline.text = "SCORE %d" % sim.score
	var t := "HOLE %d / %d · PAR %d · %d m" % [mini(sim.hole + 1, GolfSim.HOLES), GolfSim.HOLES, sim.par, int(sim.layout["length"]) / GolfSim.M]
	if not sim.done:
		t += "\nstroke %d · %d m to the pin" % [sim.strokes + 1, sim.to_pin_m()]
		t += "\n%s · %s %d m at full" % [GolfSim.club_name(_club), "rolls" if _club == GolfSim.PUTTER else "carries", GolfSim.carry(_club) / GolfSim.M]
		t += "\n%s" % ("on the green" if sim.on_green() else ("asteroid field" if sim.in_rough(sim.ball.x, sim.ball.z) else "fairway"))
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
		var n_new := sim.events.size() - _seen_presses
		_seen_presses = sim.events.size()
		if sim.phase == "fly" and sim.roll_t <= 1:
			FairSfx.play(self, "whoosh", 0.8 + 0.3 * sim.power / 1000.0, 2.0)
			course.fx.sparks(course.ball_global() - course.global_position, Color(0.8, 0.95, 1.0), 0.5 + sim.power / 1000.0)
			kick(0.02 + 0.04 * sim.power / 1000.0, 0.0)
		elif n_new > 0:
			FairSfx.play(self, "clack", 1.3, -8.0)
	if sim.last_event == "bounce":
		FairSfx.play(self, "clack", randf_range(0.8, 1.0), -6.0)
		course.fx.sparks(course.ball_global() - course.global_position, Color(0.7, 0.85, 1.0), 0.3)
	if sim.note_tick != _seen_note and sim.note_tick >= 0:
		_seen_note = sim.note_tick
		var warm := sim.note.begins_with("WORM")
		seat.call_out(sim.note, Color(0.9, 0.7, 1.0) if warm else Color("#ffb347"), 1.4)
		if warm:
			FairSfx.play(self, "whoosh", 0.6)
			course.fx.burst(course.ball_global() - course.global_position, Color(0.7, 0.5, 1.0), 0.8)
		elif sim.note.begins_with("ASTEROID"):
			FairSfx.play(self, "thud", 1.2, -6.0)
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
		course.fx.set_mode("win")
	if sim.phase == "ready" and sim.strokes == 0 and sim.phase_t == 0:
		caddie_sign.text = "\"%s\"\n(do not trust)" % GolfSim.tip(sim.seed_v, sim.hole)
		_club_set = false
		_club = sim.club


func _on_result() -> void:
	var pts := sim.last_points
	var pos := (course.cup_global() if sim.holed else course.ball_global()) - course.global_position + Vector3(0, 0.3, 0)
	seat.call_out(sim.last_text, _result_color(), 1.4)
	if pts > 0:
		var big := sim.last_bonus or sim.last_mult >= 3
		FairSfx.play(self, "coin" if not big else "bell", 1.0 if not big else 1.2)
		course.fx.burst(pos, Color(0.75, 0.45, 1.0), 1.6 if big else 0.9)
		course.fx.popup(pos, "+%d" % pts, _result_color(), 1.4 if big else 1.0)
		if crowd and is_instance_valid(crowd):  # onlookers on the roof (scenery: they only react to this round)
			if sim.holed and pts >= int(GolfSim.PTS["birdie"]):
				crowd.cheer(2.5)
			elif sim.holed:
				crowd.hop()
		if sim.last_bonus:
			course.fx.confetti(pos + Vector3(0, 1.2, 0))
			course.fx.sparks(pos, Color(1.0, 0.9, 0.5), 2.0)
			kick(0.1, 0.12)
		else:
			kick(0.03, 0.0)
	else:
		FairSfx.play(self, "buzz" if not sim.last_near else "pop", 0.9)
		course.fx.popup(pos, sim.last_text, _result_color(), 0.9)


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
		if phase == "play" and sim.phase == "ready" and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			_aim.x = clampf(_aim.x + event.relative.x * AIM_SENS, -GolfSim.AIM, GolfSim.AIM)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
		return
	if event.is_echo():
		return
	if phase == "play" and sim.phase == "ready" and (event.is_action_pressed("move_forward") or event.is_action_pressed("move_back")):
		get_viewport().set_input_as_handled()
		set_club(_club + (-1 if event.is_action_pressed("move_forward") else 1))
		FairSfx.play(self, "clack", 1.6, -10.0)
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


# --- The end of a round --------------------------------------------------------------------------------------

func _finish() -> void:
	_overlay_key = -1
	_overlay()
	_bar.visible = false
	seat.set_meter(-1.0)
	howto.show_strip(false)
	if sim.score > 0 and GolfSim.prize(sim.score) != "":
		phase = "celebrate"
		_celebrate_t = CELEBRATE_T
		course.fx.set_mode("win")
		course.fx.confetti(Vector3(0, 1.2, 0))
		FairSfx.play(self, "fanfare", 1.0)
		seat.call_out("%d · %s" % [sim.score, GolfSim.prize(sim.score)], GOLD, CELEBRATE_T)
		if crowd and is_instance_valid(crowd):
			crowd.cheer(CELEBRATE_T)
		if paid:
			_record()
		return
	_show_result()


func _end_celebration() -> void:
	if phase != "celebrate":
		return
	_show_result()


func _record() -> void:
	rank = ArcadeScores.record(_qing, game, {"score": sim.score, "wallet": Wallet.address, "tx": String(ticket.get("hash", "")),
		"block": int(ticket.get("block", 0)), "at": int(Time.get_unix_time_from_system())})


func _show_result() -> void:
	phase = "result"
	if paid and rank == 0 and sim.score > 0 and GolfSim.prize(sim.score) == "":
		_record()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	course.fx.set_mode("still")
	_panel.visible = true
	_p_title.text = "%s · %d" % [GolfSim.title_of(lane), sim.score]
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
		var b := FairBoard.compile(st.get("rows", []), game)
		var rows := FairBoard.lines(b["top"])
		if not st.get("ok", false) and st.get("rows", []).is_empty():
			room += "—"
		elif rows.is_empty():
			room += "no verified rounds yet: post yours"
		else:
			room += "\n".join(rows)
		var season := SeasonBoard.panel_line(st, game, Wallet.address)
		if season != "":
			room += "\n\n" + season
		_p_source.text = FairBoard.source_text(st, b)
	var local := "THIS COMPUTER (not on chain)\n"
	var lb := ArcadeScores.board(_qing, game)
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


## Posts the round to the room: 🎪 golf <score> <ticket> v2:<log>, through TableBook.post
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
	var text := FairBoard.line_text(game, sim.score, String(ticket["hash"]), sim.tokens, -1)
	if text.length() > FairBoard.MAX_LEN:
		_p_status.text = "This round's line is %d characters; a room line takes %d. Not posted." % [text.length(), FairBoard.MAX_LEN]
		return
	_posting = true
	_hint_text()
	_p_status.text = "Approve the room line in your wallet window… (simulate → sign → receipt → read back)"
	var res: Dictionary = await TableBook.post(_qing, text, "%s · post score %d" % [TicketCode.item_text(GolfSim.code_of(lane)), sim.score])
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
	board_sign.text = FairBoard.sign_text(game, FairBoard.state_of(_qing))
	refresh_boards()
	var b := FairBoard.compile(FairBoard.state_of(_qing).get("rows", []), game)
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
	if _bar:
		_bar.visible = false
	seat.set_meter(-1.0)
	seat.leave()
	await seat.exited
	course.fx.set_mode("still")
	seat.queue_free()
	seat = null
	var sc := -1 if forfeit else sim.score
	phase = ""
	_player.set_physics_process(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if paid and sc >= 0:
		_hud.ticker("%s · %d · on this computer's board%s" % [GolfSim.title_of(lane), sc, "" if not posted.is_empty() else "; post it to the room from the result screen"], GOLD, 8.0)
	closed.emit(sc)


# --- The swing bar -----------------------------------------------------------------------------------------------

## The three-press meter: the strike mark at 0, the power zone to its right, the late zone (a slice)
## to its left; the needle is the sim's meter, the set power a notch. Drawn, never a per-frame string.
class SwingBar:
	extends Control
	const W := 560.0
	const H := 22.0
	var _phase := "ready"
	var _meter := 0
	var _power := 0
	var _label: Label
	var _help: Label

	func _init() -> void:
		set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		offset_left = -W * 0.5
		offset_right = W * 0.5
		offset_top = -168
		offset_bottom = -168 + H + 44
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label = Label.new()
		_label.theme = DeepFieldTheme.get_theme()
		_label.theme_type_variation = "MonoLabel"
		_label.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		_label.position = Vector2(0, -22)
		_label.size = Vector2(W, 20)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_label)
		_help = Label.new()
		_help.theme = DeepFieldTheme.get_theme()
		_help.theme_type_variation = "MutedLabel"
		_help.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		_help.position = Vector2(0, H + 4)
		_help.size = Vector2(W, 20)
		_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_help)

	func set_state(p_phase: String, p_meter: int, p_power: int) -> void:
		if p_phase == _phase and p_meter == _meter and p_power == _power:
			return
		if p_phase != _phase:
			_label.text = {"ready": "SWING", "back": "POWER", "down": "STRIKE AT THE MARK"}.get(p_phase, "")
			_help.text = {"ready": "press to start the backswing", "back": "press at the power you want", "down": "press as the needle crosses the mark · early hooks, late slices"}.get(p_phase, "")
		_phase = p_phase
		_meter = p_meter
		_power = p_power
		queue_redraw()

	func _x(v: int) -> float:
		return (float(v + GolfSim.MISS_MAX) / float(1000 + GolfSim.MISS_MAX)) * W

	func _draw() -> void:
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.025, 0.05, 0.85))
		draw_rect(Rect2(0, 0, _x(0), H), Color(0.9, 0.35, 0.25, 0.35))          # late: a slice
		draw_rect(Rect2(_x(0), 0, W - _x(0), H), Color(0.3, 0.7, 1.0, 0.25))     # the power zone
		for v in [250, 500, 750]:
			draw_line(Vector2(_x(v), 4), Vector2(_x(v), H - 4), Color(1, 1, 1, 0.25), 1.0)
		draw_rect(Rect2(_x(0) - 2.0, -4, 4.0, H + 8), Color(1.0, 1.0, 1.0, 0.95))  # the mark
		if _phase == "down":
			draw_rect(Rect2(_x(_power) - 2.0, 0, 4.0, H), Color(1.0, 0.85, 0.3, 0.9))  # the power set
		if _phase != "ready":
			var nx := _x(clampi(_meter, -GolfSim.MISS_MAX, 1000))
			draw_rect(Rect2(nx - 3.0, -6, 6.0, H + 12), Color(0.35, 1.0, 0.5) if _phase == "back" else Color(1.0, 0.95, 0.8))
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.35), false, 1.0)


# --- The result panel ---------------------------------------------------------------------------------------------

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


# --- Previews (screenshot.gd --golf=aim|swing|fly|green|hole|result|howto|wide) ---------------------------------------

## A scripted practice round held at `p_phase` (nothing paid or posted): aim (the dots at the tee),
## swing (the meter on its way back), fly (the chase camera mid-flight), green (putting), hole (a
## hole-out's celebration), result (the screen), howto (the card), wide (the hologram from the tee).
func preview(p_phase: String) -> void:
	_preview = true
	if p_phase == "wide":
		var cam := Camera3D.new()
		add_child(cam)
		cam.global_transform = course.global_transform * course.cheer_eye()
		cam.fov = 60.0
		cam.current = true
		course.render(GolfSim.new(0x2b1c0de5, lane), 0.0, 0)
		return
	# A seed the auto player scores on (pure: a few replays), so the result screen has something to show
	var seed_v := 0x2b1c0de5
	for k in 6:
		var s := GolfSim.new(seed_v, lane)
		while not s.done and s.tick < GolfSim.MAX_TICKS:
			var c = GolfSim.auto(s)
			if c is Array:
				s.press(int(c[0]), int(c[1]))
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
			_aim = Vector2(60, 0)
			while sim.tick < 30:
				sim.step()
		"swing":
			_run_to(func(s: GolfSim): return s.phase == "down" and s.phase_t == 20)
		"fly":
			_run_to(func(s: GolfSim): return s.phase == "fly" and s.air and s.roll_t == 70)
		"green":
			_run_to(func(s: GolfSim): return s.phase == "ready" and s.on_green() and s.phase_t == 10)
		"hole":
			_run_to(func(s: GolfSim): return s.holed and s.phase == "show" and s.phase_t == 8)
		"result":
			_run_to(func(s: GolfSim): return s.done)
			hold = false
			_finish()
			if phase == "celebrate":
				_end_celebration()
			return
	course.render(sim, _aim.x, _club)
	_juice()
	_overlay()


func _run_to(stop: Callable) -> void:
	while not sim.done and not stop.call(sim) and sim.tick < GolfSim.MAX_TICKS:
		var c = GolfSim.auto(sim)
		if c is Array:
			if sim.phase == "ready":
				_aim = Vector2(c[0], 0)
				set_club(int(c[1]))
			press()
		sim.step()
		if sim.phase == "ready" and sim.phase_t == 0:
			_club_set = false
			_club = sim.club
