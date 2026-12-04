class_name MusicJukebox
extends AudioStreamPlayer
## Your own soundtrack (autoload `Jukebox`): every .ogg / .mp3 / .wav in the music
## folder (`user://music`, plus one folder of your choice: Settings › Music) plays on
## the Music bus, in order or shuffled, with next / previous / pause keys. While it
## plays, the territory's score (TerritoryScore) ducks under it. Song requests from
## the game server (NetJukebox) are shown ("♪ <name> requests: <text>") and kept here;
## a direct .ogg/.mp3 link is downloaded and queued only when `play_requests` is on.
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
	play()
	_current_title = title
	_duck_scores(true)
	track_changed.emit(title)
	_ticker("♪ " + title)


func _on_finished() -> void:
	if _headless():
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
