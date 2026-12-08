extends TestCase
## Listen with the DJ (WP 15.11, NetJukebox C_DJ/S_DJ, DjBook, the Jukebox's booth): only a direct link plays, one
## DJ a booth, the song's place follows the server's clock, and a listener seeks back only when out of step.

const ROOM := "0x2b78b345880807ac9be28c1309ab55d6fa8796de"
const A := "0x1111111111111111111111111111111111111111"
const B := "0x2222222222222222222222222222222222222222"
const SONG := "https://example.org/music/set.ogg"


func _parsed(op: String, link: String = "", title: String = "", booth: String = "rave", room: String = ROOM) -> Dictionary:
	return NetJukebox.parse_dj(NetJukebox.dj_msg(op, room, booth, link, title))


func test_only_a_direct_link_plays() -> void:
	var d := _parsed("play", SONG, "Opening set")
	eq(d.get("op"), "play")
	eq(d.get("link"), SONG)
	eq(d.get("title"), "Opening set")
	eq(_parsed("play", "https://example.org/page.html"), {}, "a page is no song")
	eq(_parsed("play", "http://example.org/set.ogg"), {}, "plain http is refused")
	eq(_parsed("play", SONG + " and more words"), {}, "a link with words after it is not a link")
	eq(_parsed("claim", "", "", "roof"), {}, "an unknown booth")
	eq(_parsed("dance"), {}, "an unknown op")
	eq(_parsed("claim", "", "", "rave", ROOM + "/x"), {}, "a booth belongs to a QING's room, not a sub-room")
	eq(_parsed("claim", SONG, "t").get("link"), "", "only a play carries a link")


func test_the_chat_bar_line() -> void:
	eq(NetJukebox.dj_command("/dj"), {"op": "claim"})
	eq(NetJukebox.dj_command("/dj off"), {"op": "release"})
	eq(NetJukebox.dj_command("/dj stop"), {"op": "stop"})
	eq(NetJukebox.dj_command("/dj " + SONG + " Opening set"), {"op": "play", "link": SONG, "title": "Opening set"})
	eq(NetJukebox.dj_command("/dj " + SONG)["title"], "set.ogg", "no words: the file's name")
	check(NetJukebox.dj_command("/dj my favourite song").has("why"), "words without a link: why not")


func test_one_dj_a_booth() -> void:
	var book := DjBook.new()
	check(book.claim(ROOM, "rave", A, "Ann", 1)["ok"])
	var r := book.claim(ROOM, "rave", B, "Fake name", 2)
	check(not r["ok"])
	check(String(r["why"]).contains(NetProto.short_wallet(A)), "names the holder by wallet: " + String(r["why"]))
	check(not String(r["why"]).contains("Ann"), "never the name a client claimed")
	check(book.claim(ROOM, "pub", B, "Bo", 2)["ok"], "the pub's booth is another booth")
	check(not book.play(ROOM, "rave", B, SONG, "x", 1000, 5000)["ok"], "only the DJ plays")
	check(book.play(ROOM, "rave", A, SONG, "set", 1000, 5000)["ok"])
	eq(book.state(ROOM, "rave")["start"], 6000, "the song starts after the lead time")
	check(not book.stop(ROOM, "rave", B))
	check(book.stop(ROOM, "rave", A))
	eq(book.state(ROOM, "rave")["link"], "")
	check(not book.release(ROOM, "rave", B), "only the DJ steps down")
	eq(book.drop_peer(2, "0xother"), [], "leaving another room frees nothing here")
	eq(book.drop_peer(2), [[ROOM, "pub"]], "B gone: the pub's booth is free")
	check(book.release(ROOM, "rave", A))
	eq(book.state(ROOM, "rave")["w"], "", "free")


func test_the_client_takes_only_clean_states() -> void:
	var st := NetJukebox.clean_dj({"room": ROOM, "booth": "rave", "w": A, "n": "Ann", "link": SONG, "title": "set", "start": 6000, "now": 7000})
	eq(st["link"], SONG)
	eq(NetJukebox.clean_dj({"room": ROOM, "booth": "rave", "w": A, "link": "https://x.org/a.exe"})["link"], "", "not a song link: nothing plays")
	eq(NetJukebox.clean_dj({"room": ROOM, "booth": "rave", "w": "", "link": SONG})["link"], "", "a free booth plays nothing")
	eq(NetJukebox.clean_dj({"room": ROOM, "booth": "attic"}), {})
	eq(NetJukebox.clean_dj("nope"), {})


func test_in_step_by_the_server_clock() -> void:
	near(NetJukebox.position_s(6000, 7500), 1.5, 0.001)
	check(NetJukebox.position_s(6000, 5000) < 0.0, "before the start")
	# a listener whose clock is 2 s behind the server's: the offset puts them where the server says
	var st := {"start": 10000, "offset_ms": 2000}
	near(MusicJukebox.dj_expected_s(st, 9000), 1.0, 0.001)
	eq(NetJukebox.drift_seek(1.1, 1.0), -1.0, "close enough: no seek")
	near(NetJukebox.drift_seek(3.0, 1.0), 1.0, 0.001, "out of step: back to the DJ's place")
	eq(NetJukebox.drift_seek(0.0, -2.0), -1.0, "not started: nothing")
	eq(NetJukebox.drift_seek(10.0, 200.0, 180.0), -1.0, "past the song's end: nothing")


func test_what_the_jukebox_does() -> void:
	var playing := {"link": SONG, "start": 6000}
	eq(MusicJukebox.dj_action({"link": SONG, "start": 6000}, {}, true), "start")
	eq(MusicJukebox.dj_action({"link": SONG, "start": 6000}, playing, true), "", "the same song: keep")
	eq(MusicJukebox.dj_action({"link": SONG, "start": 9000}, playing, true), "start", "played again: restart")
	eq(MusicJukebox.dj_action({"link": ""}, playing, true), "stop", "stopped or the booth freed")
	eq(MusicJukebox.dj_action({"link": SONG, "start": 6000}, {}, false), "", "not listening (the opt-in is off): nothing downloads")
	eq(MusicJukebox.dj_action({"link": SONG, "start": 6000}, playing, false), "stop", "turned off: it stops")
	eq(MusicJukebox.dj_action({}, {}, true), "", "no booth here: nothing")
