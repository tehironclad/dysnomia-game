class_name NetProto
extends RefCounted
## The game server's wire protocol (docs/SERVER.md, LEARNINGS §16). One
## WebSocket binary message = [type u8][body]. The hot messages (presence and
## voice) are packed binary; the rare ones (hello, auth, chat, leaderboards)
## carry a small UTF-8 JSON object. Little-endian throughout. Pure: the
## server, the client and the tests share it.

const VERSION := 1

# client → server
const C_AUTH := 2       # json {wallet, sig, host} | {token}
const C_JOIN := 3       # json {room, name, head, acc, body}
const C_STATE := 4      # binary STATE (t u16 + 16 bytes)
const C_CHAT := 5       # json {text}
const C_VOICE := 6      # binary: seq u16, codec u8, data
const C_PING := 7       # binary: t u32
const C_LB_SUBMIT := 8  # json {req, board, entry}
const C_LB_TOP := 9     # json {req, board, n}
const C_LEAVE := 10     # (empty)
const C_PROFILE := 11   # json {name, head, acc, body}
const C_INFO := 12      # json {req}: what the server is doing (counts only; guests may ask)
const C_ONLINE := 13    # json {req}: who is signed in now (signed-in players only)
const C_INVITE := 14    # json {to, game, stake, room, door}: invite an online player to a game
const C_ANSWER := 15    # json {id, answer: accept|decline|cancel}
const C_MOVE := 16      # json {match, op, a: [ints]}: a move in a head-to-head game
const C_RESULT := 17    # json {match, winner: 0|1|2, digest}: what this machine's replay says

# server → client
const S_WELCOME := 64      # json {id, nonce, issued, server, v, login (old clients only)}
const S_AUTH := 65         # json {ok, wallet, name, token, reason}
const S_PEER := 66         # json {id, wallet, name, guest, head, acc, body}
const S_PEER_LEAVE := 67   # binary: id u16
const S_STATES := 68       # binary: n u8, n × (id u16, t u16, 16 bytes)
const S_CHAT := 69         # json {id, wallet, name, text, pos}
const S_VOICE := 70        # binary: id u16, seq u16, codec u8, data
const S_NOTICE := 71       # json {code, text}
const S_PONG := 72         # binary: t u32
const S_LB := 73           # json {req, ok, rows | entry | error}
const S_ROOM := 74         # json {room, peers}
const S_INFO := 75         # json {req, server, v, uptime_s, connections, players, signed_in, rooms, boards, weather_week?} (WeatherWeek)
const S_ONLINE := 76       # json {req, ok, players: [{wallet, name, room, busy}], error}
const S_INVITE := 77       # json {invite: {id, from, from_name, to, to_name, game, stake, room, door, state, created, expires, match}}
const S_MATCH := 78        # json {match: {id, game, players, names, stake, room, door, created, log, status, result}}
const S_MOVE := 79         # json {match, move: {seq, by, op, a, t}}
const S_REFUSED := 80      # json {what, error}: an invite, answer or move the server refused

## What this server understands beyond v1, listed in S_WELCOME "features".
const FEATURES := ["info", "invites"]

## Per-type size limits (whole message, bytes). Anything else is refused.
const MAX_SIZE := {
	C_AUTH: 512, C_JOIN: 512, C_STATE: 19, C_CHAT: 1024, C_VOICE: 700, C_PING: 5,
	C_LB_SUBMIT: 16384, C_LB_TOP: 256, C_LEAVE: 1, C_PROFILE: 512, C_INFO: 64,
	C_ONLINE: 64, C_INVITE: 400, C_ANSWER: 160, C_MOVE: 200, C_RESULT: 200,
}
const MAX_MESSAGE := 16384
## Binary messages shorter than their fixed layout are malformed (decoding them reads
## past the end): a state is exactly 19 bytes, a ping 5, a voice frame has seq + codec + data.
const MIN_SIZE := {C_STATE: 19, C_PING: 5, C_VOICE: 5}

## State flags (u8).
const F_ON_FLOOR := 1
const F_FLYING := 2
const F_CROUCH := 4
const F_SEATED := 8     # in a vehicle, on a ride or at a table: drawn simplified
const F_SPEAKING := 16
const F_FIRST_PERSON := 32

## Held animation (u8): 0 = follow movement; else a clip HumanAvatar knows.
const ANIMS := ["", "Driving", "Sitting_Idle", "Sitting_Talking", "Idle_Talking", "Dance", "Interact",  # Interact = a wave (Emotes)
	# her basins' BaryonMotions (Emotes.MOTIONS), appended so older indices keep their meaning
	"Fixing_Kneeling", "Push", "Idle_Torch", "Spell_Simple_Idle", "Roll", "Jump_Start", "Walk_Formal", "Spell_Simple_Shoot",
	# WP 20.4: a pat (BearWake.PAT_BEAR, PAT_HEART): no clip, the paw over Idle (HumanAvatar.pat)
	"BearPat", "BearPatHeart"]

## Positions are int32 centimetres (±21 km); yaw is u16 over a full turn.
const POS_SCALE := 100.0
const STATE_BYTES := 16

const CHAT_MAX_CHARS := 200
const NAME_MAX_CHARS := 24

const VOICE_RATE := 16000
const VOICE_FRAME := 320  # 20 ms at 16 kHz
const CODEC_ADPCM := 1
const CODEC_ULAW := 2


## The sign-in text (EIP-191 personal_sign). The CLIENT builds it from its own facts
## (the host it connected to) and the server's nonce and time, both checked for shape;
## it never signs a text the server sends. The server rebuilds the same text and
## accepts it only for a host it serves (the WebSocket's Host, or --public-host) and
## before it expires. So a server can't get a player's signature on anything else, and
## a malicious server can't replay a player's sign-in at another server (relay).
const LOGIN_TITLE := "Dysnomia game server sign-in"
const LOGIN_TTL_S := 600
const LOGIN_NAME_MAX := 40


static func login_message(server_name: String, host: String, nonce_hex: String, issued_unix: int) -> String:
	return ("%s\nServer: %s\nHost: %s\nNonce: %s\nIssued: %s\nExpires: %s\n" +
		"This signature is free. It is not a transaction: it approves nothing and moves nothing.\n" +
		"Sign it only in the Dysnomia game, to sign in to this server.") % [LOGIN_TITLE, login_name(server_name), host,
		nonce_hex, iso_utc(issued_unix), iso_utc(issued_unix + LOGIN_TTL_S)]


## A server name as the sign-in text shows it (printable, one line, ≤ 40 characters).
static func login_name(s: String) -> String:
	var n := clean_text(s, LOGIN_NAME_MAX)
	return n if n != "" else "unnamed"


## The host part of a ws(s)/http(s) URL, lowercase, without port, user or path
## ("wss://Game.Example.com:443/x" → "game.example.com"); "" if there is none.
static func login_host(url: String) -> String:
	var u := url.strip_edges().to_lower()
	var scheme := u.find("://")
	if scheme < 0:
		return ""
	u = u.substr(scheme + 3)
	for sep in ["/", "?", "#"]:
		var i := u.find(sep)
		if i >= 0:
			u = u.left(i)
	var at := u.rfind("@")
	if at >= 0:
		u = u.substr(at + 1)
	if u.begins_with("["):  # [ipv6]:port
		var close := u.find("]")
		return u.substr(0, close + 1) if close > 0 else ""
	var colon := u.find(":")
	if colon >= 0:
		u = u.left(colon)
	for ch in u:
		if not (ch.is_valid_identifier() or ch == "-" or ch == "." or (ch >= "0" and ch <= "9")):
			return ""
	return u


## A server nonce: 32 lowercase hex digits (16 random bytes).
static func valid_nonce(n: String) -> bool:
	if n.length() != 32:
		return false
	for ch in n:
		if not ((ch >= "0" and ch <= "9") or (ch >= "a" and ch <= "f")):
			return false
	return true


static func iso_utc(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix, false) + "Z"


# ── framing ─────────────────────────────────────────────────────────────────

static func json_msg(type: int, body: Dictionary) -> PackedByteArray:
	var out := PackedByteArray([type])
	out.append_array(JSON.stringify(body).to_utf8_buffer())
	return out


## The JSON body of a message ({} if it is not an object).
static func json_body(msg: PackedByteArray) -> Dictionary:
	if msg.size() < 2:
		return {}
	var j := JSON.new()
	if j.parse(msg.slice(1).get_string_from_utf8()) != OK or not (j.data is Dictionary):
		return {}
	return j.data


static func size_ok(msg: PackedByteArray) -> bool:
	if msg.is_empty() or msg.size() > MAX_MESSAGE:
		return false
	var t: int = msg[0]
	if NetBump.SIZES.has(t):
		return NetBump.size_ok(msg)  # bumps: their own section (net_bump.gd)
	if NetEvents.SIZES.has(t):
		return NetEvents.size_ok(msg)  # the activity feed: its own section (net_events.gd)
	if NetDaily.SIZES.has(t):
		return NetDaily.size_ok(msg)  # the daily challenge: its own section (net_daily.gd)
	if NetTg.SIZES.has(t):
		return NetTg.size_ok(msg)  # the Telegram bridge: its own section (telegram/net_tg.gd)
	if NetParty.SIZES.has(t):
		return NetParty.size_ok(msg)  # parties: their own section (net_party.gd)
	if NetJukebox.SIZES.has(t):
		return NetJukebox.size_ok(msg)  # song requests: their own section (net_jukebox.gd)
	if NetWatch.SIZES.has(t):
		return NetWatch.size_ok(msg)  # spectators and the next line: their own section (net_watch.gd)
	if NetSsang.SIZES.has(t):
		return NetSsang.size_ok(msg)  # Ssang's keys between two players: their own section (net_ssang.gd)
	if NetGrowl.SIZES.has(t):
		return NetGrowl.size_ok(msg)  # growls aloud (WP 26.7): their own section (net_growl.gd)
	if NetGhost.SIZES.has(t):
		return NetGhost.size_ok(msg)  # ghost partners (WP 27.1): their own section (net_ghost.gd)
	return MAX_SIZE.has(t) and msg.size() <= int(MAX_SIZE[t]) and msg.size() >= int(MIN_SIZE.get(t, 1))


# ── typed reads of untrusted JSON ───────────────────────────────────────────
# A JSON body comes from somebody else's program: a field may be any type. String(x)
# and int(x) raise a script error on a Dictionary or an Array (the handler stops half
# way and the log fills), so every read of a field goes through these.

## `v` if it is a String, else "".
static func str_of(v) -> String:
	return v if v is String else ""


## `v` as a whole number if it is one (int, or a finite float within ±2^53), else `def`.
static func int_of(v, def: int = 0) -> int:
	if v is int:
		return v
	if v is float and is_finite(v) and absf(v) <= 9007199254740992.0:
		return int(v)
	return def


## `v` as a number if it is one, else `def`.
static func num_of(v, def: float = 0.0) -> float:
	if v is int:
		return float(v)
	if v is float and is_finite(v):
		return v
	return def


## `v` if it is a bool, else false.
static func flag_of(v) -> bool:
	return v if v is bool else false


# ── presence ────────────────────────────────────────────────────────────────

static func quant_yaw(yaw: float) -> int:
	return int(round(fposmod(yaw, TAU) / TAU * 65536.0)) & 0xFFFF


static func dequant_yaw(q: int) -> float:
	return float(q) / 65536.0 * TAU


static func _q(v: float) -> int:
	return clampi(int(round(v * POS_SCALE)), -2147483647, 2147483647)


## 16 bytes: x, y, z (int32 cm), yaw (u16), flags (u8), anim (u8).
static func pack_state(pos: Vector3, yaw: float, flags: int, anim: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(STATE_BYTES)
	b.encode_s32(0, _q(pos.x))
	b.encode_s32(4, _q(pos.y))
	b.encode_s32(8, _q(pos.z))
	b.encode_u16(12, quant_yaw(yaw))
	b.encode_u8(14, flags & 0xFF)
	b.encode_u8(15, clampi(anim, 0, ANIMS.size() - 1))
	return b


static func unpack_state(b: PackedByteArray, off: int = 0) -> Dictionary:
	return {
		"pos": Vector3(b.decode_s32(off) / POS_SCALE, b.decode_s32(off + 4) / POS_SCALE, b.decode_s32(off + 8) / POS_SCALE),
		"yaw": dequant_yaw(b.decode_u16(off + 12)),
		"flags": b.decode_u8(off + 14),
		"anim": mini(b.decode_u8(off + 15), ANIMS.size() - 1),
	}


## Client → server: [C_STATE][t u16][state].
static func state_msg(t_ms: int, pos: Vector3, yaw: float, flags: int, anim: int) -> PackedByteArray:
	var out := PackedByteArray([C_STATE, 0, 0])
	out.encode_u16(1, t_ms & 0xFFFF)
	out.append_array(pack_state(pos, yaw, flags, anim))
	return out


## Server → client: [S_STATES][n][n × (id u16, t u16, state)]; entries are
## [id, raw 18 bytes (t + state)] as the server stored them.
static func states_msg(entries: Array) -> PackedByteArray:
	var n := mini(entries.size(), 255)
	var out := PackedByteArray([S_STATES, n])
	for i in n:
		var head := PackedByteArray([0, 0])
		head.encode_u16(0, int(entries[i][0]))
		out.append_array(head)
		out.append_array(entries[i][1])
	return out


## → [{id, t, pos, yaw, flags, anim}]
static func unpack_states(msg: PackedByteArray) -> Array:
	var out: Array = []
	if msg.size() < 2:
		return out
	var n: int = msg[1]
	var off := 2
	for i in n:
		if off + 4 + STATE_BYTES > msg.size():
			break
		var d := unpack_state(msg, off + 4)
		d["id"] = msg.decode_u16(off)
		d["t"] = msg.decode_u16(off + 2)
		out.append(d)
		off += 4 + STATE_BYTES
	return out


# ── voice ───────────────────────────────────────────────────────────────────

static func voice_msg(seq: int, codec: int, data: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray([C_VOICE, 0, 0, codec])
	out.encode_u16(1, seq & 0xFFFF)
	out.append_array(data)
	return out


## Server relays [C_VOICE …] from peer `id` as [S_VOICE][id u16][seq u16][codec][data].
static func voice_relay(id: int, client_msg: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray([S_VOICE, 0, 0])
	out.encode_u16(1, id)
	out.append_array(client_msg.slice(1))
	return out


## → {id, seq, codec, data}
static func unpack_voice(msg: PackedByteArray) -> Dictionary:
	if msg.size() < 7:
		return {}
	return {"id": msg.decode_u16(1), "seq": msg.decode_u16(3), "codec": msg[5], "data": msg.slice(6)}


static func id_msg(type: int, id: int) -> PackedByteArray:
	var out := PackedByteArray([type, 0, 0])
	out.encode_u16(1, id)
	return out


static func ping_msg(type: int, t: int) -> PackedByteArray:
	var out := PackedByteArray([type, 0, 0, 0, 0])
	out.encode_u32(1, t & 0xFFFFFFFF)
	return out


# ── text hygiene ────────────────────────────────────────────────────────────

## Printable, single line, trimmed, at most `max_chars`.
static func clean_text(s: String, max_chars: int) -> String:
	var out := ""
	for ch in s.strip_edges():
		var c := ch.unicode_at(0)
		if c == 10 or c == 9 or c == 13 or c == 0x2028 or c == 0x2029:
			out += " "  # a line break would draw a second, made-up line under the speaker's
			continue
		if hidden_char(c):
			continue
		out += ch
	return out.strip_edges().left(max_chars)


## Pure: a character that draws nothing, or moves or reorders what follows: controls
## (C0, C1), zero-width and joiners, direction marks, overrides and isolates, the
## invisible operators, the BOM, Hangul fillers (blank "names"), tag characters.
## Anybody's text loses them: they spoof names ("Sunny" + an invisible) and reverse lines.
static func hidden_char(c: int) -> bool:
	return c < 32 or (c >= 0x7F and c < 0xA0) or c == 0xAD or c == 0x34F or c == 0x61C or c == 0x115F or c == 0x1160 \
		or c == 0x17B4 or c == 0x17B5 or c == 0x180E or (c >= 0x200B and c <= 0x200F) or (c >= 0x202A and c <= 0x202E) \
		or (c >= 0x2060 and c <= 0x206F) or c == 0x3164 or c == 0xFEFF or c == 0xFFA0 or (c >= 0xFFF0 and c <= 0xFFF8) \
		or (c >= 0xE0000 and c <= 0xE007F)


## 0x + 40 hex, lowercase; "" otherwise.
static func clean_wallet(s: String) -> String:
	s = s.strip_edges().to_lower()
	if s.length() == 42 and s.begins_with("0x") and is_hex(s.substr(2)):
		return s
	return ""


## Pure: only 0-9 a-f A-F, at least one (String.is_valid_hex_number also takes a sign).
static func is_hex(s: String) -> bool:
	if s == "":
		return false
	for ch in s:
		if not ((ch >= "0" and ch <= "9") or (ch >= "a" and ch <= "f") or (ch >= "A" and ch <= "F")):
			return false
	return true


## Room keys: "<qing 0x…>" or "<qing>/<place>" (lowercase); "" if malformed.
static func clean_room(s: String) -> String:
	s = s.strip_edges().to_lower()
	var parts := s.split("/", false)
	if parts.is_empty() or parts.size() > 2 or clean_wallet(parts[0]) == "":
		return ""
	if parts.size() == 2:
		var place := parts[1]
		if place.length() > 24 or not place.is_valid_identifier():
			return ""
	return s


static func short_wallet(w: String) -> String:
	return w.left(6) + "…" + w.right(4) if w.length() == 42 else w
