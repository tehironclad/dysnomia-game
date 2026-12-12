class_name GamesPlace
extends PlaceBase
## What the arcade and Sunny's Pub share: arcade cabinets you dive into
## (ArcadeDive; 1 Ⓐ a play, paid to this territory's QING and verified on
## chain before the run starts), a
## pool table and a card table played through this QING's room lines, the
## room's chat (T), and an exit back to the territory.

var territory: Dictionary = {}
var qing := ""
var book: TableBook
var cabinets: Array = []
var pool_table: PoolTable3D
var card_table: CardTable3D
var accent := DeepFieldTheme.ICE
var _spots: Array = []  # {at: Vector3, r: float, prompt: Callable, act: Callable, [cab: ArcadeCabinet], [walk: true]}
var _near_spot := -1
var _walk_up: Dictionary = {}  ## Use pressed at a distance: {to: Vector3, act: Callable, t: float} while the player walks up
var _ui_layer: CanvasLayer
var _pool_panel: TablePanel
var _cards_panel: TablePanel
var dive: ArcadeDive
var seat: TableSeat  ## sitting at the pool or card table (first person)
var pool_seat: PoolSeat
var card_seat: CardSeat
var bars_seat: BarsSeat  ## WP 26.9: the Bars Duel seated at the card table
var _cab: ArcadeCabinet
var _dive_ctx := {}
var _running := false
var _busy := false
var _pay_label := ""
var _run_credit: Dictionary = {}
var _daily_run: Dictionary = {}  ## a daily-challenge run in this cabinet (DailyRun.begin), {} when none
var _daily_note := ""
var _daily_seed_wait := false
var _last_score := -1
var _last_rank := 0
var _animated_tx := ""
var _near_cab: ArcadeCabinet


func load_territory() -> void:
	var addr := GameManager.territory_address
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qing="):
			addr = a.substr(7)
	territory = Registry.get_territory(addr)
	if territory.is_empty():
		territory = Registry.all()[0] if Registry.count() > 0 else {}
	qing = String(territory.get("address", "")).to_lower()
	GameManager.territory_address = qing
	GameManager.territory_name = String(territory.get("name", ""))
	if not territory.is_empty():
		accent = DeepField.to_color(DeepField.for_territory(territory)["color"])


## After setup_player/setup_hud: the room's chat (its lines feed the tables) and the UI.
func setup_games(echo_spots: Array) -> void:
	setup_chat("room", territory, 400)
	echoes.spots = echo_spots
	book = TableBook.new(qing)
	chat_ctl.lines_changed.connect(func(ls, _fresh): book.feed(ls))
	book.changed.connect(_on_book)
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 25
	add_child(_ui_layer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(center)
	var place := String(territory.get("name", ""))
	_pool_panel = TablePanel.new()
	center.add_child(_pool_panel)
	_pool_panel.setup("pool", book, qing, place, _table_blocker)
	_cards_panel = TablePanel.new()
	center.add_child(_cards_panel)
	_cards_panel.setup("cards", book, qing, place, _table_blocker)
	for p in [_pool_panel, _cards_panel]:
		p.closed.connect(_on_panel_closed)
		p.join_fn = func(): if chat_ctl: await chat_ctl._join()
	_build_dive()
	_build_seats()
	Wallet.tx_stage.connect(_on_stage)
	# Games played over the game server (Invites, NetMatch) are drawn by the same tables.
	Invites.match_changed.connect(_on_net_match)
	Invites.tables_changed.connect(_on_tables)
	seat_for_invite.call_deferred()


# --- Building pieces ----------------------------------------------------------

func add_cabinet(entry: Dictionary, xf: Transform3D) -> ArcadeCabinet:
	var c := ArcadeCabinet.new()
	add_child(c)
	c.transform = xf
	c.setup(entry, accent)
	cabinets.append(c)
	var title := String(entry.get("title", "?"))
	# One prompt (2026-11-25): the HUD prompt, the floating title and Use all start at REACH from
	# the play spot; Use from there walks you up to the controls, then dives in.
	_spots.append({"at": c.play_spot(), "r": ArcadeCabinet.REACH, "cab": c, "walk": true,
		"prompt": func(): return _cabinet_prompt(c, title),
		"act": func(): _open_cabinet(c)})
	return c


func add_pool_table(xf: Transform3D, cloth: Color = Color(0.05, 0.36, 0.2)) -> void:
	pool_table = PoolTable3D.new()
	add_child(pool_table)
	pool_table.transform = xf
	pool_table.build(cloth)
	for sx in [-1.0, 1.0]:
		_spots.append({"at": xf * Vector3(sx * 1.9, 0, 0), "r": 1.3, "prompt": _pool_prompt, "act": func(): _table_act("pool")})
	for sz in [-1.0, 1.0]:
		_spots.append({"at": xf * Vector3(0, 0, sz * 1.4), "r": 1.2, "prompt": _pool_prompt, "act": func(): _table_act("pool")})


func add_card_table(xf: Transform3D) -> void:
	card_table = CardTable3D.new()
	add_child(card_table)
	card_table.transform = xf
	card_table.build()
	_card_spot_i = _spots.size()
	_spots.append({"at": xf.origin, "r": 2.1, "prompt": _card_table_words, "act": _card_table_act})


## The console (WP 17.5): a cabinet (its box opened on the game), today's cabinet, a table, the cards across it.
func library_spot(spot: String) -> Dictionary:
	if spot == "daily" or spot.begins_with("cab:"):
		var id := spot.substr(4)
		for c in cabinets:
			var cab := c as ArcadeCabinet
			var gs := cab.games()
			var i := cab.today_index() if spot == "daily" else -1
			if spot != "daily":
				for k in gs.size():
					if String(gs[k].get("id", "")) == id:
						i = k
			if i >= 0:
				return {"at": cab.play_spot(), "near": 0.45, "act": func():
					cab.select(i)
					_open_cabinet(cab)}
		return {}
	if spot == "table:pool" and pool_table:
		return {"at": pool_table.global_transform * Vector3(1.9, 0, 0), "near": 0.9, "act": func(): _table_act("pool")}
	if spot == "table:cards" and card_table:
		return {"at": card_table.global_transform * Vector3(0, 0, 1.6), "near": 1.0, "act": func(): _table_act("cards")}
	if spot == "bars" and card_table:
		return {"at": card_table.global_transform * Vector3(0, 0, 1.6), "near": 1.0, "act": func(): _sit("bars")}  # WP 26.9: seated
	return {}


## WP 18.4: the tables are things here (PlaceObjects); places add theirs.
func search_anchors() -> Dictionary:
	var a := {}
	if card_table:
		a["card_table"] = card_table.global_position + Vector3(0, 1.75, 0)
	if pool_table:
		a["pool_table"] = pool_table.global_position + Vector3(0, 1.75, 0)
	return a


## Her verbs that sit you down: walked up to first, then what Use does at that table.
func place_act(key: String) -> String:
	match key:
		"card_table", "pool_table":
			var sp := library_spot("table:cards" if key == "card_table" else "table:pool")
			if sp.is_empty():
				return "No such table in here."
			walk_then(sp["at"], float(sp["near"]), _card_table_act if key == "card_table" else sp["act"],
				"the card table" if key == "card_table" else "the pool table")
			return ""
	return super.place_act(key)


## What the console's walk keeps off in here: the tables and the cabinets.
func library_obstacles() -> Array:
	var out: Array = super.library_obstacles()
	if pool_table:
		out.append({"at": Vector2(pool_table.global_position.x, pool_table.global_position.z), "r": 1.9})
	if card_table:
		out.append({"at": Vector2(card_table.global_position.x, card_table.global_position.z), "r": 1.5})
	for c in cabinets:
		out.append({"at": Vector2((c as Node3D).global_position.x, (c as Node3D).global_position.z), "r": 0.7})
	return out


## Any other interactable (the bartender…).
func add_spot(at: Vector3, r: float, prompt: Callable, act: Callable) -> void:
	_spots.append({"at": at, "r": r, "prompt": prompt, "act": act})


static func box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.position = at
		parent.add_child(body)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
	return mi


static func mat(c: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func glow(c: Color, e: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


# --- The tables in 3D -----------------------------------------------------------

func _on_book() -> void:
	if pool_table and not (pool_seat and pool_seat.is_active()):
		var m := _latest("pool")
		if m.is_empty() or m["game"] == null:
			pool_table.show_sim(PoolSim.new())
			pool_table.set_caption("" if m.is_empty() else "#%s · open: %s waits for a player" % [m["id"], book.display(m["challenger"])])
		else:
			if m.has("last_shot") and m["last_shot"]["tx"] != _animated_tx:
				_animated_tx = m["last_shot"]["tx"]
				var s: Dictionary = m["last_shot"]
				pool_table.play_shot(s["before"], s["dx"], s["dy"], s["power"])
			elif not pool_table.is_rolling():
				pool_table.show_sim(m["game"].sim)
			pool_table.set_caption(_caption(m))
	if card_table and not (card_seat and card_seat.is_active()):
		var m := _latest("cards")
		var live: bool = not m.is_empty() and m["game"] != null
		var d: Duel21 = m["game"] if live else null
		card_table.show_hands(d.hands if d else [[], []], true)
		var seats: Array = []
		for i in 2:
			var who := "open seat"
			if not m.is_empty() and m["players"][i] != "":
				who = book.display(m["players"][i])
			seats.append({"name": who, "total": Duel21.total(d.hands[i]) if d and d.dealt else -1, "turn": d != null and not d.over() and d.turn == i, "note": " ✓" if d and d.stood[i] else ""})
		card_table.set_seats(seats)
		card_table.set_chips(CardSeat.chips_for(m["stake"]) if not m.is_empty() else 0, ArcadePay.fmt(m["stake"]) if not m.is_empty() and not BigInt.is_zero(m["stake"]) else "")
		var db := int(m.get("deal_block", m["created_block"])) if live else -1
		card_table.set_dealer(("DEALT BY THE CHAIN\nblock %s" % ArcadeScores.grouped(db)) if db >= 0 else "DEALT BY THE CHAIN")
		card_table.set_caption("" if m.is_empty() else _caption(m))


func _latest(kind: String) -> Dictionary:
	var net: Dictionary = Invites.table_match(qing, kind, Session.wallet if Session.wallet != "" else Invites.me())
	if not net.is_empty():
		return net  # your live game over the game server comes first
	var watched := Invites.watched_match(qing, kind)
	if not watched.is_empty():
		return watched  # then the one you sat down to watch (NetWatch)
	var list := book.of_kind(kind)
	for m in list:
		if m["status"] == "playing":
			return m
	return list[0] if not list.is_empty() else {}


func _caption(m: Dictionary) -> String:
	var vs := "%s vs %s" % [book.display(m["players"][0]), book.display(m["players"][1])]
	match m["status"]:
		"playing":
			return "#%s · %s · %s to play" % [m["id"], vs, book.display(m["players"][TableBook.turn_index(m)])]
		"over":
			return "#%s · %s · %s" % [m["id"], vs, "push" if m["push"] else "%s won" % book.display(m["winner"])]
	return "#%s · %s" % [m["id"], vs]


## A game over the game server changed: the tables redraw (names as the server knows them).
func _on_net_match(id: String) -> void:
	if not _pending_watch.is_empty() and id == String(_pending_watch["id"]):
		var k := String(_pending_watch["kind"])
		_pending_watch = {}
		if k == "bars":
			_sit.call_deferred("bars")  # the watched Bars Duel's record is here: sit down to watch it (WP 18.2, seated WP 26.9)
		else:
			_sit.call_deferred(k)  # the watched game's record is here: sit down to watch it
	var m := Invites.match_dict(id)
	if m.is_empty() or String(m.get("room", "")) != qing:
		return
	for i in 2:
		if String(m["names"][i]) != "" and String(m["players"][i]) != "":
			book.names[String(m["players"][i])] = String(m["names"][i])
	book.changed.emit()


## Sits down at the table of the game an invite brought you here for (after the
## walk in through the door), or at once if you are already here.
func seat_for_invite() -> void:
	var kind := Invites.take_seat(qing)
	if kind == "" or seat == null:
		return
	var t0 := Time.get_ticks_msec()
	while is_inside_tree() and (DoorSequence.active_in(self) or (dive and dive.is_active()) or seat.phase == TableSeat.Phase.ENTERING or seat.phase == TableSeat.Phase.LEAVING):
		if Time.get_ticks_msec() - t0 > 8000:
			break
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if kind == "bars":  # WP 26.9: the Bars Duel is played seated at the card table (its overlay where there is none)
		if seat.is_inside():
			await _stand()
		_sit("bars")
		return
	if kind == "ssang":  # WP 23.4: Ssang for two over the game server, at its overlay
		open_ssang()
		return
	if (_pool_panel and _pool_panel.is_open()):
		_pool_panel.close_panel()
	if (_cards_panel and _cards_panel.is_open()):
		_cards_panel.close_panel()
	if seat.is_inside():
		var same := (kind == "pool" and pool_seat and pool_seat.is_active()) or (kind == "cards" and card_seat and card_seat.is_active())
		if same:
			_on_net_match("")
			if kind == "pool":
				pool_seat._pick_mode_keep()
				pool_seat._refresh_texts()
			else:
				card_seat._pick_mode()
				card_seat._show(true)
			return
		await _stand()
	_sit(kind)


# --- Ssang for two over the game server (WP 23.4) ------------------------------------

var ssang_panel: SsangNetPanel = null


## Opens your live Ssang match here (Invites); nothing when there is none.
func open_ssang() -> void:
	if ssang_panel != null and is_instance_valid(ssang_panel):
		return
	var m := Invites.ssang_match(qing)
	if m.is_empty():
		return
	ssang_panel = SsangNetPanel.new()
	add_child(ssang_panel)
	ssang_panel.closed.connect(func():
		ssang_panel = null
		_resume())
	player.process_mode = Node.PROCESS_MODE_DISABLED
	ssang_panel.bind(String(m["id"]))


## Tools (screenshot.gd): --ssang-net=play|wait|over. PREVIEW: you and her demo on one machine, nothing sent.
func preview_ssang() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ssang-net"):
			var phase := a.get_slice("=", 1) if a.contains("=") else "play"
			ssang_panel = SsangNetPanel.new()
			add_child(ssang_panel)
			player.process_mode = Node.PROCESS_MODE_DISABLED
			ssang_panel.bind_preview(phase)


# --- The Bars Duel across the table (WP 17.4) ----------------------------------------

var bars_table: BarsTable = null
var _card_spot_i := -1  ## the card table's spot (WP 26.9: Enter there sits you down for the Bars Duel)


## Opens the Bars Duel overlay: your live game here (or the one you watch), else your deck.
func open_bars() -> void:
	if bars_table != null and is_instance_valid(bars_table):
		return
	var m: Dictionary = Invites.table_match(qing, "bars", Session.wallet if Session.wallet != "" else Invites.me())
	if m.is_empty():
		m = Invites.watched_match(qing, "bars")
	bars_table = BarsTable.new()
	add_child(bars_table)
	bars_table.closed.connect(func():
		bars_table = null
		if not Invites.watched_match(qing, "bars").is_empty():
			Invites.unwatch()  # leaving a watched game: the server stops sending its moves
		_resume())
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var nm := String(Registry.get_territory(qing).get("name", "")) if Registry.has_territory(qing) else ""
	if m.is_empty():
		bars_table.show_deck(qing, nm)
	else:
		Invites.sat_down(String(m["id"]))
		bars_table.bind(String(m["id"]), qing, nm)


## Tools (screenshot.gd): --bars=deck|play|reveal|over|watch (watch: as a spectator, WP 18.2). PREVIEW: a match between the --session wallet (or the first known
## player) and the next known player, their real decks read at a real block, picks drawn by real later blocks; nothing is
## sent to a server. `deck` opens your deck (a real read).
func preview_bars() -> void:
	var phase := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bars="):
			phase = a.substr(7)
	if phase == "":
		return
	if phase == "deck":
		open_bars()
		return
	var players: Array = Players.all().map(func(p): return String(p["wallet"]))
	var a0 := Session.wallet if Session.wallet != "" else (String(players[0]) if not players.is_empty() else "")
	var b0 := ""
	for w in players:
		if String(w) != a0:
			b0 = String(w)
			break
	var head: int = await Chain.refresh_head()
	if a0 == "" or b0 == "" or head < 0:
		push_warning("--bars: no players or no head: —")
		return
	var block := head - 40
	var r: Dictionary = await BarsRead.decks_at([a0, b0], block)
	if not bool(r["ok"]):
		push_warning("--bars: %s" % r["error"])
		return
	var nm := NetMatch.new({"id": "b0preview", "game": "bars", "players": [a0, b0], "names": [Invites.name_of(a0), Invites.name_of(b0)],
		"stake": "", "room": qing, "door": "arcade", "created": 0, "log": []})
	nm.deal(await BlockClock.read(block))
	nm.give_decks(r["decks"][0], r["decks"][1])
	nm.m["seated"] = [true, true]
	var g: BarsMatch = nm.m["game"]
	var picks := 3 if phase in ["play", "reveal", "watch"] else 40
	var n := block
	var seq := 0
	while not g.over() and seq < picks:
		n += 2
		seq += 1
		var c := g.card_of(g.turn)
		var k := 0 if int(c["floors"][0]) >= int(c["floors"][1]) else 1
		nm.apply({"seq": seq, "by": g.turn, "op": "pick", "a": [k], "t": seq * 5000}, await BlockClock.read(n))
	bars_table = BarsTable.new()
	add_child(bars_table)
	bars_table.preview = nm
	bars_table.preview_me = -1 if phase == "watch" else (g.turn if phase != "over" else 0)  # watch: a spectator (WP 18.2)
	bars_table.freeze_reveal = phase == "reveal"
	bars_table.bind("b0preview", qing, String(territory.get("name", "")))
	if phase == "play" or phase == "watch":
		bars_table._shown_rounds = g.history.size()  # the next round, not the last one's reveal
		bars_table._reveal_until = 0
		bars_table.refresh()


# --- Who may sign -----------------------------------------------------------------

func _signer_blocker() -> String:
	var b := ChatController._identity_blocker()
	return b if b != "" else ChatController._signer_blocker()


## Table moves are room lines: the room's door applies too.
func _table_blocker() -> String:
	var b := _signer_blocker()
	if b != "":
		return b
	if chat_ctl.room == null or not chat_ctl.room.ok:
		return "Reading this room's door… (T opens the chat, where Join is if the room has a cover)"
	var rb: String = chat_ctl.room.chat_blocker()
	return rb


# --- Interaction ----------------------------------------------------------------

func _any_open() -> bool:
	return (chat_ctl and chat_ctl.is_open()) or (_pool_panel and _pool_panel.is_open()) or (_cards_panel and _cards_panel.is_open()) or (dive and dive.is_active()) or (seat and seat.is_active()) or DoorSequence.active_in(self)


## The spot Use acts on from `pos` (the nearest whose reach covers it), or -1. The HUD prompt, the
## floating cabinet title and Use all read this one choice, so a prompt you can see always works.
static func pick_spot(spots: Array, pos: Vector3) -> int:
	var best := -1
	var best_d := 1e9
	for i in spots.size():
		var s: Dictionary = spots[i]
		var d := Vector2(pos.x - s["at"].x, pos.z - s["at"].z).length()
		if d < float(s["r"]) and d < best_d:
			best = i
			best_d = d
	return best


## The cabinet whose floating title shows for spot `i` (null for a table or the bar).
func spot_cabinet(i: int) -> ArcadeCabinet:
	if i < 0 or i >= _spots.size():
		return null
	return _spots[i].get("cab", null)


func _process(delta: float) -> void:
	super._process(delta)
	_watch_tick()
	if not _walk_up.is_empty():
		_walk_up_step(delta)
		return
	if player == null or _any_open():
		return
	for c in cabinets:
		(c as ArcadeCabinet).set_awake(c.global_position.distance_to(player.global_position) < ArcadeCabinet.NEAR)
	if _near_exit:
		_near_spot = -1
		_show_cabinet_title(null)
		return
	var best := pick_spot(_spots, player.global_position)
	_near_spot = best
	_show_cabinet_title(spot_cabinet(best))
	PromptFade.set_text(prompt_label, ("%s  %s" % [ControlsHelp.key_of("interact"), String(_spots[best]["prompt"].call())]) if best >= 0 else "")


func _show_cabinet_title(near_cab: ArcadeCabinet) -> void:
	if near_cab == _near_cab:
		return
	if _near_cab:
		_near_cab.set_near(false)
	_near_cab = near_cab
	if _near_cab:
		_near_cab.set_near(true)


## Use on spot `i`: at once when you stand at it, else walk up to it first (cabinets).
func use_spot(i: int) -> void:
	if i < 0 or i >= _spots.size():
		return
	var s: Dictionary = _spots[i]
	var at: Vector3 = s["at"]
	var flat := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if not bool(s.get("walk", false)) or flat <= WALK_DONE_M:
		s["act"].call()
		return
	walk_up_to(at, s["act"])


const WALK_DONE_M := 0.3
const WALK_SPEED := 2.6
const WALK_MAX_S := 2.6


## Walks the player to `to` (any key but Esc keeps going; Esc stops), then calls `act`.
func walk_up_to(to: Vector3, act: Callable) -> void:
	prompt_label.text = ""
	_walk_up = {"to": to, "act": act, "t": 0.0}
	if player.has_method("auto_walk_to"):
		player.auto_walk_to(Vector3(to.x, player.global_position.y, to.z), WALK_SPEED)


func is_walking_up() -> bool:
	return not _walk_up.is_empty()


func _walk_up_step(delta: float) -> void:
	_walk_up["t"] = float(_walk_up["t"]) + delta
	var to: Vector3 = _walk_up["to"]
	var flat := Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length()
	if flat <= WALK_DONE_M or float(_walk_up["t"]) >= WALK_MAX_S:
		var act: Callable = _walk_up["act"]
		_end_walk_up()
		act.call()


func _end_walk_up() -> void:
	_walk_up = {}
	if player and player.has_method("auto_walk_stop"):
		player.auto_walk_stop()
		player.velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if seat and seat.is_active():
		if not seat.is_inside() or (_pool_panel and _pool_panel.is_open()) or (_cards_panel and _cards_panel.is_open()):
			return
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel"):
			_stand()
		elif bars_seat and bars_seat.is_active():  # WP 26.9: its keys are its own (the line key included)
			bars_seat.handle_input(event)
		elif event.is_action_pressed("table_lobby"):
			_open_panel(_pool_panel if pool_seat.is_active() else _cards_panel)
		elif (event.is_action_pressed("table_shoot") or event.is_action_pressed("table_hit")) and (watching_net("pool") or watching_net("cards")):
			var err := Invites.toggle_line(qing, "pool" if watching_net("pool") else "cards")
			if err != "":
				seat.show_toast(err)
		elif pool_seat and pool_seat.is_active():
			pool_seat.handle_input(event)
		elif card_seat and card_seat.is_active():
			card_seat.handle_input(event)
		return
	if dive and dive.is_active():
		if not dive.is_inside():
			return
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_on_escape()
		elif event.is_action_pressed("arcade_view"):
			get_viewport().set_input_as_handled()
			dive.toggle_view()
		elif event.is_action_pressed("arcade_start"):
			get_viewport().set_input_as_handled()
			_start_run()
		elif event.is_action_pressed("daily_practice") and _cab and _cab.is_today():
			get_viewport().set_input_as_handled()
			_start_daily(true)
		elif _cab and not _cab.box.is_empty() and not _running and dive.menu.visible and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
			get_viewport().set_input_as_handled()
			_pick_game(-1 if event.is_action_pressed("move_left") else 1)
		return
	if not _walk_up.is_empty():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_end_walk_up()
		return
	if _any_open():
		return
	if event.is_action_pressed("arcade_start") and _near_spot >= 0 and _near_spot == _card_spot_i and bars_seat and not panel_open():
		get_viewport().set_input_as_handled()  # WP 26.9: the Bars Duel at the card table (Use is Twenty-One's)
		prompt_label.text = ""
		_sit("bars")
		return
	if event.is_action_pressed("interact") and _near_spot >= 0 and not _near_exit and not panel_open():
		get_viewport().set_input_as_handled()
		prompt_label.text = ""
		use_spot(_near_spot)
		return
	super._unhandled_input(event)


func _open_panel(p: TablePanel) -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	p.open()


func _on_panel_closed() -> void:
	if seat and seat.is_active():
		# Back to the seat: the aim wants the mouse captured, the card plates want it visible.
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if pool_seat.is_active() else Input.MOUSE_MODE_VISIBLE)
		return
	_resume()


func _resume() -> void:
	player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)




# --- Sitting at a table (first person) ------------------------------------------------
# Walking up to the pool or card table and using it sits you down (TableSeat): pool from behind
# the cue ball (PoolSeat), Twenty-One on your stool (CardSeat). Every live move is still a room line
# through TableBook; the full list (challenge, accept, concede, pay) opens over the seat.

func _pool_prompt() -> String:
	return _table_words("pool", "sit at the pool table: eight-ball in first person · shots are this room's lines")


# --- Spectators and the next line (NetWatch, WP 15.5) ---------------------------------------------------------------

const TABLES_POLL_S := 12.0  ## the live tables here, asked again this often (one small message)
const WATCH_WAIT_S := 4.0    ## a watch the server doesn't answer in this long sits you down anyway (practice)
var _tables_at := -1000.0
var _pending_watch := {}     ## {kind, id, until}: sit down once the watched game's record arrives


## The table's prompt: a live game over the game server that you don't play can be watched.
func _table_words(kind: String, idle: String) -> String:
	var row := _watchable(kind)
	if row.is_empty():
		return idle + open_hint(kind)
	return NetWatch.watch_words(row, [Invites.name_of(row["players"][0]), Invites.name_of(row["players"][1])])


## WP 27.3: " · Ann waits for a partner: /wait pool" (or that you wait) at a table with no live game; "" otherwise.
func open_hint(kind: String) -> String:
	var rows: Array = Invites.open_at(qing, kind)
	if rows.is_empty():
		return ""
	var word: String = {"pool": "pool", "cards": "cards", "bars": "bars", "ssang": "ssang"}.get(kind, kind)
	if String(rows[0]["w"]) == Invites.me():
		return "  ·  you wait for a partner here (/wait stop)"
	return "  ·  %s waits for a partner: /wait %s" % [Invites.name_of(String(rows[0]["w"])), word]


func _watchable(kind: String) -> Dictionary:
	if not Invites.table_match(qing, kind, Invites.me()).is_empty():
		return {}  # your own game comes first
	return Invites.watch_row(qing, kind)


## The card table's prompt: someone's Twenty-One to watch first, else someone's Bars Duel (WP 18.2), else sit down.
func _card_table_words() -> String:
	var bars := "  ·  %s  Bars Duel (your bars are your deck)" % ControlsHelp.key_of("arcade_start") if bars_seat else ""
	if not Invites.table_match(qing, "bars", Session.wallet if Session.wallet != "" else Invites.me()).is_empty():
		return "%s  your Bars Duel here: sit down at the card table" % ControlsHelp.key_of("interact")
	if _watchable("cards").is_empty():
		var row := _watchable("bars")
		if not row.is_empty():
			return NetWatch.watch_words(row, [Invites.name_of(row["players"][0]), Invites.name_of(row["players"][1])])
	return _table_words("cards", "sit at the card table: Twenty-One, first person · cards dealt by the chain") + bars


func _card_table_act() -> void:
	if bars_seat and not Invites.table_match(qing, "bars", Session.wallet if Session.wallet != "" else Invites.me()).is_empty():
		_sit("bars")  # WP 26.9: your Bars Duel here comes first, seated
		return
	if _watchable("cards").is_empty():
		var row := _watchable("bars")
		if not row.is_empty():
			watch_bars(row)
			return
	_table_act("cards")


## Watch a Bars Duel here over the game server: its record arrives, then its table opens on it (BarsTable, watching:
## both cards as each block draws them, and the line for the table). Nothing is sent but the request to watch.
func watch_bars(row: Dictionary) -> void:
	if String(Invites.watched_match(qing, "bars").get("id", "")) == String(row["id"]):
		_sit("bars")
		return
	var why := Invites.watch(String(row["id"]))
	if why != "":
		PromptFade.set_text(prompt_label, why)
		return
	_pending_watch = {"kind": "bars", "id": String(row["id"]), "until": Time.get_ticks_msec() / 1000.0 + WATCH_WAIT_S}
	PromptFade.set_text(prompt_label, "pulling up a chair to watch #%s…" % row["id"])


## Use at a table: watch its live game (the server sends the record, then you sit down) or sit as before.
func _table_act(kind: String) -> void:
	var row := _watchable(kind)
	if row.is_empty() or String(Invites.watched_match(qing, kind).get("id", "")) == String(row["id"]) or Invites.watch(String(row["id"])) != "":
		_sit(kind)
		return
	_pending_watch = {"kind": kind, "id": String(row["id"]), "until": Time.get_ticks_msec() / 1000.0 + WATCH_WAIT_S}
	PromptFade.set_text(prompt_label, "taking a seat to watch #%s…" % row["id"])


func _watch_tick() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _tables_at >= TABLES_POLL_S:
		_tables_at = now
		Invites.ask_tables(qing)
	if not _pending_watch.is_empty() and now >= float(_pending_watch["until"]):
		var k := String(_pending_watch["kind"])
		_pending_watch = {}
		if k == "bars":
			Invites.unwatch()
			PromptFade.set_text(prompt_label, "the game server sent no record of that Bars Duel: —")
		else:
			_sit(k)


func _on_tables(room: String) -> void:
	if room != "" and room != qing:
		return
	if seat and seat.is_inside():
		if Invites.watch_error != "" and room == "":
			seat.show_toast(Invites.watch_error)
		if pool_seat and pool_seat.is_active():
			pool_seat._refresh_texts()
		elif card_seat and card_seat.is_active():
			card_seat._refresh_texts()


## A seat watching a game over the game server (its controls and badge add the line).
func watching_net(kind: String) -> bool:
	var s = pool_seat if kind == "pool" else card_seat
	return s != null and s.is_active() and s.mode == "watch" and s._match().get("net", false)


## [[key, words]]: the watcher's line key (the shot / hit key, which a watcher has no use for).
func line_control(kind: String) -> Array:
	var key := ControlsHelp.key_of("table_shoot" if kind == "pool" else "table_hit")
	var pos := Invites.line_place(qing, kind)
	if pos > 0:
		return [key, "leave the line (you are %s)" % NetWatch.place_text(pos)]
	return [key, "wait for the table: play next"]


## " · 3 watching · you are 2nd in line" for a watched game's badge.
func line_text(kind: String, match_id: String) -> String:
	var out := ""
	for r in Invites.tables.get(qing, []):
		if String(r["id"]) == match_id and int(r["watchers"]) > 0:
			out += " · %d watching" % int(r["watchers"])
	var pos := Invites.line_place(qing, kind)
	if pos > 0:
		out += " · you are %s in line for the table" % NetWatch.place_text(pos)
	return out


func _build_seats() -> void:
	if pool_table == null and card_table == null:
		return
	seat = TableSeat.new()
	seat.name = "TableSeat"
	add_child(seat)
	if pool_table:
		pool_seat = PoolSeat.new()
		pool_seat.name = "PoolSeat"
		add_child(pool_seat)
		pool_seat.setup(self, pool_table, seat, book)
	if card_table:
		card_seat = CardSeat.new()
		card_seat.name = "CardSeat"
		add_child(card_seat)
		card_seat.setup(self, card_table, seat, book)
		bars_seat = BarsSeat.new()
		bars_seat.name = "BarsSeat"
		add_child(bars_seat)
		bars_seat.setup(self, card_table, seat)


func _hide_cabinet_titles() -> void:
	if _near_cab:
		_near_cab.set_near(false)
	_near_cab = null


func _sit(kind: String) -> void:
	if kind == "bars":
		if bars_seat and card_table and seat != null and not seat.is_active() and not (dive and dive.is_active()):
			player.process_mode = Node.PROCESS_MODE_DISABLED  # WP 26.9: seated at the card table, as Twenty-One is
			prompt_label.text = ""
			_hide_cabinet_titles()
			bars_seat.sit()
		else:
			open_bars()
		return
	if seat == null or seat.is_active() or (dive and dive.is_active()):
		return
	player.process_mode = Node.PROCESS_MODE_DISABLED
	prompt_label.text = ""
	_hide_cabinet_titles()
	if kind == "pool" and pool_seat:
		pool_seat.sit()
	elif kind == "cards" and card_seat:
		card_seat.sit()


func _stand() -> void:
	if seat == null or not seat.is_inside():
		return
	if pool_seat and pool_seat.is_active():
		await pool_seat.stand()
	elif card_seat and card_seat.is_active():
		await card_seat.stand()
	elif bars_seat and bars_seat.is_active():
		await bars_seat.stand()
	Invites.unwatch()  # standing up from a watched game: the server stops sending its moves
	_on_book()
	_resume()


## Tools and previews: stand the player `back` metres in front of the cabinet running `id`, facing it.
func preview_near(id: String, back: float = 2.2) -> void:
	for c in cabinets:
		if not _holds(c, id):
			continue
		player.global_position = c.to_global(Vector3(0, 0.1, back))
		player.rotation.y = c.global_rotation.y
		var rig := player.get_node_or_null("CameraRig")
		if rig and "_yaw" in rig:
			rig.set("_yaw", c.global_rotation.y)
		return
	push_warning("preview_near: no cabinet runs %s" % id)


## Tools and previews: sit at a table. kind "pool": phase aim | roll | overhead | enter;
## kind "cards": seated | enter. Practice mode (nothing is posted, nothing is signed).
func preview_seat(kind: String, phase: String) -> void:
	var t: Node3D = pool_table if kind == "pool" else card_table  # cards and bars: the card table
	if t == null:
		push_warning("preview_seat: no %s table here" % kind)
		return
	player.global_position = t.global_transform * Vector3(0, 0.1, 2.0 if kind == "pool" else 2.4)
	await get_tree().process_frame
	if phase == "enter":
		seat.freeze_at = 0.5
	_sit(kind)
	if phase == "enter":
		return
	await seat.entered
	if kind == "pool":
		pool_seat.preview(phase)
	elif kind == "bars":
		bars_seat.preview(phase)
	else:
		card_seat.preview(phase)


## Tools (WP 15.5): wait (≤ 20 s) for a live game over the game server at the `kind` table, stand at the table
## ("prompt": the watch prompt shows), or Use it ("seated": you sit down to watch). False when none came.
func preview_watch(kind: String, phase: String) -> bool:
	var t: Node3D = pool_table if kind == "pool" else card_table  # cards and bars: the card table
	if t == null:
		return false
	var t0 := Time.get_ticks_msec()
	while _watchable(kind).is_empty() and Time.get_ticks_msec() - t0 < 20000:
		if Time.get_ticks_msec() - t0 > 3000 and Time.get_ticks_msec() / 1000.0 - _tables_at > 3.0:
			_tables_at = -1000.0  # ask again sooner than the poll: the server answers in a moment
		await get_tree().process_frame
	if _watchable(kind).is_empty():
		return false
	player.global_position = t.global_transform * (Vector3(1.9, 0.1, 0) if kind == "pool" else Vector3(0, 0.1, 1.2))
	await get_tree().process_frame
	if phase == "seated" and kind == "bars":  # WP 18.2: Use at the card table watches the Bars Duel (seated, WP 26.9)
		_card_table_act()
		var t1 := Time.get_ticks_msec()
		while not ((bars_seat and bars_seat.is_active()) or bars_table != null) and Time.get_ticks_msec() - t1 < 8000:
			await get_tree().process_frame
		return (bars_seat and bars_seat.is_active()) or bars_table != null
	if phase == "seated":
		_table_act(kind)
		await seat.entered
	return true


# --- The arcade -------------------------------------------------------------------
# Using a cabinet dives into it (ArcadeDive). Inside, the game's attract demo plays behind a menu:
# pay (ArcadePay: simulate, sign, verify the receipt, re-read the QING), play a credit, the
# cabinet's high-score board (this computer only), leave. A run hides the menu; game over brings it
# back with the score. Esc ends a run (the score counts), then leaves.

## Does cabinet c run (or hold, for a box: then it is picked) the game `id`? The box's own id counts too.
func _holds(c: ArcadeCabinet, id: String) -> bool:
	if String(c.box.get("id", "")) == id:
		return true
	var gs := c.games()
	for i in gs.size():
		if String(gs[i].get("id", "")) == id:
			c.select(i)
			return true
	return false


func _cabinet_prompt(c: ArcadeCabinet, title: String) -> String:
	if not c.box.is_empty():
		var n := c.games().size()
		if c.entry.get("kind", "") == "site":
			return "dive into %s · %d on enterdysnomia.com, pick one (free)" % [title, n]
		var credits := ArcadePay.credits(Session.wallet, qing)
		return "dive into %s · %d games, pick one inside · %s%s" % [title, n, Prices.menu_line(),
			(" · %d play%s left" % [credits, "" if credits == 1 else "s"]) if credits > 0 else ""]
	if c.entry.get("kind", "") == "site":
		return "play %s on enterdysnomia.com (opens your browser, free)" % title
	if not c.playable():
		return "dive into %s (Maria's cartridge, full-screen CRT, free)" % title
	var n := ArcadePay.credits(Session.wallet, qing)
	return "dive into %s · %s%s" % [title, Prices.menu_line(), (" · %d play%s left" % [n, "" if n == 1 else "s"]) if n > 0 else ""]


func _build_dive() -> void:
	dive = ArcadeDive.new()
	dive.name = "ArcadeDive"
	add_child(dive)
	dive.pay_pressed.connect(_pay_credit)
	dive.strip_pressed.connect(_pay_credit.bind(Prices.STRIP_PLAYS))
	dive.start_pressed.connect(_start_run)
	dive.leave_pressed.connect(_on_escape)
	dive.view_pressed.connect(func(): dive.toggle_view())
	dive.daily_pressed.connect(_start_daily.bind(false))
	dive.daily_practice_pressed.connect(_start_daily.bind(true))
	dive.pick_pressed.connect(_pick_game)
	dive.site_pressed.connect(_open_site_page)
	dive.entered.connect(func():
		if not _running:
			dive.show_menu())
	# Session's reads (your bars) can land while the menu is open: Bars Duel's Play waits on them.
	Session.changed.connect(func():
		if dive != null and dive.is_active() and not _running and not _busy:
			_refresh_play())


func _open_cabinet(c: ArcadeCabinet) -> void:
	if dive.is_active():
		return
	if c.entry.get("kind", "") == "site" and c.box.is_empty():
		_open_site_page(c)
		return
	if not c.box.is_empty() and c.today_index() >= 0:
		c.select(c.today_index())  # a box holding today's challenge opens on it
	_cab = c
	_running = false
	_last_score = -1
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_hide_cabinet_titles()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	prompt_label.text = ""
	if c.game and not c.game.game_over.is_connected(_on_game_over):
		c.game.game_over.connect(_on_game_over)
	_dive_ctx = {"qing": qing, "territory": territory, "accent": accent, "model": player.get_node_or_null("PlayerModel")}
	dive.enter(c, _dive_ctx)
	_refresh_play()
	_read_balance()


## A site page in the player's browser (a constant URL: ArcadeCatalog.SITE_BASE + its path, never a server's link).
func _open_site_page(c: ArcadeCabinet = null) -> void:
	var cab := c if c != null else _cab
	if cab == null or cab.entry.get("kind", "") != "site":
		return
	var url := String(cab.entry.get("url", ""))
	if url.begins_with(ArcadeCatalog.SITE_BASE + "/"):
		OS.shell_open(url)


## A box: the previous (-1) or next (+1) game, while the menu is up (never during a run or a payment).
func _pick_game(delta: int) -> void:
	if _cab == null or _cab.box.is_empty() or _running or _busy or not dive.is_inside():
		return
	if _cab.game and _cab.game.game_over.is_connected(_on_game_over):
		_cab.game.game_over.disconnect(_on_game_over)
	_cab.select(_cab.pick + delta)
	if _cab.game and not _cab.game.game_over.is_connected(_on_game_over):
		_cab.game.game_over.connect(_on_game_over)
	_last_score = -1
	dive.rebind(_cab, _dive_ctx)
	_refresh_play()


func _refresh_play(note: String = "") -> void:
	if _cab == null or dive == null:
		return
	var n := ArcadePay.credits(Session.wallet, qing)
	var blocker := ChatController._signer_blocker()  # paying needs a wallet on PulseChain, not a LAU
	var title := String(_cab.entry.get("title", ""))
	var boxed := not _cab.box.is_empty()
	dive.menu_title.text = ((_cab.marquee_title().to_upper() + " · ") if boxed else "") + title.to_upper() + " · " + String(territory.get("name", ""))
	dive.menu_blurb.text = String(_cab.entry.get("blurb", ""))
	dive.pick_row.visible = boxed and not _running
	if boxed:
		dive.pick_label.text = "%d / %d · %s%s" % [_cab.pick + 1, _cab.games().size(), title.to_upper(), "  ★ TODAY" if _cab.is_today() else ""]
	var site: bool = _cab.entry.get("kind", "") == "site"
	dive.site_button.visible = site
	dive.site_button.text = "Open %s on the site →" % title
	dive.pay_button.text = Prices.play_button()
	dive.pay_button.visible = _cab.playable() and not _running
	dive.strip_button.text = Prices.strip_button()
	dive.strip_button.visible = dive.pay_button.visible and blocker == ""
	dive.strip_button.disabled = _busy
	# A credit is a mint call from the wallet (MintTicket): no LAU involved and no Ⓐ spent, so only
	# the wallet/chain checks apply (table moves, which are room lines, still need a LAU).
	# Blocked: the button stays live and shows the steps to pay (AccessSteps) instead of a dead end.
	dive.pay_button.disabled = _busy
	if blocker != "":
		dive.pay_button.text = "How to mint a play →"
	dive.start_button.text = ("Play · %d left · %s" % [n, ControlsHelp.key_of("arcade_start")]) if n > 0 else "Play (mint a play first) · %s" % ControlsHelp.key_of("arcade_start")
	dive.start_button.visible = _cab.playable() and not _running
	var cant := _cab.start_blocker() if _cab.playable() else ""
	dive.start_button.disabled = _busy or n <= 0 or cant != ""
	var info := "%s: your own AFFECTION.Upsilon call, coded for %s, %s; you keep your Ⓐ. Checked in the receipt on chain before the game starts. A strip is one call, gas once; each run is seeded by its play (SHA-256 of the strip's tx and the play number). Plays left here: %d." % [
		Prices.menu_line(), String(territory.get("name", "")), Prices.mint_note(), n]
	if site:
		info = "On enterdysnomia.com: it opens in your browser. Free; nothing on chain."
	elif not _cab.playable():
		info = "This cartridge runs by itself on the Folklore CPU: it shows here for free and takes no credits."
	if _last_score >= 0:
		info = "GAME OVER · score %s%s\n%s" % [ArcadeScores.grouped(_last_score), (" · #%d on this cabinet's board" % _last_rank) if _last_rank > 0 else "", info]
	if blocker != "" and not _running and _cab.playable():
		info += "\n" + blocker
	if cant != "" and not _running:
		info += "\n" + cant
	if note != "":
		info += "\n" + note
	dive.menu_info.text = info
	_refresh_daily()
	var playable := _cab.playable()
	dive.scores_title.visible = playable
	dive.scores_label.visible = playable
	if playable:
		var board := ArcadeScores.board(qing, String(_cab.entry.get("id", "")))
		dive.scores_title.text = "%s: the credit's block shows it was minted." % ArcadeScores.LABEL
		dive.scores_label.text = "\n".join(ArcadeScores.lines(board)) if not board.is_empty() else "No paid runs on this cabinet yet (on this computer)."


func _read_balance() -> void:
	if Session.wallet == "":
		return
	var r := await ArcadePay.read_balance(Session.wallet)
	if dive.is_active() and not _running:
		_refresh_play(("Your Ⓐ: %s (AFFECTION.balanceOf, latest block)." % ArcadePay.fmt(r["balance"])) if r["ok"] else "Your Ⓐ balance could not be read: —")


## Buys one play (a plain credit) or a strip of `plays` (TicketCode.ARCADE) through ArcadePay.buy.
func _pay_credit(plays: int = 1) -> void:
	if _busy:
		return
	if ChatController._signer_blocker() != "":
		_show_access("arcade")
		return
	_busy = true
	var item := TicketCode.GENERAL if plays <= 1 else TicketCode.ARCADE
	_pay_label = "Arcade %s at %s (%s)" % ["play" if plays <= 1 else "strip of %d" % plays, String(territory.get("name", "")),
		Prices.play_text()]
	_refresh_play("Minting… confirm the call in your wallet (gas only).")
	var r := await ArcadePay.buy(qing, _pay_label, item, plays)
	_busy = false
	if r["ok"]:
		var res_v: Variant = r.get("reserve", null)
		_refresh_play("Minted in block %d: %s%s. %s added." % [r["block"], MintTicket.minted_text(r.get("minted", null)),
			(" · AFFECTION's reserve now holds %s" % ArcadePay.fmt(res_v)) if res_v != null else "", "One play" if plays <= 1 else "%d plays" % plays])
	else:
		_refresh_play("Not minted (%s): %s" % [r.get("stage", "?"), r.get("message", "")])
		var g := AccessSteps.goal_for_failure(r, "arcade")
		if g != "":
			_show_access(g)


## The steps to pay or to post here, over the place (AccessSteps).
func _show_access(goal: String) -> void:
	var handlers := {}
	if chat_ctl != null:
		handlers["join"] = chat_ctl._join
	AccessSteps.popup(self, goal, {"qing": qing, "room_name": String(territory.get("name", ""))}, handlers)


func _start_run() -> void:
	if _cab == null or _running or _busy or not dive.is_inside() or not _cab.playable():
		return
	var cant := _cab.start_blocker()
	if cant != "":
		_refresh_play(cant)
		return
	var credit := ArcadePay.use_credit(Session.wallet, qing)
	if credit.is_empty():
		_refresh_play("No credit left: pay for a play first.")
		return
	_running = true
	_busy = true
	_run_credit = credit
	_last_score = -1
	var cab := _cab
	var seed := ArcadeWorld.seed_from_tx(ArcadePay.seed_tx(credit))
	if dive.world:
		seed = await dive.world.prepare_run(credit)
	_busy = false
	if _cab != cab:
		return
	_cab.start_run(seed)
	var play := (" · strip play %d of %d · %d left" % [int(credit["index"]) + 1, int(credit["plays"]), int(credit.get("left", 0))]) if int(credit.get("index", -1)) >= 0 else ""
	dive.set_running(true, "PAID RUN · ticket tx %s%s · block %s · a mint call, verified in the receipt" % [ArcadeScores.short(String(credit["tx"])), play, ArcadeScores.grouped(int(credit.get("block", 0)))])
	_refresh_play()


## Today's challenge in its cabinet: free, the day's seed from the chain (DailyRun). The buttons show
## only in the cabinet running today's game; scored tries go to the game server's board when signed in.
func _refresh_daily() -> void:
	var on := _cab != null and _cab.is_today() and not _running
	dive.daily_row.visible = on
	if not on:
		return
	var st := DailyRun.status()
	var seed: Dictionary = st["seed"]
	var seed_ok: bool = seed["state"] == "ok"
	dive.daily_button.disabled = _busy or not seed_ok or int(st["left"]) <= 0
	dive.daily_button.text = ("★ Today's challenge · free · %d/%d tries" % [int(st["left"]), DailyChallenge.ATTEMPTS]) if seed_ok \
		else ("★ Today's challenge · seed %s" % ("checking…" if seed["state"] == "checking" else "— (practice only)"))
	dive.daily_practice_button.text = "Practice · %s" % ControlsHelp.key_of("daily_practice")
	dive.daily_practice_button.disabled = _busy
	if _daily_note != "":
		dive.menu_info.text += "\n" + _daily_note
	if seed["state"] == "checking" and not _daily_seed_wait:
		_await_daily_seed(st["day"])


func _await_daily_seed(day: String) -> void:
	_daily_seed_wait = true
	await DailySeed.find(day)
	_daily_seed_wait = false
	if dive and dive.is_active() and not _running:
		_refresh_play()


func _start_daily(practice: bool) -> void:
	if _cab == null or _running or _busy or not dive.is_inside() or not _cab.is_today():
		return
	_busy = true
	_daily_note = ""
	_refresh_play("Starting today's challenge…")
	var cab := _cab
	var r: Dictionary = await DailyRun.begin(practice)
	_busy = false
	if _cab != cab:
		return
	if not r.get("ok", false):
		_daily_note = String(r.get("error", "—"))
		_refresh_play()
		return
	_running = true
	_daily_run = r
	_last_score = -1
	_cab.game.recording = not practice
	_cab.start_run(int(r["seed"]))
	dive.set_running(true, "TODAY'S CHALLENGE · " + String(r["label"]))
	_refresh_play()


func _finish_daily(score: int) -> void:
	_running = false
	_last_score = score
	_last_rank = 0
	var run := _daily_run
	_daily_run = {}
	dive.set_running(false)
	_daily_note = "Sending your run to the game server to replay…" if run.get("board", false) else ""
	_refresh_play()
	var res: Dictionary = await DailyRun.finish(run, _cab.game)
	if _cab:
		_cab.game.recording = false
	_daily_note = String(res.get("text", ""))
	if dive.is_active() and not _running:
		_refresh_play()


func _on_game_over(score: int) -> void:
	if not _running:
		return
	if not _daily_run.is_empty():
		_finish_daily(score)
		return
	_running = false
	_last_score = score
	_last_rank = 0
	if not _run_credit.is_empty() and _cab:
		_last_rank = ArcadeScores.record(qing, String(_cab.entry.get("id", "")), {
			"score": score, "wallet": Session.wallet.to_lower(), "tx": String(_run_credit["tx"]),
			"block": int(_run_credit.get("block", 0)), "at": int(Time.get_unix_time_from_system()),
		})
	var note := ""
	# Her basins: a paid run that clears the mark keeps her item #225 + basin (BasinRecord).
	if not _run_credit.is_empty() and _cab and String(_cab.entry.get("kind", "")) == "basin" and _cab.game.has_method("mark"):
		var b: int = int(_cab.entry.get("basin", 0))
		if BasinRecord.keep(Session.wallet, b, score, int(_cab.game.mark()), String(_run_credit["tx"]), int(_run_credit.get("block", 0))):
			note = "Basin %d cleared: the item #%d kept (on this machine, with this run's ticket)." % [b, 225 + b]
		elif score < int(_cab.game.mark()):
			note = "Basin %d's mark is %d: %d to go." % [b, int(_cab.game.mark()), int(_cab.game.mark()) - score]
	_run_credit = {}
	dive.set_running(false)
	_refresh_play(note)


## Esc inside a cabinet: ends a live run (its score counts), otherwise leaves.
func _on_escape() -> void:
	if _busy and _running:
		return
	if _running and _cab and _cab.game and _cab.game.playing:
		_cab.game.end_game()
		return
	_close_play()


func _close_play() -> void:
	if not dive.is_active():
		return
	var cab := _cab
	var toast := ""
	if cab and _last_score >= 0:
		toast = "%s · SCORE %s%s" % [String(cab.entry.get("title", "")).to_upper(), ArcadeScores.grouped(_last_score),
			(" · #%d on this cabinet's board (this computer)" % _last_rank) if _last_rank > 0 else ""]
	_running = false
	_last_score = -1
	dive.leave()
	await dive.exited
	if cab:
		cab.back_to_attract()
	_cab = null
	_resume()
	if toast != "":
		dive.show_toast(toast)


func _on_stage(label: String, stage: String, info: Dictionary) -> void:
	if not (dive and dive.is_active()) or label != _pay_label:
		return
	match stage:
		"simulate": _refresh_play("Simulating the transfer from your wallet…")
		"sign": _refresh_play("Waiting for your signature in the browser wallet…")
		"pending": _refresh_play("Sent %s · waiting for the receipt…" % String(info.get("hash", "")))
		"confirmed": _refresh_play("Mined in block %d. Checking the Transfer log…" % int(info.get("block", -1)))


## Tools and previews: dive into the cabinet running catalog entry `id`. phase: "push" or "warp"
## hold the transition there; "inside" lands and hides the menu (the demo plays full-screen);
## "menu" lands with the menu up. classic: the cabinet's own screen instead of the 3D world.
func preview_dive(id: String, phase: String = "inside", classic: bool = false) -> void:
	for c in cabinets:
		if not _holds(c, id):
			continue
		player.global_position = c.play_spot()
		player.rotation.y = c.global_rotation.y
		var rig := player.get_node_or_null("CameraRig")
		if rig and "_yaw" in rig:
			rig.set("_yaw", c.global_rotation.y)
		await get_tree().process_frame
		match phase:
			"push":
				dive.freeze_at = 0.3
			"warp":
				dive.freeze_at = 0.62
		_open_cabinet(c)
		if phase in ["push", "warp"]:
			return
		await dive.entered
		if classic:
			dive.toggle_view()
		if phase == "inside":
			dive.menu.visible = false
		return
	push_warning("preview_dive: no cabinet runs %s" % id)
