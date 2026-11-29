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

const C_SONG := 60
const S_SONG := 120
## Listed in S_WELCOME "features" by a server that relays requests; a client sends
## C_SONG only to such a server (an older one would count it as malformed).
const FEATURES := ["jukebox"]
const SIZES := {C_SONG: 400}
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
