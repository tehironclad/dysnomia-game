class_name NetJukebox
extends RefCounted
## Song requests over the game server (docs/SERVER.md §8e). A signed-in player asks
## the room for a song; everyone in that QING's room sees "♪ <name> requests: <text>".
## The text is words, nothing more: a title, an artist, or a direct link to an audio
## file. Each receiver decides what to do with it (Jukebox): show it, and only when the
## player opted in, download a direct .ogg/.mp3 link and play it. Nothing is executed,
## nothing is trusted beyond cleaning. Its own message numbers, like bumps and events.
## Pure: the server, the client and the tests share it.
##
##   C_SONG (client → server)  [60] json {text, room}       "play this in this QING"
##   S_SONG (server → clients) [120] json {w, n, text, room, t}
##   C_DJ   (client → server)  [61] json {op, room, booth, link, title}   (WP 15.11, SERVER.md §8h)
##   S_DJ   (server → clients) [121] json {room, booth, w, n, link, title, start, now}
## Listen with the DJ: in the rave (the arcade) and Sunny's Pub, one signed-in player at a time holds the booth (claim,
## release); the DJ shares a direct link and the server stamps when it starts (its own clock, DJ_LEAD_MS ahead so the
## listeners can fetch it). Everyone in that QING's room hears of it; only those who opted in (Settings › Music, the same
## switch as requests) download it and play it from where the stamp says, re-synced when they drift. Nothing is streamed
## through the server: it relays words and a time.

const C_SONG := 60
const S_SONG := 120
const C_DJ := 61
const S_DJ := 121
## Listed in S_WELCOME "features" by a server that relays requests; a client sends
## C_SONG only to such a server (an older one would count it as malformed).
const FEATURES := ["jukebox", "dj"]
const SIZES := {C_SONG: 400, C_DJ: 400}
const BOOTHS := {"rave": "the rave's booth (the arcade)", "pub": "Sunny's Pub's booth"}
const BOOTH_OF_PLACE := {"arcade": "rave", "pub": "pub"}  ## ChatFeed.verb_place → booth
const DJ_OPS := ["claim", "release", "play", "stop", "ask"]
const DJ_LEAD_MS := 5000          ## a play starts this long after the server stamps it (time to fetch the file)
const DJ_DRIFT_S := 0.3           ## a listener further off than this seeks back into step
const DJ_RATE := 0.5              ## C_DJ from one connection a second…
const DJ_BURST := 4.0             ## …a few at once (claim then play)
const TEXT_MAX := 160

# Server limits.
const SENDER_RATE := 1.0 / 30.0   ## one request per 30 s per connection…
const SENDER_BURST := 1.0         ## …no bursts
const SERVER_RATE := 2.0          ## relayed requests from the whole server a second
const SERVER_BURST := 6.0

# Client.
const KEEP := 10                  ## requests remembered (Settings › Music)
const DOWNLOAD_MAX_BYTES := 25 * 1024 * 1024
const LINK_EXTS := ["ogg", "mp3"]


static func size_ok(msg: PackedByteArray) -> bool:
	return not msg.is_empty() and SIZES.has(int(msg[0])) and msg.size() >= 2 and msg.size() <= int(SIZES[int(msg[0])])


static func song_msg(text: String, room: String) -> PackedByteArray:
	return NetProto.json_msg(C_SONG, {"text": text, "room": room})


## The server's check of C_SONG: {text, room (a QING)} or {}.
static func parse_song(msg: PackedByteArray) -> Dictionary:
	var b := NetProto.json_body(msg)
	var text := NetProto.clean_text(NetProto.str_of(b.get("text", "")), TEXT_MAX)
	var room := NetProto.clean_room(NetProto.str_of(b.get("room", "")))
	if text == "" or room == "" or room.contains("/"):
		return {}
	return {"text": text, "room": room}


static func song_event_msg(wallet: String, name: String, text: String, room: String) -> PackedByteArray:
	return NetProto.json_msg(S_SONG, {"w": wallet, "n": name, "text": text, "room": room, "t": int(Time.get_unix_time_from_system())})


## Client side: a server's request, cleaned (the server is somebody's laptop, not a
## trusted party): a real wallet, short printable texts. {} when it is not one.
static func clean_song(d) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var w := NetProto.clean_wallet(String(d.get("w", "")))
	var text := NetProto.clean_text(String(d.get("text", "")), TEXT_MAX)
	if w == "" or text == "":
		return {}
	return {"w": w, "n": NetProto.clean_text(String(d.get("n", "")), NetProto.NAME_MAX_CHARS), "text": text,
		"room": NetProto.clean_room(String(d.get("room", ""))), "t": maxi(0, int(d.get("t", 0)))}


## Pure: the first https link in `text` whose path ends in .ogg or .mp3 (any case),
## else "". Only such a link may ever be fetched, and only by a player who opted in.
static func link_of(text: String) -> String:
	for word in text.split(" ", false):
		var w := word.strip_edges()
		if not w.to_lower().begins_with("https://"):
			continue
		var path := w.get_slice("?", 0).get_slice("#", 0)
		var ext := path.get_extension().to_lower()
		if LINK_EXTS.has(ext) and path.length() > 8 + ext.length() + 1:
			return w
	return ""


## Pure: the extension a link's file is saved with ("ogg" / "mp3"), "" if it is not a link.
static func link_ext(link: String) -> String:
	if link == "":
		return ""
	return link.get_slice("?", 0).get_slice("#", 0).get_extension().to_lower()


# ── Listen with the DJ (WP 15.11) ───────────────────────────────────────────

static func dj_msg(op: String, room: String, booth: String, link: String = "", title: String = "") -> PackedByteArray:
	return NetProto.json_msg(C_DJ, {"op": op, "room": room, "booth": booth, "link": link, "title": title})


## The server's check of C_DJ: {op, room, booth, link, title} or {}. A play must carry a direct https .ogg/.mp3 link.
static func parse_dj(msg: PackedByteArray) -> Dictionary:
	var b := NetProto.json_body(msg)
	var op := NetProto.str_of(b.get("op", ""))
	var room := NetProto.clean_room(NetProto.str_of(b.get("room", "")))
	var booth := NetProto.str_of(b.get("booth", ""))
	if not DJ_OPS.has(op) or room == "" or room.contains("/") or not BOOTHS.has(booth):
		return {}
	var link := NetProto.str_of(b.get("link", "")).strip_edges()
	if op == "play" and (link.length() > TEXT_MAX or link_of(link) != link):
		return {}
	return {"op": op, "room": room, "booth": booth, "link": link if op == "play" else "",
		"title": NetProto.clean_text(NetProto.str_of(b.get("title", "")), 60) if op == "play" else ""}


## Client side: a booth's state from the server, cleaned. w "" = the booth is free; link "" = nothing playing.
static func clean_dj(d) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var booth := String(d.get("booth", ""))
	var room := NetProto.clean_room(String(d.get("room", "")))
	if not BOOTHS.has(booth) or room == "":
		return {}
	var w := NetProto.clean_wallet(String(d.get("w", "")))
	var link := String(d.get("link", ""))
	if link != "" and link_of(link) != link:
		link = ""
	return {"room": room, "booth": booth, "w": w, "n": NetProto.clean_text(String(d.get("n", "")), NetProto.NAME_MAX_CHARS),
		"link": link if w != "" else "", "title": NetProto.clean_text(String(d.get("title", "")), 60),
		"start": maxi(0, int(d.get("start", 0))), "now": maxi(0, int(d.get("now", 0)))}


## Pure: where in the song a listener should be (seconds) at server time `server_now_ms`; < 0 = not started yet.
static func position_s(start_ms: int, server_now_ms: int) -> float:
	return float(server_now_ms - start_ms) / 1000.0


## Pure: where to seek to, or -1 when the player is close enough (DJ_DRIFT_S) or the song has not started.
static func drift_seek(actual_s: float, expected_s: float, length_s: float = -1.0) -> float:
	if expected_s < 0.0 or (length_s > 0.0 and expected_s >= length_s):
		return -1.0
	return expected_s if absf(actual_s - expected_s) > DJ_DRIFT_S else -1.0


## Pure: a "/dj …" line → {op, link, title} (claim when bare; "off" releases; "stop" stops; a link plays, the rest of
## the line its title) or {why}.
static func dj_command(text: String) -> Dictionary:
	var rest := text.strip_edges().substr(3).strip_edges()
	if rest == "":
		return {"op": "claim"}
	if rest.to_lower() in ["off", "release", "leave"]:
		return {"op": "release"}
	if rest.to_lower() == "stop":
		return {"op": "stop"}
	var link := link_of(rest)
	if link == "":
		return {"why": "/dj takes a direct https link to an .ogg or .mp3 file (or: /dj, /dj stop, /dj off)."}
	var title := rest.replace(link, "").strip_edges()
	return {"op": "play", "link": link, "title": title if title != "" else link.get_file().get_slice("?", 0).left(60)}
