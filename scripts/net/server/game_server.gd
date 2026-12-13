class_name GameServer
extends Node
## The free game server (docs/SERVER.md): runs headless on the owner's own
## laptop and is reached through a tunnel (Tailscale Funnel or Cloudflare
## Tunnel) that provides TLS and hides the laptop's IP. Listens on 127.0.0.1.
##
## What it does: rooms per QING (presence relayed at 10 Hz, quantised), free
## text chat, push-to-talk voice relayed within a radius, wallet sign-in by a
## free personal_sign (ecrecover here, on a worker thread), leaderboards, game
## invites between signed-in players and the move relay of head-to-head games
## (InviteBook, NetMatch: the server orders and stamps moves; both players'
## machines replay them; it never judges a game or touches a wager).
## What it never does: sign, hold keys, or say anything about the chain.
##
## Limits: message size per type (NetProto.MAX_SIZE), a token bucket per
## connection for each kind of message and for bytes, a cap on connections
## (overall, per IP when not behind a tunnel, and still handshaking), a
## handshake and an idle timeout, strikes for malformed input, a global budget
## for signature checks. Logs to user://server/server.log (rotated at 5 MB).

const HANDSHAKE_S := 15.0  # a client loading a territory may not poll for seconds
const IDLE_S := 75.0
const TICK_S := 0.1
const TOKEN_TTL_S := 86400
const MAX_STRIKES := 20
const MAX_FLOOD := 400          # rate-limited drops in the flood window before a disconnect
const FLOOD_WINDOW_S := 20.0
const AUTH_ATTEMPTS := 5
const LOG_MAX_BYTES := 5 * 1024 * 1024
const SLOW_CLIENT_BYTES := 256 * 1024  # skip presence/voice to a client this far behind
const MATCH_LOG_MAX := 600       # moves in one match
const MATCH_IDLE_S := 1800       # a live match with no move for this long is abandoned
const MATCH_KEEP_S := 3600       # finished matches are kept this long (reconnects replay them)
const MAX_LIVE_MATCHES := 2      # live matches per wallet
const ONLINE_MAX := 200          # rows in an S_ONLINE list
const ARG_MAX := 100000          # |move argument|
## Sign-in checks one address may start (each costs ~0.1 s of ecrecover): behind a
## proxy that names the player's address (--proxy-ip-param), one address can't
## take the whole server's budget of 4 a second and keep everyone else a guest.
const AUTH_IP_RATE := 1.0
const AUTH_IP_BURST := 4.0
## Session tokens: a sign-in costs nothing but a signature (throwaway keys sign for
## free), so the table and tokens.json are bounded: a wallet keeps its newest few,
## and the whole table drops the soonest-expiring past the cap.
const TOKENS_PER_WALLET := 8
const MAX_TOKENS := 20000
## Voice: each relayed frame is copied to every listener in range, so one talker
## costs the server (frame × listeners). At most this many talk at once in a room.
const VOICE_TALKERS := 8
const TALKER_IDLE_S := 1.0
## Presence: a position that moves faster than this between two states is a warp
## (a teleport, a loading jump). Bumps from a player who just warped, or was just
## placed, are not relayed: "within 3.5 m" must mean they got there.
const WARP_SPEED := 250.0        # m/s; the fastest vehicle is far below this
const BUMP_SETTLE_S := 1.0
## Leaderboards that take the game's word for a score (no verifier): a cap of their
## own, so they can never fill the server's boards and lock out fair and daily ones.
const MAX_UNVERIFIED_BOARDS := 300

var port := 8787
var bind_address := "127.0.0.1"
var server_name := "dysnomia"
var max_connections := 200
var max_pending := 32
var max_per_ip := 8
var room_cap := 64
var voice_radius := 40.0
var data_dir := "user://server"
var quiet := false
## Host names players reach this server by, besides the Host of each WebSocket request
## (a tunnel that rewrites Host needs its public name here: --public-host=a.example,b.example).
## A sign-in naming any other host is refused: it was signed for another server.
var public_hosts: PackedStringArray = []
## Behind a proxy that writes the player's address into the WebSocket URL (the pBank
## box: Caddy sets `xip` from Cloudflare's CF-Connecting-IP, replacing any the client
## sent): that query parameter's name (--proxy-ip-param=xip). Trusted only on a
## loopback connection. "" (the default) = every address is the TCP peer's.
var proxy_ip_param := ""

var lb: Leaderboards
var _ssang_keys := {}            # live Ssang match id → [player 0's keys, player 1's] ("0"/"1" a step), for spectators (WP 23.6)
var ladder: SsangLadder        # the Ssang ladder (WP 23.5): each season's ratings from agreed matches
var ghosts: GhostBook          # ghost partners (WP 27.1): kept halves of runs for two, each replayed here first
var pairs: PairRecords         # records for two (WP 27.2): each season's best pairs, from results replayed here
var daily: DailyServer         # the daily challenge (NetDaily): attempts, replays, its boards
var weather: WeatherLog        # the week's weather, so far (WP 16.3): window hashes read from the chain, 7 days kept
var weather_on := false        # server_main turns it on (a test server never reads the chain)
var stats := {"connections": 0, "auths": 0, "auth_failures": 0, "chats": 0, "voice_frames": 0, "states": 0,
	"bytes_in": 0, "bytes_out": 0, "kicked": 0, "throttled": 0, "refused": 0, "invites": 0, "matches": 0, "moves": 0}
var invites := InviteBook.new()
var party := NetParty.new()    # her 3-Kid Coop (NetParty): who arrived together
var dj := DjBook.new()         # the DJ booths in the rave and the pub (NetJukebox, WP 15.11)
var watch := NetWatch.new()    # spectators at the tables and their "next" lines (NetWatch, WP 15.5)
var matches := {}             # match id → record (see _open_match)
## The Telegram bridge (NetTg, TelegramBridge): only when TELEGRAM_BOT_TOKEN is set in the
## environment; null otherwise (and the welcome does not list "telegram").
var telegram: TelegramBridge
## The chain's names for wallets (read-only, LauNames), for what the server posts to Telegram.
var names: LauNames
## This run of the server (random, in the welcome): invites and games live in memory only,
## so a client that sees a new boot knows the games it had here are gone.
var boot_id := ""

var _tcp := TCPServer.new()
var _peers := {}               # id → Peer
var _rooms := {}               # room → {id: true}
var _next_id := 1
var _tokens := {}              # sha256(token) → {wallet, exp}: the tokens themselves are never stored
var _tokens_dirty := false     # expiries are saved with the boards (every 10 s)
var _auth_bucket := TokenBucket.new(4.0, 8.0)
var _auth_ip := {}             # address → TokenBucket (AUTH_IP_RATE), for addresses the proxy named
var _talkers := {}             # room → {peer id: last voice frame s}
var _tick := 0.0
var _stats_at := 0.0
var _save_at := 0.0
var _log: FileAccess
var _started_s := 0.0
var _house_at := 0.0
var _mutex := Mutex.new()
var _orphan_tasks: Array[int] = []   # signature checks whose connection closed before they finished


class Peer:
	extends RefCounted
	var id := 0
	var ws: WebSocketPeer
	var ip := ""
	var opened := false
	var connected_s := 0.0
	var last_seen_s := 0.0
	var nonce := ""
	var issued := 0                  # unix time the nonce was handed out (the sign-in expires LOGIN_TTL_S later)
	var host := ""                   # the Host this socket asked for (NetProto.login_host)
	var auth_message := ""
	var wallet := ""
	var name := ""
	var head := "bear"
	var acc: Array = []
	var body := "male"
	var room := ""
	var state := PackedByteArray()   # 18 bytes: sender t u16 + NetProto state
	var state_dirty := false
	var pos := Vector3.ZERO
	var has_pos := false
	var pos_at := 0.0                # when the last position arrived
	var placed_at := -100.0          # when it first had one
	var warp_at := -100.0            # when it last moved faster than WARP_SPEED
	var talk_noticed := false
	var strikes := 0
	var flood := 0
	var flood_at := 0.0
	var auth_task := -1
	var auth_claim := ""
	var auth_sig := ""                # a signature waiting for the server's check budget
	var auth_result := ""
	var auth_attempts := 0
	var guest_noticed := false
	var b_state := TokenBucket.new(15.0, 30.0)
	var b_voice := TokenBucket.new(60.0, 75.0)  # 50 frames a second of speech; a burst was 2.4 s of it at once
	var b_chat := TokenBucket.new(1.0, 4.0)
	var b_ctrl := TokenBucket.new(5.0, 20.0)
	var b_lb := TokenBucket.new(0.5, 4.0)
	var b_invite := TokenBucket.new(0.2, 3.0)   # invites and answers: one every 5 s, bursts of 3
	var b_move := TokenBucket.new(3.0, 8.0)     # game moves and results
	var b_bytes := TokenBucket.new(48000.0, 96000.0)
	var b_msgs := TokenBucket.new(120.0, 240.0)  # every message: 10 states + 50 voice frames a second leave room
	var b_bump := TokenBucket.new(NetBump.SENDER_RATE, NetBump.SENDER_BURST)  # bumps (NetBump)
	var bumped_at := -100.0
	var b_event := TokenBucket.new(NetEvents.SENDER_RATE, NetEvents.SENDER_BURST)  # C_PLACE / C_CLAIM (NetEvents)
	var b_daily := TokenBucket.new(NetDaily.SENDER_RATE, NetDaily.SENDER_BURST)  # C_DAILY_* (NetDaily)
	var b_song := TokenBucket.new(NetJukebox.SENDER_RATE, NetJukebox.SENDER_BURST)  # C_SONG (NetJukebox)
	var b_dj := TokenBucket.new(NetJukebox.DJ_RATE, NetJukebox.DJ_BURST)  # C_DJ (WP 15.11)
	var b_ssang := TokenBucket.new(NetSsang.SENDER_RATE, NetSsang.SENDER_BURST)  # C_SSANG (WP 23.4)
	var b_growl := TokenBucket.new(NetGrowl.SENDER_RATE, NetGrowl.SENDER_BURST)  # C_GROWL (WP 26.7)
	var b_ghost := TokenBucket.new(NetGhost.SENDER_RATE, NetGhost.SENDER_BURST)  # C_GHOST_LIST / GET (WP 27.1)
	var b_ghost_run := TokenBucket.new(NetGhost.RUN_RATE, NetGhost.RUN_BURST)  # C_GHOST_RUN: each is a replay


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func start() -> bool:
	DirAccess.make_dir_recursive_absolute(data_dir)
	_open_log()
	# Precompute the curve and hash tables here: worker threads only read them.
	Keccak.digest(PackedByteArray())
	Secp256k1._setup()
	lb = Leaderboards.new(data_dir.path_join("leaderboards.json"))
	lb.add_verifier("*fair:*", FairVerifier.verify)
	lb.add_verifier("daily:*", DailyServer.refuse_plain)
	daily = DailyServer.new(self, data_dir.path_join("daily.json"))
	ladder = SsangLadder.new(data_dir.path_join("ssang_ladder.json"))
	ghosts = GhostBook.new(data_dir.path_join("ghosts.json"))
	pairs = PairRecords.new(data_dir.path_join("pair_records.json"))
	weather = WeatherLog.new(self, data_dir.path_join("weather_week.json"), weather_on)
	_load_tokens()
	_start_telegram()
	boot_id =Crypto.new().generate_random_bytes(6).hex_encode()
	var err := _tcp.listen(port, bind_address)
	if err != OK:
		log_line("ERROR cannot listen on %s:%d (error %d). Is another server running?" % [bind_address, port, err])
		return false
	_started_s = _now()
	log_line("Dysnomia game server '%s' listening on ws://%s:%d (protocol v%d). Data: %s" % [
		server_name, bind_address, port, NetProto.VERSION, ProjectSettings.globalize_path(data_dir)])
	return true


func stop() -> void:
	for id in _peers.keys():
		var p: Peer = _peers[id]
		p.ws.close(1001, "server stopping")
		if p.auth_task >= 0:
			_orphan_tasks.append(p.auth_task)
			p.auth_task = -1
	for t in _orphan_tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_orphan_tasks.clear()
	_tcp.stop()
	if daily:
		daily.stop()
	if ladder:
		ladder.save()
	if ghosts:
		ghosts.save()
	if pairs:
		pairs.save()
	if weather:
		weather.save()
	if telegram:
		telegram.save_now()
	if lb:
		lb.save()
	_save_tokens()
	log_line("stopped")


func connection_count() -> int:
	return _peers.size()


# ── logging ────────────────────────────────────────────────────────────────

func _open_log() -> void:
	var path := data_dir.path_join("server.log")
	if FileAccess.file_exists(path):
		_log = FileAccess.open(path, FileAccess.READ_WRITE)
		if _log:
			_log.seek_end()
	else:
		_log = FileAccess.open(path, FileAccess.WRITE)


func log_line(text: String) -> void:
	var line := "%s  %s" % [Time.get_datetime_string_from_system(true, true), log_safe(text)]
	if not quiet:
		print(line)
	if _log == null:
		return
	_log.store_line(line)
	_log.flush()
	if _log.get_length() > LOG_MAX_BYTES:
		_log.close()
		var path := ProjectSettings.globalize_path(data_dir.path_join("server.log"))
		DirAccess.remove_absolute(path + ".1")
		DirAccess.rename_absolute(path, path + ".1")
		_log = FileAccess.open(data_dir.path_join("server.log"), FileAccess.WRITE)


## Pure: one log line, whatever a client put in it. Many lines quote client input
## (a host it claims, a move name, a stake); a line break there would forge a second
## log line, and a control character could rewrite the terminal reading it. Breaks
## become \n / \r, other hidden characters \uXXXX.
static func log_safe(s: String) -> String:
	var clean := true
	for ch in s:
		if NetProto.hidden_char(ch.unicode_at(0)):
			clean = false
			break
	if clean:
		return s
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if c == 10:
			out += "\\n"
		elif c == 13:
			out += "\\r"
		elif c == 9:
			out += " "
		elif NetProto.hidden_char(c):
			out += "\\u%04x" % c
		else:
			out += ch
	return out


# ── main loop ──────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	if not _tcp.is_listening():
		return
	var now := _now()
	_accept(now)
	for id in _peers.keys():
		var p: Peer = _peers.get(id)
		if p != null:
			_poll_peer(p, now)
	_tick += delta
	if _tick >= TICK_S:
		_tick = 0.0
		_broadcast_states()
	if daily:
		daily.process(now)
	if weather:
		weather.process(now)
	if now - _save_at > 10.0:
		_save_at = now
		lb.save()
		if ladder:
			ladder.save()
		if ghosts:
			ghosts.save()
		if pairs:
			pairs.save()
		_expire_tokens()
		if _tokens_dirty:
			_save_tokens()
	if now - _house_at > 1.0:
		_house_at = now
		_housekeeping()
		_events_housekeeping(now)
	if now - _stats_at > 300.0:
		_stats_at = now
		log_line("stats: %d connected, %d rooms, %s" % [_peers.size(), _rooms.size(), JSON.stringify(stats)])


func _accept(now: float) -> void:
	while _tcp.is_connection_available():
		var conn := _tcp.take_connection()
		if conn == null:
			break
		var ip := conn.get_connected_host()
		var pending := 0
		var same_ip := 0
		for p in _peers.values():
			if not p.opened:
				pending += 1
			if p.ip == ip:
				same_ip += 1
		if _peers.size() >= max_connections or pending >= max_pending or (not is_loopback(ip) and same_ip >= max_per_ip):
			stats["refused"] += 1
			conn.disconnect_from_host()
			continue
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 2 * NetProto.MAX_MESSAGE + 1024
		ws.outbound_buffer_size = 1024 * 1024
		ws.max_queued_packets = 512
		if ws.accept_stream(conn) != OK:
			conn.disconnect_from_host()
			continue
		var p := Peer.new()
		p.id = _alloc_id()
		p.ws = ws
		p.ip = ip
		p.connected_s = now
		p.last_seen_s = now
		_peers[p.id] = p


static func is_loopback(ip: String) -> bool:
	return ip == "127.0.0.1" or ip == "::1" or ip.begins_with("::ffff:127.") or ip.begins_with("127.")


## Pure: the address to hold a connection to. The TCP peer's, unless it is loopback
## (the tunnel's proxy) and that proxy named the player in the URL's `param`
## (Caddy SETS it, so a client can't supply its own). A missing, empty or malformed
## value keeps the TCP peer's address.
static func client_ip(tcp_ip: String, url: String, param: String) -> String:
	if param == "" or not is_loopback(tcp_ip):
		return tcp_ip
	var q := url.find("?")
	if q < 0:
		return tcp_ip
	var query := url.substr(q + 1)
	var hash := query.find("#")
	if hash >= 0:
		query = query.left(hash)
	var found := ""
	for pair in query.split("&", false):
		var kv := pair.split("=", true, 1)
		if kv[0] == param:
			found = kv[1].uri_decode().strip_edges() if kv.size() > 1 else ""
	if found == "" or found.length() > 45 or not found.is_valid_ip_address():
		return tcp_ip
	return found.to_lower()


func _count_ip(ip: String, except_id: int) -> int:
	var n := 0
	for q in _peers.values():
		if q.id != except_id and q.opened and q.ip == ip:
			n += 1
	return n


func _alloc_id() -> int:
	for _i in 65535:
		var id := _next_id
		_next_id = 1 if _next_id >= 65535 else _next_id + 1
		if not _peers.has(id):
			return id
	return 0


func _poll_peer(p: Peer, now: float) -> void:
	p.ws.poll()
	var st := p.ws.get_ready_state()
	if st == WebSocketPeer.STATE_CONNECTING:
		if now - p.connected_s > HANDSHAKE_S:
			_drop(p, "handshake timeout")
		return
	if st == WebSocketPeer.STATE_CLOSED:
		_drop(p, "closed %d" % p.ws.get_close_code())
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	if not p.opened:
		p.opened = true
		var url := p.ws.get_requested_url()
		p.host = NetProto.login_host(url)
		# The player's own address, when the proxy named it: the per-address cap
		# (8) applies from here, where before every tunnelled player was 127.0.0.1.
		var real := client_ip(p.ip, url, proxy_ip_param)
		if real != p.ip:
			p.ip = real
			if _count_ip(p.ip, p.id) >= max_per_ip:
				stats["refused"] += 1
				p.ws.close(1008, "too many connections from your address")
				_drop(p, "refused: %d connections from one address" % max_per_ip)
				return
		_new_nonce(p)
		stats["connections"] += 1
		# "login" only for clients older than sign-in v2 (they sign what they are sent);
		# current clients build the text themselves from nonce + issued and their own host.
		_send(p, NetProto.json_msg(NetProto.S_WELCOME, {"id": p.id, "nonce": p.nonce, "issued": p.issued, "server": NetProto.login_name(server_name),
			"v": NetProto.VERSION, "login": NetProto.login_message(server_name, p.host, p.nonce, p.issued), "voice_radius": voice_radius, "boot": boot_id,
			"features": NetProto.FEATURES + NetBump.FEATURES + NetEvents.FEATURES + NetDaily.FEATURES + NetJukebox.FEATURES + NetParty.FEATURES + NetWatch.FEATURES + NetSsang.FEATURES + NetGrowl.FEATURES + NetGhost.FEATURES + WeatherLog.FEATURES + _tg_features()}))
		if telegram and telegram.enabled():
			_send(p, NetTg.history_msg(telegram.history))
	var n := 0
	while p.ws.get_available_packet_count() > 0 and n < 200:
		n += 1
		var pkt := p.ws.get_packet()
		p.last_seen_s = now
		stats["bytes_in"] += pkt.size()
		if p.ws.was_string_packet():
			_strike(p, "text frame")
			continue
		if not p.b_bytes.take(now, pkt.size()) or not p.b_msgs.take(now):
			_throttled(p, now)
			continue
		if not NetProto.size_ok(pkt):
			_strike(p, "bad size or type (%d bytes, type %d)" % [pkt.size(), pkt[0] if pkt.size() > 0 else -1])
			continue
		_handle(p, pkt, now)
		if not _peers.has(p.id):
			return
	if p.auth_sig != "":
		_start_auth(p, now)
	if p.auth_task >= 0 and WorkerThreadPool.is_task_completed(p.auth_task):
		WorkerThreadPool.wait_for_task_completion(p.auth_task)
		p.auth_task = -1
		_finish_auth(p)
	if now - p.last_seen_s > IDLE_S:
		_drop(p, "idle")


func _strike(p: Peer, why: String) -> void:
	p.strikes += 1
	if p.strikes == 1 or p.strikes % 5 == 0:
		log_line("peer %d (%s): %s [strike %d]" % [p.id, p.ip, why, p.strikes])
	if p.strikes >= MAX_STRIKES:
		stats["kicked"] += 1
		p.ws.close(1008, "too many malformed messages")
		_drop(p, "kicked: malformed input")


func _throttled(p: Peer, now: float) -> void:
	stats["throttled"] += 1
	if now - p.flood_at > FLOOD_WINDOW_S:
		p.flood_at = now
		p.flood = 0
	p.flood += 1
	if p.flood >= MAX_FLOOD:
		stats["kicked"] += 1
		p.ws.close(1008, "flooding")
		_drop(p, "kicked: flooding")


func _drop(p: Peer, why: String) -> void:
	if not _peers.has(p.id):
		return
	_leave_room(p)
	_peers.erase(p.id)
	watch.unwatch(p.id)
	if p.opened:
		log_line("peer %d left (%s) %s" % [p.id, p.wallet if p.wallet != "" else "guest", why])
	if p.wallet != "" and _peers_of(p.wallet).is_empty():
		_gone[p.wallet] = {"at": _now(), "n": p.name}  # "went offline" (and out of the party) unless back within the grace
	if p.auth_task >= 0:
		_orphan_tasks.append(p.auth_task)  # a signature check still running: waited for in housekeeping
		p.auth_task = -1
	if p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		p.ws.close()


func _send(p: Peer, msg: PackedByteArray) -> void:
	if p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if p.ws.send(msg) == OK:
			stats["bytes_out"] += msg.size()


func _notice(p: Peer, code: String, text: String) -> void:
	_send(p, NetProto.json_msg(NetProto.S_NOTICE, {"code": code, "text": text}))


# ── messages ───────────────────────────────────────────────────────────────

func _handle(p: Peer, msg: PackedByteArray, now: float) -> void:
	var t: int = msg[0]
	match t:
		NetProto.C_STATE:
			if not p.b_state.take(now):
				_throttled(p, now)
				return
			p.state = msg.slice(1)
			var d := NetProto.unpack_state(msg, 3)
			var pos: Vector3 = d["pos"]
			if not p.has_pos:
				p.placed_at = now
			elif is_warp(p.pos, pos, now - p.pos_at):
				p.warp_at = now
			p.pos = pos
			p.pos_at = now
			p.has_pos = true
			p.state_dirty = true
			stats["states"] += 1
		NetProto.C_VOICE:
			_voice(p, msg, now)
		NetProto.C_CHAT:
			_chat(p, msg, now)
		NetProto.C_PING:
			if p.b_ctrl.take(now):
				_send(p, NetProto.ping_msg(NetProto.S_PONG, msg.decode_u32(1)))
		NetProto.C_JOIN:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_join(p, NetProto.json_body(msg))
		NetProto.C_PROFILE:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_set_profile(p, NetProto.json_body(msg))
			if p.room != "":
				_room_send(p.room, _peer_msg(p), -1)
		NetProto.C_LEAVE:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_leave_room(p)
			if p.wallet != "" and _peers_of(p.wallet).all(func(o): return o.room == ""):
				_party_tell(party.leave(p.wallet, _now()), p.wallet)  # left the territory for the front door
		NetProto.C_AUTH:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_auth(p, NetProto.json_body(msg), now)
		NetProto.C_LB_TOP:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			var b := NetProto.json_body(msg)
			var board := Leaderboards.clean_board(NetProto.str_of(b.get("board", "")))
			if SsangLadder.season_of_board(board) >= 0 and ladder:  # "ssang:<season>": the Ssang ladder (WP 23.5)
				var lad := ladder.board(SsangLadder.season_of_board(board), NetProto.int_of(b.get("n", 10)), p.wallet)
				lad["req"] = NetProto.int_of(b.get("req", 0))
				lad["ok"] = true
				lad["board"] = board
				lad["error"] = ""
				_send(p, NetProto.json_msg(NetProto.S_LB, lad))
				return
			var pb := PairRecords.parse_board(board)
			if not pb.is_empty() and pairs:  # "pair:<game>.<v>:<season>": records for two (WP 27.2)
				var ans := pairs.board(int(pb["season"]), String(pb["game"]), int(pb["v"]), NetProto.int_of(b.get("n", 10)))
				ans.merge({"req": NetProto.int_of(b.get("req", 0)), "ok": true, "board": board, "error": "",
					"now": season_now()})
				_send(p, NetProto.json_msg(NetProto.S_LB, ans))
				return
			if SeasonBoard.server_board(board) != {}:  # "<qing>/season:<game>": read from the room's lines (WP 15.8)
				_season_top(p, NetProto.int_of(b.get("req", 0)), board, NetProto.int_of(b.get("n", 10)))
				return
			_send(p, NetProto.json_msg(NetProto.S_LB, {"req": NetProto.int_of(b.get("req", 0)), "ok": board != "", "board": board,
				"rows": lb.top(board, NetProto.int_of(b.get("n", 10))) if board != "" else [], "error": "" if board != "" else "bad board id"}))
		NetProto.C_LB_SUBMIT:
			_lb_submit(p, NetProto.json_body(msg), now)
		NetBump.C_BUMP:
			_bump(p, msg, now)
		NetEvents.C_PLACE:
			_place(p, msg, now)
		NetEvents.C_CLAIM:
			_claim(p, msg, now)
		NetParty.C_PARTY_LEAVE:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			if p.wallet != "":
				_party_tell(party.leave(p.wallet, _now()), p.wallet)
		NetParty.C_PARTY_MARK:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			if p.wallet != "":  # a party's mark: coordination between members, never a claim (NetParty)
				_party_tell(party.mark(p.wallet, NetParty.mark_of(NetProto.json_body(msg)), _now()))
		NetParty.C_PARTY_TURN:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			if p.wallet != "":  # a siege turn's tx: passed on, never judged here (each client reads the receipt)
				_party_tell(party.turn(p.wallet, NetProto.str_of(NetProto.json_body(msg).get("tx", "")), _now()))
		NetParty.C_PARTY_FINDS:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			if p.wallet != "":  # WP 18.6: object ids and a count, passed to the party; nothing kept past it
				_party_tell(party.finds(p.wallet, NetParty.finds_of(NetProto.json_body(msg)), _now()))
		NetParty.C_PARTY_ERRAND:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			if p.wallet != "":  # WP 20.11: an errand step's name (or an undo of your own), checked for role and order only
				_party_tell(party.errand(p.wallet, Errand.body_of(NetProto.json_body(msg)), _now()))
		NetJukebox.C_SONG:
			_song(p, msg, now)
		NetGrowl.C_GROWL:
			_growl(p, msg, now)
		NetGhost.C_GHOST_LIST, NetGhost.C_GHOST_GET:
			if not p.b_ghost.take(now):
				_throttled(p, now)
				return
			_ghost_ask(p, t, NetProto.json_body(msg))
		NetGhost.C_GHOST_RUN:
			if not p.b_ghost_run.take(now):
				_send(p, NetProto.json_msg(NetGhost.S_GHOST_RUN, {"id": "", "ok": false, "why": "One run every 20 s: try again shortly."}))
				return
			_ghost_run(p, NetProto.json_body(msg))
		NetJukebox.C_DJ:
			_dj(p, msg, now)
		NetSsang.C_SSANG:
			if not p.b_ssang.take(now):
				_throttled(p, now)
				return
			_ssang(p, NetProto.json_body(msg))
		NetWatch.C_WATCH:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_watch(p, NetProto.json_body(msg))
		NetDaily.C_DAILY_START, NetDaily.C_DAILY_SUBMIT, NetDaily.C_DAILY_BOARD:
			daily.handle(p, msg, now)
		NetTg.C_TG:
			_tg_chat(p, msg, now)
		NetTg.C_TG_PREFS:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_tg_prefs(p, msg)
		NetProto.C_INFO:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			var b := NetProto.json_body(msg)
			_send(p, NetProto.json_msg(NetProto.S_INFO, info(NetProto.int_of(b.get("req", 0)), now)))
		NetProto.C_ONLINE:
			if not p.b_ctrl.take(now):
				_throttled(p, now)
				return
			_online(p, NetProto.json_body(msg))
		NetProto.C_INVITE:
			if not p.b_invite.take(now):
				_refuse(p, "invite", "Slow down: one invite every few seconds.")
				return
			_invite(p, NetProto.json_body(msg))
		NetProto.C_ANSWER:
			if not p.b_invite.take(now):
				_refuse(p, "answer", "Slow down.")
				return
			_answer(p, NetProto.json_body(msg))
		NetProto.C_MOVE:
			if not p.b_move.take(now):
				_throttled(p, now)
				_refuse(p, "move", "Slow down: too many moves.")
				return
			_move(p, NetProto.json_body(msg))
		NetProto.C_RESULT:
			if not p.b_move.take(now):
				_throttled(p, now)
				return
			_result(p, NetProto.json_body(msg))
		_:
			_strike(p, "unknown type %d" % t)


## What the server is doing, for the site's pulse node (entropy-ai-pulse/pulse-node)
## and anyone else who asks: counts only, never wallets or positions.
func info(req: int, now: float) -> Dictionary:
	var players := 0
	var signed_in := 0
	for p in _peers.values():
		if p.room != "":
			players += 1
			if p.wallet != "":
				signed_in += 1
	var rooms: Array = []
	for r in _rooms:
		rooms.append({"room": r, "players": (_rooms[r] as Dictionary).size()})
	rooms.sort_custom(func(a, b): return int(a["players"]) > int(b["players"]))
	var boards: Array = []
	for id in lb.boards:
		boards.append({"board": id, "rows": (lb.boards[id] as Array).size()})
	boards.sort_custom(func(a, b): return int(a["rows"]) > int(b["rows"]))
	var out := {"req": req, "server": server_name, "v": NetProto.VERSION, "uptime_s": int(now - _started_s),
		"connections": _peers.size(), "players": players, "signed_in": signed_in, "guests": players - signed_in,
		"rooms": rooms.slice(0, 200), "boards": boards.slice(0, 200)}
	var ww := weather.wire() if weather else {}
	if not ww.is_empty():
		out["weather_week"] = ww  # WP 16.3: the week so far, from the window hashes this server read
	return out


func _set_profile(p: Peer, b: Dictionary) -> void:
	p.name = NetProto.clean_text(NetProto.str_of(b.get("name", "")), NetProto.NAME_MAX_CHARS)
	var head := NetProto.str_of(b.get("head", "bear"))
	p.head = head if head.is_valid_identifier() and head.length() <= 16 else "bear"
	var body := NetProto.str_of(b.get("body", "male"))
	p.body = body if body in ["male", "female"] else "male"
	p.acc = []
	if b.get("acc") is Array:
		for a in (b["acc"] as Array).slice(0, 4):
			if a is String and (a as String).is_valid_identifier() and (a as String).length() <= 16:
				p.acc.append(a)


func _peer_msg(p: Peer) -> PackedByteArray:
	return NetProto.json_msg(NetProto.S_PEER, {"id": p.id, "wallet": p.wallet, "guest": p.wallet == "",
		"name": p.name, "head": p.head, "acc": p.acc, "body": p.body})


func _join(p: Peer, b: Dictionary) -> void:
	var room := NetProto.clean_room(NetProto.str_of(b.get("room", "")))
	if room == "":
		_notice(p, "room", "That room is not a QING address.")
		return
	_set_profile(p, b)
	if room == p.room:
		return
	_leave_room(p)
	var members: Dictionary = _rooms.get(room, {})
	if members.size() >= room_cap:
		_notice(p, "full", "This territory is full right now (%d players)." % room_cap)
		return
	members[p.id] = true
	_rooms[room] = members
	p.room = room
	p.state_dirty = p.state.size() == 18
	_send(p, NetProto.json_msg(NetProto.S_ROOM, {"room": room, "peers": members.size()}))
	var states: Array = []
	for id in members:
		if id == p.id:
			continue
		var o: Peer = _peers[id]
		_send(p, _peer_msg(o))
		if o.state.size() == 18:
			states.append([o.id, o.state])
	if not states.is_empty():
		_send(p, NetProto.states_msg(states))
	_room_send(room, _peer_msg(p), p.id)
	log_line("peer %d (%s) joined %s · %d here" % [p.id, p.wallet if p.wallet != "" else "guest", room, members.size()])
	_announce_arrival(p, room)
	if p.wallet != "":
		_party_tell(party.join(p.wallet, p.name, room, _now()))
		for k in watch.leave_other_rooms(p.wallet, room.get_slice("/", 0)):  # WP 27.3: gone to another QING: out of its lines
			_queue_tell(String(k).get_slice("|", 0), String(k).get_slice("|", 1))
			_open_tell(String(k).get_slice("|", 0))
			_to_wallets([p.wallet], NetProto.json_msg(NetWatch.S_WATCH, watch.queue_notice(String(k).get_slice("|", 0),
				String(k).get_slice("|", 1), p.wallet)))
	_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"open": {"room": room.get_slice("/", 0), "rows": watch.open_rows(matches,
		room.get_slice("/", 0), _now())}}))  # WP 27.3: who waits for a partner here


func _leave_room(p: Peer) -> void:
	if p.room == "":
		return
	for rb in dj.drop_peer(p.id, p.room):  # a DJ who leaves the room leaves the booth
		_dj_tell(String(rb[0]), String(rb[1]))
	var members: Dictionary = _rooms.get(p.room, {})
	members.erase(p.id)
	if members.is_empty():
		_rooms.erase(p.room)
	else:
		_room_send(p.room, NetProto.id_msg(NetProto.S_PEER_LEAVE, p.id), -1)
	p.room = ""


func _room_send(room: String, msg: PackedByteArray, except_id: int) -> void:
	for id in _rooms.get(room, {}):
		if id != except_id:
			_send(_peers[id], msg)


func _broadcast_states() -> void:
	for room in _rooms:
		var members: Dictionary = _rooms[room]
		var entries: Array = []
		for id in members:
			var p: Peer = _peers[id]
			if p.state_dirty and p.state.size() == 18:
				entries.append([id, p.state])
				p.state_dirty = false
		if entries.is_empty():
			continue
		for id in members:
			var to: Peer = _peers[id]
			if to.ws.get_current_outbound_buffered_amount() > SLOW_CLIENT_BYTES:
				continue
			var mine := entries.filter(func(e): return e[0] != id)
			while not mine.is_empty():
				_send(to, NetProto.states_msg(mine.slice(0, 255)))
				mine = mine.slice(255)


func _chat(p: Peer, msg: PackedByteArray, now: float) -> void:
	if p.room == "":
		return
	if p.wallet == "":
		_notice(p, "guest", "Guests can see everyone but can't talk. Sign in with your wallet (a free signature, F2 · Online).")
		return
	if not p.b_chat.take(now):
		stats["throttled"] += 1
		_notice(p, "slow", "Slow down: one message a second.")
		return
	var text := NetProto.clean_text(NetProto.str_of(NetProto.json_body(msg).get("text", "")), NetProto.CHAT_MAX_CHARS)
	if text == "":
		return
	stats["chats"] += 1
	log_line("chat %s %s (%s): %s" % [p.room.left(10), p.wallet, p.name, text])
	_room_send(p.room, NetProto.json_msg(NetProto.S_CHAT, {"id": p.id, "wallet": p.wallet, "name": p.name, "text": text,
		"pos": [p.pos.x, p.pos.y, p.pos.z] if p.has_pos else []}), -1)


func _voice(p: Peer, msg: PackedByteArray, now: float) -> void:
	if p.wallet == "":
		if not p.guest_noticed:
			p.guest_noticed = true
			_notice(p, "guest", "Guests can listen but can't talk. Sign in with your wallet to use voice.")
		return
	if p.room == "" or not p.has_pos or msg.size() < 5:
		return
	if not p.b_voice.take(now):
		_throttled(p, now)
		return
	var codec: int = msg[3]
	if codec != NetProto.CODEC_ADPCM and codec != NetProto.CODEC_ULAW:
		_strike(p, "unknown codec %d" % codec)
		return
	if msg.size() > voice_max_size(codec):
		_strike(p, "voice frame of %d bytes" % msg.size())
		return
	if not _may_talk(p, now):
		stats["voice_crowded"] = int(stats.get("voice_crowded", 0)) + 1
		if not p.talk_noticed:
			p.talk_noticed = true
			_notice(p, "voice_busy", "%d people are already talking here: wait for a gap." % VOICE_TALKERS)
		return
	stats["voice_frames"] += 1
	var out := NetProto.voice_relay(p.id, msg)
	var r2 := voice_radius * voice_radius
	for id in _rooms.get(p.room, {}):
		if id == p.id:
			continue
		var o: Peer = _peers[id]
		if o.has_pos and o.pos.distance_squared_to(p.pos) <= r2 and o.ws.get_current_outbound_buffered_amount() < SLOW_CLIENT_BYTES:
			_send(o, out)


## Pure: the largest C_VOICE a codec makes: [type][seq u16][codec] + one 20 ms frame
## (IMA-ADPCM 3-byte header + 160 B; µ-law 320 B). NetProto's 700 B ceiling let a
## frame be 4× a real one, and every byte is copied to each listener in range.
static func voice_max_size(codec: int) -> int:
	match codec:
		NetProto.CODEC_ADPCM:
			return 4 + 3 + NetProto.VOICE_FRAME / 2
		NetProto.CODEC_ULAW:
			return 4 + NetProto.VOICE_FRAME
	return 0


## May `p` talk now? Yes if it was already one of the room's talkers (a frame within
## TALKER_IDLE_S), or if fewer than VOICE_TALKERS are.
func _may_talk(p: Peer, now: float) -> bool:
	var t: Dictionary = _talkers.get(p.room, {})
	for id in t.keys():
		if now - float(t[id]) > TALKER_IDLE_S or not _peers.has(id) or (_peers[id] as Peer).room != p.room:
			t.erase(id)
	if not t.has(p.id) and t.size() >= VOICE_TALKERS:
		_talkers[p.room] = t
		return false
	t[p.id] = now
	_talkers[p.room] = t
	p.talk_noticed = false
	return true


# ── sign-in ────────────────────────────────────────────────────────────────

func _auth(p: Peer, b: Dictionary, now: float) -> void:
	if p.wallet != "" or p.auth_task >= 0 or p.auth_sig != "":
		return
	var tok := NetProto.str_of(b.get("token", ""))
	if tok != "":
		var rec: Dictionary = _tokens.get(tok.sha256_text(), {})
		if not rec.is_empty() and int(rec["exp"]) > Time.get_unix_time_from_system():
			_authed(p, String(rec["wallet"]), tok)
		else:
			_send(p, NetProto.json_msg(NetProto.S_AUTH, {"ok": false, "reason": "token expired", "token_expired": true}))
		return
	p.auth_attempts += 1
	if p.auth_attempts > AUTH_ATTEMPTS:
		_send(p, NetProto.json_msg(NetProto.S_AUTH, {"ok": false, "reason": "too many attempts; reconnect"}))
		return
	var claim := NetProto.clean_wallet(NetProto.str_of(b.get("wallet", "")))
	var sig := NetProto.str_of(b.get("sig", ""))
	if claim == "" or sig.length() != 132:
		_send(p, NetProto.json_msg(NetProto.S_AUTH, {"ok": false, "reason": "malformed sign-in"}))
		return
	var host := NetProto.str_of(b.get("host", p.host)).strip_edges().to_lower()
	if not host_ok(host, p.host, public_hosts):
		log_line("peer %d sign-in refused: signed for host '%s', this socket is for '%s'" % [p.id, host.left(80), p.host])
		_auth_refused(p, "that signature was made for another server (%s); sign in again here" % host.left(80))
		return
	if int(Time.get_unix_time_from_system()) > p.issued + NetProto.LOGIN_TTL_S:
		_auth_refused(p, "the sign-in text expired; sign the new one")
		return
	p.auth_claim = claim
	p.auth_message = NetProto.login_message(server_name, host, p.nonce, p.issued)
	p.auth_sig = sig
	# The check waits its turn (4 a second for the whole server) instead of being refused:
	# a crowd signing in at once (an event, a server restart without tokens) would otherwise
	# get "server busy" after approving the signature in their wallet, and stay guests.
	_start_auth(p, now)


## Starts a queued signature check when the server-wide budget allows (each frame).
func _start_auth(p: Peer, now: float) -> void:
	if p.auth_sig == "" or p.auth_task >= 0:
		return
	# An address the proxy named gets its own share first (AUTH_IP_RATE): its queue
	# waits behind its own budget, not everyone's. A loopback peer (no proxy, a
	# local tool) has only the server-wide budget, as before.
	var ipb: TokenBucket = null
	if not is_loopback(p.ip):
		ipb = _auth_ip.get(p.ip)
		if ipb == null:
			ipb = TokenBucket.new(AUTH_IP_RATE, AUTH_IP_BURST)
			_auth_ip[p.ip] = ipb
		if not ipb.take(now):
			return
	if not _auth_bucket.take(now):
		if ipb != null:
			ipb.tokens = minf(ipb.burst, ipb.tokens + 1.0)  # not spent: the server had no room
		return
	var sig := p.auth_sig
	p.auth_sig = ""
	p.auth_task = WorkerThreadPool.add_task(_auth_job.bind(p, p.auth_message, sig), false, "ecrecover")


## Pure: may a sign-in name `host`? The Host this socket asked for, or one of the
## configured public names. Never "" (a request without Host can't be signed for).
static func host_ok(host: String, socket_host: String, publics: PackedStringArray) -> bool:
	if host == "":
		return false
	return host == socket_host or publics.has(host)


func _new_nonce(p: Peer) -> void:
	p.nonce = Crypto.new().generate_random_bytes(16).hex_encode()
	p.issued = int(Time.get_unix_time_from_system())


func _auth_refused(p: Peer, reason: String) -> void:
	stats["auth_failures"] += 1
	_new_nonce(p)
	_send(p, NetProto.json_msg(NetProto.S_AUTH, {"ok": false, "reason": reason, "nonce": p.nonce, "issued": p.issued,
		"login": NetProto.login_message(server_name, p.host, p.nonce, p.issued)}))


## Worker thread: pure math, writes only to this peer's auth_result.
func _auth_job(p: Peer, message: String, sig: String) -> void:
	var who := EthSign.recover_personal(message, sig)
	_mutex.lock()
	p.auth_result = who
	_mutex.unlock()


func _finish_auth(p: Peer) -> void:
	_mutex.lock()
	var who := p.auth_result
	_mutex.unlock()
	# A fresh nonce either way: a signature is good for one attempt.
	if who != "" and who == p.auth_claim:
		_new_nonce(p)
		var tok := Crypto.new().generate_random_bytes(24).hex_encode()
		_tokens[tok.sha256_text()] = {"wallet": who, "exp": int(Time.get_unix_time_from_system()) + TOKEN_TTL_S}
		prune_tokens(_tokens, who, TOKENS_PER_WALLET, MAX_TOKENS)
		# Written now, so a restart keeps the session. Bounded: sign-ins pass the
		# signature budget (4 a second) and the table is capped (MAX_TOKENS).
		_save_tokens()
		_authed(p, who, tok)
	else:
		log_line("peer %d sign-in refused: claimed %s, signature recovers %s" % [p.id, p.auth_claim, who if who != "" else "nothing"])
		_auth_refused(p, "the signature does not match that wallet")


func _authed(p: Peer, wallet: String, tok: String) -> void:
	p.wallet = wallet
	stats["auths"] += 1
	log_line("peer %d signed in as %s" % [p.id, wallet])
	_send(p, NetProto.json_msg(NetProto.S_AUTH, {"ok": true, "wallet": wallet, "token": tok}))
	if p.room != "":
		_room_send(p.room, _peer_msg(p), -1)
	_announce_online(p)
	# Back after a reconnect: this wallet's invites and games, so the panel and the table resume.
	for inv in invites.for_wallet(wallet):
		_send(p, NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
	for id in matches:
		var mr: Dictionary = matches[id]
		if (mr["players"] as Array).has(wallet):
			_send(p, NetProto.json_msg(NetProto.S_MATCH, {"match": mr}))


## Pure (on the table it is given): keep `wallet`'s newest `per_wallet` tokens, then
## the whole table to `total`, dropping the soonest to expire. A sign-in is free to
## anyone with a key, so without this the table — and tokens.json, which was
## rewritten whole on every sign-in — grew with every throwaway wallet.
static func prune_tokens(tokens: Dictionary, wallet: String, per_wallet: int, total: int) -> void:
	var mine: Array = []
	for t in tokens:
		if String(tokens[t]["wallet"]) == wallet:
			mine.append(t)
	if mine.size() > per_wallet:
		mine.sort_custom(func(a, b): return int(tokens[a]["exp"]) < int(tokens[b]["exp"]))
		for t in mine.slice(0, mine.size() - per_wallet):
			tokens.erase(t)
	if tokens.size() > total:
		var all := tokens.keys()
		all.sort_custom(func(a, b): return int(tokens[a]["exp"]) < int(tokens[b]["exp"]))
		for t in all.slice(0, all.size() - total):
			tokens.erase(t)


func _expire_tokens() -> void:
	var now := int(Time.get_unix_time_from_system())
	for t in _tokens.keys():
		if int(_tokens[t]["exp"]) < now:
			_tokens.erase(t)
			_tokens_dirty = true


func _load_tokens() -> void:
	var path := data_dir.path_join("tokens.json")
	if not FileAccess.file_exists(path):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if j is Dictionary:
		for t in j:
			if j[t] is Dictionary and NetProto.clean_wallet(String(j[t].get("wallet", ""))) != "":
				var k := String(t)
				if k.length() != 64:  # a raw token from before the file kept hashes only
					k = k.sha256_text()
				_tokens[k] = {"wallet": String(j[t]["wallet"]), "exp": int(j[t].get("exp", 0))}


func _save_tokens() -> void:
	var f := FileAccess.open(data_dir.path_join("tokens.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_tokens))
		_tokens_dirty = false


# ── leaderboards ───────────────────────────────────────────────────────────

## A season's board for the site (WP 15.8, SERVER.md §5b): this QING's room lines replayed (FairBoard), cut to the season
## running at the head (SeasonBoard). Read from the chain as every client reads it; nothing submitted, nothing kept here.
func _season_top(p: Peer, req: int, board: String, n: int) -> void:
	var sb := SeasonBoard.server_board(board)
	var st: Dictionary = await FairBoard.read(String(sb["qing"]))
	if not _peers.has(p.id):
		return
	var ok: bool = st.get("ok", false) or not st.get("rows", []).is_empty()
	_send(p, NetProto.json_msg(NetProto.S_LB, {"req": req, "ok": ok, "board": board,
		"rows": SeasonBoard.server_rows(st, String(sb["game"]), clampi(n, 1, 100)) if ok else [],
		"error": "" if ok else String(st.get("error", "the room's lines could not be read"))}))


func _lb_submit(p: Peer, b: Dictionary, now: float) -> void:
	var req := NetProto.int_of(b.get("req", 0))
	if p.wallet == "":
		_send(p, NetProto.json_msg(NetProto.S_LB, {"req": req, "ok": false, "error": "sign in to submit a score"}))
		return
	if not p.b_lb.take(now):
		_send(p, NetProto.json_msg(NetProto.S_LB, {"req": req, "ok": false, "error": "slow down"}))
		return
	var entry = b.get("entry", {})
	if not (entry is Dictionary):
		_send(p, NetProto.json_msg(NetProto.S_LB, {"req": req, "ok": false, "error": "entry must be an object"}))
		return
	var board := NetProto.str_of(b.get("board", ""))
	var why := board_policy(Leaderboards.clean_board(board), _known_territory, _unverified_boards())
	if why != "":
		_send(p, NetProto.json_msg(NetProto.S_LB, {"req": req, "ok": false, "error": why}))
		return
	var res: Dictionary = await lb.submit(board, entry, p.wallet, p.name)
	if not _peers.has(p.id):
		return
	res["req"] = req
	if res.get("ok", false):
		log_line("score %s %s %d (%s)" % [board, p.wallet, int(res["row"]["score"]), res["row"]["check"]])
		if int(res.get("rank", 0)) == 1 and not res.has("kept"):
			_event({"k": "record", "w": p.wallet, "n": p.name, "board": Leaderboards.clean_board(board), "score": int(res["row"]["score"]),
				"verified": bool(res["row"].get("verified", false))}, "signed")
	_send(p, NetProto.json_msg(NetProto.S_LB, res))


## Which boards a score may go on: "" if fine, else why not. Only the shapes the game
## uses, with real games and a real territory:
##   daily:<day>                      (its verifier takes only replayed runs)
##   <qing>/fair:<midway game>        (verified: ticket receipt + replay)
##   <qing>/arcade:<arcade game>      (unverified: capped at MAX_UNVERIFIED_BOARDS)
## Before this, any signed-in wallet — and a wallet is a free key — could open boards
## with any name until the server's 500 were used up, which locked out every new
## fair and daily board for good (the file keeps them).
## `known_qing` (Callable(qing) -> bool) says whether a QING exists; `unverified` is
## the count of arcade boards that already exist (a new one past the cap is refused).
static func board_policy(board: String, known_qing: Callable, unverified: Dictionary) -> String:
	if board == "":
		return "bad board id"
	if board.begins_with("daily:"):
		return ""
	var parts := board.split("/", true)
	if parts.size() != 2 or NetProto.clean_wallet(parts[0]) == "":
		return "unknown board"
	var kind_id := parts[1].split(":", true)
	if kind_id.size() != 2:
		return "unknown board"
	var kind := kind_id[0]
	var id := kind_id[1]
	match kind:
		"fair":
			var midway: GDScript = load(FairVerifier.MIDWAY)
			if midway == null or not midway.call("has_game", id):
				return "unknown fair game"
		"arcade":
			var e: Dictionary = ArcadeCatalog.find(id)
			if e.is_empty() or not bool(e.get("playable", false)):
				return "unknown arcade game"
			if not unverified.has(board) and int(unverified.get("_count", 0)) >= MAX_UNVERIFIED_BOARDS:
				return "too many arcade boards"
		_:
			return "unknown board"
	if known_qing.is_valid() and not known_qing.call(parts[0]):
		return "unknown territory"
	return ""


## The arcade (unverified) boards that exist: {board: true, "_count": n}.
func _unverified_boards() -> Dictionary:
	var out := {"_count": 0}
	for id in lb.boards:
		if String(id).contains("/arcade:"):
			out[id] = true
			out["_count"] += 1
	return out


## Is this a QING in the registry snapshot? No registry (a bare test server): yes.
func _known_territory(qing: String) -> bool:
	var reg := get_node_or_null("/root/Registry")
	if reg == null or not reg.has_method("get_territory"):
		return true
	return not (reg.get_territory(qing) as Dictionary).is_empty()


# ── invites and head-to-head games ─────────────────────────────────────────
# Only signed-in wallets may list, invite, answer or move; everything is sent to
# every connection of the two wallets involved, and to nobody else.

static func _unix_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func _refuse(p: Peer, what: String, error: String) -> void:
	_send(p, NetProto.json_msg(NetProto.S_REFUSED, {"what": what, "error": error}))


func _peers_of(wallet: String) -> Array:
	var out: Array = []
	if wallet == "":
		return out
	for p in _peers.values():
		if p.wallet == wallet:
			out.append(p)
	return out


## Tells the members of each changed party (and `gone`, the one who left) who is in it now (NetParty.S_PARTY).
func _party_tell(changed: Array, gone: String = "") -> void:
	for pid in changed:
		var n: Array = party.notice(String(pid), gone)
		if not (n[0] as Array).is_empty():
			_to_wallets(n[0], NetProto.json_msg(NetParty.S_PARTY, n[1]))
		gone = ""  # only the party they left


func _to_wallets(wallets: Array, msg: PackedByteArray) -> void:
	var done := {}
	for w in wallets:
		if done.has(w):
			continue
		done[w] = true
		for p in _peers_of(w):
			_send(p, msg)


# ── spectators and the next line (NetWatch, WP 15.5) ─────────────────────────

func _watch(p: Peer, raw: Dictionary) -> void:
	var b := NetWatch.clean_request(raw)
	if b.is_empty():
		_strike(p, "bad watch request")
		return
	match String(b["op"]):
		"tables":
			var tb := watch.tables(matches, b["room"])
			tb["open"] = {"room": String(b["room"]).to_lower(), "rows": watch.open_rows(matches, b["room"], _now())}  # WP 27.3
			_send(p, NetProto.json_msg(NetWatch.S_WATCH, tb))
		"watch":
			var mr: Dictionary = matches.get(b["match"], {})
			if mr.is_empty():
				_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"watching": "", "error": "That game is over or gone."}))
				return
			if not watch.watch(p.id, b["match"]):
				_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"watching": "", "error": "%d are watching that game already." % NetWatch.MAX_WATCHERS}))
				return
			_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"watching": b["match"]}))
			_send(p, NetProto.json_msg(NetProto.S_MATCH, {"match": mr}))  # the whole log: the watcher replays from the break
			for m in NetSsang.catch_up(_ssang_keys, String(mr["id"])):  # Ssang (WP 23.6): both players' keys so far, then the live ones as they come
				_send(p, m)
		"unwatch":
			watch.unwatch(p.id)
			_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"watching": ""}))
		"queue":
			if p.wallet == "":
				_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"error": "Sign in to wait for the table."}))
				return
			var r := watch.join(b["room"], b["game"], p.wallet, p.name, _now())
			if not r["ok"]:
				_send(p, NetProto.json_msg(NetWatch.S_WATCH, {"error": r["error"]}))
				return
			_queue_tell(b["room"], b["game"])
			_try_pair(b["room"], b["game"])  # WP 27.3: two waiting at a free table: the open seat pairs them
			_open_tell(b["room"])
		"unqueue":
			if p.wallet != "" and watch.leave(b["room"], b["game"], p.wallet):
				_queue_tell(b["room"], b["game"])
				_to_wallets([p.wallet], NetProto.json_msg(NetWatch.S_WATCH, watch.queue_notice(b["room"], b["game"], p.wallet)))
				_open_tell(b["room"])


## WP 27.3: the first two waiting at a table with no live game are paired: an ordinary invite from the first to the
## second (no stake: accepting stays the second's), both out of the line and told who they were paired with.
func _try_pair(room: String, game: String) -> void:
	if not NetWatch.table_free(matches, room, game):
		return
	var pr := watch.pair_free(room, game)
	if pr.is_empty():
		return
	var a: Dictionary = pr["first"]
	var b: Dictionary = pr["second"]
	for w in [a["w"], b["w"]]:
		_to_wallets([w], NetProto.json_msg(NetWatch.S_WATCH, watch.queue_notice(room, game, w)))  # out of the line
	if _peers_of(String(a["w"])).is_empty() or _peers_of(String(b["w"])).is_empty():
		return  # one of them left meanwhile: nobody is paired (the other waits again if they ask)
	var id := Crypto.new().generate_random_bytes(4).hex_encode()
	var na := _name_of(String(a["w"]))
	var nb := _name_of(String(b["w"]))
	var r := invites.create(id, a["w"], na if na != "" else String(a["n"]), b["w"], nb if nb != "" else String(b["n"]), game, "",
		room, String(InviteBook.GAMES[game]["door"]), int(Time.get_unix_time_from_system()))
	if not r["ok"]:
		log_line("open seat %s/%s: %s and %s not paired: %s" % [room, game, a["w"], b["w"], r["error"]])
		_to_wallets([a["w"], b["w"]], NetProto.json_msg(NetWatch.S_WATCH, {"error": "The open seat couldn't pair you: %s." % r["error"]}))
		return
	stats["invites"] += 1
	stats["open_pairs"] = int(stats.get("open_pairs", 0)) + 1
	var inv: Dictionary = r["invite"]
	log_line("open seat %s/%s: %s and %s paired (invite %s)" % [room, game, a["w"], b["w"], id])
	_to_wallets([a["w"], b["w"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
	_to_wallets([a["w"]], NetProto.json_msg(NetWatch.S_WATCH, {"paired": {"room": room, "game": game, "with": b, "invite": id, "role": "from"}}))
	_to_wallets([b["w"]], NetProto.json_msg(NetWatch.S_WATCH, {"paired": {"room": room, "game": game, "with": a, "invite": id, "role": "to"}}))


## WP 27.3: everyone in the QING (any of its rooms) hears who waits for a partner there now.
func _open_tell(room: String) -> void:
	room = room.to_lower()
	var msg := NetProto.json_msg(NetWatch.S_WATCH, {"open": {"room": room, "rows": watch.open_rows(matches, room, _now())}})
	for q in _peers.values():
		if q.room != "" and q.room.get_slice("/", 0) == room:
			_send(q, msg)


## Everyone waiting at a table hears the line as it is now (and their place in it).
func _queue_tell(room: String, game: String) -> void:
	for e in watch.queue_of(room, game):
		_to_wallets([e["w"]], NetProto.json_msg(NetWatch.S_WATCH, watch.queue_notice(room, game, e["w"])))


func _to_watchers(mr: Dictionary, msg: PackedByteArray) -> void:
	for id in watch.watchers_of(String(mr["id"])):
		var p: Peer = _peers.get(id)
		if p and not (mr["players"] as Array).has(p.wallet):  # a player already has it
			_send(p, msg)


## A game ended: the table is free; the first in its line (not one of the two) is offered the seat.
func _table_free(mr: Dictionary, winner: int) -> void:
	var o := watch.offer(mr, winner)
	if o.is_empty():
		_try_pair(String(mr["room"]), String(mr["game"]))  # WP 27.3: nobody next for the winner: two still waiting pair up
		_open_tell(String(mr["room"]))
		return
	var to := String(o["to"])
	o.erase("to")
	_to_wallets([to], NetProto.json_msg(NetWatch.S_WATCH, {"offer": o}))
	_to_wallets([to], NetProto.json_msg(NetWatch.S_WATCH, watch.queue_notice(o["room"], o["game"], to)))
	_queue_tell(o["room"], o["game"])
	_open_tell(o["room"])
	log_line("table %s/%s: the seat offered to %s" % [o["room"], o["game"], to])


func _live_matches_of(wallet: String) -> int:
	var n := 0
	for mr in matches.values():
		if mr["status"] == "live" and (mr["players"] as Array).has(wallet):
			n += 1
	return n


func _name_of(wallet: String) -> String:
	for p in _peers_of(wallet):
		if p.name != "":
			return p.name
	return ""


## Who is signed in now: one row per wallet (name, the QING room it is in, busy in a game).
func online_rows(except_wallet: String) -> Array:
	var seen := {}
	var rows: Array = []
	for p in _peers.values():
		if p.wallet == "" or p.wallet == except_wallet or seen.has(p.wallet):
			continue
		seen[p.wallet] = true
		rows.append({"wallet": p.wallet, "name": p.name, "room": p.room.split("/")[0] if p.room != "" else "",
			"busy": _live_matches_of(p.wallet) > 0})
		if rows.size() >= ONLINE_MAX:
			break
	rows.sort_custom(func(a, b): return String(a["name"]).to_lower() < String(b["name"]).to_lower())
	return rows


func _online(p: Peer, b: Dictionary) -> void:
	var req := NetProto.int_of(b.get("req", 0))
	if p.wallet == "":
		_send(p, NetProto.json_msg(NetProto.S_ONLINE, {"req": req, "ok": false, "players": [], "error": "sign in to see who is online"}))
		return
	_send(p, NetProto.json_msg(NetProto.S_ONLINE, {"req": req, "ok": true, "players": online_rows(p.wallet)}))


func _invite(p: Peer, b: Dictionary) -> void:
	if p.wallet == "":
		_refuse(p, "invite", "Sign in with your wallet to invite players (a free signature).")
		return
	var to := NetProto.clean_wallet(NetProto.str_of(b.get("to", "")))
	if to == "" or _peers_of(to).is_empty():
		_refuse(p, "invite", "That player is not online now.")
		return
	var id := Crypto.new().generate_random_bytes(4).hex_encode()
	var now := int(Time.get_unix_time_from_system())
	var r := invites.create(id, p.wallet, p.name, to, _name_of(to), NetProto.str_of(b.get("game", "")), NetProto.str_of(b.get("stake", "")),
		NetProto.str_of(b.get("room", "")), NetProto.str_of(b.get("door", "")), now)
	if not r["ok"]:
		_refuse(p, "invite", String(r["error"]))
		return
	stats["invites"] += 1
	var inv: Dictionary = r["invite"]
	log_line("invite %s: %s → %s %s%s at %s" % [id, p.wallet, to, inv["game"], (" stake " + String(inv["stake"])) if inv["stake"] != "" else "", inv["room"]])
	_to_wallets([inv["from"], inv["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))


func _answer(p: Peer, b: Dictionary) -> void:
	if p.wallet == "":
		_refuse(p, "answer", "Sign in first.")
		return
	var id := NetProto.str_of(b.get("id", "")).left(16)
	var what := NetProto.str_of(b.get("answer", ""))
	var now := int(Time.get_unix_time_from_system())
	if what == "accept":
		var inv0: Dictionary = invites.invites.get(id, {})
		if not inv0.is_empty() and String(inv0["game"]) != InviteBook.JOIN and (_live_matches_of(inv0["from"]) >= MAX_LIVE_MATCHES or _live_matches_of(inv0["to"]) >= MAX_LIVE_MATCHES):
			_refuse(p, "answer", "One of you already has %d games going: finish or concede one first." % MAX_LIVE_MATCHES)
			return
	var r := invites.answer(id, p.wallet, what, now)
	if not r["ok"]:
		_refuse(p, "answer", String(r["error"]))
		if r.has("invite"):  # e.g. it had expired: tell both
			_to_wallets([r["invite"]["from"], r["invite"]["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": r["invite"]}))
		return
	var inv: Dictionary = r["invite"]
	if inv["state"] == "accepted" and String(inv["game"]) == InviteBook.JOIN:
		# "Join me": no game, the invited player travels to the inviter (their own game does the walk)
		party.expect_join(inv["to"], inv["from"], _now())  # and arrives in the inviter's party (NetParty)
		_to_wallets([inv["from"], inv["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
		_event({"k": "join", "w": inv["to"], "n": _name_of(inv["to"]), "w2": inv["from"], "n2": _name_of(inv["from"]),
			"room": inv["room"], "place": InviteBook.join_place(String(inv["door"]))}, "signed")
	elif inv["state"] == "accepted":
		var mr := _open_match(inv)
		inv["match"] = mr["id"]
		_to_wallets([inv["from"], inv["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
		_to_wallets(mr["players"], NetProto.json_msg(NetProto.S_MATCH, {"match": mr}))
		_event({"k": "match", "w": inv["from"], "n": mr["names"][0], "w2": inv["to"], "n2": mr["names"][1], "game": inv["game"],
			"stake": inv["stake"], "room": inv["room"]}, "signed")
		_open_tell(String(inv["room"]))  # WP 27.3: the table is taken: its waiters wait for the next game, not a partner
	else:
		_to_wallets([inv["from"], inv["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
	log_line("invite %s %s by %s" % [id, inv["state"], p.wallet])


## A match record: the inviter is player 0 (breaks / acts first), as in TableBook.
func _open_match(inv: Dictionary) -> Dictionary:
	var id := "n" + Crypto.new().generate_random_bytes(4).hex_encode().left(7)
	while matches.has(id):
		id = "n" + Crypto.new().generate_random_bytes(4).hex_encode().left(7)
	var now := _unix_ms()
	var n0 := _name_of(inv["from"])
	var n1 := _name_of(inv["to"])
	var mr := {"id": id, "game": inv["game"], "players": [inv["from"], inv["to"]],
		"names": [n0 if n0 != "" else inv["from_name"], n1 if n1 != "" else inv["to_name"]],
		"stake": inv["stake"], "room": inv["room"], "door": inv["door"], "invite": inv["id"], "created": now, "last": now,
		"log": [], "status": "live", "results": [{}, {}], "result": {}}
	matches[id] = mr
	stats["matches"] += 1
	return mr


func _move(p: Peer, b: Dictionary) -> void:
	if p.wallet == "":
		_refuse(p, "move", "Sign in first.")
		return
	var mr: Dictionary = matches.get(NetProto.str_of(b.get("match", "")).left(16), {})
	if mr.is_empty():
		_refuse(p, "move", "No such game.")  # the text Invites.NO_SUCH_GAME matches
		return
	var who: int = (mr["players"] as Array).find(p.wallet)
	if who < 0:
		_refuse(p, "move", "You are not playing that game.")
		return
	if mr["status"] != "live":
		_refuse(p, "move", "That game is %s." % mr["status"])
		return
	var op := NetProto.str_of(b.get("op", ""))
	if not InviteBook.ops_for(String(mr["game"])).has(op):
		_strike(p, "unknown move %s" % op.left(16))
		return
	var args: Array = []
	var raw = b.get("a", [])
	if not (raw is Array) or (raw as Array).size() > 4:
		_strike(p, "bad move arguments")
		return
	for v in raw:
		if not (v is float or v is int) or absf(float(v)) > ARG_MAX:
			_strike(p, "bad move argument")
			return
		args.append(int(v))
	var moves: Array = mr["log"]
	if moves.size() >= MATCH_LOG_MAX:
		_refuse(p, "move", "That game has too many moves.")
		return
	var t := _unix_ms()
	var e := {"seq": moves.size() + 1, "by": who, "op": op, "a": args, "t": t}
	moves.append(e)
	mr["last"] = t
	stats["moves"] += 1
	var mv := NetProto.json_msg(NetProto.S_MOVE, {"match": mr["id"], "move": e})
	_to_wallets(mr["players"], mv)
	_to_watchers(mr, mv)


## Ssang's keys (NetSsang, WP 23.4): from a player of a live "ssang" match to the other player, in order, as they came.
## Not kept and not judged: both machines play a step only with both players' keys (SsangLockstep).
func _ssang(p: Peer, b: Dictionary) -> void:
	var c := NetSsang.clean(b)
	if p.wallet == "" or c.is_empty():
		return
	var mr: Dictionary = matches.get(String(c["match"]), {})
	if mr.is_empty() or not String(mr["game"]) in NetSsang.GAMES or mr["status"] != "live":
		return
	var who: int = (mr["players"] as Array).find(p.wallet)
	if who < 0:
		return
	mr["last"] = _unix_ms()  # keys are play: a match being played is not idle
	c.erase("match")
	c["match"] = mr["id"]
	c["by"] = who
	stats["ssang"] = int(stats.get("ssang", 0)) + 1
	NetSsang.keep(_ssang_keys, String(mr["id"]), who, int(c["from"]), String(c["bits"]))  # for spectators who come late (WP 23.6)
	var msg := NetProto.json_msg(NetSsang.S_SSANG, c)
	_to_wallets([mr["players"][1 - who]], msg)
	_to_watchers(mr, msg)


## Each machine reports what its replay says; when both agree the game is over
## (or "disputed" if they don't: the tables then say so and no one is told they owe).
func _result(p: Peer, b: Dictionary) -> void:
	var mr: Dictionary = matches.get(NetProto.str_of(b.get("match", "")).left(16), {})
	if mr.is_empty() or p.wallet == "":
		return
	var who: int = (mr["players"] as Array).find(p.wallet)
	if who < 0 or mr["status"] != "live":
		return
	var w := NetProto.int_of(b.get("winner", -1), -1)
	var digest := NetProto.str_of(b.get("digest", "")).left(64)
	if w < 0 or w > 2 or digest == "":
		_strike(p, "bad result")
		return
	mr["results"][who] = {"winner": w, "digest": digest, "moves": (mr["log"] as Array).size()}
	var a: Dictionary = mr["results"][0]
	var c: Dictionary = mr["results"][1]
	if a.is_empty() or c.is_empty():
		return
	var agreed: bool = a["winner"] == c["winner"] and a["digest"] == c["digest"]
	mr["status"] = "over" if agreed else "disputed"
	mr["result"] = {"winner": a["winner"] if agreed else -1, "agreed": agreed}
	mr["last"] = _unix_ms()
	log_line("match %s %s: %s" % [mr["id"], mr["status"], JSON.stringify(mr["results"])])
	var rec := NetProto.json_msg(NetProto.S_MATCH, {"match": mr})
	_to_wallets(mr["players"], rec)
	_to_watchers(mr, rec)
	_table_free(mr, int(a["winner"]) if agreed else -1)
	if agreed:  # a result both machines' replays agree on (never a disputed one)
		var wi := int(a["winner"])
		var pl: Array = mr["players"]
		var w0: int = 0 if wi == 2 else wi
		_event({"k": "result", "w": pl[w0], "n": mr["names"][w0], "w2": pl[1 - w0], "n2": mr["names"][1 - w0], "game": mr["game"],
			"stake": mr["stake"] if wi != 2 else "", "room": mr["room"], "push": wi == 2}, "signed")
		if String(mr["game"]) == "ssang" and ladder:
			_ladder_add(mr)
		if GhostBook.GAMES.has(String(mr["game"])) and ghosts:
			_ghosts_from_pair(mr)


## WP 27.1: a run for two both machines agreed on leaves both its halves as ghost partners, if the server's own replay of
## the two players' keys (kept for spectators: NetSsang.keep) with the run's variant ends where both machines said it did.
func _ghosts_from_pair(mr: Dictionary) -> void:
	var finals := [[], []]
	var variants := [-1, -1]
	for e in mr["log"]:
		var who := int(e.get("by", -1))
		if who != 0 and who != 1:
			continue
		if e["op"] == "final" and (e["a"] as Array).size() == 4 and (finals[who] as Array).is_empty():
			finals[who] = e["a"]
		elif e["op"] == "variant" and (e["a"] as Array).size() == 1 and int(variants[who]) < 0:
			variants[who] = int(e["a"][0])
	if finals[0] != finals[1] or (finals[0] as Array).is_empty() or int(finals[0][2]) < 0:
		return
	if int(variants[0]) != int(variants[1]) or int(variants[0]) < 0:
		log_line("ghosts: match %s kept no halves: no variant from both machines (older clients)" % mr["id"])
		return
	var keys: Array = _ssang_keys.get(String(mr["id"]), [])
	if keys.size() != 2:
		return
	var game := String(mr["game"])
	var v := int(variants[0])
	var steps := int(finals[0][1])
	var halves := []
	for who in 2:  # the kept text is one DIGITS character a step (NetSsang.keep): back to numbers
		var hb := PackedByteArray()
		for ch in String(keys[who]).left(steps):
			hb.append(maxi(0, SsangLockstep.DIGITS.find(ch)))
		halves.append(hb)
	var r := GhostBook.replay(game, String(mr["id"]), v, halves[0], halves[1])
	if r != finals[0]:
		log_line("ghosts: match %s kept no halves: the replay ended at %s, the machines at %s" % [mr["id"], str(r), str(finals[0])])
		return
	var now := _unix_ms()
	for who in 2:
		var g := {"id": _ghost_id(), "game": game, "v": v, "role": who, "seed": mr["id"], "keys": GhostBook.encode(halves[who]),
			"steps": steps, "w": mr["players"][who], "n": mr["names"][who], "score": int(r[0]), "stars": int(r[3]), "at": now,
			"src": "pair", "with": mr["players"][1 - who], "with_n": mr["names"][1 - who]}
		var kept := ghosts.add(g)
		log_line("ghosts: match %s role %d kept %s rank %d" % [mr["id"], who, str(kept["kept"]), int(kept["rank"])])
	ghosts.save()
	_pair_record(game, v, "live", mr["players"][0], mr["players"][1], r, -1, String(mr["id"]), [mr["names"][0], mr["names"][1]])


## WP 27.2: the season (Season.index) of the head this server read itself (WeatherLog); −1 = no head read (no records).
func season_now() -> int:
	return Season.index(weather.head) if weather and weather.head > 0 else -1


## WP 27.2: a result the server's replay reached, onto its season's board for two. {season, rank, first, board} ({} when
## no season is known: nothing kept). A new #1 goes to the feed.
func _pair_record(game: String, v: int, kind: String, a: String, b: String, r: Array, ghost_of: int, ref: String,
		names: Array) -> Dictionary:
	var season := season_now()
	if season < 0 or pairs == null:
		log_line("pairs: %s %s not on a board: the server has read no chain head (no season)" % [game, ref])
		return {}
	var res := pairs.add(season, game, v, kind, {"a": a, "b": b, "score": int(r[0]), "stars": int(r[3]), "at": _unix_ms(),
		"ghost_of": ghost_of, "ref": ref})
	pairs.save()
	var id := PairRecords.board_id(game, v, season)
	log_line("pairs: %s %s %s rank %d%s" % [id, kind, ref, int(res["rank"]), " (new #1)" if res["first"] else ""])
	if res["first"]:
		var live_w := a if ghost_of != 0 else b  # with a ghost, the feed names the one who played first
		var other := b if live_w == a else a
		_event({"k": "pair_record", "w": live_w, "n": names[0] if live_w == a else names[1], "w2": other,
			"n2": names[1] if live_w == a else names[0], "game": game, "score": int(r[0]), "board": id, "check": kind}, "signed")
	return {"season": season, "rank": int(res["rank"]), "first": res["first"], "board": id}


func _ghost_id() -> String:
	var id := "g" + Crypto.new().generate_random_bytes(4).hex_encode().left(7)
	while ghosts.ghosts.has(id):
		id = "g" + Crypto.new().generate_random_bytes(4).hex_encode().left(7)
	return id


## C_GHOST_LIST / C_GHOST_GET (WP 27.1): the halves kept for a place, or one with its keys. Anyone connected may ask.
func _ghost_ask(p: Peer, t: int, b: Dictionary) -> void:
	if t == NetGhost.C_GHOST_LIST:
		var l := NetGhost.parse_list(b)
		if l.is_empty():
			_strike(p, "bad ghost list")
			return
		_send(p, NetProto.json_msg(NetGhost.S_GHOST_LIST, {"game": l["game"], "v": l["v"], "rows": ghosts.rows(l["game"], l["v"])}))
		return
	var id := NetProto.str_of(b.get("id", "")).left(16)
	var g := ghosts.get_ghost(id)
	if g.is_empty():
		_send(p, NetProto.json_msg(NetGhost.S_GHOST, {"id": id, "error": "That ghost is no longer kept."}))
		return
	_send(p, NetProto.json_msg(NetGhost.S_GHOST, {"ghost": g}))


## C_GHOST_RUN (WP 27.1): a signed-in player's half of a run played with ghost `id`. The server replays the two halves;
## only if its replay ends where the player's machine said is the run counted and the new half kept.
func _ghost_run(p: Peer, b: Dictionary) -> void:
	var d := NetGhost.parse_run(b)
	var reply := func(ok: bool, why: String, extra: Dictionary = {}):
		var out := {"id": String(d.get("id", NetProto.str_of(b.get("id", "")).left(16))), "ok": ok, "why": why}
		out.merge(extra)
		_send(p, NetProto.json_msg(NetGhost.S_GHOST_RUN, out))
	if p.wallet == "":
		reply.call(false, "Sign in to keep a run with a ghost (Settings · Online & voice): this one stays on your computer.")
		return
	if d.is_empty():
		_strike(p, "bad ghost run")
		return
	var g := ghosts.get_ghost(String(d["id"]))
	if g.is_empty():
		reply.call(false, "That ghost is no longer kept: your run stays on your computer.")
		return
	var ghost_keys := GhostBook.decode(String(g["keys"]))
	var r := GhostBook.replay(String(g["game"]), String(g["seed"]), int(g["v"]), ghost_keys if int(g["role"]) == 0 else d["keys"],
		d["keys"] if int(g["role"]) == 0 else ghost_keys)
	if r.is_empty() or r != d["final"]:
		log_line("ghost run %s by %s: replay %s, the machine said %s" % [g["id"], p.wallet, str(r), str(d["final"])])
		reply.call(false, "The server's replay of your run ended differently from your machine's: not counted.", {"final": r})
		return
	ghosts.played(String(g["id"]))
	var mine := {"id": _ghost_id(), "game": g["game"], "v": g["v"], "role": 1 - int(g["role"]), "seed": g["seed"],
		"keys": GhostBook.encode(d["keys"]), "steps": int(r[1]), "w": p.wallet, "n": p.name, "score": int(r[0]), "stars": int(r[3]),
		"at": _unix_ms(), "src": "ghost", "with": g["w"], "with_n": g["n"]}
	var kept := ghosts.add(mine)
	ghosts.save()
	log_line("ghost run %s by %s with %s: %s kept %s rank %d" % [g["id"], p.wallet, g["w"], str(r), str(kept["kept"]), int(kept["rank"])])
	var gr := int(g["role"])
	var rec := _pair_record(String(g["game"]), int(g["v"]), "ghost", String(g["w"]) if gr == 0 else p.wallet,
		p.wallet if gr == 0 else String(g["w"]), r, gr, String(mine["id"]), [g["n"], p.name] if gr == 0 else [p.name, g["n"]])
	reply.call(true, "", {"final": r, "kept": mine["id"] if kept["kept"] else "", "rank": int(kept["rank"]),
		"ghost": GhostBook.row_of(mine), "season": int(rec.get("season", -1)), "season_rank": int(rec.get("rank", 0)),
		"board": String(rec.get("board", ""))})
	if p.wallet != String(g["w"]):
		_event({"k": "ghost", "w": p.wallet, "n": p.name, "w2": g["w"], "n2": g["n"], "game": g["game"], "score": int(r[0])}, "signed")


## A Ssang match both machines agreed on goes on its season's ladder (SsangLadder.outcome says whether it counts).
func _ladder_add(mr: Dictionary) -> void:
	var o := SsangLadder.outcome(mr)
	if not o["ok"]:
		log_line("ladder: match %s not counted: %s" % [mr["id"], o["why"]])
		return
	var season := int(o["season"])
	var top_before: Dictionary = ladder.champion(season)
	var r := ladder.add(season, mr["players"], mr["names"], int(o["winner"]), _unix_ms())
	ladder.save()
	log_line("ladder: match %s season %d winner %d rated %s d %d" % [mr["id"], season, int(o["winner"]), str(r["rated"]), int(r["d"])])
	var top: Dictionary = ladder.champion(season)
	if not top.is_empty() and String(top["wallet"]) != String(top_before.get("wallet", "")):
		_event({"k": "ladder", "w": top["wallet"], "n": top["name"], "board": "ssang:%d" % season, "score": int(top["rating"])}, "signed")


## Once a second: expire invites, abandon idle games, forget old ones.
func _housekeeping() -> void:
	# Signature checks of connections that left meanwhile: a WorkerThreadPool task must be
	# waited for once done, or the pool keeps it (and complains at exit).
	for t in _orphan_tasks.duplicate():
		if WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
			_orphan_tasks.erase(t)
	for r in _talkers.keys():
		if not _rooms.has(r):
			_talkers.erase(r)
	if _auth_ip.size() > 5000:
		_auth_ip.clear()  # buckets refill in seconds: forgetting them costs nothing
	var now := int(Time.get_unix_time_from_system())
	for inv in invites.expire(now):
		_to_wallets([inv["from"], inv["to"]], NetProto.json_msg(NetProto.S_INVITE, {"invite": inv}))
	invites.prune(now)
	var now_ms := _unix_ms()
	for id in matches.keys():
		var mr: Dictionary = matches[id]
		if mr["status"] == "live" and now_ms - int(mr["last"]) > MATCH_IDLE_S * 1000:
			mr["status"] = "abandoned"
			mr["last"] = now_ms
			var rec := NetProto.json_msg(NetProto.S_MATCH, {"match": mr})
			_to_wallets(mr["players"], rec)
			_to_watchers(mr, rec)
			_table_free(mr, -1)
		elif mr["status"] != "live" and now_ms - int(mr["last"]) > MATCH_KEEP_S * 1000:
			matches.erase(id)
			watch.forget_match(id)
			_ssang_keys.erase(id)

# ── bumps (NetBump) ─────────────────────────────────────────────────────────

## Pure: did a position move faster than WARP_SPEED? States arrive ~10 a second;
## a gap under 50 ms is measured as 50 ms so jitter can't make a step look fast.
static func is_warp(from: Vector3, to: Vector3, dt: float) -> bool:
	return from.distance_to(to) > WARP_SPEED * maxf(dt, 0.05)


## Pure: may a sender's bump count yet? Placed, and not warped, for BUMP_SETTLE_S.
static func bump_settled(now: float, placed_at: float, warp_at: float) -> bool:
	return now - placed_at >= BUMP_SETTLE_S and now - warp_at >= BUMP_SETTLE_S


## One player ran into another: checked against what the server knows (same
## room, both placed, within NetBump.MAX_DIST, the target's cooldown) and
## relayed to the room, except the sender. Too many is throttling, not a strike.
func _bump(p: Peer, msg: PackedByteArray, now: float) -> void:
	if p.room == "":
		return
	if not p.b_bump.take(now):
		stats["throttled"] += 1
		return
	var b := NetBump.unpack_bump(msg)
	if b.is_empty():
		_strike(p, "bad bump")
		return
	var q: Peer = _peers.get(int(b["target"]))
	if q == null:
		return
	# Positions are the client's word. A sender that just appeared or just jumped
	# (a hacked client teleporting next to someone to knock them about) waits until
	# it has been somewhere for a moment, as a player who walked up has.
	if not bump_settled(now, p.placed_at, p.warp_at):
		stats["bumps_unsettled"] = int(stats.get("bumps_unsettled", 0)) + 1
		return
	var why := NetBump.check(p.id, q.id, p.room == q.room, p.has_pos and q.has_pos, p.pos, q.pos, now - q.bumped_at)
	if why != "":
		return
	q.bumped_at = now
	stats["bumps"] = int(stats.get("bumps", 0)) + 1
	_room_send(p.room, NetBump.relay(p.id, b), p.id)


# ── the activity feed (NetEvents) ─────────────────────────────────────────────
# Only facts this server knows itself: who signed in (the signature proved the
# wallet) or left, who joined which QING room, where a signed-in player says they
# walked in, games it relayed and results both machines agreed on, rows its boards
# took. Never anything about the chain: a claim (C_CLAIM) goes out as a claim and
# every receiver checks it on the chain before showing it.

var _gone := {}             # wallet → {at, n}: its last connection closed (offline after the grace)
var _arrived := {}          # wallet → {room, at}: the last QING room it was announced in
var _placed := {}           # "wallet|place|room" → s
var _claimed := {}          # "wallet|claim|room" → s
var _ev_wallet := {}        # wallet (or "guest|room") → TokenBucket
var _ev_server := TokenBucket.new(NetEvents.SERVER_RATE, NetEvents.SERVER_BURST)


## Sends an event: "signed" = every signed-in connection (like S_ONLINE); "room" = the
## connections in `room` except `except_id`. Rate-limited per subject and server-wide:
## over the limit it is dropped (the feed is a courtesy, not a record).
func _event(ev: Dictionary, scope: String, room: String = "", except_id: int = -1) -> bool:
	var now := _now()
	var subject := String(ev.get("w", "")) if String(ev.get("w", "")) != "" else "guest|" + room
	var b: TokenBucket = _ev_wallet.get(subject)
	if b == null:
		b = TokenBucket.new(NetEvents.WALLET_RATE, NetEvents.WALLET_BURST)
		_ev_wallet[subject] = b
	# Games, results, records and joins have their own limits (invites, moves, scores): the
	# per-subject bucket is for comings and goings, which a player could otherwise repeat.
	var chatty := not String(ev.get("k", "")) in ["match", "result", "record", "join", "daily_record", "ladder", "ghost", "pair_record"]
	if not _ev_server.take(now) or (chatty and not b.take(now)):
		stats["events_dropped"] = int(stats.get("events_dropped", 0)) + 1
		return false
	ev["t"] = int(Time.get_unix_time_from_system())
	var msg := NetEvents.event_msg(ev)
	if scope == "room":
		_room_send(room, msg, except_id)
	else:
		for q in _peers.values():
			if q.opened and q.wallet != "":
				_send(q, msg)
	stats["events"] = int(stats.get("events", 0)) + 1
	if telegram:
		telegram.moment(ev)  # a moment for the Telegram digest (it decides; never guests)
	return true


## A wallet's first connection signed in: "came online" (not after a short drop).
func _announce_online(p: Peer) -> void:
	if _peers_of(p.wallet).size() > 1:
		return
	if _gone.has(p.wallet):
		_gone.erase(p.wallet)  # back within the grace: a reconnect, not news
		if party.of.has(p.wallet):
			_party_tell([party.of[p.wallet]])  # still in the party: tell the new connection who is in it
		elif p.room != "":
			_party_tell(party.join(p.wallet, p.name, p.room, _now()))
		return
	_event({"k": "online", "w": p.wallet, "n": p.name}, "signed")
	if p.room != "":
		_arrived[p.wallet] = {"room": p.room, "at": _now()}
		_party_tell(party.join(p.wallet, p.name, p.room, _now()))  # signed in where they stand


func _announce_arrival(p: Peer, room: String) -> void:
	if room.contains("/"):
		return
	if p.wallet == "":
		_event({"k": "guest", "room": room}, "room", room, p.id)
		return
	var last: Dictionary = _arrived.get(p.wallet, {})
	var now := _now()
	if String(last.get("room", "")) == room and now - float(last.get("at", -1e9)) < NetEvents.ARRIVE_REPEAT_S:
		return  # back from the arcade, the room or the Void: the same visit
	_arrived[p.wallet] = {"room": room, "at": now}
	_event({"k": "arrive", "w": p.wallet, "n": p.name, "room": room}, "signed")


## C_PLACE: a signed-in player walked into a place of a QING; players in that QING's room are told.
func _place(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_event.take(now):
		stats["throttled"] += 1
		return
	var d := NetEvents.parse_place(msg)
	if d.is_empty():
		_strike(p, "bad place")
		return
	if p.wallet == "":
		return
	var key := "%s|%s|%s" % [p.wallet, d["place"], d["room"]]
	if now - float(_placed.get(key, -1e9)) < NetEvents.PLACE_REPEAT_S:
		return
	_placed[key] = now
	_event({"k": "place", "w": p.wallet, "n": p.name, "room": d["room"], "place": d["place"]}, "room", String(d["room"]), p.id)


## C_GROWL (WP 26.7, NetGrowl): a signed-in player's bear growls where it stands; the numbers go to everyone in the
## room they stand in (each machine renders the sound). The room's last growl is kept for a duet: two players, one lesson,
## within NetGrowl.DUET_S and DUET_M, both passing → marked on the second growl and put in the room's feed.
var _last_growl := {}  ## room → {w, n, lesson, acc, t, pos}


func _growl(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_growl.take(now):
		stats["throttled"] += 1
		return
	var d := NetGrowl.parse(msg)
	if d.is_empty():
		_strike(p, "bad growl")
		return
	if p.wallet == "" or p.room == "" or not p.has_pos:
		return
	var acc := GrowlLessons.accuracy(d["p"], int(d["i"]))
	var cur := {"w": p.wallet, "n": p.name, "lesson": d["lesson"], "acc": acc, "t": now, "pos": Vector2(p.pos.x, p.pos.z)}
	var prev: Dictionary = _last_growl.get(p.room, {})
	var partner := {}
	if NetGrowl.duet(prev, cur):
		partner = {"w": prev["w"], "n": prev["n"], "acc": prev["acc"]}
		_last_growl.erase(p.room)  # a duet is two: the next growl starts again
		_event({"k": "duet", "w": prev["w"], "n": prev["n"], "w2": p.wallet, "n2": p.name, "game": d["lesson"],
			"score": mini(int(prev["acc"]), acc)}, "room", p.room)
	else:
		_last_growl[p.room] = cur
	_room_send(p.room, NetGrowl.event_msg(p.id, p.wallet, p.name, d["lesson"], d["p"], acc, partner), -1)
	stats["growls"] = int(stats.get("growls", 0)) + 1


## C_SONG: a signed-in player asks the room for a song (NetJukebox); players in that QING's
## room get it as words. One per 30 s per connection, a few a second server-wide.
var _song_server := TokenBucket.new(NetJukebox.SERVER_RATE, NetJukebox.SERVER_BURST)


func _song(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_song.take(now):
		stats["throttled"] += 1
		return
	var d := NetJukebox.parse_song(msg)
	if d.is_empty():
		_strike(p, "bad song request")
		return
	if p.wallet == "" or not _song_server.take(now):
		return
	_room_send(String(d["room"]), NetJukebox.song_event_msg(p.wallet, p.name, String(d["text"]), String(d["room"])), -1)


## C_DJ (WP 15.11): the booths of the rave and the pub. Claim/release/play/stop by a signed-in player in that room; ask by
## anyone there. Every change goes to the whole room with the server's clock (ms), which the listeners sync to.
func _dj(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_dj.take(now):
		stats["throttled"] += 1
		return
	var d := NetJukebox.parse_dj(msg)
	if d.is_empty():
		_strike(p, "bad dj")
		return
	var room := String(d["room"])
	var booth := String(d["booth"])
	if p.room != room:
		return  # only from inside that QING's room
	if d["op"] == "ask":
		_send(p, _dj_state_msg(room, booth))
		return
	if p.wallet == "":
		_send(p, NetProto.json_msg(NetProto.S_NOTICE, {"code": "dj", "text": "Sign in to take the booth."}))
		return
	var why := ""
	match String(d["op"]):
		"claim":
			why = String(dj.claim(room, booth, p.wallet, p.name, p.id)["why"])
		"release":
			dj.release(room, booth, p.wallet)
		"play":
			why = String(dj.play(room, booth, p.wallet, String(d["link"]), String(d["title"]), _now_ms(), NetJukebox.DJ_LEAD_MS)["why"])
		"stop":
			dj.stop(room, booth, p.wallet)
	if why != "":
		_send(p, NetProto.json_msg(NetProto.S_NOTICE, {"code": "dj", "text": why}))
		_send(p, _dj_state_msg(room, booth))
		return
	_dj_tell(room, booth)


func _dj_tell(room: String, booth: String) -> void:
	_room_send(room, _dj_state_msg(room, booth), -1)


func _dj_state_msg(room: String, booth: String) -> PackedByteArray:
	var st := dj.state(room, booth)
	st["now"] = _now_ms()
	return NetProto.json_msg(NetJukebox.S_DJ, st)


func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## C_CLAIM: relayed as a claim, once an hour per wallet, claim and QING.
func _claim(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_event.take(now):
		stats["throttled"] += 1
		return
	var d := NetEvents.parse_claim(msg)
	if d.is_empty():
		_strike(p, "bad claim")
		return
	if p.wallet == "":
		return
	var key := "%s|%s|%s" % [p.wallet, d["claim"], d["room"]]
	if now - float(_claimed.get(key, -1e9)) < 3600.0:
		return
	_claimed[key] = now
	_event({"k": "claim", "w": p.wallet, "n": p.name, "room": d["room"], "claim": d["claim"]}, "signed")


func _events_housekeeping(now: float) -> void:
	for w in _gone.keys():
		var g: Dictionary = _gone[w]
		if now - float(g["at"]) >= NetEvents.OFFLINE_GRACE_S:
			_gone.erase(w)
			if _peers_of(w).is_empty():
				_event({"k": "offline", "w": w, "n": String(g["n"])}, "signed")
				_party_tell(party.leave(w, now), "")  # offline past the grace: out of the party
				for k in watch.leave_all(w):  # and out of every table's line
					_queue_tell(String(k).get_slice("|", 0), String(k).get_slice("|", 1))
					_open_tell(String(k).get_slice("|", 0))
	party.tick(now)
	if _ev_wallet.size() > 2000:
		_ev_wallet.clear()
	for k in _placed.keys():
		if now - float(_placed[k]) > NetEvents.PLACE_REPEAT_S:
			_placed.erase(k)
	for w in _arrived.keys():
		if now - float(_arrived[w]["at"]) > NetEvents.ARRIVE_REPEAT_S and _peers_of(w).is_empty():
			_arrived.erase(w)
	for k in _claimed.keys():  # one claim an hour each: older ones are forgotten (it grew forever)
		if now - float(_claimed[k]) > 3600.0:
			_claimed.erase(k)


# ── the Telegram bridge (NetTg, TelegramBridge; docs/SERVER.md §8d) ───────────
# Only this server talks to Telegram, with the token from its environment. Clients get
# the group's lines (S_TG, and S_TG_HISTORY after the welcome) and signed-in players
# send theirs (C_TG); nobody but this process ever sees the token.

## Tests only: values used instead of the process environment (keys as in TelegramBridge).
var tg_env := {}


func _start_telegram() -> void:
	var env := func(k: String) -> String: return String(tg_env[k]) if tg_env.has(k) else OS.get_environment(k)
	var cfg := TelegramBridge.config_from_env(env)
	if String(cfg["error"]) != "":
		log_line("Telegram: " + String(cfg["error"]))
	if String(cfg["token"]) == "":
		return
	if names == null and get_node_or_null("/root/Chain") != null:
		names = LauNames.new()
		names.name = "Names"
		add_child(names)
	telegram = TelegramBridge.new()
	telegram.name = "Telegram"
	telegram.data_dir = data_dir
	telegram.configure(cfg)
	telegram.log_fn = log_line
	telegram.name_fn = _tg_name
	telegram.place_fn = _tg_place
	telegram.game_fn = func(g: String) -> String: return "pool" if g == "pool" else InviteBook.title_of(g)
	telegram.line.connect(_tg_broadcast)
	telegram.answer.connect(_tg_answer)
	add_child(telegram)


func _tg_features() -> Array:
	return [NetTg.FEATURE] if telegram and telegram.enabled() else []


## The chain's name for a wallet ({name, final}: final once the read is done or failed).
func _tg_name(w: String) -> Dictionary:
	if names == null:
		return {"name": NetProto.short_wallet(w), "final": true}
	var r := names.record(w)
	return {"name": NetNames.shown(w, r), "final": String(r.get("state", "")) in ["ok", "none", "failed"]}


## A QING's name from the registry snapshot (else its short address).
func _tg_place(room: String) -> String:
	var reg := get_node_or_null("/root/Registry")
	if reg != null and reg.has_method("get_territory"):
		var nm := String(reg.get_territory(room).get("name", ""))
		if nm != "":
			return nm
	return NetProto.short_wallet(room)


func _tg_broadcast(l: Dictionary) -> void:
	var msg := NetTg.line_msg(l)
	for q in _peers.values():
		if q.opened:
			_send(q, msg)


func _tg_answer(id: int, d: Dictionary) -> void:
	var p: Peer = _peers.get(id)
	if p != null:
		_send(p, NetTg.status_msg(d))


## C_TG: a signed-in player's line to the Telegram group.
func _tg_chat(p: Peer, msg: PackedByteArray, now: float) -> void:
	if not p.b_chat.take(now):
		stats["throttled"] += 1
		_send(p, NetTg.status_msg({"what": "send", "ok": false, "error": "Slow down.", "retry_s": 2}))
		return
	if telegram == null or not telegram.enabled():
		_send(p, NetTg.status_msg({"what": "send", "ok": false, "error": "This server has no Telegram bridge."}))
		return
	var r := telegram.submit(p.id, p.wallet, NetProto.str_of(NetProto.json_body(msg).get("text", "")), now)
	if not r.get("ok", false):
		r["what"] = "send"
		_send(p, NetTg.status_msg(r))


## C_TG_PREFS: post this wallet's moments to Telegram or not (signed-in players only).
func _tg_prefs(p: Peer, msg: PackedByteArray) -> void:
	if telegram == null or not telegram.enabled():
		return
	if p.wallet == "":
		_send(p, NetTg.status_msg({"what": "prefs", "ok": false, "error": "Sign in first.", "code": "guest"}))
		return
	var b := NetProto.json_body(msg)
	if not (b.get("moments") is bool):
		_strike(p, "bad telegram prefs")
		return
	telegram.set_moments(p.wallet, bool(b["moments"]))
	log_line("telegram prefs %s: moments %s" % [p.wallet, "on" if b["moments"] else "off"])
	_send(p, NetTg.status_msg({"what": "prefs", "ok": true, "moments": telegram.moments_on(p.wallet)}))
