class_name MusicJukebox
extends AudioStreamPlayer
## Your own soundtrack (autoload `Jukebox`): every .ogg / .mp3 / .wav in the music
## folder (`user://music`, plus one folder of your choice: Settings › Music) plays on
## the Music bus, in order or shuffled, with next / previous / pause keys. While it
## plays, the territory's score (TerritoryScore) ducks under it. Song requests from
## the game server (NetJukebox) are shown ("♪ <name> requests: <text>") and kept here;
## a direct .ogg/.mp3 link is downloaded and queued only when `play_requests` is on.
## Listen with the DJ (WP 15.11): at a booth (the rave, the pub) a signed-in player who holds it ("/dj") plays a
## direct link; with `play_requests` on, everyone at that booth downloads it and plays it in step (the server's
## start stamp + clock offset; a drift past NetJukebox.DJ_DRIFT_S seeks back). Off = a line says who plays what.
## Headless runs (tests, -s tools) scan the library and never play.

signal track_changed(title: String)
signal library_changed
signal requests_changed

const CFG_PATH := "user://jukebox.cfg"
const MUSIC_DIR := "user://music"
const CACHE_DIR := "user://cache/jukebox"
const EXTS := ["ogg", "mp3", "wav"]
const VOLUME_DB := -6.0
const TICKER_S := 8.0

var enabled := true          ## Settings › Music: your music plays (when there is any)
var shuffle := false
var folder := ""             ## an extra folder (absolute path), "" = none
var play_requests := false   ## download and play direct links others request (opt-in)
var requests: Array = []     ## the last NetJukebox.KEEP requests: {w, n, text, link, t}

var _tracks: Array = []      ## [{title, path}]
var _order: Array = []       ## indices into _tracks, in play order
var _at := -1                ## position in _order
var _queued: Array = []      ## paths to play next (downloaded requests)
var _paused := false
var _http: HTTPRequest
var _downloading := ""
var _download_queue: Array = []  ## [{link, who, text}]
var dj_booth := ""           ## the booth of the place you are in ("" = none)
var dj_song := {}            ## the state playing (or fetching) here: Net.dj_changed's
var _dj_http: HTTPRequest
var _dj_playing := false     ## the stream is the DJ's, not your music
var _dj_check := 0.0
var _dj_fetching := ""       ## the cache path being downloaded for the booth
var _wanted := false         ## the player pressed play (or a track was playing) — restart after a pause


func _ready() -> void:
	bus = "Music"
	volume_db = VOLUME_DB
	_load_cfg()
	DirAccess.make_dir_recursive_absolute(MUSIC_DIR)
	rescan()
	finished.connect(_on_finished)
	var net := get_node_or_null("/root/Net")
	if net and net.has_signal("song_requested"):
		net.song_requested.connect(_on_song_requested)
	if net and net.has_signal("dj_changed"):
		net.dj_changed.connect(_on_dj_changed)
	if _headless():
		return
	if enabled and not _tracks.is_empty():
		_wanted = true
		_start_at(0)


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


# ── the library ────────────────────────────────────────────────────────────

## Scans the music folder(s) again (titles = file names).
func rescan() -> void:
	var found: Array = []
	for dir in [MUSIC_DIR, folder]:
		if dir == "":
			continue
		for p in scan_folder(dir):
			found.append({"title": p.get_file().get_basename(), "path": p})
	found.sort_custom(func(a, b): return String(a["title"]).naturalnocasecmp_to(String(b["title"])) < 0)
	_tracks = found
	_reorder()
	library_changed.emit()


## Pure: the audio files (full paths) directly in `dir`, sorted by name.
static func scan_folder(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if EXTS.has(f.get_extension().to_lower()):
			out.append(dir.path_join(f))
	out.sort()
	return out


func tracks() -> Array:
	return _tracks


func _reorder() -> void:
	_order = range(_tracks.size())
	if shuffle:
		_order.shuffle()
	_at = -1 if _tracks.is_empty() else clampi(_at, -1, _order.size() - 1)


## Loads one file as a stream by its extension; null when it cannot be read.
static func load_stream(path: String) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


# ── playing ────────────────────────────────────────────────────────────────

func is_playing_music() -> bool:
	return playing and not _paused


func now_playing() -> String:
	if _current_title != "":
		return _current_title
	return ""


var _current_title := ""


func play_music() -> void:
	_wanted = true
	if _paused and stream != null:
		_paused = false
		stream_paused = false
		_duck_scores(true)
		return
	if stream != null and playing:
		return
	if _tracks.is_empty() and _queued.is_empty():
		return
	_advance(1)


func pause_music() -> void:
	_wanted = false
	if playing and not _paused:
		_paused = true
		stream_paused = true
		_duck_scores(false)


func toggle_music() -> void:
	if is_playing_music():
		pause_music()
	else:
		play_music()


func next_track() -> void:
	_wanted = true
	_advance(1)


func prev_track() -> void:
	_wanted = true
	_advance(-1)


## Short names (play / is_playing are AudioStreamPlayer's own, so the music ones carry a suffix).
func next() -> void:
	next_track()


func prev() -> void:
	prev_track()


func pause() -> void:
	pause_music()


func _start_at(i: int) -> void:
	if _order.is_empty():
		return
	_at = posmod(i, _order.size())
	_play_path(String(_tracks[_order[_at]]["path"]), String(_tracks[_order[_at]]["title"]))


func _advance(step: int) -> void:
	if step > 0 and not _queued.is_empty():  # a requested song goes next
		var q: Dictionary = _queued.pop_front()
		_play_path(String(q["path"]), String(q["title"]))
		return
	if _order.is_empty():
		return
	_start_at(_at + step)


func _play_path(path: String, title: String) -> void:
	if _headless():
		_current_title = title
		track_changed.emit(title)
		return
	var s := load_stream(path)
	if s == null:
		push_warning("[Jukebox] cannot read %s" % path)
		return
	stream = s
	_paused = false
	stream_paused = false
	_dj_playing = false  # your own pick wins over the booth until its next song
	play()
	_current_title = title
	_duck_scores(true)
	track_changed.emit(title)
	_ticker("♪ " + title)


func _on_finished() -> void:
	if _headless():
		return
	if _dj_playing:  # the DJ's song ended: your music comes back if it was on
		_dj_playing = false
		_resume_own()
		return
	if _wanted and (not _queued.is_empty() or not _order.is_empty()):
		_advance(1)
	else:
		_current_title = ""
		_duck_scores(false)


func _duck_scores(on: bool) -> void:
	if not is_inside_tree():
		return
	for s in get_tree().get_nodes_in_group("territory_score"):
		if s.has_method("duck"):
			s.duck(on)


func _ticker(text: String) -> void:
	if not is_inside_tree():
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("ticker"):
		hud.ticker(text, DeepFieldTheme.ICE, TICKER_S)


# ── keys ───────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if ChatInputGuard.is_suspended() or _headless():
		return
	if event.is_action_pressed("music_next"):
		next_track()
	elif event.is_action_pressed("music_prev"):
		prev_track()
	elif event.is_action_pressed("music_toggle"):
		toggle_music()


# ── settings ───────────────────────────────────────────────────────────────

func set_enabled(on: bool) -> void:
	enabled = on
	save_cfg()
	if _headless():
		return
	if not on:
		pause_music()
	elif not is_playing_music():
		play_music()


func set_shuffle(on: bool) -> void:
	shuffle = on
	_reorder()
	save_cfg()


func set_folder(path: String) -> void:
	folder = path.strip_edges().replace("\\", "/")
	save_cfg()
	rescan()


func set_play_requests(on: bool) -> void:
	play_requests = on
	save_cfg()
	var net := get_node_or_null("/root/Net")
	if net and dj_booth != "":
		_dj_follow(net.dj.get(dj_booth, {}))  # the booth's song starts (or stops) here at once


## The music folder as an absolute path (to open it in the file manager).
static func music_folder_abs() -> String:
	return ProjectSettings.globalize_path(MUSIC_DIR)


func _load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load(CFG_PATH) != OK:
		return
	enabled = bool(c.get_value("music", "enabled", enabled))
	shuffle = bool(c.get_value("music", "shuffle", shuffle))
	folder = String(c.get_value("music", "folder", folder))
	play_requests = bool(c.get_value("music", "play_requests", play_requests))


func save_cfg() -> void:
	var c := ConfigFile.new()
	c.set_value("music", "enabled", enabled)
	c.set_value("music", "shuffle", shuffle)
	c.set_value("music", "folder", folder)
	c.set_value("music", "play_requests", play_requests)
	c.save(CFG_PATH)


# ── song requests (NetJukebox) ─────────────────────────────────────────────

## A request relayed by the game server (already cleaned by NetClient): shown, kept,
## and its direct link fetched only when this player opted in.
func _on_song_requested(w: String, who: String, text: String) -> void:
	var link := NetJukebox.link_of(text)
	requests.append({"w": w, "n": who, "text": text, "link": link, "t": int(Time.get_unix_time_from_system())})
	if requests.size() > NetJukebox.KEEP:
		requests = requests.slice(requests.size() - NetJukebox.KEEP)
	requests_changed.emit()
	_ticker("♪ %s requests: %s" % [who, text])
	if play_requests and link != "" and not _headless():
		_download_queue.append({"link": link, "who": who, "text": text})
		_next_download()


## Pure: where a link's file is cached (its SHA-256 and extension; nothing of the URL's words).
static func cache_path(link: String) -> String:
	return "%s/%s.%s" % [CACHE_DIR, link.sha256_text(), NetJukebox.link_ext(link)]


func _next_download() -> void:
	if _downloading != "" or _download_queue.is_empty():
		return
	var job: Dictionary = _download_queue.pop_front()
	var link := String(job["link"])
	var path := cache_path(link)
	if FileAccess.file_exists(path):
		_queue_file(path, String(job["who"]))
		_next_download()
		return
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	if _http == null:
		_http = HTTPRequest.new()
		_http.name = "Download"
		_http.body_size_limit = NetJukebox.DOWNLOAD_MAX_BYTES
		_http.max_redirects = 2
		_http.timeout = 120.0
		add_child(_http)
	_http.download_file = path
	_downloading = link
	var err := _http.request(link)
	if err != OK:
		print("[Jukebox] request failed (%d)" % err)
		_downloading = ""
		_next_download()
		return
	_http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray):
		_downloading = ""
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and FileAccess.file_exists(path):
			_queue_file(path, String(job["who"]))
		else:
			print("[Jukebox] download failed: result %d, status %d" % [result, code])
			DirAccess.remove_absolute(path)
		_next_download(), CONNECT_ONE_SHOT)


func _queue_file(path: String, who: String) -> void:
	if load_stream(path) == null:  # not audio after all: never kept
		DirAccess.remove_absolute(path)
		return
	_queued.append({"path": path, "title": "%s's request" % who})
	if not is_playing_music() and enabled:
		_wanted = true
		_advance(1)


# ── the DJ's booth (NetJukebox C_DJ/S_DJ, WP 15.11) ──────────────────────────

## The place you are in has this booth ("" = none): leaving a booth stops its song here.
func dj_here(booth: String) -> void:
	if booth == dj_booth:
		return
	dj_booth = booth
	var net := get_node_or_null("/root/Net")
	var st: Dictionary = net.dj.get(booth, {}) if net and booth != "" else {}
	_dj_follow(st)


func _on_dj_changed(st: Dictionary) -> void:
	if String(st.get("booth", "")) != dj_booth or dj_booth == "":
		return
	var was := String(dj_song.get("link", ""))
	var who := String(st.get("n", ""))
	if String(st.get("w", "")) == "":
		_ticker("♪ The booth is free: /dj takes it.")
	elif String(st.get("link", "")) != "" and String(st["link"]) != was:
		var t := String(st.get("title", ""))
		_ticker("♪ DJ %s plays %s" % [who, t if t != "" else "a song"] + ("" if play_requests else "  (Settings › Music: play direct links to hear it)"))
	elif String(st.get("link", "")) == "" and was == "":
		_ticker("♪ %s has the booth" % who)
	_dj_follow(st)


## Pure: what to do for a booth state against what plays here: "stop", "start", or "" (keep).
static func dj_action(st: Dictionary, current: Dictionary, listening: bool) -> String:
	var link := String(st.get("link", ""))
	var now := String(current.get("link", ""))
	if link == "" or not listening:
		return "stop" if now != "" else ""
	if link != now or int(st.get("start", 0)) != int(current.get("start", 0)):
		return "start"
	return ""


func _dj_follow(st: Dictionary) -> void:
	match dj_action(st, dj_song, play_requests and not _headless()):
		"stop":
			dj_song = {}
			if _dj_playing:
				_dj_playing = false
				stop()
				_resume_own()
		"start":
			dj_song = st.duplicate()
			_dj_fetch(st)


func _dj_fetch(st: Dictionary) -> void:
	var link := String(st["link"])
	var path := cache_path(link)
	_dj_cancel()
	if FileAccess.file_exists(path):
		_dj_start(st, path)
		return
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	if _dj_http == null:
		_dj_http = HTTPRequest.new()
		_dj_http.name = "DjDownload"
		_dj_http.body_size_limit = NetJukebox.DOWNLOAD_MAX_BYTES
		_dj_http.max_redirects = 2
		_dj_http.timeout = 120.0
		add_child(_dj_http)
		_dj_http.request_completed.connect(_on_dj_download)
	_dj_http.download_file = path
	if _dj_http.request(link) != OK:
		print("[Jukebox] DJ request failed")
		return
	_dj_fetching = path


## A download in flight for an older song: dropped, with its partial file (never kept as if whole).
func _dj_cancel() -> void:
	if _dj_fetching == "" or _dj_http == null:
		return
	_dj_http.cancel_request()
	DirAccess.remove_absolute(_dj_fetching)
	_dj_fetching = ""


func _on_dj_download(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	var path := _dj_fetching
	_dj_fetching = ""
	if path == "":
		return
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and FileAccess.file_exists(path):
		if not dj_song.is_empty() and cache_path(String(dj_song.get("link", ""))) == path:
			_dj_start(dj_song, path)
	else:
		print("[Jukebox] DJ download failed: result %d, status %d" % [result, code])
		DirAccess.remove_absolute(path)


## Where the booth's song is now, by the server's clock (its stamp's offset from ours).
static func dj_expected_s(st: Dictionary, local_ms: int) -> float:
	return NetJukebox.position_s(int(st.get("start", 0)), local_ms + int(st.get("offset_ms", 0)))


func _dj_start(st: Dictionary, path: String) -> void:
	var s := load_stream(path)
	if s == null:  # not audio after all: never kept
		DirAccess.remove_absolute(path)
		return
	stream = s
	_paused = false
	stream_paused = false
	_dj_playing = true
	var at := dj_expected_s(st, _local_ms())
	var length := s.get_length()
	if length > 0.0 and at >= length:
		_dj_playing = false  # over before it arrived
		return
	if at < 0.0:  # the server's lead time: everyone starts together
		var start := int(st.get("start", 0))
		get_tree().create_timer(-at).timeout.connect(func():
			if _dj_playing and stream == s and int(dj_song.get("start", -1)) == start:
				play(0.0))
	else:
		play(at)
	_current_title = "DJ %s · %s" % [String(st.get("n", "")), String(st.get("title", "a song"))]
	_duck_scores(true)
	track_changed.emit(_current_title)


func _process(delta: float) -> void:
	if not _dj_playing or not playing:
		return
	_dj_check += delta
	if _dj_check < 3.0:
		return
	_dj_check = 0.0
	var seek_to := NetJukebox.drift_seek(get_playback_position(), dj_expected_s(dj_song, _local_ms()),
		stream.get_length() if stream else -1.0)
	if seek_to >= 0.0:
		seek(seek_to)


func _resume_own() -> void:
	_current_title = ""
	if _wanted and enabled and (not _queued.is_empty() or not _order.is_empty()):
		_advance(1)
	else:
		_duck_scores(false)


static func _local_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)
