extends TestCase
## Your own soundtrack and song requests, with no network: NetJukebox (wire, the
## server's and the client's cleaning, which links may ever be fetched), the feed line,
## and the Jukebox's library scan (a folder written here).

const A := "0x1111111111111111111111111111111111111111"
const Q := "0xd127839b83cbf537c29b7d268c135f745a0da2e8"


func test_parse_song_takes_a_good_request_only() -> void:
	var d := NetJukebox.parse_song(NetJukebox.song_msg("Sunny · Boards of Canada", Q))
	eq(d.get("text"), "Sunny · Boards of Canada", "the text")
	eq(d.get("room"), Q, "the room")
	eq(NetJukebox.parse_song(NetJukebox.song_msg("x", "0xZZ")), {}, "a bad room")
	eq(NetJukebox.parse_song(NetJukebox.song_msg("x", Q + "/arcade")), {}, "a room with a place")
	eq(NetJukebox.parse_song(NetJukebox.song_msg("", Q)), {}, "no text")
	eq(NetJukebox.parse_song(NetJukebox.song_msg("   \n", Q)), {}, "blank text")
	var long_text := "a".repeat(NetJukebox.TEXT_MAX + 40)
	eq(NetJukebox.parse_song(NetJukebox.song_msg(long_text, Q)).get("text", "").length(), NetJukebox.TEXT_MAX, "over-long text is cut")
	eq(NetJukebox.parse_song(NetJukebox.song_msg("en\u202Eteh\n", Q)).get("text"), "enteh", "control and direction characters go")
	check(NetJukebox.size_ok(NetJukebox.song_msg("hi", Q)), "a request is a known size")
	var big := PackedByteArray([NetJukebox.C_SONG])
	big.resize(NetJukebox.SIZES[NetJukebox.C_SONG] + 1)
	check(not NetJukebox.size_ok(big), "an oversized request is refused before parsing")
	check(not NetProto.size_ok(big), "…by the shared size check too")
	check(NetProto.size_ok(NetJukebox.song_msg("hi", Q)), "and the shared check knows the type")


func test_link_of_finds_only_direct_audio_https_links() -> void:
	eq(NetJukebox.link_of("play https://example.com/a/track.ogg please"), "https://example.com/a/track.ogg")
	eq(NetJukebox.link_of("HTTPS://Example.com/Track.MP3"), "HTTPS://Example.com/Track.MP3", "any case")
	eq(NetJukebox.link_of("https://example.com/t.mp3?x=1#y"), "https://example.com/t.mp3?x=1#y", "a query is fine")
	eq(NetJukebox.link_of("http://example.com/track.ogg"), "", "not plain http")
	eq(NetJukebox.link_of("https://example.com/setup.exe"), "", "never an executable")
	eq(NetJukebox.link_of("https://example.com/track.ogg.exe"), "", "nor one dressed as audio")
	eq(NetJukebox.link_of("https://example.com/"), "", "no file")
	eq(NetJukebox.link_of("track.ogg"), "", "a bare word is not a link")
	eq(NetJukebox.link_of("Boards of Canada - Dayvan Cowboy"), "", "a title has no link")
	eq(NetJukebox.link_ext("https://example.com/t.MP3?x"), "mp3")
	eq(MusicJukebox.cache_path("https://example.com/t.ogg").get_extension(), "ogg", "cached under its hash and extension")
	check(not MusicJukebox.cache_path("https://example.com/t.ogg").contains("example"), "nothing of the URL's words in the path")


func test_clean_song_drops_a_bad_wallet() -> void:
	eq(NetJukebox.clean_song({"w": "0xZZ", "n": "x", "text": "t"}), {}, "a malformed wallet is no request")
	eq(NetJukebox.clean_song({"n": "x", "text": "t"}), {}, "no wallet is no request")
	eq(NetJukebox.clean_song({"w": A, "text": ""}), {}, "no text is no request")
	eq(NetJukebox.clean_song("nope"), {}, "not an object")
	var d := NetJukebox.clean_song({"w": A.to_upper().replace("0X", "0x"), "n": "en\u202Eteh", "text": " hello \n", "room": Q, "t": 7})
	eq(d.get("w"), A, "wallets lowercased")
	eq(d.get("n"), "enteh", "names cleaned")
	eq(d.get("text"), "hello", "texts trimmed")
	eq(d.get("t"), 7)


func test_the_feed_line() -> void:
	var c := {"me": "", "name": func(w, _c): return "enteh" if w == A else NetProto.short_wallet(w)}
	eq(NetEvents.format({"k": "song", "w": A, "n": "liar", "text": "Dayvan Cowboy"}, c), "♪ enteh requests: Dayvan Cowboy", "the chain's name, not the claimed one")
	eq(NetEvents.format({"k": "song", "w": A, "text": "x"}, {"me": A}), "♪ You request: x")
	check(NetEvents.LOCAL_KINDS.has("song"), "a request is a local line (this room, this machine)")


func test_the_library_scan() -> void:
	var dir := "user://test_jukebox"
	DirAccess.make_dir_recursive_absolute(dir)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 8000
	var pcm := PackedByteArray()
	pcm.resize(1600)
	w.data = pcm
	eq(w.save_to_wav(dir.path_join("Zebra Song.wav")), OK, "a wav written")
	eq(w.save_to_wav(dir.path_join("alpha.wav")), OK)
	var f := FileAccess.open(dir.path_join("notes.txt"), FileAccess.WRITE)
	f.store_string("not music")
	f.close()
	var found := MusicJukebox.scan_folder(dir)
	eq(found.size(), 2, "only audio files: %s" % str(found))
	check(found[0].ends_with("Zebra Song.wav") or found[1].ends_with("Zebra Song.wav"), "the wav is listed")
	check(MusicJukebox.load_stream(dir.path_join("alpha.wav")) != null, "a wav loads as a stream")
	eq(MusicJukebox.load_stream(dir.path_join("notes.txt")), null, "a text file is no stream")
	eq(MusicJukebox.load_stream(dir.path_join("missing.ogg")), null, "a missing file is no stream")
	eq(MusicJukebox.scan_folder("user://no_such_folder_here").size(), 0, "a missing folder is empty")
	var jb := MusicJukebox.new()
	jb.folder = ProjectSettings.globalize_path(dir)
	jb.rescan()
	var titles: Array = jb.tracks().map(func(t): return t["title"])
	check(titles.has("Zebra Song") and titles.has("alpha"), "titles are file names: %s" % str(titles))
	eq(titles[0], "alpha", "sorted by name")
	jb.free()
	for nm in ["Zebra Song.wav", "alpha.wav", "notes.txt"]:
		DirAccess.remove_absolute(dir.path_join(nm))
	DirAccess.remove_absolute(dir)
