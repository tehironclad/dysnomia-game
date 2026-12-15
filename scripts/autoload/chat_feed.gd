extends Node
## Autoload "ChatFeed": QING chat from anywhere in the territory.
##
## - Keeps the current territory's room live (a RoomFeed, shared with the hall,
##   the arcade/pub tables and Phenomena through feed_for), across scene
##   changes: the feed keeps running in the arcade, the pub and the fair.
## - Owns the HUD overlay (ChatHud: the chat bar, T; the feed; the history, Y).
## - Posts room lines through the write pipeline: identity and door checks,
##   simulate (eth_call from the wallet) → sign → receipt verified from the
##   chain → the line read back from that block's logs → YUE.Bar(QING) re-read
##   at block − 1 and block. Lines typed while one is signing queue, and go
##   together as one transaction (ChatOutbox).
## - Free mode: when an autoload "Net" exists (the presence server), "say"
##   sends through Net.send_chat (free, not on chain) and Net.chat_received
##   lines join the feed tagged "say". Net is only looked up at runtime.
## - World hooks: `bubble(line)` for every new line, `bubble_for(wallet)` the
##   node a speaker's bubble floats over (register_speaker), or null.

signal outbox_changed
signal current_changed(feed: RoomFeed)
signal bubble(line: Dictionary)
signal posted(lines: Array, res: Dictionary)
signal mode_changed(mode: String)
signal note_changed

const HISTORY := 60
const FEED_SCENES := [Travel.TERRITORY_SCENE, Travel.ARCADE_SCENE, Travel.PUB_SCENE]

var feeds := {}  # qing → RoomFeed
var current: RoomFeed
var outbox := ChatOutbox.new()
var draft := ChatDraft.new()
var mode := "post"  # post | say (say only when Net exists)
var omega: Fact = Fact.loading("⌊Fornax(QING) / QING.Entropy()⌋")
var gas_note := ""  # eth_estimateGas for one line, from the session's wallet
var last_room: RoomState
var hud: CanvasLayer
var _speakers := {}  # wallet → WeakRef(Node3D)
var _scene: Node
var _pumping := false
var _batch: Array = []
var _label := ""
var _net_bound := false
var _gas_for := ""
## The room's verbs (WP 13.5, RoomVerbs): the scene in play sets its place and a handler (verb, noun) -> "" done | why.
## A line starting with "/" is a verb, never posted.
var verb_place := ""
var verb_handler := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	outbox.changed.connect(func(): outbox_changed.emit())
	Wallet.tx_stage.connect(_on_stage)
	(func() -> void:
		hud = load("res://scripts/ui/chat_hud.gd").new()
		hud.name = "ChatHud"
		add_child(hud)).call_deferred()
	var t := Timer.new()
	t.wait_time = 0.25
	t.timeout.connect(_watch_scene)
	add_child(t)
	t.start()


# --- Feeds -----------------------------------------------------------------------

## The shared live feed of a room (created on first use), with at least
## `history` lines of history loading.
func feed_for(qing: String, territory: Dictionary = {}, history: int = HISTORY) -> RoomFeed:
	qing = qing.to_lower()
	var f: RoomFeed = feeds.get(qing)
	if f == null or not is_instance_valid(f):
		f = RoomFeed.new()
		var t := territory if not territory.is_empty() else Registry.get_territory(qing)
		if t.is_empty():
			t = {"address": qing}
		f.setup("room", t)
		add_child(f)
		feeds[qing] = f
		f.arrived.connect(_on_arrived.bind(f))
	f.ensure_history(history)
	return f


## Makes `qing` the current room (the HUD shows it); other rooms' feeds stop.
func follow(qing: String) -> void:
	qing = qing.to_lower()
	if qing == "" or Registry.get_territory(qing).is_empty():
		return
	if current and is_instance_valid(current) and current.qing == qing:
		return
	current = feed_for(qing)
	for k in feeds.keys():
		if k != qing:
			(feeds[k] as Node).queue_free()
			feeds.erase(k)
	current_changed.emit(current)
	measure_gas()


func _watch_scene() -> void:
	var s := get_tree().current_scene
	if s == _scene:
		return
	_scene = s
	_bind_net()
	if not verb_handler.is_valid():
		verb_place = ""  # the scene that set it is gone
		_dj_here()
	if s == null:
		return
	if s.scene_file_path in FEED_SCENES and GameManager.territory_address != "":
		follow(GameManager.territory_address)
	if hud and hud.has_method("on_scene"):
		hud.on_scene(s)


## Whether the HUD feed belongs on screen in this scene right now.
func feed_visible() -> bool:
	var s := get_tree().current_scene
	if s == null or not (s.scene_file_path in FEED_SCENES):
		return false
	var vm = s.get("view_mode")
	if vm is String and vm != "" and vm != "hud" and vm != "chat":
		return false
	if s.has_method("_any_open") and s.call("_any_open"):
		return false  # a cabinet dive, a table seat or a panel has the screen
	return true


## The chat bar works where the scene does not take T itself (places open
## their own panel with T).
func bar_allowed() -> bool:
	var s := get_tree().current_scene
	if s == null or s.scene_file_path != Travel.TERRITORY_SCENE or not feed_visible():
		return false
	var acts = s.get("actions")
	return not (acts != null and acts.has_method("is_open") and acts.is_open())  # a move's panel has the keys


func stats() -> Dictionary:
	if current == null or not is_instance_valid(current):
		return {"count": 0, "floor": false, "from_block": -1, "speakers": []}
	return ChatLines.day_stats(current.lines, current.head_seen, current.capped)


func _on_arrived(fresh: Array, f: RoomFeed) -> void:
	if f != current:
		return
	# Resolve the speakers' wallets (tx.from) first, so bubble_for can find them.
	await f.resolve_wallets(fresh)
	for l in fresh:
		bubble.emit(l)


# --- Free mode (Net) ---------------------------------------------------------------

func net() -> Node:
	return get_node_or_null("/root/Net")


func can_say() -> bool:
	var n := net()
	return n != null and n.has_method("send_chat")


func _bind_net() -> void:
	var n := net()
	if n == null or _net_bound:
		return
	if n.has_signal("chat_received"):
		n.connect("chat_received", _on_net_chat)
		_net_bound = true
	if n.has_signal("party_changed"):
		n.connect("party_changed", _on_party)
	if n.has_signal("telegram_changed"):
		n.connect("telegram_changed", func():
			if mode == "telegram" and not can_telegram_mode():
				set_mode("post")  # the server went, or stopped bridging: quietly back
			else:
				note_changed.emit())


## Your party changed (NetParty, her 3-Kid Coop): the dock's row redraws, and the room's chat says who arrived with you or
## went on alone, as a free line on this machine (never posted, never on chain).
signal party_changed(party: Dictionary)
var party := {}


func _on_party(pt: Dictionary) -> void:
	var me := String(Session.wallet)
	var t := NetParty.change_text(party, pt, me)
	var mt := NetParty.mark_text(party, pt, me)
	party = pt
	for line in [t, mt]:
		if line != "" and current:
			current.add_say(ChatLines.say_line("", "🐻 party", line, Time.get_ticks_msec()))
	party_changed.emit(pt)


func _on_net_chat(wallet, uname, text, world_pos = null) -> void:
	var w := String(wallet).to_lower()
	if w != "" and w == Session.wallet and _said_recently(String(text)):
		return  # our own line coming back: already shown
	var l := ChatLines.say_line(w, String(uname), String(text), Time.get_ticks_msec())
	if world_pos is Vector3:
		l["world_pos"] = world_pos
	if current and is_instance_valid(current):
		current.add_say(l)


var _my_says: Array = []  # [{text, ms}]


func _said_recently(text: String) -> bool:
	var now := Time.get_ticks_msec()
	for s in _my_says:
		if s["text"] == text and now - int(s["ms"]) < 10000:
			return true
	return false


## The server bridges a Telegram group (Net.telegram_available): the bar offers a
## Telegram mode (signed-in players write; a guest is shown the sign-in steps).
func can_telegram_mode() -> bool:
	var n := net()
	return n != null and n.has_method("telegram_available") and n.telegram_available()


## The bar's modes in Tab order: say (free) · telegram (free, when bridged) · post (on chain).
func modes() -> Array:
	var m: Array = []
	if can_say():
		m.append("say")
	if can_telegram_mode():
		m.append("telegram")
	m.append("post")
	return m


func set_mode(m: String) -> void:
	mode = m if m in modes() else "post"
	mode_changed.emit(mode)


func toggle_mode() -> void:
	var ms := modes()
	set_mode(ms[(ms.find(mode) + 1) % ms.size()])


## What posting does here, for the bar.
func post_note() -> String:
	var om := "Ω —"
	if omega.has_value():
		var o := BigInt.coerce(omega.value)
		om = "Ω = 0 here: no Hypobar" if BigInt.is_zero(o) else "+Ω %s Hypobar to your bar here" % TokenFormat.group(BigInt.to_decimal(o))
	return "POST · on chain · %s · 1 wallet approval%s" % [om, (" · " + gas_note) if gas_note != "" else ""]


func say_note() -> String:
	return "SAY · free · not on chain (presence server) · adds nothing to the territory"


func telegram_note() -> String:
	var n := net()
	if n != null and n.has_method("can_telegram") and not n.can_telegram():
		return "TELEGRAM · %s · read-only until you sign in to the game server (one free signature, not a transaction): Enter shows the steps" % NetTg.GROUP
	return "TELEGRAM · free · not on chain · to %s on Telegram as \"you (in game)\" · links and @mentions are defanged · 1 line / 10 s" % NetTg.GROUP


## The steps to write to Telegram (a guest: connect a wallet, sign in to the server).
func show_telegram_access() -> void:
	var host := get_tree().current_scene
	if host != null:
		AccessSteps.popup(host, "telegram", {})


# --- Sending ---------------------------------------------------------------------------

## Sends a line in the current mode. Returns "" or why nothing was sent (the
## text stays in the bar then).
func submit(text: String) -> String:
	var lead := text.strip_edges()
	if lead.begins_with("/") or lead.begins_with(">"):  # her prompt sign (WP 17.1): a verb, never posted
		return run_verb(text)
	var why := ChatDraft.reject_reason(text)
	if why == "empty":
		return "Nothing to send."
	if why != "":
		return why.capitalize() + "."
	text = text.strip_edges()
	if mode == "telegram" and can_telegram_mode():
		var r: String = net().call("send_telegram", text)
		if r == "guest":
			show_telegram_access()
			return "Sign in to the game server first (a free signature, not a transaction): the steps are open."
		if r != "":
			return r
		draft.remember(text)
		return ""
	if mode == "say" and can_say():
		draft.remember(text)
		net().call("send_chat", text)
		_my_says.append({"text": text, "ms": Time.get_ticks_msec()})
		if _my_says.size() > 8:
			_my_says.pop_front()
		var nm := Session.player.username if Session.player != null else ""
		if current:
			current.add_say(ChatLines.say_line(Session.wallet, nm if nm != "" else "you", text, Time.get_ticks_msec()))
		return ""
	if current == null:
		return "No room here: — (the territory is not known)."
	draft.remember(text)
	outbox.add(text, current.qing)
	_pump()
	return ""


## A typed verb ("/su", "/go void"): the room's own table (RoomVerbs). "" when done (the bar closes), else why not. The
## panels everyone has (journey, card, history) open here; the rest go to the scene's handler. Nothing is posted.
func _growl(id: String) -> void:
	var why: String = await GrowlPanel.growl_once(get_tree(), id)
	if why != "":
		bear_say([why])
	else:
		var t := String(GrowlLessons.LESSONS[GrowlLessons.index_of(id)]["title"])
		bear_say(["(your bear growls the %s, as you tuned it%s)" % [t, ", aloud: everyone near hears it" if GrowlPanel.last_aloud == "" else
			". " + GrowlPanel.last_aloud]])


func _watch_first(id: String) -> void:
	var why: String = await SsangNetPanel.watch_in(get_tree(), id)
	if why != "":
		Invites.add_note("refused", "Couldn't watch #%s: %s" % [id, why], id)


## WP 27.3: "/wait" = who waits here and where you wait; "/wait <game>" = wait there (or join who waits); "/wait stop".
func run_wait(arg: String) -> String:
	var here := String(GameManager.territory_address).to_lower()
	if here == "":
		return "The open seat is a town's: go to a territory first."
	var mine: Array = Invites.waiting_games(here)
	if arg == "" or arg == "?":
		var lines: Array = []
		for r in Invites.open_seats.get(here, []):
			lines.append(NetWatch.open_words(r, "you" if String(r["w"]) == Invites.me() else Invites.name_of(String(r["w"]))))
		if lines.is_empty():
			lines.append("Nobody waits for a partner here now." if Invites.open_seat_here() else "—  this game server doesn't pair players at a free table.")
		lines.append("/wait pool | cards | bars | ssang | dust | engine | moniac | dance: wait for a partner there (or join who waits); /wait stop.")
		return "\n".join(lines)
	if arg == "stop" or arg == "off":
		if mine.is_empty():
			return "You aren't waiting anywhere here."
		for g in mine:
			Invites.stop_waiting(here, g)
		return "You stopped waiting (%s)." % ", ".join(mine.map(func(g): return NetWatch.game_words(g)))
	var game := NetWatch.game_of_word(arg)
	if game == "":
		return "Wait for which game? pool, cards, bars, ssang, dust, engine, moniac or dance."
	var them: Array = Invites.open_at(here, game).filter(func(r): return String(r["w"]) != Invites.me())
	var why := Invites.wait_for_partner(here, game)
	if why != "":
		return why
	if not them.is_empty():
		return "Joining %s at %s: the table opens for you both." % [Invites.name_of(String(them[0]["w"])), NetWatch.game_words(game)]
	return "You wait for a partner at %s. Anyone in this town sees it; when someone joins, the game opens for you both (/wait stop)." % NetWatch.game_words(game)


func run_verb(text: String) -> String:
	text = text.strip_edges()
	if text.begins_with(">"):  # "> take fornax from lau" is the same verb as "/take fornax from lau"
		text = "/" + text.substr(1).strip_edges()
	var said := text.to_lower()
	if said == "/alone":  # out of your party (NetParty): anywhere, not one room's verb
		var n := net()
		return String(n.call("leave_party")) if n != null and n.has_method("leave_party") else "Not online: no party."
	if said == "/meet" or said.begins_with("/meet "):  # WP 15.2: anywhere with a room
		return call_meeting(text)
	if said == "/motto" or said.begins_with("/motto "):  # WP 23.1: the town's motto, in the room you are in
		var mw := Motto.clean(text.substr(6))
		if mw == "":
			if current == null or current.mode == "void":
				return "No town's room here: a motto belongs to a QING's room (—)."
			MottoPanel.open_for.call_deferred(get_tree())
			return ""
		if current == null or current.mode == "void":
			return "No town's room here: a motto belongs to a QING's room (—)."
		return post_line(Motto.line_for(mw), text)
	if said == "/house" or said.begins_with("/house "):  # WP 33.1: houses: the panel, found or join one by name, or leave
		var hw := text.strip_edges().substr(6).strip_edges()
		if hw == "":
			HousePanel.open_for.call_deferred(get_tree())
			return ""
		if current == null:
			return "No room here: a house line is a room line (open a town's chat, %s)." % ControlsHelp.key_of("chat")
		if hw.to_lower() == "leave":
			return post_line(Houses.line_for("leave"), text)
		if Houses.clean(hw) == "":
			return "A house's name: 1 to %d bytes." % Houses.NAME_MAX
		return post_line(Houses.line_for("house", hw), text)
	if said == "/orders" or said == "/call" or said == "/bounty":  # WP 38: the war's orders: calls to arms and bounties
		WarOrdersPanel.open_for.call_deferred(get_tree())
		return ""
	if said.begins_with("/call ") or said.begins_with("/bounty "):  # "/call 2,-1 hold it", "/call off", "/bounty 2,-1 0.5 h2o", "/bounty off 2,-1"
		if current == null or current.mode == "void":
			return "No town's room here: an order belongs to a town's room (—)."
		var line := ("%s %s" % [WarCalls.TAG if said.begins_with("/call ") else Bounties.TAG, text.strip_edges().substr(1)])
		if WarCalls.parse(line).is_empty() and Bounties.parse(line).is_empty():
			return ("A call: /call 2,-1 [words] or /call off (cells -%d…%d)." if said.begins_with("/call ") else
				"A bounty: /bounty 2,-1 0.5 h2o (or vitus), or /bounty off 2,-1 (cells -%d…%d).") % [WorldRules.BOARD_HALF, WorldRules.BOARD_HALF]
		HousesRead.invalidate()
		WarOrdersRead.invalidate()
		return post_line(line, text)
	if said == "/games" or said == "/console":  # WP 17.5: every game in the town, anywhere
		ConsoleGo.open.call_deferred(get_tree())  # after the chat bar has closed (and given the keys back)
		return ""
	if said == "/plate":  # WP 17.6: your printed plate, anywhere
		PlatePanel.open_for.call_deferred(get_tree())
		return ""
	if said == "/pat":  # WP 20.4: a pat, on the player in front or on your own sewn heart
		var me := get_tree().get_first_node_in_group("player")
		var em = me.get_node_or_null("Emotes") if me else null
		if em == null or not em.has_method("pat"):
			return "Nobody to pat here."
		return "You pat %s." % ("them" if String(em.call("pat")) == BearWake.PAT_BEAR else "your sewn heart")
	if said == "/growl" or said.begins_with("/growl "):  # WP 25.1: her Growl Teacher, or your bear growls a lesson you passed
		var gid := text.strip_edges().substr(6).strip_edges().to_lower()
		if gid == "":
			GrowlPanel.open_for.call_deferred(get_tree())
			return ""
		_growl(gid)
		return ""
	if said == "/breed":  # WP 25.2: her DNA breeder over the lines of the room you are in
		var sc := get_tree().current_scene
		var rf: RoomFeed = sc.call("room_feed") if sc and sc.has_method("room_feed") else current
		BreederPanel.open_for.call_deferred(get_tree(), rf)
		return ""
	if said == "/drive":  # WP 24.1: who is raising this town toward its next tier (the territory's last read)
		var sc := get_tree().current_scene
		if sc == null or not sc.has_method("drive_lines"):
			return "The drive is a town's: go to a territory (it shows under the Heart and on the Room's plaque)."
		return "\n".join(sc.drive_lines())
	if said == "/watch":  # WP 23.6: watch a Ssang match being played in this QING now (the first you don't play)
		var here := String(GameManager.territory_address).to_lower()
		var rows := SsangLadderPanel.live_rows(Invites.tables.get(here, []), Invites.me()) if here != "" else []
		if rows.is_empty():
			if here != "":
				Invites.ask_tables(here)
			return "No Ssang match is being played here right now (asked the game server again: try /watch in a moment, or /ladder)."
		_watch_first.call_deferred(String(rows[0]["id"]))
		return "Watching #%s…" % rows[0]["id"]
	if said == "/wait" or said.begins_with("/wait "):  # WP 27.3: the open seat: wait for a partner at a game here
		return run_wait(said.substr(5).strip_edges())
	if said == "/ladder":  # WP 23.5: this season's Ssang ladder (the game server's), anywhere
		SsangLadderPanel.open_for.call_deferred(get_tree())
		return ""
	if said == "/lamps" or said == "/lamp":  # WP 23.2: your keeping lamps, anywhere
		KeepingPanel.open_for.call_deferred(get_tree())
		return ""
	if said == "/journal":  # WP 20.14: every line your contracts wrote about you, anywhere
		JournalPanel.open_for.call_deferred(get_tree())
		return ""
	if said == "/seek" or said.begins_with("/seek "):  # WP 20.7: a word over this room's history
		var sw := Seek.word_of(text)
		if sw == "":
			return "Seek what? /seek <word> (%d–%d letters): every line of this room that says it." % [Seek.WORD_MIN, Seek.WORD_MAX]
		if current == null:
			return "No room here to seek in."
		SeekView.open_for.call_deferred(get_tree(), sw)
		return ""
	if said == "/nym" or said.begins_with("/nym "):  # WP 20.16: her acronym game, in the room you are in
		if said == "/nym":
			if current == null:
				return "No room here: Nym is played in a QING's room (—)."
			NymPanel.open_for.call_deferred(get_tree())
			return ""
		return call_nym(text.substr(5))
	if said == "/errand" or said.begins_with("/errand "):  # WP 20.11: your party's errand, anywhere in its town
		return run_errand(said)
	var cd := CelDrop.parse(text)  # WP 20.11: "> put cel 3 here", "> take cel 3": her cels put down and picked up
	if not cd.is_empty():
		return run_cel(cd)
	var place := verb_place if verb_handler.is_valid() else ""
	if said == "/dj" or said.begins_with("/dj "):  # WP 15.11: the booth of the place you are in
		var booth := String(NetJukebox.BOOTH_OF_PLACE.get(place, ""))
		if booth == "":
			return "No DJ booth here: the rave (in the arcade) and Sunny's Pub have one."
		var nj := net()
		return String(nj.call("dj_command", booth, text)) if nj != null and nj.has_method("dj_command") else "Not online: no game server answers."
	var hv := HerVerbs.parse(text)  # WP 17.2: her verbs on what is here, and look / exits / who
	if String(hv.get("verb", "")) in HerVerbs.ROOM:
		return say_room(String(hv["verb"]))
	var pk := PackParser.parse(text)  # WP 17.1: your pack, anywhere
	var pv := String(pk.get("verb", ""))
	if pv in ["inventory", "move"] or (pv == "examine" and Pack.resolve(String(pk["item"]), Pack.local(Pack.read_finds(Session.wallet))) != ""):
		return run_pack(pk)  # "x fornax", "put 5 fornax in lau": the pack's, even where a thing here shares the word
	var ts = _town_search()
	if ts != null and String(hv.get("verb", "")) != "" and TownObjects.resolve(String(hv.get("noun", ""))) != "":
		return String(ts.run(hv, _me_in_town()))
	var ps = _place_search()  # WP 18.4: the things inside a place
	if ps != null and String(hv.get("verb", "")) != "" and PlaceObjects.resolve(String(ps.place), String(hv.get("noun", ""))) != "":
		return String(ps.run(hv))
	if not pk.is_empty() and (pv != "" or hv.is_empty()):
		return run_pack(pk)
	if place == "":
		return String(hv.get("why", "")) if String(hv.get("why", "")) != "" else "No verbs here: type a line without the slash to post it."
	var p := RoomVerbs.parse(place, text)
	if String(p.get("verb", "")) == "" and not hv.is_empty():
		if String(pk.get("why", "")) != "":
			return String(pk["why"])  # a pack line it couldn't read says why in the pack's words
		if String(hv.get("verb", "")) == "":
			return String(hv.get("why", ""))
		if ps != null:
			return "Nothing here answers to “%s”. Here: %s." % [String(hv["noun"]), PlaceObjects.names(String(ps.place), ps.present_ids())]
		return ("Nothing here answers to “%s”. In the town: %s." % [String(hv["noun"]), ", ".join(TownObjects.OBJECTS.map(func(o): return String(o["nouns"][0])))]) \
			if ts != null else "The verbs work on the town's things; here: look, exits, who."
	if String(p.get("verb", "")) == "":
		return String(p.get("why", ""))
	match String(p["verb"]):
		"journey":
			JourneyPanel.open(get_tree().root)
			return ""
		"card":
			ReportCardPanel.open(get_tree().root)
			return ""
		"chat":
			return "Type the line without the slash: Enter posts it."
		"history":
			if hud and hud.get("feed") != null and not hud.feed.is_history_open():
				hud.feed.toggle_history()
				return ""
	return String(verb_handler.call(String(p["verb"]), String(p["noun"])))


## WP 20.11: "/errand" (the whole errand, who holds what) and "/errand undo" (your own last step back: her "undo isolated").
func run_errand(said: String) -> String:
	var n := net()
	if n == null or not n.has_method("errand_plan"):
		return "Not online: no party, no errand."
	var pt: Dictionary = n.get("party") if n.get("party") is Dictionary else {}
	var q := String(pt.get("qing", ""))
	if said.strip_edges() == "/errand undo":
		var why: String = n.errand_undo()
		return why if why != "" else "Your last step of the errand goes back (only yours)."
	var p: Dictionary = n.errand_plan(q)
	var names := {}
	for m in pt.get("members", []):
		names[String(m["w"])] = String(m["n"])
	var lines: Array = Errand.lines(p, n.errand_ops(), String(n.errand_me()), names)
	bear_say(lines.map(func(t): return {"text": String(t), "source": "your party (the game server)"}))
	return String(lines[0]) if p.is_empty() else ""


## WP 20.11: put one of her cels down where you stand (town or place), or take one back; this computer only. A put offers
## the free line "📦 left …" in the chat bar (SAY; you send it or not).
func run_cel(cd: Dictionary) -> String:
	if cd.has("why"):
		return String(cd["why"])
	var ts = _town_search()
	var ps = _place_search()
	var sc := get_tree().current_scene if is_inside_tree() else null
	var pl = sc.get("player") if sc else null
	if (ts == null and ps == null) or not (pl is Node3D):
		return "Nowhere to put a cel down here: the town and its places keep them."
	var q := String(ts.qing) if ts != null else String(ps.qing)
	var where := "town" if ts != null else String(ps.place)
	var at := (pl as Node3D).global_position
	if ts != null:
		at -= (sc.get("core") as Node3D).global_position  # the town's cels lie from the Core
	var w := Session.wallet
	var left := CelDrop.load_left(w)
	if String(cd["op"]) == "take":
		var e := CelDrop.nearest(left, q, where, Vector2(at.x, at.z), int(cd["n"]))
		if e.is_empty():
			return "No cel of yours lies within %d m here." % int(CelDrop.TAKE_M)
		if not Levels.tool_run():
			CelDrop.save_left(w, CelDrop.take(left, e))
		get_tree().call_group("cel_marks", "refresh")
		bear_say([{"text": "You pick up %s. It's in your pack again (%s)." % [String(e["name"]), ControlsHelp.key_of("pack")], "source": "this computer"}])
		return ""
	var c := CelDrop.pick(TownFinds.all_found(w), left, int(cd["n"]), ts.qing if ts != null else q)
	if c.has("why"):
		return String(c["why"])
	if not Levels.tool_run():
		CelDrop.save_left(w, CelDrop.put(left, c, q, where, at, int(Time.get_unix_time_from_system())))
	get_tree().call_group("cel_marks", "refresh")
	bear_say([{"text": "You put %s down here. It lies here until you take it (“> take cel %d”)." % [String(c["name"]), int(c["n"])], "source": "this computer"}])
	if "say" in modes() and hud != null and bar_allowed():  # the free line, never a room line on chain unless you post it
		set_mode("say")
		hud.bar.open.call_deferred(CelDrop.line_of(c))
	return ""


## WP 17.2: the town's TownSearch when the scene in play has one (the territory), else null.
func _town_search():
	var sc := get_tree().current_scene if is_inside_tree() else null
	return sc.get("town_search") if sc != null and verb_handler.is_valid() and sc.get("town_search") != null else null


## WP 18.4: the place's PlaceSearch when the scene in play is a place with things in it, else null.
func _place_search():
	var sc := get_tree().current_scene if is_inside_tree() else null
	return sc.get("place_search") if sc != null and sc.get("place_search") != null else null


func _me_in_town() -> Vector2:
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	var core = sc.get("core") if sc else null
	if pl is Node3D and core is Node3D:
		return Vector2((pl as Node3D).global_position.x - (core as Node3D).global_position.x, (pl as Node3D).global_position.z - (core as Node3D).global_position.z)
	return Vector2.ZERO


## look / exits / who (RoomFacts) from the scene's own snapshot (`room_snapshot()`), else this room's board, its doors
## and the game server's players; said by your bear.
func say_room(verb: String) -> String:
	var sc := get_tree().current_scene if is_inside_tree() else null
	var s: Dictionary = sc.call("room_snapshot") if sc != null and sc.has_method("room_snapshot") else {"place": verb_place}
	if not s.has("board") and current != null and current.is_loaded():
		s["board"] = {"count": current.chain_count(), "last_block": int(current.last_chain_line().get("block", -1)), "head": current.head_seen}
	if not s.has("exits") and String(s.get("place", "")) != "territory":
		var ex: Array = []
		for v in RoomVerbs.table(verb_place):
			if String(v["id"]) == "go":
				for n in v["nouns"]:
					ex.append({"name": String(n), "m": -1.0})
		s["exits"] = ex
	s["players"] = _players_here()
	var lines := RoomFacts.lines_for(verb, s)
	bear_say(lines)
	return "" if BearVoice.say(lines) != "" else "—"


## The game server's players in this room: {online, names} (names as the server proved them; "guest" otherwise).
func _players_here() -> Dictionary:
	var n := net()
	if n == null or not n.has_method("is_online") or not bool(n.call("is_online")):
		return {"online": false, "names": []}
	var names: Array = []
	var cl = n.get("client")
	if cl != null:
		for id in cl.peers:
			var pr: Dictionary = cl.peers[id]
			names.append(String(pr.get("name", "")) if String(pr.get("name", "")) != "" and not bool(pr.get("guest", false)) else "guest")
	return {"online": true, "names": names}


## Your bear says the lines a read backs (BearVoice drops the rest), in the subtitle band and the dock's ticker.
func bear_say(lines: Array) -> void:
	var text := BearVoice.say(lines)
	if text == "":
		return
	if hud != null and hud.get("bear") != null:
		hud.bear.show_line(BearVoice.WHO, text, 5.0 + 2.0 * BearVoice.keep(lines).size())


## WP 17.1: a pack verb (PackParser). "i" opens the pack, "x" answers in the bar, a move opens "Where to keep it" preset to
## the token, the direction and the amount as typed: it never signs from text (the panel checks, then Move signs).
func run_pack(pk: Dictionary) -> String:
	var verb := String(pk.get("verb", ""))
	if verb == "":
		return String(pk.get("why", ""))
	if verb == "inventory":
		PackPanel.open(get_tree().root)
		return ""
	var finds := Pack.local(Pack.read_finds(Session.wallet))
	if verb == "examine":
		return Pack.examine(String(pk["item"]), Session.player, finds)
	var key := Pack.resolve(String(pk["item"]), finds)
	if key == "" and Pack.system_key(String(pk["item"])) != "":
		return "%s is the contract's own token: in your pack to look at (> x %s), not to move." % [Pack.system_key(String(pk["item"])),
			Pack.system_key(String(pk["item"])).to_lower()]
	if key == "":
		return "No “%s” in your pack to move: %s." % [String(pk["item"]), ", ".join(HoldingsMoves.MOVABLE.values())]
	if not Pack.movable(key):
		return "%s is in your pack to look at, not to move: %s." % [Pack.name_of(key),
			"the fair's and the book's finds stay on this computer" if not key in Pack.chain_keys() else "only the panel's tokens move"]
	if Session.wallet == "":
		return "Connect a wallet first (the wallet chip): your pack is read from it."
	var d: Array = HoldingsMoves.DIRECTIONS[int(pk["dir"])]
	var amt := String(pk["amount"])
	var note := "From your words: %s %s, %s → %s. Check it, then Move: the panel simulates it first and your wallet asks to sign." % [
		amt if amt != "" else "(type an amount)", Pack.name_of(key), HoldingsMoves.LABEL[d[0]], HoldingsMoves.LABEL[d[1]]]
	var ps: PlayerState = Session.player
	if amt != "" and ps != null and ps.ok and BigInt.is_zero(HoldingsMoves.amount_wei(amt, 18, ps.balance(key, d[0]))):
		note = "From your words: %s %s, %s → %s. Your %s holds %s %s (block %d): Move will refuse more than that; change the amount." % [
			amt, Pack.name_of(key), HoldingsMoves.LABEL[d[0]], HoldingsMoves.LABEL[d[1]], HoldingsMoves.LABEL[d[0]],
			TokenFormat.wei_to_tokens(ps.balance(key, d[0])), Pack.name_of(key), ps.block]
	if int(pk["dir"]) == 2:
		note += " ONE WAY: a YUE gives nothing back; Move asks twice."
	var layer: HoldingsLayer = ReactorMoves.open_holdings(get_tree().root, key)
	layer.panel.preset(key, int(pk["dir"]), amt, note)
	return ""


## A line the game wrote for you (a motto, an aye), posted to the room you are in through the outbox (simulate → sign →
## receipt → re-read), whatever the bar's mode. `typed` is what to remember in the bar's history. "" or why not.
func post_line(line: String, typed := "") -> String:
	if current == null:
		return "No room here: —"
	var why := ChatDraft.reject_reason(line)
	if why != "":
		return why.capitalize() + "."
	draft.remember(typed if typed != "" else line)
	outbox.add(line, current.qing)
	_pump()
	return ""


## WP 15.2: "/meet in 30 tea at the Heart" → the room line "📅 meet <block> tea at the Heart", posted to the room you
## are in like any line (the outbox: simulate → sign → receipt → re-read), whatever the bar's mode. "" or why not.
func call_meeting(text: String) -> String:
	if current == null:
		return "No room here: a meeting is called in a QING's room (—)."
	var r := Meeting.from_verb(text, Chain.head_block)
	if r.has("why"):
		return String(r["why"])
	var line := Meeting.line_for(int(r["block"]), String(r["words"]))
	var why := ChatDraft.reject_reason(line)
	if why != "":
		return why.capitalize() + "."
	draft.remember(text.strip_edges())
	outbox.add(line, current.qing)
	_pump()
	return ""


## WP 20.16: "/nym Big Old Wolf" → the room line "🔤 nym <round> Big Old Wolf" for this round (Nym), posted to the room you
## are in through the outbox (simulate → sign → receipt). Only on letters read at the round's block; her CheckAcronym judges
## it once mined (the panel), our mirror only says why a draft can't fit. Unread letters open the panel with the draft.
func call_nym(phrase: String) -> String:
	if current == null:
		return "No room here: Nym is played in a QING's room (—)."
	var head := Chain.head_block
	var rnd := Nym.round_of(head)
	if rnd <= 0:
		return "The chain's head isn't read yet, so there is no round (—)."
	if Nym.blocks_left(rnd, head) <= 0:
		return "This round is over at block %d: the next one opens with its own letters." % head
	var lt := NymRead.cached_letters(rnd)
	if String(lt.get("state", "")) != "read":
		_open_nym.call_deferred(phrase)  # after the chat bar has closed: the panel reads the letters, your phrase waits
		return ""
	var hint := Nym.hint(String(lt["letters"]), phrase)
	if hint != "":
		return "%s: %s." % [Nym.spaced(String(lt["letters"])), hint]
	if phrase.length() > Nym.PHRASE_MAX:
		return "That phrase is longer than a room line keeps (%d characters)." % Nym.PHRASE_MAX
	var line := Nym.line_of(rnd, phrase)
	var why := ChatDraft.reject_reason(line)
	if why != "":
		return why.capitalize() + "."
	draft.remember("/nym " + phrase)
	outbox.add(line, current.qing)
	_pump()
	return ""


func _open_nym(phrase: String) -> void:
	NymPanel.open_for(get_tree()).set_draft(phrase)


## The scene in play offers its room's verbs (territory_v2, the places).
func set_verbs(place: String, handler: Callable) -> void:
	verb_place = place
	verb_handler = handler
	_dj_here()


## WP 15.11: the Jukebox listens to this place's booth (none = stops a DJ's song); asks the server what plays there.
func _dj_here() -> void:
	var booth := String(NetJukebox.BOOTH_OF_PLACE.get(verb_place, ""))
	var jb := get_node_or_null("/root/Jukebox")
	if jb and jb.has_method("dj_here"):
		jb.dj_here(booth)
	var n := net()
	if booth != "" and n != null and n.has_method("dj_ask"):
		n.dj_ask(booth)


func _pump() -> void:
	if _pumping:
		return
	_pumping = true
	while true:
		var batch := outbox.take_batch()
		if batch.is_empty():
			break
		_batch = batch
		await _send(batch)
		_batch = []
	_pumping = false


func _send(batch: Array) -> void:
	var qing: String = batch[0]["qing"]
	var t := Registry.get_territory(qing)
	var place := String(t.get("name", qing))
	var ib: String = ChatController._identity_blocker()
	if ib != "":
		outbox.fail(batch, ib, "identity")
		show_access(qing)
		return
	var sb: String = ChatController._signer_blocker()
	if sb != "":
		outbox.fail(batch, sb, "signer")
		show_access(qing)
		return
	outbox.set_stage(batch, "checking the door…")
	var room: RoomState = await RoomState.read(qing, Session.player)
	last_room = room
	if not room.ok:
		outbox.fail(batch, "the door could not be read: — (%s)" % room.error, "door")
		return
	var rb := room.chat_blocker()
	if rb != "":
		outbox.fail(batch, rb, "join" if room.lau != "" and not room.banned and not room.admitted else "identity")
		show_access(qing, room)
		return
	var texts: Array = batch.map(func(e): return e["text"])
	var tx := ChatOutbox.encode_batch(qing, texts, place)
	if texts.size() > 1:
		# Each line simulated inside one aggregate3 eth_call (allowFailure true) so
		# a revert is decoded per line; the signed batch uses allowFailure false.
		outbox.set_stage(batch, "simulating %d lines from your wallet…" % texts.size())
		var calls: Array = texts.map(func(x): return Multicall.make_call(Contracts.CHOA, "Chat(address,string)", [qing, x]))
		var sims: Array = await Chain.multicall.run(calls, Wallet.address)
		for i in sims.size():
			if not sims[i]["ok"]:
				var rv: Dictionary = Abi.decode_revert(String(sims[i]["data"])) if String(sims[i].get("data", "")) != "" else {"name": "", "message": "simulation failed (—)"}
				outbox.fail(batch, "simulation says line %d would fail: %s" % [i + 1, rv["message"]], ChatOutbox.classify({"stage": "simulate", "revert": rv}))
				return
	_label = tx["label"]
	var res: Dictionary = await Wallet.send(tx["label"], tx["to"], tx["data"])
	_label = ""
	if not res["ok"]:
		outbox.fail(batch, String(res["message"]), ChatOutbox.classify(res))
		return
	var block: int = res["block"]
	outbox.set_stage(batch, "mined in block %d · reading the line back…" % block)
	var f := feed_for(qing)
	var mine: Array = await f.read_back(res["hash"], block)
	var delta := await _bar_delta(qing, block)
	if mine.size() < batch.size():
		outbox.confirm(batch, block, res["hash"], "mined in block %d, but %d of %d line%s not found in that block's logs: —" % [
			block, batch.size() - mine.size(), batch.size(), "" if batch.size() == 1 else "s"])
	else:
		outbox.confirm(batch, block, res["hash"], "on chain · block %d%s" % [block, delta])
	var ledger := get_node_or_null("/root/Ledger")
	if ledger:
		ledger.tag(String(res["hash"]), {"room": qing, "lines": batch.size()})  # the Post Office's windows (PostWindows)
	posted.emit(mine, res)
	if not mine.is_empty():  # WP 20.7: a caught word written in a line of yours (read back after its receipt)
		var wb := WordBook.load_for(Session.wallet)
		var nb := WordBook.on_posted(wb, mine)
		if nb != wb:
			WordBook.save_for(Session.wallet, nb)
	Acts.set_flag(Session.wallet, "door")


## The steps to post in this room (AccessSteps over the current scene): shown when a
## post is refused for want of a wallet, the window, the chain, a LAU or the cover.
func show_access(qing: String, room: RoomState = null) -> void:
	var host := get_tree().current_scene
	if host == null:
		return
	var ctx := {"qing": qing, "room_name": String(Registry.get_territory(qing).get("name", ""))}
	if room != null:
		ctx["room"] = room
	AccessSteps.popup(host, "room_post", ctx, {"join": func(): await join()})


## "· +N Hypobar here" measured from YUE.Bar(QING) at block − 1 and block.
func _bar_delta(qing: String, block: int) -> String:
	var ps: PlayerState = Session.player
	if ps == null or not ps.has_yue():
		return ""
	var a := await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [qing], ["uint256", "uint256"], "", block - 1)
	var b := await Chain.rpc.call_decoded(ps.yue, "Bar(address)", [qing], ["uint256", "uint256"], "", block)
	if not a["ok"] or not b["ok"]:
		return " · Hypobar change: —"
	var d := BigInt.sub(BigInt.from_hex(b["values"][0]), BigInt.from_hex(a["values"][0]))
	return " · +%s Hypobar here (YUE.Bar at %d → %d)" % [TokenFormat.group(BigInt.to_decimal(d)), block - 1, block]


func _on_stage(label: String, stage: String, info: Dictionary) -> void:
	if label == "" or label != _label or _batch.is_empty():
		return
	var n := _batch.size()
	match stage:
		"simulate": outbox.set_stage(_batch, "simulating from your wallet…")
		"sign": outbox.set_stage(_batch, "waiting for your approval in the wallet (1 approval for %d line%s)…" % [n, "" if n == 1 else "s"])
		"pending": outbox.set_stage(_batch, "sent %s… · waiting for the receipt" % String(info.get("hash", "")).left(12))
		"confirmed": outbox.set_stage(_batch, "mined in block %d · reading the line back…" % int(info.get("block", -1)))


## Join the current room (cover rooms): the door's own steps (approve cover + 1
## wei, then Join), each through Wallet.send, then Admitted(LAU) re-read.
## Returns a status line.
func join() -> String:
	if current == null:
		return "No room here."
	var b: String = ChatController._identity_blocker()
	if b == "":
		b = ChatController._signer_blocker()
	if b != "":
		return b
	var room: RoomState = await RoomState.read(current.qing, Session.player)
	last_room = room
	if not room.ok:
		return "The door could not be read: —"
	if room.admitted:
		return "Already admitted here (QING.Admitted(LAU) at block %d)." % room.block
	if not room.can_afford():
		return "You hold %s; the cover is %s." % [room.fmt(room.balance), room.fmt(room.cover)]
	for step in room.join_steps():
		var res: Dictionary = await Wallet.send(step["label"], step["to"], step["data"])
		if not res["ok"]:
			return "%s: %s" % [step["label"], res["message"]]
	room = await RoomState.read(current.qing, Session.player)
	last_room = room
	if room.admitted:
		Acts.set_flag(Session.wallet, "door")
		return "Admitted (QING.Admitted(LAU) is true at block %d) for a day. Enter re-sends your line." % room.block
	return "Join was mined, but Admitted(LAU) still reads false at block %d." % room.block


## One line's gas from the session's wallet (eth_estimateGas, CHOA.Chat) and
## the node's gas price. Shown on the bar; "" until measured.
func measure_gas() -> void:
	if current == null or Session.wallet == "" or Session.player == null or not Session.player.has_lau():
		return
	var key := "%s@%s" % [Session.wallet, current.qing]
	if key == _gas_for:
		return
	_gas_for = key
	var data := Abi.encode_call("Chat(address,string)", [current.qing, "gm ☀️"])
	var g: Dictionary = await Chain.rpc.estimate_gas(Session.wallet, Contracts.CHOA, data)
	if not g["ok"]:
		var why: String = g["revert"]["message"] if g.get("kind") == "revert" else "—"
		gas_note = "gas: — (the estimate reverts: %s)" % why
		note_changed.emit()
		return
	var p: Dictionary = await Chain.rpc.gas_price()
	var gas: int = g["gas"]
	if p["ok"]:
		var fee := BigInt.mul(BigInt.from_int(gas), p["wei"])
		gas_note = "≈ %s gas ≈ %s PLS" % [TokenFormat.group(str(gas)), TokenFormat.wei_to_tokens(fee, 18, 1)]
	else:
		gas_note = "≈ %s gas" % TokenFormat.group(str(gas))
	note_changed.emit()


# --- Speakers in the world ---------------------------------------------------------------

## A node that stands for a present player (the local avatar; remote avatars
## from the presence server). Bubbles for their lines float over it.
func register_speaker(wallet: String, node: Node3D) -> void:
	if wallet == "" or node == null:
		return
	_speakers[wallet.to_lower()] = weakref(node)


func unregister_speaker(wallet: String) -> void:
	_speakers.erase(wallet.to_lower())


## The node to float `wallet`'s speech bubble over, or null (then the line
## rises as an echo from the QING's Core).
func bubble_for(wallet: String) -> Node3D:
	var r: WeakRef = _speakers.get(wallet.to_lower())
	if r == null:
		return null
	var n = r.get_ref()
	if n == null or not is_instance_valid(n) or not (n as Node).is_inside_tree():
		_speakers.erase(wallet.to_lower())
		return null
	return n
