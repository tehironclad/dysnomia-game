extends SceneTree
## Renders a scene and saves the viewport to PNG (needs a real renderer:
## run under xvfb-run with Vulkan, e.g. lavapipe; see CLAUDE.md).
##   godot --path . -s res://tools/screenshot.gd -- --out=/abs/shot.png
##       [--scene=<the main scene: the front door>] [--qing=0x…] [--frames=90] [--quality=0..3]
##       [--session=0x…] [--open=su|beat|world|steward|fuel|venue|holdings|mints|journal] (with --view=hud: a move's panel, previewed only)
##       [--photo] (a territory, no --view: photo mode, its frame and controls strip)
##       [--controls] (a territory: Settings with the Controls… key remapper open)
##       [--compact] (the compact HUD) · [--card-plate] (the card with her plate's forms open, WP 21.8) · [--weather-board] (the front door: read this window's weather across the QINGs)
##       [--toggle=guide|money|help|pause] (with --view=hud: show that panel; money = the Guide's Money page; pause = the Esc menu)
##       (the front door: --open=void|identity|guide|money|opps shows that panel on the right); --scroll=<px> scrolls its column
##       [--update=x.y.z] (the front door: the "new version" notice as if the site named x.y.z, labelled PREVIEW)
##       [--daily=card|board|play] (today's challenge: the front door's card, its board panel, or the
##       DailyPlay screen with a practice run held mid-play; the seed block and the board are read live)
##       [--dive=<arcade catalog id> --dive-phase=push|warp|inside|menu --classic] (an arcade place:
##       dive into that cabinet; the attract demo plays, nothing is paid)
##       [--watch-table=pool|cards[:seated]] (an arcade place + --net-url= with a live game at that table: the watch
##                     prompt, or seated watching it; WP 15.5)
##       [--seat=pool|cards|bars --seat-phase=aim|roll|overhead|seated|reveal|enter] (an arcade place or the pub:
##       sit at that table in first person, practice mode; nothing is posted or signed)
##       [--near=<arcade catalog id> --near-back=<m>] (stand in front of that cabinet: its floating title shows)
##       [--golf=aim|swing|fly|green|hole|result|howto|wide [--golf-at=arcade|tower]] (Galactic Golf: the tower's sky deck where one stands,
##       else the arcade's roof; a practice round held there; --golf-lane=2: the roof's second lane, THE DARK SIDE)
##       [--view=roof|roof_top] (the arcade's roof lift and lanes from outside; from above) [--roof-crowd=N] (PREVIEW onlookers)
##       [--fair=<midway game id>|rocket --fair-phase=aim|play|result|board|buy|strip] (a territory: play that fair game
##       in first person, a scripted practice round held mid-play or on its result screen; rocket: the
##       rocket's 7-light board, with --fair-codes=1,2,3 lit as a preview; buy: the stall's ticket choice;
##       strip: its price plaque and prompt with a strip's plays left, labelled PREVIEW. Nothing is paid or posted)
##       [--field-search=<text> --field-filter=mine,joined,fair,yue,near,tier:N] (the Field: the finder
##       with that search and those filters, the top result selected and hovered)
##       [--access=<AccessGates goal> --access-fee=<wei>] (any scene: the AccessSteps overlay for that
##       goal, read live: e.g. fair_ticket, room_post; with --qing the room/fair is that QING's)
##       [--invite=panel|seated|play|result] (game invites over a game server: with --net-url, --net-key=<test key>
##       and --session=<its wallet>; a net_bot invites this wallet. panel: the notification panel with the
##       invite; seated: accept → the walk to the table → seated, the bot's first move replayed; play: then this
##       side's shot from the seat, through the server, rolling; result: accept,
##       confirm the stake, play to the end (this side stands), the panel over the table with the wager's
##       chain check. [--growl[=<lesson>[:match]]] (her Growl Teacher, PREVIEW; WP 25.1). [--breed[=start|battle|over|life][:A|B]] (her DNA breeder over the place's room lines, waits ≤ 150 s for two, else labelled PREVIEW texts; nothing kept; WP 25.2). [--watch-ssang] (with --net-url: watch the first live Ssang match here; WP 23.6). [--ssang-ladder] (with --net-url: the Ssang ladder panel, read live; WP 23.5). ssang: accept the bot's Ssang for two (WP 23.4), walk in, play ~10 s of the match in
##       its overlay (this side's key = her demo's) against the bot's machine. Nothing is signed on chain or paid)
##       [--tg=dock|history|bar|tv --tg-text=…] (the Telegram bridge, with --net-url of a server pointed at
##       tools/tg_mock.gd: wait for its Telegram lines, then the chat dock's Telegram tab, its history, the bar in
##       Telegram mode (needs --net-key) or the pub's TV (with --view=tv). Nothing is sent)
##       [--activity=N] (online play, with --net-url: wait for N activity feed lines (bots make them) and the remote
##       players' name tags to be read from the chain; prints them. Debug builds: --net-lau-of=<test wallet>=<real wallet>
##       shows a test bot with a real wallet's LAU name, marked "(test)")
##       [--move=dolly|orbit|crane|pan --move-amt=<m or deg> --move-pivot=<m>] (the last --frames frames: move
##       the active 3D camera from where the view put it: dolly = forward by amt m, orbit = amt degrees around
##       the point --move-pivot m ahead, crane = up by amt m still facing that point, pan = turn amt degrees.
##       Linear. For trailers: run with --write-movie <abs dir>/f.png --fixed-fps 30 and keep the last --frames)
##       [--radial[=<slot>]] (WP 15.10: the one-handed ring open over the scene, a slot pointed at; nothing is done)
##       [--search=<object>[:<typed line>]] (WP 17.2: stand facing a town object: its mote, the prompt; "monolith:> read the monolith" runs her verb, the bear says it; in a place (WP 18.4) its things: "tally:> read the tally")
##       [--hide-ui] (hide every 2D layer while the frames run: a clean picture for a trailer)
##       [--away-since=<block>] (with --session: the "while you were away" card, the baseline read from the chain
##       at that block, labelled PREVIEW; front door: the right column; a territory: the arrival card. Nothing stored)
##       [--alert-replay=N] (a territory with --session: the room's real lines (N, read further back if needed) pass
##       through the mention alert again; a line naming the session's LAU makes the real toast, marked "replayed")
##       [--alert-panel] (the notification panel open: the away card at its top) · [--levels] (the beginning levels panel) · [--book[=organisms|forms|srungma|meteorites]] (her Specimen Book open; --book-write records the arrival)
## With --qing, the territory is loaded from the chain first (read-only).

var _out := ""
var _scene := String(ProjectSettings.get_setting("application/run/main_scene", "res://scenes/ui/front_door.tscn"))
var _qing := ""
var _cross := ""  ## --cross-from=n|e|s|w: arrive as if across that border of the neighbour (lands at the Core's ring road; no --view)
var _frames := 90
var _orders := ""  ## --orders=preview|panel: PREVIEW war orders (WP 38): a call and a bounty here, on the lattice or in the panel
var _sides := false  # --sides: wait for the holders' sides (WP 32.1) to be read and drawn on the lattice before the shot
var _quality := -1
var _warp := ""
var _session := ""
var _open := ""
var _lau_qing := ""  ## --lau-qing=none|blocked: the mints panel's LAU-QING section previewed in that state (WP 20.13)
var _scroll := 0  ## --scroll=<px>: the front door's right column scrolled down (to see the lower panels)
var _toggle := ""
var _head := ""
var _dive := ""  # an arcade place: dive into the cabinet running this catalog id
var _dive_phase := "inside"  # push | warp | inside | menu
var _classic := false
var _seat := ""
var _seat_phase := "aim"
var _near := ""
var _radial := -2  ## WP 15.10: the ring, pointed at this slot (-1 none; -2 off)
var _near_back := 2.2  ## --near-back=<m>: how far in front of the cabinet to stand
var _fair := ""
var _fair_phase := "play"
var _golf := ""  ## --golf=aim|swing|fly|green|hole|result|howto|wide (with a developed QING: the tower's deck)
var _fair_codes: Array = []
var _chat := ""  # bar | history: the chat bar open (with --chat-text) or the history panel
var _who := -1  ## --who=N (with --chat=history): the N-th line from the newest clicked: who spoke (SoulBook, WP 20.15), read live
var _lau_alias := ""  ## --lau-alias=<name> (with --view=swap_panel): PREVIEW of a name your LAU keeps (WP 20.15); nothing read or sent
var _chat_text := ""
var _siege := -1  # --siege=<n>: the siege panel over the war table, a PREVIEW party with n PREVIEW proven turns
var _paint := 0  # --paint=N: PREVIEW painting N empty cells on the plaza, the player standing on the first (WP 31.2; nothing sent)
var _raid_geyser := false  # --raid-geyser: PREVIEW a struck raid's geyser at the WORLD plinth (WP 29.6; nothing read)
var _land_flare := ""  # --land-flare=<kind>[:di,dj]: PREVIEW a take's flare on the WORLD lattice (WP 29.2; nothing read)
var _world_board := false  # --world-board: PREVIEW pillars and a keep on the WORLD lattice (nothing read)
var _muster := ""  # --muster=<di>,<dj>: a PREVIEW party here whose mark is that cell (the war table; nothing sent)
var _party := ""  # --party=<name>,<name>: a PREVIEW party in the dock + its room line (no server, nothing sent)
var _errand := "-"  # WP 20.11: --errand[=<op>,<op>…]: a PREVIEW party of three here with those steps taken (the tracker's line, /errand's
                    # words); --cel-drop: a PREVIEW cel card put down in front of you (nothing stored, nothing sent)
var _cel_drop := false
var _chat_replay := 0  # replay the room's last N real lines as new (bubbles, echoes rising, feed rows)
var _field_search := ""
var _field_filter: Array = []
var _access := ""
var _access_fee := ""
var _invite := ""  # panel | seated | result
var _pair_boards := false  # WP 27.2: --pair-boards (with --net-url): the place's boards for two read from the server
var _ghost_shot := ""  # WP 27.1: choice | play (the engine house's stand, with --view=engine_room and --net-url / --net-key)
var _breed := ""  # --breed[=start|battle|over|life][:A|B]: her DNA breeder (WP 25.2), PREVIEW: nothing kept, no sound
var _growl := ""  # --growl[=<lesson>[:match]]: her Growl Teacher (WP 25.1), PREVIEW: nothing kept, no sound
var _watch_ssang := false  # --watch-ssang: watch the first live Ssang match here (WP 23.6; with --net-url)
var _ladder := false  # --ssang-ladder: the Ssang ladder panel, read live from --net-url (WP 23.5)
var _activity := 0  # wait for this many activity feed lines (online play: --net-url + bots)
var _update := ""  # the front door: preview the update notice for this version
var _move := ""  # dolly | orbit | crane | pan: a camera move over the last --frames frames
var _move_amt := 0.0
var _move_pivot := 30.0
var _hide_ui := false
var _daily := ""  # card | board | play: today's challenge (DailyCard, DailyBoard, DailyPlay)
var _away := false  # --away-since (read by Alerts itself): wait for the card
var _alert_replay := 0
var _alert_panel := false
var _watch_table := ""  # WP 15.5: "pool" | "pool:seated" (a game server with a live game at that table)
var _hall_react := -1  # WP 15.4: frames after the newest real line is passed through the hall's reaction again
var _meeting := ""  # WP 15.2: now|soon|upcoming, a PREVIEW meeting in this room (the beacon, the tracker line)
var _note_actions := ""  # WP 15.1: panel|toast, PREVIEW notes of each kind with their one button
var _radar := ""  ## --radar=here|dysnomia: the radar shown in that mode (WP 12.2)
var _levels := false  ## --levels: the beginning levels panel (WP 12.1), for this --session wallet or none
var _search := ""  ## --search=<object>[:<typed line>]: WP 17.2, stand facing a town object (its mote, prompt); a line runs her verb
var _console := "-"  ## --console[=<group|row id|search words>]: the console (WP 17.5), over whatever scene is shown
var _plate := false  ## --plate: the printed plate panel (WP 17.6)
var _seek := ""  ## --seek=<word> [--seek-pick=N] [--seek-carry]: Seek over the room you are in (WP 20.7; a real read)
var _seek_pick := -1
var _seek_carry := false
var _crests := false  ## --crests: a sheet of coats of arms (WP 34.2: Raven, Eagle and made-up house names; nothing read)
var _war_replay := -1.0  ## --war-replay=<s>: the front door's war replayed on the globe, shot <s> seconds in (WP 36.1)
var _globe_face := ""  ## --globe-face=0x…: the front door's globe turned so that this town faces the camera (WP 34.1)
var _houses := "-"  ## --houses[=preview]: the houses panel (WP 33.1): "/house" on a real read, or a PREVIEW read
var _lamps := "-"  ## --lamps[=preview]: your keeping lamps (WP 23.2): "/lamps" on a real read, or a PREVIEW read
var _motto := "-"  ## --motto[=preview|sign]: the town's motto (WP 23.1): its panel on a real read, or a PREVIEW read (panel + sign; sign only)
var _nym := "-"  ## --nym[=<draft>]: her acronym game's panel on the room you are in (WP 20.16; real reads, a draft never posted)
var _pack := ""  ## --pack[=<typed line>]: your pack (F11; WP 17.1), or a typed pack verb's result (e.g. --pack="> put 1 fornax in lau")
var _report := false  ## --report: your report card (F9): Iris, Thistle, Report Card (real reads with --session=0x…)
var _guide := ""  ## --guide=acts|money|cascade|notes: the territory's Guide on that page (cascade reads with --session)
var _rings := false  ## --rings: the Field's Rings I–V overlay (WP 9.9)
var _cipher := -2  ## --cipher[=N]: the hall computer's room cipher (WP 9.12), N = a guess to try
var _lever := false  ## --lever: PREVIEW of "why your bars moved" (WP 9.2) from real reads at the head, no Su
var _alias := ""  ## --alias=<name>: the Swap Hall's token alias (WP 9.15), kept in a scratch file, never the player's
var _journey := ""  ## --journey=plan|trail|practice: your journey panel (F8); trail/practice = a PREVIEW journey along the first suggested route
var _book := ""  ## --book[=page]: her Specimen Book open (F6), once the hunt index is read (with --book-write the arrival is recorded first)
var _tg := ""  # dock | bar | history | tv: wait for the server's Telegram lines (--net-url + a bridging server), then show them
var _tg_text := ""
var _flash := false  # preview a head on the player (local only), e.g. alien or rat:crown  # a scene panel with toggle(): guide | help  # su | room | beat | void: open that move's panel (previews only)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--scene="):
			_scene = a.substr(8)
		elif a.begins_with("--qing="):
			_qing = a.substr(7)
		elif a.begins_with("--cross-from="):
			_cross = a.substr(13)
		elif a.begins_with("--orders="):
			_orders = a.substr(9)
		elif a == "--sides":
			_sides = true
		elif a.begins_with("--frames="):
			_frames = int(a.substr(9))
		elif a.begins_with("--session="):
			_session = a.substr(10)  # read-only: view a wallet's identity (no signing)
		elif a.begins_with("--dive="):
			_dive = a.substr(7)
		elif a.begins_with("--dive-phase="):
			_dive_phase = a.substr(13)
		elif a.begins_with("--seat="):
			_seat = a.substr(7)
		elif a.begins_with("--seat-phase="):
			_seat_phase = a.substr(13)
		elif a.begins_with("--golf="):
			_golf = a.substr(7)  # the territory reads it too (its --view becomes "golf")
		elif a.begins_with("--fair="):
			_fair = a.substr(7)
		elif a.begins_with("--fair-phase="):
			_fair_phase = a.substr(13)
		elif a.begins_with("--fair-codes="):
			for c in a.substr(13).split(","):
				_fair_codes.append(int(c))
		elif a == "--radial" or a.begins_with("--radial="):
			_radial = int(a.substr(9)) if a.begins_with("--radial=") else 2
		elif a.begins_with("--near="):
			_near = a.substr(7)
		elif a.begins_with("--near-back="):
			_near_back = float(a.substr(12))
		elif a.begins_with("--chat="):
			_chat = a.substr(7)
		elif a.begins_with("--who="):
			_who = int(a.substr(6))
		elif a.begins_with("--lau-alias="):
			_lau_alias = a.substr(12)
		elif a.begins_with("--chat-text="):
			_chat_text = a.substr(12)
		elif a.begins_with("--guide="):
			_guide = a.substr(8)
		elif a == "--rings":
			_rings = true
		elif a == "--cipher":
			_cipher = -1
		elif a.begins_with("--cipher="):
			_cipher = int(a.substr(9))
		elif a == "--lever":
			_lever = true
		elif a.begins_with("--alias="):
			_alias = a.substr(8)
		elif a.begins_with("--party="):
			_party = a.substr(8)
		elif a == "--errand" or a.begins_with("--errand="):
			_errand = a.substr(9) if a.begins_with("--errand=") else ""
		elif a == "--cel-drop":
			_cel_drop = true
		elif a.begins_with("--muster="):
			_muster = a.substr(9)
		elif a.begins_with("--siege="):
			_siege = int(a.substr(8))
			if _muster == "":
				_muster = "1,-2"
		elif a == "--world-board":
			_world_board = true
		elif a.begins_with("--land-flare="):
			_land_flare = a.substr(13)
		elif a == "--raid-geyser":
			_raid_geyser = true
		elif a.begins_with("--paint="):
			_paint = int(a.substr(8))
		elif a.begins_with("--chat-replay="):
			_chat_replay = int(a.substr(14))
		elif a.begins_with("--field-search="):
			_field_search = a.substr(15)
		elif a.begins_with("--field-filter="):
			_field_filter = Array(a.substr(15).split(",", false))
		elif a.begins_with("--access="):
			_access = a.substr(9)
		elif a.begins_with("--activity="):
			_activity = int(a.substr(11))
		elif a.begins_with("--invite="):
			_invite = a.substr(9)
		elif a == "--pair-boards":
			_pair_boards = true
		elif a.begins_with("--ghost-shot="):
			_ghost_shot = a.substr(13)
		elif a == "--ssang-ladder":
			_ladder = true
		elif a == "--watch-ssang":
			_watch_ssang = true
		elif a == "--breed" or a.begins_with("--breed="):
			_breed = a.substr(8) if a.begins_with("--breed=") else "over"
		elif a == "--growl" or a.begins_with("--growl="):
			_growl = a.substr(8) if a.begins_with("--growl=") else "purr"
		elif a.begins_with("--daily="):
			_daily = a.substr(8)
			if _daily == "play":
				_scene = "res://scenes/ui/daily_play.tscn"
		elif a.begins_with("--update="):
			_update = a.substr(9)
		elif a.begins_with("--away-since="):
			_away = true
		elif a.begins_with("--alert-replay="):
			_alert_replay = int(a.substr(15))
		elif a == "--alert-panel":
			_alert_panel = true
		elif a.begins_with("--watch-table="):
			_watch_table = a.substr(14)
		elif a.begins_with("--hall-react"):
			_hall_react = int(a.substr(13)) if a.length() > 13 else 12
		elif a.begins_with("--meeting="):
			_meeting = a.substr(10)
		elif a.begins_with("--note-actions"):
			_note_actions = a.substr(15) if a.length() > 15 else "panel"
		elif a == "--levels":
			_levels = true
		elif a == "--report":
			_report = true
		elif a.begins_with("--search="):
			_search = a.substr(9)
		elif a == "--console" or a.begins_with("--console="):
			_console = "" if a == "--console" else a.substr(10)
		elif a == "--plate":
			_plate = true
		elif a.begins_with("--seek="):
			_seek = a.substr(7)
		elif a.begins_with("--seek-pick="):
			_seek_pick = int(a.substr(12))
		elif a == "--seek-carry":
			_seek_carry = true
		elif a == "--crests":
			_crests = true
		elif a.begins_with("--war-replay="):
			_war_replay = float(a.substr(13))
		elif a.begins_with("--globe-face="):
			_globe_face = a.substr(13).to_lower()
		elif a == "--houses" or a.begins_with("--houses="):
			_houses = a.substr(9) if a.begins_with("--houses=") else ""
		elif a == "--lamps" or a.begins_with("--lamps="):
			_lamps = a.substr(8) if a.begins_with("--lamps=") else ""
		elif a == "--motto" or a.begins_with("--motto="):
			_motto = a.substr(8) if a.begins_with("--motto=") else ""
		elif a == "--nym" or a.begins_with("--nym="):
			_nym = a.substr(6) if a.begins_with("--nym=") else ""
		elif a == "--pack" or a.begins_with("--pack="):
			_pack = "> i" if a == "--pack" else a.substr(7)
		elif a.begins_with("--journey="):
			_journey = a.substr(10)
		elif a == "--book" or a.begins_with("--book="):
			_book = a.substr(7) if a.begins_with("--book=") else "organisms"
		elif a.begins_with("--radar="):
			_radar = a.substr(8)
		elif a.begins_with("--tg="):
			_tg = a.substr(5)
		elif a.begins_with("--tg-text="):
			_tg_text = a.substr(10)
		elif a.begins_with("--access-fee="):
			_access_fee = a.substr(13)
		elif a.begins_with("--move="):
			_move = a.substr(7)
		elif a.begins_with("--move-amt="):
			_move_amt = float(a.substr(11))
		elif a.begins_with("--move-pivot="):
			_move_pivot = float(a.substr(13))
		elif a == "--hide-ui":
			_hide_ui = true
		elif a == "--classic":
			_classic = true
		elif a == "--flashlight":
			_flash = true
		elif a.begins_with("--head="):
			_head = a.substr(7)
		elif a.begins_with("--toggle="):
			_toggle = a.substr(9)
		elif a.begins_with("--open="):
			_open = a.substr(7)
		elif a.begins_with("--scroll="):
			_scroll = int(a.substr(9))
		elif a.begins_with("--lau-qing="):
			_lau_qing = a.substr(11)
		elif a.begins_with("--warp="):
			_warp = a.substr(7)
		elif a.begins_with("--quality="):
			_quality = int(a.substr(10))
	_run.call_deferred()


func _run() -> void:
	if _quality >= 0:
		root.get_node("Config").graphics_quality = _quality  # 0 = Low (software renderers)
		root.get_node("Config").apply()
	if _qing != "" and root.get_node("Registry").get_territory(_qing).is_empty():
		# WP 30.1: not a MAP QING: maybe a keep (eGWAT's), found once World watch reads WORLD live
		var world = root.get_node("World")
		await world.check()
		for i in 120:
			if world.is_live():
				break
			await create_timer(0.5).timeout
		await load("res://scripts/state/keep_read.gd").read()
	if _qing != "":
		var gm = root.get_node("GameManager")
		gm.territory_address = _qing
		gm.is_chain_sourced = true
		if _cross != "":
			gm.arrival = {"address": _qing.to_lower(), "side": _cross, "along": 0.0, "from": ""}
	change_scene_to_file(_scene)
	if _session != "":
		root.get_node("Session").set_wallet(_session)
		var t0 := Time.get_ticks_msec()
		while root.get_node("Session").readiness == null and Time.get_ticks_msec() - t0 < 60000:
			await process_frame
	if _warp != "":
		for i in 5:
			await process_frame
		load("res://scripts/core/warp.gd").to(self, _warp)
	if _muster != "":
		var me := String(root.get_node("Session").wallet)
		var mq := String(root.get_node("GameManager").territory_address).to_lower()
		var xy := _muster.split(",")
		var other := "0x" + "01".repeat(20)  # a PREVIEW member: not a wallet anyone owns
		root.get_node("Net").party = {"id": "preview", "qing": mq, "members": [{"w": me if me != "" else "0x" + "0".repeat(40), "n": "you"},
			{"w": other, "n": "friend"}], "mark": {"di": int(xy[0]), "dj": int(xy[1] if xy.size() > 1 else "0"), "by": other}}
	if _open != "":
		for i in 30:
			await process_frame
		var acts = current_scene.get("actions") if current_scene else null
		if current_scene and current_scene.has_method("open_panel"):
			current_scene.open_panel(_open)  # the front door: void | identity | guide | opps
		elif _open == "steward" and current_scene and current_scene.get("act_loop"):
			current_scene.act_loop.open_steward()  # the Steward's words (ActLoop)
		elif _open == "wagon" and current_scene:
			# WP 16.1: fix your wagon (read-only preview: no wallet connected, so every step's button is off)
			load("res://scripts/ui/wagon_shop_panel.gd").open_over(current_scene)
		elif _open == "gift" and current_scene and current_scene.get("venue"):
			# WP 15.12: the gift panel for the first tower on the board that isn't the session's (read-only: nothing is signed)
			var st = current_scene.get("state")
			for _i in 400:
				if st != null and not st.board.is_empty():
					break
				await process_frame
			for row in (st.board if st != null else []):
				var bw := String(row.get("wallet", "")).to_lower()
				if bw != "" and bw != String(root.get_node("Session").wallet):
					current_scene.venue.open_gift(bw, NetProto.short_wallet(bw))
					break
		elif _open in ["fuel", "venue"] and current_scene and current_scene.get("venue"):
			current_scene.venue.call("open_" + _open)  # VenueActions: fuel the land / the bouncers' panel (read-only previews)
		elif _open == "journal" and current_scene:
			load("res://scripts/ui/journal_panel.gd").open_for(self)  # WP 20.14: read live for --session (nothing can be signed)
		elif _open == "mints" and current_scene:
			# Basilica & DO (LEARNINGS §103): read live for --session (view only: nothing can be signed)
			var ml = load("res://scripts/ui/lau_mints_layer.gd").open(current_scene)
			if _lau_qing != "":  # --lau-qing=none|blocked: WP 20.13's section as that lookup (PREVIEW; nothing sent)
				for i in 60:
					await process_frame
				var ps = root.get_node("Session").player
				ml.panel.show_lq_preview({"state": _lau_qing, "lau": String(ps.lau).to_lower() if ps else "", "qing": "",
					"block": int(ps.block) if ps else -1, "why": "ForbiddenToken: the token's owner has barred it on MAP" if _lau_qing == "blocked" else ""})
		elif _open == "holdings" and current_scene and current_scene.has_method("_open_you"):
			current_scene.call("_open_you")  # the Esc menu's You, with "Where to keep it" unfolded (HoldingsPanel)
			for i in 10:
				await process_frame
			current_scene.get("_you").toggle_holdings(1)
			if _scroll > 0:  # --scroll=<px>: down the You column to WP 20.1's keys (under the holdings), once read
				var you: Node = current_scene.get("_you")
				var kv: Control = null
				for i in 1500:
					await process_frame
					kv = null
					for c in you.find_children("*", "VBoxContainer", true, false):
						if c.get_script() and (c.get_script() as Script).get_global_name() == &"YueKeysView":
							kv = c
							break
					if kv and not (kv.get("_read") as Dictionary).is_empty():
						break
				for i in 30:
					await process_frame
				var n: Node = kv
				while n != null and not (n is ScrollContainer):
					n = n.get_parent()
				if n and kv:
					var sc := n as ScrollContainer
					sc.scroll_vertical = int(kv.global_position.y - sc.global_position.y) + sc.scroll_vertical - 40
				elif n:
					(n as ScrollContainer).scroll_vertical = _scroll
				_scroll = 0
		elif acts and acts.has_method("open_" + _open):
			acts.call("open_" + _open)
		elif acts:
			# The room and the Void are places now (a door, not a panel): render the scene instead.
			push_warning("--open=%s: no such panel here (rooms and the Void are places: --scene=res://scenes/places/…)" % _open)
		elif _open == "chat" and current_scene and current_scene.get("chat_ctl"):
			current_scene.chat_ctl.open()  # a hall or the Void
	if _siege >= 0 and current_scene and current_scene.get("territory") is Dictionary:
		for i in 20:
			await process_frame
		var sp = load("res://scripts/ui/war/siege_panel.gd").open(root, current_scene.territory)
		var pt: Dictionary = root.get_node("Net").party
		var order: Array = load("res://scripts/state/siege.gd").turns(pt)
		var results := ["taken", "no take", "raided", "raided"]
		for i in mini(_siege, order.size()):  # PREVIEW proofs: no tx exists; the panel says PREVIEW
			sp.preview_proofs.append({"ok": true, "w": order[i]["w"], "kind": order[i]["kind"], "result": results[i % 4],
				"block": 28300000 + 7 * i, "tx": "0x" + ("%02x" % (0xa0 + i)).repeat(32)})
		sp.refresh()
	if _world_board or _land_flare != "" or _raid_geyser or _orders != "":
		for i in 900:  # the territory builds its lattice late (after development): wait for it
			if current_scene and current_scene.get("lattice") != null:
				break
			await process_frame
	if _world_board and current_scene and current_scene.get("lattice"):
		var WC = load("res://scripts/state/world_cells.gd")
		var c = WC.new()
		c.ok = true
		for dj in range(-4, 5):  # PREVIEW values (no WORLD exists): a few cells held round the centre
			for di in range(-4, 5):
				var v := absi((di * 7 + dj * 13 + 40) * 2654435761) % 1000003
				if (di * di + dj * dj) <= 9 and v % 3 != 0:
					c.cells[WC.key(di, dj)] = load("res://scripts/chain/bigint.gd").from_int(66 + v * 37)
		c.captures[WC.key(0, 0)] = {"yue": "", "block": 0, "tx": ""}
		c.captures[WC.key(1, -2)] = {"yue": "", "block": 0, "tx": ""}
		current_scene.lattice.show_preview(c, [{"address": "", "name": "PREVIEW · someone's GWAT"}])
	if _paint > 0:
		for i in 900:  # the lattice and its first board read (World watch checks, then WorldCells)
			if current_scene and current_scene.get("lattice") != null and current_scene.lattice.cells != null and current_scene.lattice.cells.ok:
				break
			await process_frame
	if _paint > 0 and current_scene and current_scene.get("lattice") and current_scene.lattice.cells != null and current_scene.lattice.cells.ok:
		var lat = current_scene.lattice
		var plan: Array = load("res://scripts/state/claim_batch.gd").plan(lat.cells.cells, 8, {}, _paint, Vector2i(-6, 2))
		if not plan.is_empty():
			var at: Vector2i = plan[plan.size() - 1]
			var WLp = load("res://scripts/world/core/world_lattice.gd")
			var pl = current_scene.player
			pl.global_position = lat.global_position + WLp.cell_pos(at.x, at.y) + Vector3(0, 1.0, 0)
			pl.rotation.y = PI * 0.75
			lat.painted = plan
			lat.redraw_tiles()
			print("[shot] painted %d cells (PREVIEW: nothing sent)" % plan.size())
	if _sides:
		var until := Time.get_ticks_msec() + 120000  # the lattice, its board read, then the holders' sides (SideRead, ~5 s)
		while Time.get_ticks_msec() < until:
			if current_scene and current_scene.get("lattice") != null and not (current_scene.lattice.war as Dictionary).is_empty():
				break
			await process_frame
		print("[shot] sides: %s" % ("read" if current_scene and current_scene.get("lattice") != null and not (current_scene.lattice.war as Dictionary).is_empty() else "not read"))
	if _orders != "" and current_scene and current_scene.get("lattice") != null:
		var BI = load("res://scripts/chain/bigint.gd")
		var q := String(current_scene.lattice.territory.get("address", "")).to_lower()
		var head := 28310000
		var fake := {"ok": true, "block": head, "co2": BI.from_int(12), "partial": false, "backed": {0: true}, "sides": {},
			"calls": [{"qing": q, "di": 4, "dj": -4, "side": "raven", "until": head + 1500, "status": "open", "words": "hold the river",
				"caller": "0x18f621662d6a1f23700ea32d146b32195dc33111", "answers": [], "block": head - 660}],
			"bounties": [{"qing": q, "di": -4, "dj": -3, "wei": BI.from_decimal("500000000000000000"), "token": "h2o", "status": "open",
				"poster": "0xde4f000000000000000000000000000000001f69", "until": head + 7000, "claimer": "", "claim_block": -1, "block": head - 1640}]}
		if _orders == "panel":
			var pn = load("res://scripts/ui/war/war_orders_panel.gd").open_for(self, Vector2i(2, -1))
			pn.show_state(fake)
		else:
			current_scene.lattice.orders_preview = true
			current_scene.lattice.show_orders(fake)
		print("[shot] PREVIEW war orders (%s): a made-up call and bounty, nothing read" % _orders)
	if _raid_geyser and current_scene and current_scene.get("lattice"):
		current_scene.lattice.geyser("PREVIEW\n" + load("res://scripts/world/core/world_lattice.gd").geyser_words("bear", 1, "0.45"))
	if _land_flare != "" and current_scene and current_scene.get("lattice"):
		var kind := _land_flare.get_slice(":", 0)
		var at := _land_flare.get_slice(":", 1) if _land_flare.contains(":") else "2,1"
		var di := int(at.get_slice(",", 0))
		var dj := int(at.get_slice(",", 1))
		var WLc = load("res://scripts/world/core/world_lattice.gd")
		current_scene.lattice.flare(di, dj, "PREVIEW\n" + WLc.flare_words(kind, di, dj, "bear"), kind)
		current_scene.hud.ticker("PREVIEW · bear took your cell %s here (a take's flare; nothing read)" % load("res://scripts/state/land_watch.gd").offset_text(di, dj),
			WLc.LOST if kind == "lost" else Color("#ffd27a"), 30.0)
	if _scroll > 0 and current_scene:
		# The front door's right column (or the first scroller) scrolled down by that many pixels.
		for i in 20:
			await process_frame
		var sc := current_scene.find_child("RightColumn", true, false) as ScrollContainer
		if sc == null:
			var any := current_scene.find_children("*", "ScrollContainer", true, false)
			sc = any[0] if not any.is_empty() else null
		if sc:
			sc.scroll_vertical = _scroll
	if _head != "" and current_scene:
		# With a session: the wallet's local head choice, exactly as the identity
		# card's picker stores it (the chain-derived head is the default).
		if _session != "":
			load("res://scripts/player/avatar_heads.gd").set_local_choice(_session, _head.split(":")[0])
			root.get_node("Session").changed.emit()
		else:
			for i in 20:
				await process_frame
			var model = current_scene.get_node_or_null("Player/PlayerModel")
			if model:
				var parts := _head.split(":")
				model.set_head(parts[0], Array(parts[1].split(",")) if parts.size() > 1 else [])
	if _flash and current_scene and current_scene.get_node_or_null("Player"):
		for i in 10:
			await process_frame
		current_scene.get_node("Player")._toggle_flashlight()
	if _toggle != "":
		for i in 30:
			await process_frame  # the scene (and its panels) must exist first
	if _toggle == "money" and current_scene and current_scene.get("guide") != null:
		current_scene.get("guide").cycle()  # the acts
		current_scene.get("guide").cycle()  # → Money
	elif _toggle.begins_with("pause") and current_scene and current_scene.has_method("_open_pause"):
		current_scene._open_pause()  # the host's own sub line (WP 22.2: the NOW line); --toggle=pause:you shows a page
		if _toggle.contains(":"):
			current_scene.get("pause").show_page(_toggle.get_slice(":", 1))
	elif _toggle != "" and current_scene and current_scene.get(_toggle) != null:
		current_scene.get(_toggle).toggle()
	if _dive != "":
		for i in 20:
			await process_frame
		if current_scene and current_scene.has_method("preview_dive"):
			current_scene.preview_dive(_dive, _dive_phase, _classic)
	if _near != "":
		for i in 20:
			await process_frame
		if current_scene and current_scene.has_method("preview_near"):
			current_scene.preview_near(_near, _near_back)
	if _seat != "":
		for i in 20:
			await process_frame
		if current_scene and current_scene.has_method("preview_seat"):
			current_scene.preview_seat(_seat, _seat_phase)
	if _fair != "":
		var t0 := Time.get_ticks_msec()
		var fs = null
		while Time.get_ticks_msec() - t0 < 90000:
			fs = current_scene.find_child("AffectionFair", true, false) if current_scene else null
			if fs and fs.get("_fair") != null and int(fs.get("_tier")) >= (3 if _fair == "rocket" else 2):
				break
			await process_frame
		if fs:
			fs.preview_game(_fair, _fair_phase, _fair_codes)
			await create_timer(2.5).timeout
	if _search != "" and current_scene and current_scene.has_method("preview_search"):
		var t0s := Time.get_ticks_msec()
		while current_scene.get("is_built") != null and not bool(current_scene.get("is_built")) and Time.get_ticks_msec() - t0s < 120000:
			await process_frame
		for i in 240:  # the territory's state and the room's board read first
			await process_frame
		var chs = root.get_node("ChatFeed")
		if chs.hud and chs.hud.get("bear"):
			chs.hud.bear.hold = true  # the bear's line stays for the picture
		var said: String = await current_scene.preview_search(_search.get_slice(":", 0), _search.substr(_search.get_slice(":", 0).length() + 1) if _search.contains(":") else "")
		var ts = current_scene.get("town_search")
		var pss = current_scene.get("place_search")  # WP 18.4: a place's things
		if pss:
			print("[shot] search: %s → %s · focus %s · things %s" % [_search, said if said != "" else "(the bear said it)", pss.focused_name(), str(pss.present_ids())])
		else:
			print("[shot] search: %s → %s · focus %s · cels %s" % [_search, said if said != "" else "(the bear said it)",
				str(ts.focused()) if ts else "—", str(ts.finds.map(func(f): return "%d:%s.%s%s" % [f.n, f.obj, f.verb, (" needs %d" % f.needs) if f.needs else ""])) if ts else "—"])
			if ts and ts.has_method("pull"):
				print("[shot] party pull: ", JSON.stringify(ts.pull()))  # WP 18.6: with --net-url and a bot in the party (net_bot --finds=)
		for i in 20:
			await process_frame
	if _radial > -2:
		var ch = root.get_node_or_null("ChatFeed")
		var t0 := Time.get_ticks_msec()
		while ch and not (ch.get("verb_handler") as Callable).is_valid() and Time.get_ticks_msec() - t0 < 60000:
			await process_frame
		var rm = ch.hud.get("radial") if ch and ch.hud else null
		if rm:
			rm.open(String(ch.get("verb_place")))
			rm.set_process(false)  # held still for the picture: nothing fires
			if _radial >= 0 and _radial < (rm.get("slots") as Array).size():
				var n := (rm.get("slots") as Array).size()
				rm.set("_vec", Vector2(sin(TAU * _radial / n), -cos(TAU * _radial / n)) * 120.0)
				rm.set("picked", _radial)
			rm.queue_redraw()
			print("[Radial] %d slots at %s: %s" % [(rm.get("slots") as Array).size(), ch.get("verb_place"), ", ".join((rm.get("slots") as Array).map(func(x): return String(x["words"])))])
	if _chat != "" or _chat_replay > 0 or _party != "":
		await _chat_preview()
	if _field_search != "" or not _field_filter.is_empty():
		for i in 10:
			await process_frame
		if current_scene and current_scene.has_method("preview"):
			current_scene.preview(_field_search, _field_filter)
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 30000 and (current_scene.get("yue_state") == "reading" or current_scene.get("joined_state") == "reading"):
				await process_frame
			current_scene.preview(_field_search, [])
	if _access != "":
		for i in 10:
			await process_frame
		var ctx := {}
		var q := _qing if _qing != "" else String(root.get_node("GameManager").territory_address)
		if q != "":
			ctx["qing"] = q
			ctx["room_name"] = String(root.get_node("Registry").get_territory(q).get("name", ""))
		if _access_fee != "":
			ctx["fee_wei"] = _access_fee
		var steps = load("res://scripts/ui/access/access_steps.gd").popup(current_scene, _access, ctx)
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < 20000:
			var busy := false
			for s in steps.result.get("steps", []):
				if s["status"] == "checking":
					busy = true
			if not busy and not steps.result.is_empty():
				break
			await process_frame
	if _invite != "":
		await _invite_preview()
	if _ghost_shot != "":
		await _ghost_preview()
	if _pair_boards:
		var net = root.get_node("Net")
		net.start()
		var t0 := Time.get_ticks_msec()
		while not net.is_online() and Time.get_ticks_msec() - t0 < 30000:
			await process_frame
		await create_timer(1.0).timeout
		root.get_node("Invites").ask_tables(String(root.get_node("GameManager").territory_address))  # WP 27.3: the open seats
		get_nodes_in_group("pair_board").map(func(b): b.refresh())
		await create_timer(4.0).timeout
		for b in get_nodes_in_group("pair_board"):
			print("[shot] pair board %s.%d: %s" % [b.game, b.v, JSON.stringify(b.state)])
	if _growl != "":  # WP 25.1: her Growl Teacher (PREVIEW: her offsets seeded, nothing kept, no sound)
		var parts := _growl.split(":")
		var gp = load("res://scripts/games/her/growl_panel.gd").open_for(self, parts[0], true)
		for i in 10:
			await process_frame
		if parts.size() > 1 and parts[1] == "match":
			var GL = load("res://scripts/games/her/growl_lessons.gd")
			var t: Dictionary = GL.target(gp.lesson)
			t["pitch"] = float(t["pitch"]) + 3.0
			gp.p = t
			gp._set_controls()
			gp._after_move()
		for i in 10:
			await process_frame
	if _breed != "":  # WP 25.2: her DNA breeder over this place's room lines (PREVIEW: nothing kept, no sound)
		var bparts := _breed.split(":")
		var rf = null
		var tb := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tb < 150000:
			var sc = current_scene
			rf = sc.call("room_feed") if sc and sc.has_method("room_feed") else root.get_node("ChatFeed").current
			if rf == null:
				await process_frame
				continue
			var n := 0
			for l in rf.lines:
				if int(l.get("block", -1)) > 0 and String(l.get("source", "chain")) != "say":
					n += 1
			if n >= 2:
				break
			await process_frame
		var bp = load("res://scripts/games/her/breeder_panel.gd").open_for(self, rf, true)
		for i in 6:
			await process_frame
		match bparts[0]:
			"battle":
				bp.preview_run(60, bparts[1] if bparts.size() > 1 else "A")
			"over":
				bp.preview_run(20000, bparts[1] if bparts.size() > 1 else "A")
			"life":
				bp.preview_life(6)
		for i in 10:
			await process_frame
	if _watch_ssang:  # WP 23.6: the first live Ssang match here, watched (the server's catch-up, then the live keys)
		var net2 = root.get_node("Net")
		var inv = root.get_node("Invites")
		var gm = root.get_node("GameManager")
		var tw := Time.get_ticks_msec()
		var rows: Array = []
		while Time.get_ticks_msec() - tw < 90000 and rows.is_empty():
			if net2.is_online() and Engine.get_process_frames() % 120 == 0:
				inv.ask_tables(String(gm.territory_address))
			rows = load("res://scripts/ui/ssang_ladder_panel.gd").live_rows(inv.tables.get(String(gm.territory_address).to_lower(), []), inv.me())
			await process_frame
		if rows.is_empty():
			print("[shot] watch-ssang: no live Ssang match here")
		else:
			var why: String = await load("res://scripts/ui/ssang_net_panel.gd").watch_in(self, String(rows[0]["id"]))
			var pnl = root.get_node_or_null("SsangWatchLayer")
			while why == "" and pnl != null and Time.get_ticks_msec() - tw < 150000 and (pnl.run == null or pnl.run.catching_up() or pnl.run.ls.step < 200):
				await process_frame
			print("[shot] watch-ssang: %s" % (why if why != "" else "step %d, pts %s, catching up %s" % [pnl.run.ls.step, str(pnl.run.game.match_.pts), str(pnl.run.catching_up())]))
	if _ladder:  # WP 23.5: the ladder, read from the game server (online first, then the read)
		var net = root.get_node("Net")
		var tl := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tl < 60000 and not (net.is_online() and net.signed_wallet() != ""):
			await process_frame
		var lp = load("res://scripts/ui/ssang_ladder_panel.gd").open_for(self)
		while Time.get_ticks_msec() - tl < 90000 and lp.state.is_empty():
			await process_frame
		print("[shot] ladder: ", JSON.stringify(lp.state).left(400))
		for i in 20:
			await process_frame
	if _activity > 0:
		await _activity_preview()
	if _daily != "":
		await _daily_preview()
	if _tg != "":
		await _tg_preview()
	if _update != "":
		for i in 10:
			await process_frame
		if current_scene and current_scene.has_method("preview_update"):
			current_scene.preview_update(_update)
	if _guide != "" or _rings or _cipher > -2 or _lever or _alias != "" or _lau_alias != "":
		await _phase9_preview()
	var cam: Camera3D = null
	var from := Transform3D()
	if _note_actions != "":
		await _note_actions_preview()
	if _meeting != "":
		await _meeting_preview()
	if _hall_react >= 0:
		await _hall_react_preview()
	if _watch_table != "":
		for i in 20:
			await process_frame
	if _watch_table != "" and current_scene and current_scene.has_method("preview_watch"):
		var ok: bool = await current_scene.preview_watch(_watch_table.get_slice(":", 0), _watch_table.get_slice(":", 1))
		print("[shot] watch-table: %s" % ("a live game here" if ok else "no live game at that table came from the server"))
		for i in 30:
			await process_frame
	if _away or _alert_replay > 0 or _alert_panel or _levels or _radar != "" or _book != "" or _journey != "" or _report or _pack != "":
		await _alerts_preview()
	if _seek != "":
		await _seek_preview()
	if _nym != "-":
		await _nym_preview()
	if _motto != "-":
		await _motto_preview()
	if _lamps != "-":
		await _lamps_preview()
	if _houses != "-":
		await _houses_preview()
	if _crests:
		var layer := CanvasLayer.new()
		layer.layer = 120
		root.add_child(layer)
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.03, 0.05)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(bg)
		var CV: Script = load("res://scripts/ui/crest_view.gd")
		var HS: Script = load("res://scripts/state/houses.gd")
		var names := ["raven", "eagle", "Night Owls", "Moth Choir", "Iron Tide", "Saltmarsh", "The Quiet", "Copper Wolves", "Zorse Riders",
			"Bog Keepers", "Glass Lanterns", "Red Shio", "Velella Fleet", "Seventh Gate", "Hollow Crown", "Lemna", "Ash & Ember", "Tardigrades"]
		for i in names.size():
			var v = CV.new()
			v.position = Vector2(40 + (i % 9) * 136, 60 + int(i / 9) * 300)
			v.size = Vector2(112, 134)
			v.edge_px = 2.5
			var nm := String(names[i])
			v.call("show_side", nm if nm == "raven" or nm == "eagle" else HS.PREFIX + String(HS.call("key_of", nm)))
			layer.add_child(v)
			var l := Label.new()
			l.text = nm.capitalize() if nm == "raven" or nm == "eagle" else nm
			l.position = Vector2(40 + (i % 9) * 136, 200 + int(i / 9) * 300)
			l.size = Vector2(112, 40)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			layer.add_child(l)
		print("[shot] crests: a sheet of %d" % names.size())
	if _globe_face != "" and current_scene and current_scene.get("_globe") != null:
		var gl = current_scene.get("_globe")
		current_scene.set("globe_spin", false)
		var idx := -1
		for i in gl.rows.size():
			if String(gl.rows[i]["address"]).to_lower() == _globe_face:
				idx = i
		var cam3: Camera3D = current_scene.get_viewport().get_camera_3d() if current_scene.get("_vp") == null else (current_scene.get("_vp") as SubViewport).get_camera_3d()
		if idx >= 0 and cam3:
			var best := 0.0
			var best_d := 1.0e9
			for k in 720:  # turn about Y, then tilt, to bring the town nearest the camera
				for tilt in [0.0, 0.3, 0.6, 0.9, 1.2]:
					gl.rotation = Vector3(tilt, TAU * float(k) / 720.0, 0.0)
					var d: float = (gl.global_transform * gl.pos(idx)).distance_to(cam3.global_position)
					if d < best_d:
						best_d = d
						best = float(k)
						gl.set_meta("tilt", tilt)
			gl.rotation = Vector3(float(gl.get_meta("tilt")), TAU * best / 720.0, 0.0)
			print("[shot] globe faces %s" % _globe_face)
	if _war_replay >= 0.0:
		var door: Node = null
		var waited := 0
		while waited < 1800 and (door == null or (door.get("_war_towns") as Array).is_empty()):
			await process_frame
			waited += 1
			door = current_scene if current_scene and current_scene.has_method("replay_war") else null
			if door == null:
				for c in root.get_children():
					if c.has_method("replay_war"):
						door = c
		if door == null:
			print("[shot] the war replay: no front door")
		else:
			var sr: Dictionary = await load("res://scripts/state/side_read.gd").read()
			door.call("replay_war", sr.get("sides", {}))
		await create_timer(_war_replay).timeout
		print("[shot] the war replayed %.1f s in" % _war_replay)
	if _errand != "-" or _cel_drop:
		await _errand_preview()
	if _console != "-":
		await _console_preview()
	if _plate:
		await _plate_preview()
	for i in _frames:
		if _move != "":
			var c := root.get_viewport().get_camera_3d()
			if c != cam:
				cam = c  # the view's camera (or one a scene made current since)
				from = c.global_transform if c else Transform3D()
			if cam:
				cam.global_transform = _moved(from, float(i) / float(maxi(1, _frames - 1)))
		if _hide_ui:
			_hide_layers(root)
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(_out)
	print("saved %s (%dx%d)" % [_out, img.get_width(), img.get_height()])
	quit()


## --move: the camera's transform at t (0..1, linear) of the move from `from`.
func _moved(from: Transform3D, t: float) -> Transform3D:
	var e := t  # linear: a trailer cuts mid-move
	var fwd := -from.basis.z
	var pivot := from.origin + fwd * _move_pivot
	match _move:
		"dolly":
			return Transform3D(from.basis, from.origin + fwd * _move_amt * e)
		"orbit":
			var r := Basis(Vector3.UP, deg_to_rad(_move_amt) * e)
			return Transform3D(r * from.basis, pivot + r * (from.origin - pivot))
		"crane":
			var o := from.origin + Vector3.UP * _move_amt * e
			return Transform3D(Basis.looking_at(pivot - o, Vector3.UP), o)
		"pan":
			return Transform3D(Basis(Vector3.UP, deg_to_rad(_move_amt) * e) * from.basis, from.origin)
	return from


## --hide-ui: every CanvasLayer off (some are made late, so this runs each frame).
## --console[=x]: the console over the scene; x picks a group (its id), a row (its id) or types a search.
func _console_preview() -> void:
	for i in 90:
		await process_frame
	# The front door opens it through its GAMES door (a warp target picked there); anywhere else as the Esc menu does.
	if current_scene and current_scene.has_method("_open_console"):
		current_scene.call("_open_console")
	else:
		load("res://scripts/ui/console/console_go.gd").open(self)
	var p = load("res://scripts/ui/console/console_panel.gd").current()
	for i in 3:
		await process_frame
	var lib = load("res://scripts/games/library/game_library.gd")
	if _console != "":
		if not lib.group(_console).is_empty():
			p.call("_pick_group", _console)
		elif not lib.find(_console).is_empty():
			p.call("_show", _console)
		else:
			p.get("_search").text = _console
			p.call("_refill")
	print("[shot] console: %d rows · showing %d" % [p.rows.size(), p.shown.size()])
	for i in 10:
		await process_frame


## --plate: your printed plate's panel for --session's LAU (reads at the head block, draws the page; nothing saved).
func _plate_preview() -> void:
	for i in 60:
		await process_frame
	var p = load("res://scripts/ui/plates/plate_panel.gd").open_for(self)
	for i in 600:
		await process_frame
		if not bool(p.get("_reading")) and i > 10:
			break
	print("[shot] plate: %s" % String(p.get("_status").text).replace("\n", " "))
	for i in 10:
		await process_frame


func _hide_layers(n: Node) -> void:
	for c in n.get_children():
		if c is Viewport:
			continue  # a cabinet's screen or a picture in the world: its own 2D stays
		if c is CanvasLayer:
			c.visible = false
		elif c is Control and c.get_parent() == root:
			c.visible = false
		else:
			_hide_layers(c)


## Today's challenge: waits for the day's seed block to be read (or fail), then shows the card,
## the board panel or a practice run in DailyPlay. Nothing is submitted.
func _daily_preview() -> void:
	for i in 10:
		await process_frame
	var day: String = load("res://scripts/games/daily/daily_run.gd").today()
	var seed_script = load("res://scripts/games/daily/daily_seed.gd")
	var t0 := Time.get_ticks_msec()
	while seed_script.peek(day)["state"] == "checking" and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	print("[shot] daily %s: %s" % [day, seed_script.peek(day)])
	if _daily == "play" and current_scene and current_scene.has_method("preview_play"):
		current_scene.preview_play()
	elif current_scene and current_scene.has_method("preview_daily"):
		current_scene.preview_daily(_daily)
	await create_timer(3.0).timeout


## The room chat (ChatFeed): waits for the feed, replays the last real lines
## as if new (each keeps its own block), opens the bar or the history. Nothing
## is posted or signed.
func _chat_preview() -> void:
	var cf = root.get_node("ChatFeed")
	var t0 := Time.get_ticks_msec()
	while (cf.current == null or not cf.current.is_loaded()) and Time.get_ticks_msec() - t0 < 240000:  # lavapipe runs a few fps: the reads take longer
		await process_frame
	for i in 4:
		await process_frame
	if cf.current and _chat_replay > 0:
		var ls: Array = cf.current.lines.slice(maxi(0, cf.current.lines.size() - _chat_replay))
		await cf.current.resolve_wallets(ls)
		cf.hud.feed._on_arrived(ls)
		for l in ls:
			cf.bubble.emit(l)
			for i in 3:
				await process_frame
	if _party != "":
		var me := String(root.get_node("Session").wallet)
		var ms: Array = [{"w": me if me != "" else "0x" + "0".repeat(40), "n": "you"}]
		var i := 0
		for n in _party.split(",", false):
			i += 1
			ms.append({"w": "0x" + ("%02x" % i).repeat(20), "n": n})  # PREVIEW members: not wallets anyone owns
		cf._on_party({"id": "preview", "qing": "0x" + "0".repeat(40), "members": ms.slice(0, NetParty.MAX)})
		for k in 4:
			await process_frame
	if _chat == "bar":
		cf.hud.bar.open(_chat_text)
	elif _chat == "history":
		cf.hud.feed.toggle_history()
		if _who >= 0 and cf.current and not cf.current.lines.is_empty():
			var l: Dictionary = cf.current.lines[maxi(0, cf.current.lines.size() - 1 - _who)]
			cf.hud.feed.show_who(load("res://scripts/state/chat_lines.gd").key(l))
			var SB = load("res://scripts/state/soul_book.gd")
			var t1 := Time.get_ticks_msec()
			while SB.cached(String(l.get("soul", ""))).is_empty() and Time.get_ticks_msec() - t1 < 90000:
				await process_frame
			print("[shot] who spoke: ", SB.cached(String(l.get("soul", ""))))
			for i in 6:
				await process_frame


## WP 20.7: `/seek <word>` through the chat bar's own verb path, the read waited for, then a line picked and carried up.
func _seek_preview() -> void:
	for i in 60:
		await process_frame
	var said: String = root.get_node("ChatFeed").call("submit", "/seek " + _seek)
	print("[shot] seek: %s" % (said if said != "" else "the view opened"))
	var v: Node = null
	for i in 3000:
		await process_frame
		var layer := root.get_node_or_null("SeekLayer")
		v = layer.get_child(0) if layer and layer.get_child_count() > 0 else null
		if v and bool((v.get("state") as Dictionary).get("done", false)):
			break
	if v == null:
		print("[shot] seek: no view")
		return
	var seek = load("res://scripts/state/seek.gd")
	print("[shot] seek: %s" % seek.result_line(v.get("state")))
	if _seek_pick >= 0:
		v.call("_pick", _seek_pick)
		if _seek_carry:
			v.call("_start_carry")
			for i in int(seek.CARRY_S * 60.0) + 40:
				await process_frame
	for i in 20:
		await process_frame


## WP 23.1: the town's motto. "" = "/motto" through the chat bar's verb path and a real read of this room's 📜 lines;
## "preview" = a made-up room (labelled PREVIEW) run through Motto.replay: the sign over the Room's door and the panel;
## "sign" = that sign alone. Nothing is posted.
func _motto_preview() -> void:
	for i in 60:
		await process_frame
	var M: Script = load("res://scripts/state/motto.gd")
	if _motto == "":
		var said: String = root.get_node("ChatFeed").call("submit", "/motto")
		print("[shot] motto: %s" % (said if said != "" else "the panel opened"))
		for i in 1800:
			await process_frame
			var layer := root.get_node_or_null("MottoLayer")
			var p: Node = layer.get_child(0) if layer and layer.get_child_count() > 0 else null
			if p and not (p.get("read") as Dictionary).is_empty() and not bool(p.get("_busy")):
				print("[shot] motto: %s" % str((p.get("read") as Dictionary).get("result", {}).get("standing", {})))
				break
		for i in 20:
			await process_frame
		return
	var B := int(M.get("FROM_BLOCK"))
	var tx := func(n: int) -> String: return "0x" + ("%064x" % (0xa11ce000 + n))
	var lines := [
		{"tx": tx.call(1), "block": B + 1200, "log_index": 0, "soul": "11", "name": "Sunny", "text": "📜 motto we keep the lamps lit"},
		{"tx": tx.call(2), "block": B + 1800, "log_index": 0, "soul": "12", "name": "Everest92", "text": "📜 aye " + tx.call(1)},
		{"tx": tx.call(3), "block": B + 2400, "log_index": 0, "soul": "13", "name": "PulsePunk", "text": "📜 motto every Su a brick"},
		{"tx": tx.call(4), "block": B + 2600, "log_index": 0, "soul": "14", "name": "Striker", "text": "📜 aye " + tx.call(3)},
		{"tx": tx.call(5), "block": B + 3100, "log_index": 0, "soul": "15", "name": "Entropy", "text": "📜 aye " + tx.call(3)},
		{"tx": tx.call(6), "block": B + 3900, "log_index": 0, "soul": "16", "name": "RatKing", "text": "📜 motto the bog remembers"},
	]
	var hy := {"11": 4200, "12": 900, "13": 2100, "14": 2600, "15": 700, "16": 300}
	var w := {}
	for l in lines:
		w[M.call("key_of", l)] = BigInt.from_int(int(hy[l["soul"]]))
	var r: Dictionary = M.call("replay", lines, w)
	var read := {"ok": true, "head": B + 4000, "lines": lines, "result": r}
	var t: Array = M.call("sign_text", r, true)
	var core = current_scene.get("core") if current_scene else null
	for i in 1200:  # the live read first (it would hang its own sign over this one), then hold it off
		if current_scene == null or not bool(current_scene.get("_motto_busy")):
			break
		await process_frame
	if current_scene:
		current_scene.set("_motto_busy", true)
	if core and core.has_method("set_motto"):
		core.call("set_motto", String(t[0]), String(t[1]) + " · PREVIEW")
	print("[shot] motto PREVIEW: %s · %s" % [t[0], t[1]])
	if _motto == "preview":
		var layer := CanvasLayer.new()
		layer.layer = 96
		layer.name = "MottoLayer"
		var p: Control = load("res://scripts/ui/motto_panel.gd").new()
		layer.add_child(p)
		root.add_child(layer)
		p.call("show_state", String(current_scene.get("territory").get("name", "—")) if current_scene and current_scene.get("territory") is Dictionary else "—", read, "13")
	for i in 20:
		await process_frame


## WP 23.2: your keeping lamps. "" = "/lamps" through the chat bar's verb path and a real read (with --session=);
## "preview" = made-up blocks (labelled PREVIEW), one lamp in each state. Nothing is posted.
## WP 33.1: the houses panel. "" = the real read (/house); "preview" = made-up lines (PREVIEW, nothing read or posted).
func _houses_preview() -> void:
	var HP: Script = load("res://scripts/ui/house_panel.gd")
	if _houses == "":
		var said: String = root.get_node("ChatFeed").call("submit", "/house")
		print("[shot] houses: %s" % (said if said != "" else "the panel opened"))
		for i in 900:
			await process_frame
		return
	var H: Script = load("res://scripts/state/houses.gd")
	var w := "0x18f621662d6a1f23700ea32d146b32195dc33111"
	var lines := [{"wallet": w, "block": 28302700, "log_index": 0, "text": "⚑ house Night Owls"},
		{"wallet": "0x" + "a1".repeat(20), "block": 28302710, "log_index": 0, "text": "⚑ join night owls"},
		{"wallet": "0x" + "a2".repeat(20), "block": 28302720, "log_index": 0, "text": "⚑ join Night Owls"},
		{"wallet": "0x" + "b1".repeat(20), "block": 28302730, "log_index": 0, "text": "⚑ house Moth Choir"},
		{"wallet": "0x" + "b2".repeat(20), "block": 28302740, "log_index": 0, "text": "⚑ join eagle"}]
	var p = HP.call("open_for", self)  # this script is the SceneTree
	p.show_state({"ok": true, "result": H.call("replay", lines), "lines": lines, "head": 28302800, "unread": 0})
	print("[shot] houses: PREVIEW (made-up lines; nothing read or posted)")
	for i in 30:
		await process_frame


func _lamps_preview() -> void:
	for i in 60:
		await process_frame
	var K: Script = load("res://scripts/state/keeping_lamps.gd")
	if _lamps == "":
		var said: String = root.get_node("ChatFeed").call("submit", "/lamps")
		print("[shot] lamps: %s" % (said if said != "" else "the panel opened"))
		for i in 3600:
			await process_frame
			var layer := root.get_node_or_null("KeepingLayer")
			var p: Node = layer.get_child(0) if layer and layer.get_child_count() > 0 else null
			if p and not (p.get("read") as Dictionary).is_empty():
				print("[shot] lamps: %s" % K.call("line", (p.get("read") as Dictionary).get("lamps", {})))
				for l in (p.get("read") as Dictionary).get("lamps", {}).get("lamps", []):
					print("[shot]   %s: %s · %s" % [l["id"], l["state"], l["text"]])
				break
		for i in 20:
			await process_frame
		return
	var D := int(K.get("DAY"))
	var H := 26000000
	var lasts := {"su": {"block": H - 400, "tx": "0x01"}, "room": {"block": H - D * 2}, "beat": {"block": H - D * 5},
		"fuel": {"none_since": H - int(K.get("WINDOW"))}, "fair": {"block": H - D * 12}, "journey": {"none_here": true},
		"motto": {"block": H - D * 4}}
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "KeepingLayer"
	var p: Control = load("res://scripts/ui/keeping_panel.gd").new()
	layer.add_child(p)
	root.add_child(layer)
	p.call("show_state", {"ok": true, "head": H, "lasts": lasts, "lamps": K.call("of", lasts, H)})
	print("[shot] lamps PREVIEW: %s" % K.call("line", K.call("of", lasts, H)))
	for i in 20:
		await process_frame


## WP 20.16: "/nym" through the chat bar's verb path; the round's letters (RandomAcronym at the round's block) and this
## room's answers read for real, then --nym's draft typed into the line (the mirror's hint). Nothing is posted.
func _nym_preview() -> void:
	for i in 60:
		await process_frame
	var said: String = root.get_node("ChatFeed").call("submit", "/nym")
	print("[shot] nym: %s" % (said if said != "" else "the panel opened"))
	var p: Node = null
	for i in 1800:
		await process_frame
		var layer := root.get_node_or_null("NymLayer")
		p = layer.get_child(0) if layer and layer.get_child_count() > 0 else null
		if p and not String((p.get("letters") as Dictionary).get("state", "")) in ["", "reading"] and not bool(p.get("_busy")):
			break
	if p == null:
		print("[shot] nym: no panel")
		return
	if _nym != "":
		p.call("set_draft", _nym)
	print("[shot] nym: round %d · head %d · letters %s · %d answers" % [int(p.get("rnd")), int(p.get("head")), str(p.get("letters")), (p.get("rows") as Array).size()])
	for i in 20:
		await process_frame


## "While you were away" and the alerts (Alerts): waits for the card (read from the chain:
## the baseline at --away-since's block), replays the room's real lines through the mention
## alert, opens the notification panel. Nothing is signed or stored.
func _alerts_preview() -> void:
	var al = root.get_node("Alerts")
	var t0 := Time.get_ticks_msec()
	if _away:
		while al.away_state != "ready" and Time.get_ticks_msec() - t0 < 300000:
			await process_frame
		print("[shot] away card: %s" % al.away_state)
		for line in load("res://scripts/state/away_diff.gd").lines(al.away_card):
			print("[shot]   ", line)
	if _alert_replay > 0:
		var cf = root.get_node("ChatFeed")
		while (cf.current == null or not cf.current.is_loaded()) and Time.get_ticks_msec() - t0 < 300000:
			await process_frame
		while (current_scene == null or current_scene.get("is_built") == false) and Time.get_ticks_msec() - t0 < 300000:
			await process_frame
		print("[shot] room read (%d lines), territory built · %.0f s" % [cf.current.lines.size() if cf.current else -1, (Time.get_ticks_msec() - t0) / 1000.0])
		if cf.current:
			await cf.current.ensure_history(_alert_replay)
			var hits: int = al.replay_lines(_alert_replay)
			print("[shot] replayed %d real lines: %d named %s" % [mini(_alert_replay, cf.current.lines.size()), hits, root.get_node("Session").player.username if root.get_node("Session").player else "—"])
		for i in 3:
			await process_frame  # a toast lives AlertGate.LIFE_S: pass --frames=1 on a slow renderer
	if _radar != "":
		for i in 20:
			await process_frame
		var hud = current_scene.find_child("HudV2", true, false) if current_scene else null
		if hud == null and current_scene:
			for n in current_scene.get_tree().get_nodes_in_group("hud"):
				hud = n
		if hud and hud.radar:
			hud.radar.mode = _radar  # set directly: a tool run never writes the player's radar.cfg
			hud.radar.visible = true
			if _radar == "dysnomia":
				root.get_node("Net").ask_info()
			for i in 60:
				await process_frame
	if _pack != "":
		for i in 240:  # the session's holdings read first
			await process_frame
		var said: String = root.get_node("ChatFeed").call("submit", _pack)
		print("[shot] pack: %s → %s" % [_pack, said if said != "" else "(a panel opened)"])
		for i in 10:
			await process_frame
	if _report:
		for i in 240:  # the session's record and bars read first
			await process_frame
		load("res://scripts/ui/report/report_card_panel.gd").open(root)
		for i in 10:
			await process_frame
	if _journey != "":
		for i in 30:
			await process_frame
		var jp = load("res://scripts/ui/journey/journey_panel.gd").open(root)
		if _journey == "trail":
			await _journey_preview(jp)
		elif _journey == "practice":
			await _journey_practice(jp)
		for i in 10:
			await process_frame
	if _book != "":
		for i in 30:
			await process_frame
		var bp = load("res://scripts/ui/book/specimen_book_panel.gd").open(root)
		bp.set("_page", _book)
		for i in 600:  # the hunt index reads ~940 territories on a worker thread
			await process_frame
			if String(bp.get_script().get("_index_state")) == "ok":
				break
		for i in 10:
			await process_frame
		bp.refresh()
		for i in 10:
			await process_frame
	if _levels:
		for i in 30:
			await process_frame
		var sess = root.get_node("Session")
		if sess.wallet != "":  # the later moves' read (MoveLog, ~15 s) lands after the YUE record
			var waited_from := Time.get_ticks_msec()
			while (sess.moves == null or int(sess.moves.block) < 0) and Time.get_ticks_msec() - waited_from < 90000:
				await process_frame
		load("res://scripts/ui/levels_panel.gd").open(root, "Finish the beginning levels to travel to more territories. (PREVIEW: --levels)")
		for i in 40:
			await process_frame
	if _alert_panel:
		for i in 20:
			await process_frame
		var p = current_scene.find_child("NotificationPanel", true, false) if current_scene else null
		if p:
			p.open()


## WP 15.4: the hall's reaction to its newest real line (replayed: the board ripples, the echoes turn, the plate pulses),
## shot `_hall_react` frames in.
func _hall_react_preview() -> void:
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.get("chat_ctl") == null or (current_scene.chat_ctl.lines as Array).is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	if current_scene == null or not current_scene.has_method("react") or (current_scene.chat_ctl.lines as Array).is_empty():
		print("[shot] hall-react: no lines read (—)")
		return
	for i in 10:
		await process_frame
	current_scene.react(current_scene.chat_ctl.lines[-1])
	print("[shot] hall-react: replayed the newest line, block %d" % int(current_scene.chat_ctl.lines[-1]["block"]))
	for i in _hall_react:
		await process_frame


## WP 20.11: a PREVIEW party of three in this town (you + two members nobody owns), the steps in --errand taken by whoever
## holds them; the tracker's line and /errand's words through the chat bar's verb path. --cel-drop: a PREVIEW cel card
## ahead of you, to the right. Nothing is sent or stored.
func _errand_preview() -> void:
	for i in 40:
		await process_frame
	var net = root.get_node("Net")
	var me := String(root.get_node("Session").wallet)
	me = me.to_lower() if me != "" else "0x" + "0".repeat(40)
	var q := String(root.get_node("GameManager").territory_address).to_lower()
	if _errand != "-":
		var ws := [me, "0x" + "01".repeat(20), "0x" + "02".repeat(20)]  # PREVIEW members: not wallets anyone owns
		var E = load("res://scripts/world/rooms/errand.gd")
		var r: Dictionary = E.roles(q, "preview", ws)
		var ops := {}
		for w in ws:
			ops[w] = []
		for op in _errand.split(",", false):
			for w in r:
				if op in (E.OPS_OF[String(r[w])] as Array):
					(ops[w] as Array).append(op)
		var ms: Array = []
		var names := ["you", "friend", "friend 2"]
		for i in 3:
			ms.append({"w": ws[i], "n": names[i], "ops": ops[ws[i]]})
		net.party = {"id": "preview", "qing": q, "members": ms}
		net.party_changed.emit(net.party)
		if "r1" in _errand.split(","):
			net.route_resume()
		print("[shot] errand: you are the %s · %s" % [String(r.get(me, "—")), E.status_line(E.plan(q, "preview", ws), ops, me)])
		root.get_node("ChatFeed").call("submit", "/errand")
	if _cel_drop and current_scene and current_scene.get("player") is Node3D:
		var pl: Node3D = current_scene.get("player")
		var marks = current_scene.find_child("CelMarks", true, false)
		if marks:
			var fwd := -pl.global_transform.basis.z
			fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
			var at := pl.global_position + fwd * 4.0 + fwd.cross(Vector3.UP) * 1.6  # ahead and to the right: clear of you
			var parent := marks.get_parent() as Node3D
			if parent:
				at -= parent.global_position
			marks.call("_card", {"n": 3, "name": "PREVIEW · cel 3 · Chironex", "x": at.x, "y": at.y, "z": at.z})
			print("[shot] cel-drop: a PREVIEW card at %s" % str(at))
	for i in 60:
		await process_frame


## WP 15.2: a PREVIEW meeting in this territory's room (labelled PREVIEW, nothing posted) at the real head block: the
## beacon on the plaza while "now", the tracker's line and the front door's card otherwise.
func _meeting_preview() -> void:
	for i in 30:
		await process_frame
	var ch = root.get_node("Chain")
	var head: int = await ch.refresh_head()
	if head <= 0:
		print("[shot] meeting: the head block is not read (—); no preview")
		return
	var gm = root.get_node("GameManager")
	var q := String(gm.territory_address).to_lower()
	if q == "":
		var reg = root.get_node("Registry")
		q = String(reg.all()[0]["address"]).to_lower() if reg.count() > 0 else "0x0"
	var off := {"now": 4, "soon": 45, "upcoming": 300}.get(_meeting, 4) as int
	var al = root.get_node("Alerts")
	var m := {"key": "%s@%d" % [q, head + off], "qing": q, "block": head + off, "words": "PREVIEW · tea at the Heart", "by": "friend",
		"posted": head - 12, "tx": "", "place": String(root.get_node("Registry").get_territory(q).get("name", q.left(10)))}
	al.meetings[m["key"]] = m
	al.meetings_changed.emit()
	var b = current_scene.find_child("MeetingBeacon", true, false) if current_scene else null
	if b and b.has_method("refresh"):
		b.refresh()
	var hud = current_scene.get("hud") if current_scene else null
	var tr = hud.get("tracker") if hud else null
	if tr and tr.has_method("_show_meeting"):
		tr._show_meeting()
	for i in 20:
		await process_frame


## WP 15.1: PREVIEW notes of each alert kind (labelled so; nothing read or raised), under the bell with their one
## button (panel), or the newest as a toast with its action line (toast). Here = this territory; elsewhere = another.
func _note_actions_preview() -> void:
	for i in 40:
		await process_frame
	var reg = root.get_node("Registry")
	var inv = root.get_node("Invites")
	var gm = root.get_node("GameManager")
	var here := String(gm.territory_address)
	var other := ""
	for t in reg.all():
		if String(t.get("address", "")) != here:
			other = String(t["address"])
			break
	var nm := func(q: String) -> String: return String(reg.get_territory(q).get("name", q.left(10)))
	var notes := [
		["world", "PREVIEW · WORLD is deployed at 0x1111…1111 · verified on-chain (World watch, block —).", {}, ""],
		["crown", "PREVIEW · Lead lost at %s · someone passed you (YUE.Bar of known players, block —)" % nm.call(other), {"to": "qing", "qing": other}, nm.call(other)],
		["arrive", "PREVIEW · a friend arrived at %s" % nm.call(here), {"to": "qing", "qing": here}, nm.call(here)],
		["mention", "PREVIEW · a friend at %s: \"see you at the Heart\"" % nm.call(other), {"to": "line", "qing": other, "key": "preview", "block": 1}, nm.call(other)],
	]
	for n in notes:
		inv.add_note(n[0], n[1], "", {"alerts": true, "go": n[2], "place": n[3]})
	var al = root.get_node("Alerts")
	if _note_actions == "toast":
		var gate = load("res://scripts/state/alert_gate.gd").new()
		var k := 0
		for n in notes.slice(1):
			k += 1
			var r = gate.push({"kind": n[0], "group": n[0], "text": n[1], "go": n[2], "place": n[3]}, k * 100.0)
			var t: Dictionary = r["toast"]
			t["id"] = 9000 + k
			al.overlay.show_toast(t)
		for id in al.overlay._toasts:
			al.overlay._toasts[id]["until"] = 1.0e12  # the shot is slower than a toast's life
	else:
		var p = current_scene.find_child("NotificationPanel", true, false) if current_scene else null
		if p:
			p.open()
	for i in 20:
		await process_frame


## The Telegram bridge (NetTg): waits for the game server's Telegram lines (a server with
## TELEGRAM_* pointed at tools/tg_mock.gd), then shows them in the chat dock's Telegram tab
## (dock), its history (history), the bar in Telegram mode (bar, --tg-text=…; needs --net-key
## to be signed in) or just lets the pub's TV draw them (tv). Nothing is sent.
func _tg_preview() -> void:
	var net = root.get_node("Net")
	var cf = root.get_node("ChatFeed")
	var t0 := Time.get_ticks_msec()
	while (net.tg_lines.size() < 3 or (_tg == "bar" and not net.can_telegram())) and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	print("[shot] telegram: %d lines, signed in: %s" % [net.tg_lines.size(), net.can_telegram()])
	for i in 20:
		await process_frame
	if _tg == "tv":
		return
	cf.hud.feed.set_source("telegram")
	if _tg == "history":
		cf.hud.feed.toggle_history()
	elif _tg == "bar":
		cf.set_mode("telegram")
		cf.hud.bar.open(_tg_text)
	for i in 10:
		await process_frame


## The activity feed (Net.activity): waits for `_activity` lines from the server and the
## chain (bots make them: tools/net_bot.gd), and for remote players' name tags to be read.
func _activity_preview() -> void:
	var net = root.get_node("Net")
	var t0 := Time.get_ticks_msec()
	while net.activity.items.size() < _activity and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 20000:
		var reading := false
		for p in net.client.peers.values():
			if String(p.get("wallet", "")) != "" and String(net.names.record(String(p["wallet"])).get("state", "reading")) == "reading":
				reading = true
		if not reading:
			break
		await process_frame
	print("[shot] activity: %d lines" % net.activity.items.size())
	for it in net.activity.items:
		print("[shot]   ", it["text"])
	var pres = current_scene.find_child("NetPresence", true, false) if current_scene else null
	if pres:
		for r in pres.remotes.values():
			print("[shot]   tag: ", r.tag_text())
	var feed = current_scene.find_child("ActivityFeed", true, false) if current_scene else null
	if feed:
		feed.replay_recent()  # lines that arrived a minute apart, on one frame (each is a real event)


## Game invites over a game server (Invites): waits for the bot's invite, then
## shows the panel, or accepts and follows the walk to the table, or plays the
## game out and opens the panel over the table with the wager line.
## WP 27.1: Use at the engine house's throttle stand with the game server's ghosts: the choice; with "play", the first
## ghost picked and the run played on the demo's hands (fast: a ghost never waits), handed in, the server's word shown.
func _ghost_preview() -> void:
	var net = root.get_node("Net")
	net.start()
	var t0 := Time.get_ticks_msec()
	while not (net.ghosts_here() and net.client.wallet != "") and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	print("[shot] ghosts here: %s, signed in: %s" % [str(net.ghosts_here()), net.client.wallet])
	if not current_scene.has_method("_engine_stand"):
		return
	current_scene._engine_stand()
	var tc = null
	while tc == null and Time.get_ticks_msec() - t0 < 40000:
		tc = load("res://scripts/ui/ticket_choice.gd").current()
		await process_frame
	print("[shot] ghost choice: %s" % ("open, %d buttons" % tc.buttons.size() if tc else "none (no ghosts kept)"))
	if tc == null or _ghost_shot == "choice":
		await create_timer(1.0).timeout
		return
	tc.buttons[1].pressed.emit()
	var ep = null
	while ep == null and Time.get_ticks_msec() - t0 < 60000:
		for ch in root.get_children():
			if ch is CanvasLayer and ch.get("gp") != null:
				ep = ch
		await process_frame
	if ep == null:
		print("[shot] ghost: no run opened")
		return
	ep.auto_key = true
	while not ep.run.finished:
		ep.run.tick(1.0 / 60.0, ep._my_code, func(_b): pass)
	while ep.gp.result.is_empty() and ep.gp.sent in ["", "sent"] and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	for i in 20:
		await process_frame
	print("[shot] ghost run: final %s · %s" % [str(ep.run.final_args), ep.gp.verdict()])


func _invite_preview() -> void:
	var inv = root.get_node("Invites")
	var t0 := Time.get_ticks_msec()
	var pending := ""
	while pending == "" and Time.get_ticks_msec() - t0 < 120000:
		for i in inv.invites.values():
			if i["state"] == "pending" and i["to"] == inv.me():
				pending = String(i["id"])
		await process_frame
	print("[shot] invite: ", pending if pending != "" else "none arrived")
	if pending == "":
		return
	if _invite == "panel":
		for i in 30:
			await process_frame
		var p = current_scene.find_child("NotificationPanel", true, false) if current_scene else null
		if p:
			p.open()
		await create_timer(2.0).timeout  # the online list answers
		return
	inv.answer(pending, "accept")
	var mid := ""
	while mid == "" and Time.get_ticks_msec() - t0 < 120000:
		mid = String(inv.invites[pending].get("match", ""))
		await process_frame
	if _invite == "engine2":  # WP 26.3b: the warp to the territory, the engine house opens, the run (the demo's hands here)
		var ep = null
		while Time.get_ticks_msec() - t0 < 280000:
			ep = root.find_child("EngineRoomPlay*", true, false)
			if ep == null:
				for ch in root.get_children():
					if ch is CanvasLayer and ch.get("run") != null and ch.get("house") != null:
						ep = ch
			if ep != null and is_instance_valid(ep) and ep.get("run") != null:
				ep.auto_key = true
				if ep.run.finished and ep.get("_final_sent") and String(inv.match_dict(mid).get("status", "")) == "over":
					break
			await process_frame
		if ep != null and is_instance_valid(ep) and ep.get("run") != null:
			var m4: Dictionary = inv.match_dict(mid)
			print("[shot] engine2: me %d, tick %d, %s mJ, final %s, match %s %s" % [ep.me, ep.run.sim.t, ep.run.sim.score_mj(), str(ep.run.final_args),
				String(m4.get("status", "")), str(m4.get("events", []).slice(-1))])
		else:
			print("[shot] engine2: no run")
		return
	if _invite == "dance2":  # WP 26.5: through the Void's door, the walk to the line, the dance (the demo's feet here)
		var dp2 = null
		while Time.get_ticks_msec() - t0 < 840000:
			dp2 = current_scene.get("_dance") if current_scene else null
			if dp2 != null and is_instance_valid(dp2) and dp2.get("run") != null:
				dp2.auto_key = true
				if dp2.run.finished and dp2.get("_final_sent") and String(inv.match_dict(mid).get("status", "")) == "over":
					break
			await process_frame
		if dp2 != null and is_instance_valid(dp2) and dp2.get("run") != null:
			var m6: Dictionary = inv.match_dict(mid)
			print("[shot] dance2: me %d, %d points, %s, final %s, match %s %s" % [dp2.me, dp2.run.sim.score(), str(dp2.run.sim.counts),
				str(dp2.run.final_args), String(m6.get("status", "")), str(m6.get("events", []).slice(-1))])
		else:
			print("[shot] dance2: no run")
		return
	if _invite == "bars":  # WP 26.9: the walk to the card table, seated for the Bars Duel; this side picks its card's longer tower
		var bs = null
		while Time.get_ticks_msec() - t0 < 150000:
			bs = current_scene.get("bars_seat") if current_scene else null
			if bs != null and bs.is_active() and bs.seat.is_inside():
				break
			await process_frame
		print("[shot] bars: seated ", bs != null and bs.is_active(), " mode ", bs.mode if bs else "—", " match ", mid)
		var mb: Dictionary = inv.match_dict(mid)
		if mb.get("status") == "confirm":
			inv.confirm_stake(mid, true)
		var me_b: int = (mb.get("players", []) as Array).find(inv.me())
		while Time.get_ticks_msec() - t0 < 260000 and mb.get("status") != "over":
			var gb = mb.get("game")
			if bs and gb != null and gb.get("dealt") and not gb.over() and int(gb.turn) == me_b and bs._my_pick():
				bs._act(bs.house_pick(gb.card_of(me_b)))
			await create_timer(0.3).timeout
		var gl = mb.get("game")
		print("[shot] bars: %s · %s · %s" % [String(mb.get("status", "")), gl.why if gl else "—", str(mb.get("events", []).slice(-1))])
		await create_timer(3.0).timeout
		return
	if _invite == "moniac2":  # WP 26.4: through the Void's door, the deck opens, the run (the demo's hands here)
		var mp = null
		while Time.get_ticks_msec() - t0 < 840000:  # 120 s of play, at lavapipe's pace
			mp = current_scene.get("_moniac") if current_scene else null
			if mp != null and is_instance_valid(mp) and mp.get("run") != null:
				mp.auto_key = true
				if mp.run.finished and mp.get("_final_sent") and String(inv.match_dict(mid).get("status", "")) == "over":
					break
			await process_frame
		if mp != null and is_instance_valid(mp) and mp.get("run") != null:
			var m5: Dictionary = inv.match_dict(mid)
			print("[shot] moniac2: me %d, tick %d, held %d s, final %s, match %s %s" % [mp.me, mp.run.sim.t, mp.run.sim.held / 10, str(mp.run.final_args),
				String(m5.get("status", "")), str(m5.get("events", []).slice(-1))])
		else:
			print("[shot] moniac2: no run")
		return
	if _invite == "dust":  # WP 26.2: through the Void's door, the walk to the lectern, then the battle (the demo's keys here)
		var dp = null
		while Time.get_ticks_msec() - t0 < 240000:
			dp = current_scene.get("_dust") if current_scene else null
			if dp != null and is_instance_valid(dp):
				dp.auto_key = true
				if dp.run != null and dp.run.finished and dp.get("_final_sent"):
					var m2: Dictionary = inv.match_dict(mid)
					if String(m2.get("status", "")) == "over":
						break
			await process_frame
		if dp != null and is_instance_valid(dp) and dp.run != null:
			var m3: Dictionary = inv.match_dict(mid)
			print("[shot] dust: step %d, me %d, winner %s, final %s, match %s %s" % [dp.run.ls.step, dp.me, dp.run.arena.winner, str(dp.run.final_args),
				String(m3.get("status", "")), str(m3.get("events", []).slice(-2))])
		else:
			print("[shot] dust: no battle")
		return
	if _invite == "ssang":  # WP 23.4: the overlay opens after the walk in; this side's key is her demo's (a picture)
		var pnl = null
		while Time.get_ticks_msec() - t0 < 200000:
			pnl = current_scene.get("ssang_panel") if current_scene else null
			if pnl != null and is_instance_valid(pnl) and pnl.run != null:
				pnl.auto_key = true
				if pnl.run.ls.step > 600 or pnl.run.finished:
					break
			await process_frame
		if pnl != null and is_instance_valid(pnl) and pnl.run != null:
			print("[shot] ssang: step %d, role %s, pts %s, stalled %.1f s" % [pnl.run.ls.step, pnl.run.role(), str(pnl.run.game.match_.pts), pnl.run.stalled_s])
		else:
			print("[shot] ssang: no overlay")
		return
	# the walk through the door, then seated
	var seat = null
	while Time.get_ticks_msec() - t0 < 150000:
		seat = current_scene.get("seat") if current_scene else null
		if seat and seat.is_inside():
			break
		await process_frame
	print("[shot] seated: ", seat != null and seat.is_inside(), " match ", mid)
	var m: Dictionary = inv.match_dict(mid)
	if _invite == "seated" or _invite == "play":
		if m.get("status") == "confirm":
			inv.confirm_stake(mid, true)
		# the bot (player 0) breaks: wait for its shot to be replayed here, and catch it rolling
		while Time.get_ticks_msec() - t0 < 150000 and not m.has("last_shot") and int(m.get("moves", 0)) < 3:
			await process_frame
		if _invite == "play":
			# then this side's turn: a shot from the seat (PoolSeat → the server → both tables)
			var me: int = (m["players"] as Array).find(inv.me())
			var ps = current_scene.get("pool_seat")
			while Time.get_ticks_msec() - t0 < 200000 and not (m.get("status") == "playing" and int(m["game"].turn) == me and ps.state == "aim" and ps.mode == "play"):
				await process_frame
			var before := int(m.get("moves", 0))
			ps.charge = 0.55
			ps._release()
			print("[shot] my shot sent: ", ps.seat.status.text)
			while Time.get_ticks_msec() - t0 < 220000 and int(m.get("moves", 0)) == before:
				await process_frame
			print("[shot] replayed: ", m["events"][-1] if not m["events"].is_empty() else "—")
		await create_timer(0.9).timeout
		return
	if m.get("status") == "confirm":
		inv.confirm_stake(mid, true)
	var me: int = (m["players"] as Array).find(inv.me())
	var stood := false
	while Time.get_ticks_msec() - t0 < 200000 and m.get("status") != "over":
		var d = m.get("game")
		if not stood and m.get("status") == "playing" and d != null and d.get("dealt") and int(d.turn) == me:
			stood = true
			inv.send_move(mid, "stand")
		await process_frame
	print("[shot] over: ", m.get("status"), " winner ", m.get("winner"))
	await create_timer(3.0).timeout
	while Time.get_ticks_msec() - t0 < 240000 and m.get("paid") == null and String(m.get("check_note", "")) == "":
		await process_frame  # the wager's chain check (the end block, then the Transfer logs)
	print("[shot] wager: paid=", m.get("paid"), " end block ", m.get("end_block"), " ", m.get("check_note", ""))
	var p = current_scene.find_child("NotificationPanel", true, false) if current_scene else null
	if p:
		p.open()
	await create_timer(1.5).timeout


## A PREVIEW journey for the panel's picture: the first route suggested from here, stamped by three real recent blocks
## (their hashes decide the roads); the txs are zeros and the cards are made up for the picture. Nothing is kept.
## Phase 9's views for their screenshot review (REWORK_PLAN §6.6).
func _phase9_preview() -> void:
	for i in 40:
		await process_frame
	var sc = current_scene
	if _guide != "" and sc and sc.get("guide") != null:
		if not sc.guide.visible:
			sc.guide.toggle()
		sc.guide.set_page(_guide)
		var t0 := Time.get_ticks_msec()
		while _guide == "cascade" and String(sc.guide.get("_cascade").get("error", "")) == "reading…" and Time.get_ticks_msec() - t0 < 90000:
			await process_frame
		while _guide == "notes" and (sc.guide.get("_root") as Dictionary).is_empty() and Time.get_ticks_msec() - t0 < 30000:
			await process_frame  # the head block's stateRoot (CodexNotes)
		for i in 20:
			await process_frame
		if _scroll > 0:  # --scroll=<px>: further down the page
			(sc.guide.get("_scroll") as ScrollContainer).scroll_vertical = _scroll
			for i in 10:
				await process_frame
	if _rings and sc and sc.get("_rings") != null:
		sc._rings.toggle()
		for i in 30:
			await process_frame
	if _cipher > -2 and sc and sc.get("_cipher") != null:
		sc._cipher.open_for(sc.territory)
		if _cipher >= 0:
			sc._cipher.guess(_cipher)
		for i in 10:
			await process_frame
	if _lever and sc and sc.get("actions") != null:
		var acts = sc.actions
		var ses = root.get_node("Session")
		var ps = ses.player
		var q := String(root.get_node("GameManager").territory_address).to_lower()
		var chain = root.get_node("Chain")
		var head: Dictionary = await chain.rpc.block_number()
		var hb: int = int(head.get("block", -1)) if head.get("ok", false) else -1
		var bars = ses.bars.get(q, [])
		var hy = bars[0] if bars is Array and bars.size() >= 2 else PackedInt64Array()
		var ep = bars[1] if bars is Array and bars.size() >= 2 else PackedInt64Array()
		var BL = load("res://scripts/state/bar_lever.gd")
		var fx: Array = await BL.read_fornax(String(ses.wallet), String(ps.lau) if ps else "", q, hb) if hb > 0 else [PackedInt64Array(), PackedInt64Array()]
		acts._open_action("PREVIEW · why your bars moved")
		var lines: PackedStringArray = BL.card(String(sc.territory.get("name", "")), hb, [PackedInt64Array(), hy], [PackedInt64Array(), ep], fx[0], fx[1])
		lines.append("PREVIEW (--lever): no Su was made; 'before' is unread (—), 'after' is your bars here now; both Fornax balances are real reads at that block.")
		acts.action.set_body("\n".join(lines))
		for i in 10:
			await process_frame
	if _alias != "":
		var TA = load("res://scripts/state/token_alias.gd")
		TA.path = "user://screenshot_token_aliases.cfg"  # a scratch file: the player's aliases are never touched
		var t0 := Time.get_ticks_msec()
		var sp = null
		while sp == null and Time.get_ticks_msec() - t0 < 90000:
			for n in root.find_children("*", "", true, false):
				if n.has_method("_set_alias") and n.visible and not (n.get("board") as Dictionary).is_empty() and int(n.get("_sel")) >= 0:
					sp = n
					break
			await process_frame
		if sp:
			sp._alias.text = _alias
			sp._set_alias()
			for i in 10:
				await process_frame
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TA.path))
	if _lau_alias != "":
		var t2 := Time.get_ticks_msec()
		var sp2 = null
		while sp2 == null and Time.get_ticks_msec() - t2 < 90000:
			for n in root.find_children("*", "", true, false):
				if n.has_method("preview_lau_alias") and n.visible and not (n.get("board") as Dictionary).is_empty() and int(n.get("_sel")) >= 0:
					sp2 = n
					break
			await process_frame
		if sp2:
			sp2.preview_lau_alias(_lau_alias)
			for i in 10:
				await process_frame


## A PREVIEW practice journey: the first suggested route, its first two stops "reached" at real blocks (their real hashes
## decide the road), the house's real hand. Nothing kept.
func _journey_practice(jp) -> void:
	var gm = root.get_node("GameManager")
	var reg = root.get_node("Registry")
	var here := String(gm.territory_address).to_lower()
	var J = load("res://scripts/games/journey/journey.gd")
	var rows: Array = []
	for q in reg.all():
		rows.append({"address": String(q["address"]).to_lower(), "name": String(q.get("name", "")), "yi": J.yi_of(q), "tier": -1})
	var routes: Array = J.suggest({"address": here, "yi": J.yi_of(reg.get_territory(here))}, rows, 5, 1)
	if routes.is_empty():
		return
	var chain = root.get_node("Chain")
	var head: Dictionary = await chain.rpc.block_number()
	var hb: int = int(head.get("block", 0)) if head.get("ok", false) else 0
	if hb <= 0:
		return
	var j: Dictionary = J.plan("", routes[0]["stops"], hb - 300, true)
	for i in 2:
		var b := hb - 300 + i * 120
		var blk: Dictionary = await chain.rpc.get_block(b)
		var bh := String((blk.get("result", {}) as Dictionary).get("hash", "")) if blk.get("ok", false) and blk.get("result") is Dictionary else ""
		var r: Dictionary = J.arrive(j, j["stops"][i]["qing"], b, bh)
		if not r["ok"]:
			break
		j = r["journey"]
	j["_deck"] = J.practice_hand(j, jp._house())
	jp.preview(j, "PREVIEW (--journey=practice): the route, the blocks, their hashes and the house's cards are real; the arrivals are this picture's. Nothing is kept or posted.")


func _journey_preview(jp) -> void:
	var gm = root.get_node("GameManager")
	var reg = root.get_node("Registry")
	var here := String(gm.territory_address).to_lower()
	var J = load("res://scripts/games/journey/journey.gd")
	var rows: Array = []
	for q in reg.all():
		rows.append({"address": String(q["address"]).to_lower(), "name": String(q.get("name", "")), "yi": J.yi_of(q), "tier": -1})
	var routes: Array = J.suggest({"address": here, "yi": J.yi_of(reg.get_territory(here))}, rows, 5, 1)
	if routes.is_empty():
		return
	var chain = root.get_node("Chain")
	var head: Dictionary = await chain.rpc.block_number()
	var hb: int = int(head.get("block", 0)) if head.get("ok", false) else 0
	if hb <= 0:
		return
	var j: Dictionary = J.plan("0x" + "0".repeat(40), routes[0]["stops"], hb - 400)
	var deck: Array = []
	for i in 6:
		deck.append({"qing": String(rows[i * 7]["address"]), "name": String(rows[i * 7]["name"]), "floors": [3 + i * 2, 12 - i],
			"block": hb, "owner": "you"})
	j["_deck"] = deck
	for i in 3:
		var b := hb - 300 + i * 100
		var blk: Dictionary = await chain.rpc.get_block(b)
		var bh := String((blk.get("result", {}) as Dictionary).get("hash", "")) if blk.get("ok", false) and blk.get("result") is Dictionary else ""
		if bh == "":
			break
		var r: Dictionary = J.stamp(j, j["stops"][i]["qing"], "0x" + "%064x" % (i + 1), b, bh)
		if not r["ok"]:
			break
		j = r["journey"]
		j["_deck"] = deck
		if i == 0:
			var e: Dictionary = J.event(j, 0)
			if int(e.get("stat", -1)) >= 0:
				var f: Dictionary = J.face(j, 0, J.best_card(j, 0, deck))
				if f["ok"]:
					j = f["journey"]
					j["_deck"] = deck
	jp.preview(j, "PREVIEW (--journey=trail): the route is real, the stamps' blocks and hashes are real chain blocks, the txs and cards are made up for this picture; nothing is kept or posted.")
