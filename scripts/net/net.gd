extends Node
## Autoload "Net": free online play through the owner's game server
## (docs/SERVER.md). Optional: with no server reachable the game is
## single-player as before, quietly (one log line, retries with back-off).
##
## Public API (other features call these; keep them stable):
##   signal chat_received(wallet, name, text, world_pos)  — free chat, not on chain
##   send_chat(text) -> bool
##   top(board, n) -> {ok, rows} | {ok: false, error: "—"}
##   submit(board, entry) -> {ok, rank, row} | {ok: false, error}
##   is_online(), can_talk(), mute(wallet), unmute(wallet), is_muted(wallet)
##   sign_in(), sign_in_state(), can_sign_in(), announce_place(place, qing), claim(kind, qing)
##   names: LauNames (the chain's names for wallets), activity: NetActivity (the feed)
##   Telegram (when the server bridges a group, NetTg): telegram_available(), can_telegram(),
##   send_telegram(text), tg_lines, tg_speaker(line), set_tg_moments(on), signal telegram_changed
##
## Sign-in: once a wallet is connected and the server answers, the game signs in
## by itself: a saved session token for that server and wallet if there is one
## (no signature), else one line first (AUTO_PROMPT) and then the free personal_sign
## of the text the client builds (NetProto.login_message). Declined: stays a guest,
## never asked again for that wallet until the player clicks Sign in (F2 · Online,
## or the notification panel). A new wallet signs in again (a new connection).
##
## The server URL comes from Settings (F2 · Online) or, if blank, from the
## site: GET <site>/api/game-server → {"url": "wss://…"}. Autoloads do no
## network on their own: a territory calls start() when the player arrives.

signal chat_received(wallet: String, name: String, text: String, world_pos: Vector3)
signal status_changed(status: String)
signal notice(text: String)
signal voice_pcm(id: int, pcm: PackedFloat32Array, level: float)
signal speaking_changed(on: bool)
## The Telegram bridge (NetTg): lines came, went (offline) or the server's offer changed.
signal telegram_changed
## The server's answer to this player's Telegram line or choice: ok, and why not.
signal telegram_status(ok: bool, text: String)
## A song request from a player in this QING's room (NetJukebox), cleaned; the name is the chain's.
signal song_requested(wallet: String, name: String, text: String)
signal ghost_list(d: Dictionary)    ## WP 27.1: the halves kept for a place (NetGhost.clean_list; rows' n = the chain's names)
signal ghost_got(d: Dictionary)     ## WP 27.1: one half with its keys, or {id, error}
signal ghost_result(d: Dictionary)  ## WP 27.1: the server's word on a run played with a ghost
signal growl_heard(d: Dictionary)  ## WP 26.7: a growl aloud in this room (NetGrowl.clean + n / duet.n: the chain's names)
signal dj_changed(state: Dictionary)  ## a DJ booth here changed (WP 15.11): {room, booth, w, n (the chain's name), link, title, start, offset_ms}
## Your party changed (NetParty, her 3-Kid Coop): `party` = {id, qing, members: [{w, n}]} with the chain's names, {} = none.
signal party_changed(party: Dictionary)

const SETTINGS_PATH := "user://net.cfg"
const DISCOVERY_PATH := "/api/game-server"
const SERVER_SCENE := "res://scenes/net/game_server.tscn"
const RETRY_FIRST_S := 5.0
const RETRY_MIN_S := 20.0
const RETRY_MAX_S := 300.0
const AUTO_PROMPT := "Sign in to the game server so others see your name: one free signature, not a transaction."
const AUTO_DELAY_S := 2.5        ## the prompt shows this long before the wallet asks
const TOKEN_MARGIN_S := 600      ## a saved token is not used in its last 10 minutes

# settings (user://net.cfg)
var online_enabled := true
var server_url := ""          # "" = ask the site
var mic_enabled := false      # opt-in
var mic_device := "Default"
var voice_volume := 0.8
var mute_others := false
var muted := {}               # wallet → true (local only)
var tg_moments := true        # the server may post my game moments to its Telegram group (F2 · Online)

var client: NetClient
var mic: Node
var resolved_url := ""
var last_error := ""
var heard := {}               # wallet → name: who spoke or wrote here (for the mute list)
var _started := false
var _connecting := false
var _retry_s := RETRY_FIRST_S
var _retry_timer: Timer
var _room := ""
var party := {}  ## your party now (NetParty), names from the chain; {} = none
var _pending_chat: Array = []
var _signing := false
var _logged_offline := false
var _url_override := ""
var names: LauNames
var activity: NetActivity
var declined := {}            # wallet → true: said no to the sign-in (asked again only by a click)
var _auto_key := ""           # the url|wallet|connection the automatic sign-in already ran for
var _auto_waiting := false    # the prompt is showing; the wallet asks next
var _last_sign_stage := ""    # the last Wallet.sign_message failure stage ("sign" = refused in the wallet)
## The server's Telegram group, as it last told us (NetTg lines, oldest first; empty offline).
## Free text from Telegram: never a chain fact, never a chain identity.
var tg_lines: Array = []
var tg_last := ""             # the last answer to a Telegram line ("" = none or it went through)


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--server"):
		(func() -> void: get_tree().change_scene_to_file(SERVER_SCENE)).call_deferred()
		return
	_load_settings()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net-url="):  # this session only (tests, screenshots)
			_url_override = a.substr(10)
	client = NetClient.new()
	client.name = "Client"
	add_child(client)
	client.status_changed.connect(_on_status)
	client.chat.connect(_on_chat)
	client.voice.connect(_on_voice)
	client.notice.connect(func(code, text):
		if code == "guest" and Wallet.address != "" and not _signing:
			return  # a sign-in is offered instead (send_chat)
		notice.emit(text))
	client.auth_changed.connect(_on_auth)
	client.auth_failed.connect(_on_auth_failed)
	client.tg_line.connect(_on_tg_line)
	client.tg_history.connect(_on_tg_history)
	client.tg_status.connect(_on_tg_status)
	client.song_requested.connect(_on_song_requested)
	client.growl_heard.connect(_on_growl_heard)
	client.ghost_list.connect(func(d: Dictionary):
		for r in d["rows"]:
			r["n"] = names.display(String(r["w"]))  # the chain's names, never the claimed ones
			r["with_n"] = names.display(String(r["with"])) if NetProto.clean_wallet(String(r["with"])) != "" else ""
		ghost_list.emit(d))
	client.ghost_got.connect(func(d: Dictionary):
		if d.has("ghost"):
			d["ghost"]["n"] = names.display(String(d["ghost"]["w"]))
			var wi := String(d["ghost"]["with"])
			d["ghost"]["with_n"] = names.display(wi) if NetProto.clean_wallet(wi) != "" else ""
		ghost_got.emit(d))
	client.ghost_result.connect(func(d: Dictionary): ghost_result.emit(d))
	client.dj_state.connect(_on_dj_state)
	client.party_changed.connect(_on_party)
	client.signer = _wallet_signer
	names = LauNames.new()
	names.name = "Names"
	add_child(names)
	activity = NetActivity.new()
	activity.name = "Activity"
	add_child(activity)
	_retry_timer = Timer.new()
	_retry_timer.one_shot = true
	_retry_timer.timeout.connect(_connect)
	add_child(_retry_timer)
	mic = load("res://scripts/net/net_mic.gd").new()
	mic.name = "Mic"
	add_child(mic)
	Wallet.connected.connect(_on_wallet_connected)
	Wallet.disconnected.connect(func(): client.signer_wallet = "")
	Session.changed.connect(refresh_profile)  # a LAU switch or a fresh read: others see the new name and head


# ── connection ─────────────────────────────────────────────────────────────

## Starts online play (idempotent). Called by the territory when the player arrives.
func start() -> void:
	if client == null or not online_enabled:
		return
	if not may_go_online(OS.get_cmdline_args(), OS.get_cmdline_user_args()):
		return  # a tool run (screenshots, perf, probes) stays off the live server unless --net-url names one
	_started = true
	if client.status == "offline" and not _connecting and _retry_timer.is_stopped():
		_connect()


## Pure: may this process join a game server? A game, yes; a `-s` tool run (screenshot.gd, perf.gd, probes, bots
## included) only when its command line names the server with --net-url= (2026-12-06: headless renders from a dev
## machine joined the live server as guests and filled the site's activity feed with "a guest entered … left after 2 min").
static func may_go_online(args: PackedStringArray, user_args: PackedStringArray) -> bool:
	var tool_run := args.has("-s") or args.has("--script")
	if not tool_run:
		return true
	for a in user_args:
		if a.begins_with("--net-url="):
			return true
	return false


func stop() -> void:
	_started = false
	if _retry_timer:
		_retry_timer.stop()
	if client:
		client.close()


func restart() -> void:
	stop()
	resolved_url = ""
	_retry_s = RETRY_FIRST_S
	start()


func is_online() -> bool:
	return client != null and client.is_online()


## Signed in (a guest can see everyone but can't talk).
func can_talk() -> bool:
	return is_online() and client.wallet != ""


## `with_who` false: the connection facts only (server · people here · ping), for a place where the activity
## feed's header already says who you are online as ("Online as a guest · sign in…"): one line, not two.
func status_text(with_who: bool = true) -> String:
	if client == null:
		return "—"
	if not online_enabled:
		return "Online play is off"
	match client.status:
		"online":
			var who := ("signed in as " + NetNames.tag(client.wallet, false, names.record(client.wallet))) if client.wallet != "" else "guest (sign in so others see your name)"
			var ping := (" · %d ms" % client.rtt_ms) if client.rtt_ms >= 0 else ""
			if not with_who:
				return "%s · %d here%s" % [client.server_name, client.peers.size() + 1, ping]
			return "Online · %s · %d here · %s%s" % [client.server_name, client.peers.size() + 1, who, ping]
		"connecting":
			return "Connecting to %s…" % resolved_url
	return "Offline (single-player)%s" % ((" · " + last_error) if last_error != "" else "")


func _connect() -> void:
	if not _started or _connecting or client.status != "offline":
		return
	_connecting = true
	var url := await _discover()
	_connecting = false
	if not _started:
		return
	if url == "":
		_offline("no game server")
		return
	resolved_url = url
	client.signer_wallet = Wallet.address
	var saved := saved_token(url, Wallet.address)
	if saved != "":
		client.use_token(url, saved)  # sent with the welcome: no signature on this launch
	client.connect_to(url)


func _discover() -> String:
	if _url_override != "":
		return normalize_url(_url_override)
	if server_url.strip_edges() != "":
		return normalize_url(server_url)
	var r: Dictionary = await Chain.site.get_json(DISCOVERY_PATH)
	if r.get("ok", false) and r["data"] is Dictionary:
		return discovered_url(String(r["data"].get("url", "")))
	return ""


## Pure: a server address the SITE suggests must be wss:// (TLS), or ws:// to this
## computer; "" otherwise. (An address typed in Settings is the player's own choice.)
static func discovered_url(u: String) -> String:
	var n := normalize_url(u)
	if n.begins_with("wss://"):
		return n
	var host := NetProto.login_host(n)
	return n if n != "" and (host == "localhost" or host == "127.0.0.1") else ""


## https://x → wss://x; ws(s):// kept; anything else → "".
static func normalize_url(u: String) -> String:
	u = u.strip_edges()
	if u.begins_with("https://"):
		u = "wss://" + u.substr(8)
	elif u.begins_with("http://"):
		u = "ws://" + u.substr(7)
	if not (u.begins_with("wss://") or u.begins_with("ws://")) or u.length() > 300 or u.contains(" "):
		return ""
	return u


func _offline(why: String) -> void:
	last_error = why
	if not _logged_offline:
		_logged_offline = true
		print("[Net] single-player: %s (retrying quietly)" % why)
	_retry_timer.start(_retry_s)
	_retry_s = clampf(_retry_s * 2.0, RETRY_MIN_S, RETRY_MAX_S)


func _on_status(s: String) -> void:
	if s == "online":
		_retry_s = RETRY_FIRST_S
		last_error = ""
		_logged_offline = false
		print("[Net] online: %s" % resolved_url)
		client.ask_info()  # where people are (the front door's Explore)
		if _room != "":
			client.join(_room, profile())
		_auto_key = ""
		_auto_check_soon()
		telegram_changed.emit()
	elif s == "offline":
		_signing = false
		_auto_waiting = false
		if not tg_lines.is_empty():
			tg_lines.clear()  # offline: no Telegram here (not "no lines")
		_on_party({})  # offline: the server has dropped us from any party
		telegram_changed.emit()
		if _started and _retry_timer.is_stopped() and not _connecting:
			_offline("no answer from " + resolved_url if resolved_url != "" else "offline")
	status_changed.emit(s)


# ── rooms and presence ─────────────────────────────────────────────────────

func enter_room(qing: String) -> void:
	_room = NetProto.clean_room(qing)
	if activity and _room != "":
		activity.here = _room.get_slice("/", 0)
	if client and client.is_online() and _room != "":
		client.join(_room, profile())


func leave_room() -> void:
	_room = ""
	if client and client.is_online():
		client.leave()


## Name, head and body sent to others (from this wallet's LAU, like the local avatar).
func profile() -> Dictionary:
	var p := {"name": "", "head": "bear", "acc": [], "body": "male"}
	var w := Session.wallet
	if w != "":
		p["body"] = AvatarHeads.local_body(w)
		var ps: PlayerState = Session.player
		if ps != null:
			p["name"] = ps.username
			var pick := AvatarHeads.local_choice(w)
			p["head"] = pick if pick != "" else ps.head_kind()
			p["acc"] = AvatarHeads.accessories_for(ps.username, ps.lau_name, ps.lau_symbol)
	else:
		# A visitor's own look on this machine (LookPicker): a head and body, never a name.
		p["body"] = AvatarHeads.local_body(LookPicker.VISITOR)
		var pick := AvatarHeads.local_choice(LookPicker.VISITOR)
		if pick != "":
			p["head"] = pick
	return p


func refresh_profile() -> void:
	if is_online():
		client.set_profile(profile())


## The server's room counts ([{room, players}], busiest first) as last heard; [] offline or unasked.
func room_counts() -> Array:
	if client == null or not is_online() or not (client.last_info.get("rooms") is Array):
		return []
	return client.last_info["rooms"]


## WP 16.3: the week's weather so far as the game server last told it (S_INFO "weather_week", checked by
## WeatherWeek.from_wire); {} offline, unasked, or from a server that doesn't keep it.
func weather_week() -> Dictionary:
	if client == null or not is_online():
		return {}
	return WeatherWeek.from_wire(client.last_info.get("weather_week"))


func ask_info() -> void:
	if client and is_online():
		client.ask_info()


func send_state(pos: Vector3, yaw: float, flags: int, anim: int = 0) -> void:
	if client:
		if mic and mic.talking:
			flags |= NetProto.F_SPEAKING
		client.send_state(pos, yaw, flags, anim)


# ── chat ───────────────────────────────────────────────────────────────────

## Free chat to everyone in this territory (not on chain). True if it was sent,
## or queued behind a wallet sign-in (a guest with a wallet is asked to sign once).
func send_chat(text: String) -> bool:
	text = NetProto.clean_text(text, NetProto.CHAT_MAX_CHARS)
	if text == "" or not is_online():
		return false
	if client.wallet == "":
		if Wallet.address == "":
			notice.emit("Guests can see everyone but can't talk: connect your wallet, then sign in (a free signature).")
			return false
		_pending_chat.append(text)
		sign_in()
		return true
	return client.send_chat(text)


## One free personal_sign in the browser wallet (then a session token: no more prompts).
## `auto`: the automatic sign-in (a click clears a decline and asks again).
func sign_in(auto: bool = false) -> void:
	if not auto and declined.has(Wallet.address):
		declined.erase(Wallet.address)
		save_settings()
	if not is_online() or client.wallet != "" or _signing:
		return
	if Wallet.address == "":
		notice.emit("Connect your wallet first (the wallet button on the front door).")
		return
	_signing = true
	_auto_waiting = false
	client.signer_wallet = Wallet.address
	notice.emit("Sign-in: approve the free signature in your wallet window (not a transaction).")
	client.sign_in()


func _wallet_signer(message: String) -> String:
	var r: Dictionary = await Wallet.sign_message(message)
	_last_sign_stage = "" if r.get("ok", false) else String(r.get("stage", ""))
	return String(r.get("signature", "")) if r.get("ok", false) else ""


func _on_auth(w: String) -> void:
	_signing = false
	_auto_waiting = false
	if w != "":
		notice.emit("Signed in as %s · others see your name; you can talk now" % NetProto.short_wallet(w))
		for t in _pending_chat:
			client.send_chat(t)
		if client.token != "":
			save_token(client.url, w, client.token)
		refresh_profile()  # the name and head again, now as a signed-in player
		if client.has_telegram():
			client.send_tg_prefs(tg_moments)
	_pending_chat.clear()
	telegram_changed.emit()  # Telegram mode follows the sign-in


func _on_auth_failed(reason: String) -> void:
	var was_signing := _signing
	_signing = false
	_auto_waiting = false
	_pending_chat.clear()
	if reason == "token expired":
		forget_token(client.url, Wallet.address)
		_auto_key = ""
		_auto_check_soon()  # sign the new text instead (the prompt first)
		return
	if was_signing and reason == "the signature was refused" and _last_sign_stage == "sign" and Wallet.address != "":
		declined[Wallet.address] = true
		save_settings()
		notice.emit("Staying a guest: others see you as 'guest'. Sign in any time: F2 · Online, or the bell (%s)." % ControlsHelp.key_of("notifications"))
		return
	notice.emit("Sign-in failed: %s. You can still see everyone." % reason)


## "" | "prompt" (the line is showing; the wallet asks next) | "signing" | "declined" | "signed"
func sign_in_state() -> String:
	if client == null:
		return ""
	if client.wallet != "":
		return "signed"
	if _signing or client.is_signing() or client.token_pending:
		return "signing"
	if _auto_waiting:
		return "prompt"
	if declined.has(Wallet.address):
		return "declined"
	return ""


## Can the player sign in now (online, a wallet, not signed in)? For the Sign in buttons.
func can_sign_in() -> bool:
	return is_online() and client.wallet == "" and Wallet.address != "" and sign_in_state() in ["", "declined"]


func _auto_check_soon() -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.8).timeout
	_auto_check()


## The automatic sign-in (see the top): once per connection and wallet.
func _auto_check() -> void:
	if client == null or not is_online() or client.wallet != "" or _signing or client.is_signing() or client.token_pending or _auto_waiting:
		return
	var w := Wallet.address
	if w == "" or declined.has(w) or (not client.features.has("invites") and not client.features.has("events")):
		return  # no wallet, said no, or a server too old to say who anyone is
	var key := "%s|%s|%d" % [client.url, w, client.my_id]
	if _auto_key == key:
		return
	_auto_key = key
	var saved := saved_token(client.url, w)
	if saved != "" and saved != client.token:
		client.use_token(client.url, saved)
		return
	if not Wallet.is_linked():
		return
	_auto_waiting = true
	notice.emit(AUTO_PROMPT)
	await get_tree().create_timer(AUTO_DELAY_S).timeout
	if not _auto_waiting or not is_online() or client.wallet != "" or Wallet.address != w:
		_auto_waiting = false
		return
	client.signer_wallet = w
	sign_in(true)


## A wallet was connected (or another one): sign in as it.
func _on_wallet_connected(_a: String) -> void:
	client.signer_wallet = Wallet.address
	if client.wallet != "" and client.wallet != Wallet.address:
		notice.emit("Another wallet: signing in to the game server again as %s." % NetProto.short_wallet(Wallet.address))
		client.token = ""
		restart()
		return
	_auto_key = ""
	_auto_check_soon()


# ── session tokens (24 h, per server URL and wallet; only ever sent to that URL) ──

func saved_token(url: String, w: String) -> String:
	if url == "" or w == "":
		return ""
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH) != OK:
		return ""
	var v = c.get_value("sessions", "%s|%s" % [url, w.to_lower()], {})
	if not (v is Dictionary) or int(v.get("exp", 0)) < int(Time.get_unix_time_from_system()) + TOKEN_MARGIN_S:
		return ""
	return String(v.get("token", ""))


func save_token(url: String, w: String, tok: String) -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS_PATH)
	var k := "%s|%s" % [url, w.to_lower()]
	var old = c.get_value("sessions", k, {})
	if old is Dictionary and String(old.get("token", "")) == tok:
		return  # the same session (a token sign-in): its expiry stays
	c.set_value("sessions", k, {"token": tok, "exp": int(Time.get_unix_time_from_system()) + GameServer.TOKEN_TTL_S})
	c.save(SETTINGS_PATH)


func forget_token(url: String, w: String) -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH) != OK:
		return
	var k := "%s|%s" % [url, w.to_lower()]
	if c.has_section_key("sessions", k):
		c.erase_section_key("sessions", k)
		c.save(SETTINGS_PATH)


# ── the activity feed ───────────────────────────────────────────────────────

## This player walked into a place (NetEvents.PLACES) of QING `qing`: players there see it.
func announce_place(place: String, qing: String) -> void:
	if client and is_online():
		client.send_place(place, qing)


## A claim others check on the chain before they show it (NetEvents.CLAIMS).
func claim(kind: String, qing: String) -> void:
	if client and is_online():
		client.send_claim(kind, qing)


func _on_chat(_id: int, w: String, nm: String, text: String, pos: Vector3) -> void:
	if w != "":
		nm = names.display(w)  # the chain's name for the verified wallet, never the claimed one
	if w != "" and w != client.wallet:
		heard[w] = nm
	if is_muted(w):
		return
	chat_received.emit(w, nm, text, pos)


# ── Parties (NetParty) ─────────────────────────────────────────────────────────

func _on_party(pt: Dictionary) -> void:
	if not pt.is_empty():
		for m in pt["members"]:
			m["n"] = names.display(String(m["w"]))  # the chain's name for each verified wallet, never the claimed one
	var before := party
	party = pt
	if before != pt:
		_errand_after(before, pt)
		party_changed.emit(pt)
	_share_finds_if_needed()


# ── The party's pull (WP 18.6, NetParty.C_PARTY_FINDS) ─────────────────────

var _my_finds := {}  ## {qing, seen, cels}: what this player has looked at in the town they are in (TownSearch)


## TownSearch: what you have looked at in `qing`'s town (object ids) and how many cels you found there. Passed to your
## party when you are in one there and the server doesn't have it yet; nothing is sent without a party.
func share_finds(qing: String, seen: Array, cels: int) -> void:
	var f := NetParty.finds_of({"seen": seen, "cels": cels})
	if f.is_empty():
		return
	f["qing"] = qing.to_lower()
	_my_finds = f
	_share_finds_if_needed()


func _share_finds_if_needed() -> void:
	if party.is_empty() or _my_finds.is_empty() or client == null or not client.has_pull():
		return
	if String(party.get("qing", "")) != String(_my_finds["qing"]):
		return
	for m in party["members"]:
		if String(m["w"]) == String(client.wallet):
			if m.get("seen", null) == _my_finds["seen"] and int(m.get("cels", -1)) == int(_my_finds["cels"]):
				return  # the server has it: no echo loop
	client.send_party_finds(_my_finds["seen"], int(_my_finds["cels"]))


## The other members' names (yours left out), in the party's order; [] = no party.
func party_others() -> Array:
	var out: Array = []
	for m in party.get("members", []):
		if String(m["w"]) != String(client.wallet if client else ""):
			out.append(String(m["n"]))
	return out


## "I go alone". "" = asked; else why not.
func leave_party() -> String:
	if party.is_empty():
		return "You are not in a party."
	if client == null or not client.send_party_leave():
		return "Not sent (the connection dropped)."
	return ""


## The muster (WP 14.5): mark a cell of the war table for your party, or clear the mark. "" = asked; else why not.
## Coordination only: a mark is never a claim (NetParty).
func mark_for_party(di: int, dj: int, clear: bool = false) -> String:
	if party.is_empty():
		return "You are not in a party: arrive with friends (or Join me) to share a mark."
	if client == null or not client.has_muster():
		return "This game server keeps no marks (no \"muster\")."
	if not client.send_party_mark(di, dj, clear):
		return "Not sent (the connection dropped)."
	return ""


## A siege turn (WP 14.6): your Code's or Faa's tx hash, passed to your party. "" = sent; else why not. Your party's
## games each read its receipt before they count it (Siege.prove).
func report_turn(tx: String) -> String:
	if party.is_empty() or not party.has("mark"):
		return "No siege: your party needs a mark first."
	if NetParty.tx_of(tx) == "":
		return "That is not a transaction hash (0x + 64 hex)."
	if client == null or not client.has_siege():
		return "This game server passes no siege turns (no \"siege\")."
	if not client.send_party_turn(NetParty.tx_of(tx)):
		return "Not sent (the connection dropped)."
	return ""


# ── The errand (WP 20.11, Errand, NetParty.C_PARTY_ERRAND) ──────────────────

## The errand finished for the three of you (the moment the last step came in): its plan and the steps by member.
signal errand_done(plan: Dictionary, ops_by: Dictionary)

var _route_t0 := -1  ## when this player's route began (this computer's clock, ms); -1 = not walking it


## Your party's errand in `qing` ({} = none: no party of three there).
func errand_plan(qing: String) -> Dictionary:
	return Errand.of_party(party, qing)


## The steps taken so far, by member (op names, as the server passed them on).
func errand_ops() -> Dictionary:
	return Errand.ops_of(party)


func _me() -> String:
	var w := String(client.wallet) if client != null else ""
	return (w if w != "" else String(Session.wallet)).to_lower()  # signed out there is no party, so no role either way


## Your role in `qing`'s errand ("" = none).
func errand_role(qing: String) -> String:
	return String((errand_plan(qing).get("roles", {}) as Dictionary).get(_me(), ""))


## Take step `op` of the errand in `qing`. "" = sent; else why not (checked here first, as the server will).
func errand_step(qing: String, op: String) -> String:
	var p := errand_plan(qing)
	if p.is_empty():
		return "No errand: it takes a party of three in one town."
	var why := Errand.may(p["roles"], _me(), op, errand_ops())
	if why != "":
		return why
	if client == null or not client.has_errand():
		return "This game server keeps no errands (no \"errand\")."
	if not client.send_party_errand(op):
		return "Not sent (the connection dropped)."
	if op == "r1":
		_route_t0 = Time.get_ticks_msec()
	return ""


## Her "undo isolated": take back your own last step (all = every step of yours, as a route that ran out of time does).
func errand_undo(all: bool = false) -> String:
	var mine: Array = errand_ops().get(_me(), [])
	if mine.is_empty():
		return "You have no step of the errand to take back."
	if client == null or not client.has_errand():
		return "This game server keeps no errands (no \"errand\")."
	for i in (mine.size() if all else 1):
		client.send_party_errand("", true)
	if all or mine.size() == 1:
		_route_t0 = -1
	return ""


func errand_me() -> String:
	return _me()


## True while this computer times your route.
func route_running() -> bool:
	return _route_t0 >= 0


## Route steps from before this computer knew (after a reconnect): the clock starts now.
func route_resume() -> void:
	if _route_t0 < 0:
		_route_t0 = Time.get_ticks_msec()


## The route's time left (s), or -1 when you aren't walking it. Past ROUTE_S the route starts over (your steps back).
func route_left_s() -> float:
	if _route_t0 < 0:
		return -1.0
	return float(Errand.ROUTE_S) - float(Time.get_ticks_msec() - _route_t0) / 1000.0


func _errand_after(before: Dictionary, after: Dictionary) -> void:
	var q := String(after.get("qing", ""))
	var p := Errand.of_party(after, q)
	if p.is_empty() or String(before.get("id", "")) != String(after.get("id", "")):
		_route_t0 = -1
		return
	var was := Errand.progress(Errand.ops_of(before))
	var now := Errand.progress(Errand.ops_of(after))
	if bool(now["done"]) and not bool(was["done"]):
		_route_t0 = -1
		var ops := Errand.ops_of(after)
		errand_done.emit(p, ops)
		_errand_note(p, ops)


## The party note under the bell and the errand kept for the book's page (this computer; tool runs keep nothing).
func _errand_note(p: Dictionary, ops: Dictionary) -> void:
	var names := {}
	for m in party.get("members", []):
		names[String(m["w"])] = String(m["n"])
	var reg := get_node_or_null("/root/Registry")
	var t: Dictionary = reg.get_territory(String(p["qing"])) if reg else {}
	names[String(p["qing"])] = String(t.get("name", ""))
	var inv := get_node_or_null("/root/Invites")
	if inv and inv.has_method("add_note"):
		inv.add_note("errand", Errand.done_note(p, ops, _me(), names), String(p["pid"]))
	if not Levels.tool_run():
		Errand.keep(_me(), Errand.entry_of(p, _me(), int(Time.get_unix_time_from_system())))


# ── Song requests (NetJukebox) ──────────────────────────────────────────────

## This server relays song requests and this player may send one (signed in, in a room).
func can_request_song() -> bool:
	return client != null and client.has_jukebox() and client.wallet != "" and _room != ""


## Asks the players in this QING's room for a song. "" = sent; else why not.
func request_song(text: String) -> String:
	if client == null or not is_online():
		return "Not online: no game server answers."
	if not client.has_jukebox():
		return "This game server does not relay song requests."
	if client.wallet == "":
		return "Sign in first (Settings · Online & voice)."
	if _room == "":
		return "Enter a QING first."
	if NetProto.clean_text(text, NetJukebox.TEXT_MAX) == "":
		return "Nothing to send."
	return "" if client.send_song(text, _room) else "Not sent (the connection dropped)."


## WP 27.1: true when this game server keeps ghost partners (listing and fetching need no sign-in; keeping a run does).
func ghosts_here() -> bool:
	return client != null and is_online() and client.features.has("ghost")


func ghost_ask(game: String, v: int) -> bool:
	return ghosts_here() and client.send_ghost(NetGhost.list_msg(game, v))


func ghost_fetch(id: String) -> bool:
	return ghosts_here() and client.send_ghost(NetGhost.get_msg(id))


## Your half of a run played with ghost `id`, and where your machine says it ended. "" = sent; else why not.
func ghost_hand_in(id: String, keys: String, final: Array) -> String:
	if not ghosts_here():
		return "Not online: your run stays on your computer."
	if client.wallet == "":
		return "Sign in to keep a run with a ghost (Settings · Online & voice): this one stays on your computer."
	return "" if client.send_ghost(NetGhost.run_msg(id, keys, final)) else "Not sent (the connection dropped)."


## WP 26.7: your bear growls aloud where you stand (the players in this room hear it). "" = sent; else why not.
func growl_aloud(lesson: String, p: Dictionary) -> String:
	if client == null or not is_online():
		return "Not online: your bear growls for you alone."
	if not client.features.has("growl"):
		return "This game server doesn't carry growls yet: your bear growls for you alone."
	if client.wallet == "":
		return "Sign in to growl aloud (Settings · Online & voice): your bear growls for you alone."
	return "" if client.send_growl(lesson, p) else "Not sent (the connection dropped)."


func _on_growl_heard(d: Dictionary) -> void:
	if is_muted(String(d["w"])):
		return
	d["n"] = names.display(String(d["w"]))  # the chain's names, never the claimed ones
	d["mine"] = int(d["id"]) == client.my_id
	if not (d["duet"] as Dictionary).is_empty():
		d["duet"]["n"] = names.display(String(d["duet"]["w"]))
	GrowlAloud.hear(get_tree(), d)  # at that player's bear, when they are here
	growl_heard.emit(d)


func _on_song_requested(w: String, nm: String, text: String) -> void:
	if is_muted(w):
		return
	nm = names.display(w)  # the chain's name for the verified wallet, never the claimed one
	if w != client.wallet:
		heard[w] = nm
	activity.add_local({"k": "song", "w": w, "n": nm, "text": text})
	song_requested.emit(w, nm, text)


# ── Listen with the DJ (NetJukebox, WP 15.11) ──────────────────────────────

var dj := {}  ## booth → its last state in this room (cleaned; n = the chain's name; offset_ms = server clock − ours)


## "/dj …" in a place with a booth (the arcade's rave, the pub). "" = sent; else why not.
func dj_command(booth: String, text: String) -> String:
	if client == null or not is_online():
		return "Not online: no game server answers."
	if not client.has_dj():
		return "This game server keeps no DJ booth."
	if _room == "":
		return "Enter a QING first."
	var c := NetJukebox.dj_command(text)
	if c.has("why"):
		return String(c["why"])
	if client.wallet == "":
		return "Sign in first (Settings · Online & voice): the booth is for signed-in players."
	return "" if client.send_dj(String(c["op"]), _room, booth, String(c.get("link", "")), String(c.get("title", ""))) else "Not sent (the connection dropped)."


## What plays at a booth here (asked on arriving in the place).
func dj_ask(booth: String) -> void:
	if client != null and client.has_dj() and _room != "":
		client.send_dj("ask", _room, booth)


func _on_dj_state(st: Dictionary) -> void:
	if String(st["room"]) != _room:
		return
	if String(st["w"]) != "":
		st["n"] = names.display(String(st["w"]))  # the chain's name for the verified wallet
	st["offset_ms"] = int(st["now"]) - int(Time.get_unix_time_from_system() * 1000.0)
	dj[String(st["booth"])] = st
	dj_changed.emit(st)


# ── Telegram (the server's bridge; NetTg) ───────────────────────────────────

## The server bridges a Telegram group (it said "telegram" in its welcome).
func telegram_available() -> bool:
	return client != null and client.has_telegram()


## …and this player may write to it (signed in: the server knows the wallet).
func can_telegram() -> bool:
	return telegram_available() and client.wallet != ""


## A line to the Telegram group. "" = sent (the server answers: S_TG brings it back once
## Telegram took it, or telegram_status says why not); "guest" = sign in first (the caller
## shows the steps); else why nothing was sent.
func send_telegram(text: String) -> String:
	if not telegram_available():
		return "No Telegram here: this game server does not bridge one (or no server answers)."
	if client.wallet == "":
		return "guest"
	if NetTg.outgoing_text(text) == "":
		return "Nothing to send."
	tg_last = ""
	return "" if client.send_tg(text) else "Not sent: — (the connection dropped)."


## Who a Telegram line is from, as every surface draws it ("<name> · Telegram", or the
## chain's name for a game line's verified wallet + " (in game)").
func tg_speaker(l: Dictionary) -> String:
	return NetTg.speaker(l, func(w: String) -> String: return names.display(w) if names else NetProto.short_wallet(w))


## F2 · Online: may the server post my game moments (wins, records, arrivals) to its group?
func set_tg_moments(on: bool) -> void:
	tg_moments = on
	save_settings()
	if can_telegram():
		client.send_tg_prefs(on)


func _on_tg_line(l: Dictionary) -> void:
	tg_lines = NetTg.merge(tg_lines, l)
	telegram_changed.emit()


func _on_tg_history(ls: Array) -> void:
	tg_lines = ls
	telegram_changed.emit()


func _on_tg_status(d: Dictionary) -> void:
	if String(d["what"]) == "prefs":
		if d["ok"]:
			tg_moments = bool(d["moments"])
		return
	tg_last = "" if d["ok"] else String(d["error"])
	telegram_status.emit(bool(d["ok"]), tg_last)
	if not d["ok"] and tg_last != "":
		notice.emit("Telegram: " + tg_last)


# ── voice ──────────────────────────────────────────────────────────────────

func _on_voice(id: int, codec: int, data: PackedByteArray) -> void:
	if mute_others:
		return
	var p: Dictionary = client.peers.get(id, {})
	var w := String(p.get("wallet", ""))
	if w != "":
		heard[w] = names.display(w)  # the chain's name (the mute list), never the claimed one
	if is_muted(w):
		return
	var pcm := VoiceCodec.decode(codec, data)
	if not pcm.is_empty():
		voice_pcm.emit(id, pcm, VoiceCodec.level(pcm))


# ── mute list (this computer only) ─────────────────────────────────────────

func mute(w: String) -> void:
	w = NetProto.clean_wallet(w)
	if w != "":
		muted[w] = true
		save_settings()


func unmute(w: String) -> void:
	muted.erase(w.to_lower())
	save_settings()


func is_muted(w: String) -> bool:
	return muted.has(w.to_lower())


# ── leaderboards ───────────────────────────────────────────────────────────

## The best `n` rows of a board, from the server; {ok: false, error: "—"} offline.
func top(board: String, n: int = 10) -> Dictionary:
	if not is_online():
		return {"ok": false, "error": "—"}
	return await client.lb_top(board, n)


## Submits {score, …}; needs a signed-in wallet. {ok: false, error} otherwise.
func submit(board: String, entry: Dictionary) -> Dictionary:
	if not is_online():
		return {"ok": false, "error": "—"}
	if client.wallet == "":
		return {"ok": false, "error": "sign in to submit a score"}
	return await client.lb_submit(board, entry)


# ── the daily challenge (NetDaily; DailyRun calls these) ───────────────────

## True when a server answering here runs the daily board (online and its welcome lists "daily").
func has_daily() -> bool:
	return client != null and client.has_daily()


## The wallet the server's sign-in proved ("" = a guest, or offline).
func signed_wallet() -> String:
	return client.wallet if client != null and is_online() else ""


func daily_start(day: String) -> Dictionary:
	if not has_daily():
		return {"ok": false, "error": "—"}
	if client.wallet == "":
		return {"ok": false, "error": "sign in to play for the board"}
	return await client.daily_start(day)


func daily_submit(day: String, attempt: int, score: int, log_text: String) -> Dictionary:
	if not has_daily():
		return {"ok": false, "error": "—"}
	return await client.daily_submit(day, attempt, score, log_text)


func daily_board(day: String) -> Dictionary:
	if not has_daily():
		return {"ok": false, "error": "—"}
	return await client.daily_board(day)


# ── settings ───────────────────────────────────────────────────────────────

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS_PATH) != OK:
		return
	online_enabled = bool(c.get_value("net", "online", online_enabled))
	server_url = String(c.get_value("net", "server_url", server_url))
	mic_enabled = bool(c.get_value("voice", "mic", mic_enabled))
	mic_device = String(c.get_value("voice", "device", mic_device))
	voice_volume = float(c.get_value("voice", "volume", voice_volume))
	mute_others = bool(c.get_value("voice", "mute_others", mute_others))
	for w in c.get_value("net", "muted", []):
		muted[String(w)] = true
	for w in c.get_value("net", "signin_declined", []):
		declined[String(w)] = true
	tg_moments = bool(c.get_value("telegram", "moments", tg_moments))


func save_settings() -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS_PATH)
	c.set_value("net", "online", online_enabled)
	c.set_value("net", "server_url", server_url)
	c.set_value("net", "muted", muted.keys())
	c.set_value("net", "signin_declined", declined.keys())
	c.set_value("voice", "mic", mic_enabled)
	c.set_value("voice", "device", mic_device)
	c.set_value("voice", "volume", voice_volume)
	c.set_value("voice", "mute_others", mute_others)
	c.set_value("telegram", "moments", tg_moments)
	c.save(SETTINGS_PATH)
