class_name DjBook
extends RefCounted
## The game server's DJ booths (WP 15.11, NetJukebox, SERVER.md §8h). Per QING room and booth ("rave", "pub"): who holds
## it (a signed-in wallet and its connection) and what plays (a direct link, a title, the server's start stamp in ms).
## Pure bookkeeping: the server sends the states this returns. A booth's holder leaves with their connection or room.

var booths := {}  ## "room|booth" → {w, n, peer, link, title, start}


static func key(room: String, booth: String) -> String:
	return room + "|" + booth


func state(room: String, booth: String) -> Dictionary:
	var b: Dictionary = booths.get(key(room, booth), {})
	return {"room": room, "booth": booth, "w": String(b.get("w", "")), "n": String(b.get("n", "")),
		"link": String(b.get("link", "")), "title": String(b.get("title", "")), "start": int(b.get("start", 0))}


## {ok, why}. A held booth is held: a second claimant is told who has it.
func claim(room: String, booth: String, w: String, n: String, peer: int) -> Dictionary:
	var k := key(room, booth)
	var b: Dictionary = booths.get(k, {})
	if not b.is_empty() and String(b["w"]) != w:
		# the short wallet, never the name a client claimed (the listeners' games show the chain's name for it)
		return {"ok": false, "why": "%s is the DJ here: the booth is theirs until they step down or leave." % NetProto.short_wallet(String(b["w"]))}
	if b.is_empty():
		booths[k] = {"w": w, "n": n, "peer": peer, "link": "", "title": "", "start": 0}
	else:
		b["peer"] = peer
	return {"ok": true, "why": ""}


func release(room: String, booth: String, w: String) -> bool:
	var k := key(room, booth)
	if String(booths.get(k, {}).get("w", "")) != w:
		return false
	booths.erase(k)
	return true


## The DJ starts a song: it plays from now_ms + lead. {ok, why}.
func play(room: String, booth: String, w: String, link: String, title: String, now_ms: int, lead_ms: int) -> Dictionary:
	var b: Dictionary = booths.get(key(room, booth), {})
	if String(b.get("w", "")) != w:
		return {"ok": false, "why": "Only the DJ plays here: /dj at the booth first."}
	b["link"] = link
	b["title"] = title
	b["start"] = now_ms + lead_ms
	return {"ok": true, "why": ""}


func stop(room: String, booth: String, w: String) -> bool:
	var b: Dictionary = booths.get(key(room, booth), {})
	if String(b.get("w", "")) != w:
		return false
	b["link"] = ""
	b["title"] = ""
	b["start"] = 0
	return true


## A connection is gone (or left `room`; "" = every room): the booths it held are free. [[room, booth]] freed.
func drop_peer(peer: int, room: String = "") -> Array:
	var out: Array = []
	for k in booths.keys():
		var b: Dictionary = booths[k]
		if int(b["peer"]) == peer and (room == "" or String(k).get_slice("|", 0) == room):
			booths.erase(k)
			out.append([String(k).get_slice("|", 0), String(k).get_slice("|", 1)])
	return out
