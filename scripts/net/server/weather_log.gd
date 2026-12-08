class_name WeatherLog
extends RefCounted
## The game server's log of the week's weather (WP 16.3, WeatherWeek, docs/SERVER.md §8i, LEARNINGS §96).
##
## Every 180-block window's weather is decided by its first block hash (WeatherForecast). This reads each window's first
## block from the chain once the window is over, reduces it to the strongest event of each kind across every QING that
## existed then (WeatherWeek.summarize), and keeps the last 7 days (WEEK_WINDOWS) in <data>/weather_week.json, so a restart
## keeps the week. A missing window (a restart, an outage) is read back from the chain, newest first, a few a second, never
## guessed: until then it counts as unread ("290 of 336 windows read"). S_INFO carries the week (`wire`, key
## "weather_week"); the site's pulse node serves it on /api/game-live.
##
## Truth rules: a window is summarized only when (1) its block is read and its number and hash check out, and (2) the
## registry has read every NewQing up to the window's first block (Registry.cursor_block), so no QING of that window is
## left out for good. Nothing here is promised about a window that has not happened: the week ends at the last window
## whose every block is mined.

const FEATURES := ["weather_week"]
const POLL_S := 20.0         ## a look at the head when the week is complete
const BACKFILL_S := 0.2      ## the pause between steps while catching up (PARALLEL windows a step)
const RETRY_S := 30.0        ## after a failed read
const REGISTRY_S := 3600.0   ## NewQing catch-up at least this often…
const REGISTRY_BEHIND_S := 60.0  ## …or this often while a wanted window is past the registry's cursor
const SAVE_S := 60.0
const PARALLEL := 3          ## window blocks read at once while catching up (separate requests, never a JSON-RPC batch)

signal fetched

var server: Node             ## the GameServer (its log)
var path := ""
var live := true             ## false: never reads the chain (net_selftest feeds `summaries` and `head` by hand)
var summaries := {}          ## window → WeatherWeek.summarize
var head := -1               ## the newest head read
var last_error := ""
var _busy := false
var _next_at := 0.0
var _reg_at := -1e9
var _save_at := 0.0
var _dirty := false
var _filling := false
var _head_at := -1e9
var _inflight := 0
var _mixes := {}             ## address → WeatherForecast.address_mix (kept: the registry only grows)
var _wire := {}
var _wire_key := ""


func _init(p_server: Node, p_path: String, p_live: bool = true) -> void:
	server = p_server
	path = p_path
	live = p_live
	if path != "" and FileAccess.file_exists(path):
		summaries = WeatherWeek.from_file(JSON.parse_string(FileAccess.get_file_as_string(path)))
		_log("weather: %d window(s) of the week read back from %s" % [summaries.size(), path.get_file()])


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _log(s: String) -> void:
	if server != null and server.has_method("log_line"):
		server.log_line(s)


func _node(n: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(n) if tree else null


## Called every frame by the server: at most one step in flight.
func process(now: float) -> void:
	if not live or _busy or now < _next_at:
		return
	_busy = true
	_step(now)


func _step(now: float) -> void:
	var chain := _node("Chain")
	var reg := _node("Registry")
	if chain == null or reg == null:
		last_error = "no chain reader on this server"
		_next_at = _now() + RETRY_S
		_busy = false
		return
	if not _filling or now - _head_at >= POLL_S:  # while catching up, the head is read every POLL_S, not every step
		var h: int = await chain.refresh_head()
		if h < 0:
			last_error = "the chain head could not be read"
			_next_at = _now() + RETRY_S
			_busy = false
			return
		head = maxi(head, h)
		_head_at = now
	var before := summaries.size()
	summaries = WeatherWeek.trimmed(summaries, head)
	if summaries.size() != before:
		_dirty = true
	var miss := WeatherWeek.missing(summaries, head)
	var behind := not miss.is_empty() and int(reg.cursor_block) < int(miss[0])
	if now - _reg_at > REGISTRY_S or (behind and now - _reg_at > REGISTRY_BEHIND_S):
		_reg_at = now
		await reg.catch_up()
	_next_at = _now() + POLL_S
	# Newest first, and only windows whose QINGs the registry has all read; a few requests at once (never a batch).
	var batch: Array = miss.filter(func(x): return int(x) <= int(reg.cursor_block)).slice(0, PARALLEL)
	if not batch.is_empty():
		if miss.size() > 1 and not _filling:
			_filling = true
			_log("weather: reading %d window(s) of the week back from the chain" % miss.size())
		var got := {}
		var rpc: Rpc = chain.get("rpc")
		_inflight = batch.size()
		for st in batch:
			_fetch(rpc, int(st), got)
		while _inflight > 0:
			await fetched
		var failed := 0
		for st in batch:
			var r: Dictionary = got.get(int(st), {})
			var b = r.get("result") if r.get("ok", false) else null
			var hash := String(b.get("hash", "")) if b is Dictionary else ""
			var num := String(b.get("number", "")) if b is Dictionary else ""
			if WeatherForecast._is_hash(hash) and num.begins_with("0x") and num.hex_to_int() == int(st):
				var sm := WeatherWeek.summarize(hash, int(st), reg.all(), _mixes)
				summaries[int(sm["w"])] = sm
				_dirty = true
			else:
				failed += 1
				last_error = "block %d could not be read" % int(st)
		var left := WeatherWeek.missing(summaries, head).size()
		if failed > 0:
			_next_at = _now() + RETRY_S
		else:
			last_error = ""
			if left > 0:
				_next_at = _now() + BACKFILL_S
		if left == 0 and _filling:
			_filling = false
			_log("weather: the week is complete (%d windows to block %d)" % [summaries.size(),
				(WeatherWeek.last_complete(head) + 1) * WeatherForecast.WINDOW_BLOCKS - 1])
	elif not miss.is_empty():
		last_error = "the registry has read NewQing logs only to block %d (the week's newest window starts at %d)" % [int(reg.cursor_block), int(miss[0])]
	if _dirty and (now - _save_at > SAVE_S or WeatherWeek.missing(summaries, head).is_empty()):
		save()
		_save_at = now
	_busy = false


func _fetch(rpc: Rpc, start: int, got: Dictionary) -> void:
	got[start] = await rpc.get_block(start)
	_inflight -= 1
	fetched.emit()


## Writes the week (atomically: a temp file, then a rename).
func save() -> void:
	if path == "" or not _dirty:
		return
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(WeatherWeek.to_file(summaries)))
	f.close()
	DirAccess.rename_absolute(tmp, path)
	_dirty = false


## The S_INFO "weather_week" body ({} until a window is read). Names from the registry snapshot.
func wire() -> Dictionary:
	if summaries.is_empty() or head < 0:
		return {}
	var key := "%d|%d" % [WeatherWeek.last_complete(head), summaries.size()]
	if key != _wire_key:
		var reg := _node("Registry")
		var names := func(a: String) -> String:
			return String(reg.get_territory(a).get("name", "")) if reg != null and reg.has_method("get_territory") else ""
		_wire = WeatherWeek.to_wire(WeatherWeek.week(summaries, head), head, names)
		_wire_key = key
	if last_error == "":
		return _wire
	var out := _wire.duplicate()
	out["note"] = last_error  # why the week is short of windows, in plain words
	return out
