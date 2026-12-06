class_name BookWatch
extends Node
## Her Specimen Book in the world (SpecimenBook; LEARNINGS §60): records what you stand by, as you go. The territory's
## organism when you arrive; a quarter's form once you are out on its land (past QUARTER_FROM_M); a Srung-ma when you
## stand by one that is awake; a meteorite when you walk into a crater a shower left (its glint goes out). Each new find
## says so on the HUD with a chime (a fanfare for a rare one or a finished page). Only the territory's own state decides
## what is here; only your record is yours.

signal found(id: String)
signal expedition_done(id: String)

const TICK_S := 0.4

var territory: Dictionary = {}
var _finds := {}
var _player: Node3D
var _core: Node3D
var _hud
var _guardians: RimGuardians
var _weather: SkyWeather
var summits: Summits      ## her trigrams' summits here (set by the territory once built)
var _t := 0.0
var _ready_done := false
var preview := false     ## tools: nothing is written


func setup(p_territory: Dictionary, player: Node3D, core: Node3D, hud, guardians: RimGuardians, weather: SkyWeather) -> void:
	name = "BookWatch"
	territory = p_territory
	_player = player
	_core = core
	_hud = hud
	_guardians = guardians
	_weather = weather
	_finds = SpecimenBook.finds_of(territory)
	preview = Levels.tool_run() and not OS.get_cmdline_user_args().has("--book-write")


var _mine := {}            ## your book as last read (re-read on each find), so a tick reads no file
var _mine_read := false
var _exp_day := ""
var _exp_tasks: Array = []
var _exp_done := {}
var _exp_asked := false


func _found() -> Dictionary:
	if not _mine_read:
		_mine_read = true
		_mine = SpecimenBook.found(_owner()) if not preview else {}
	return _mine


func _owner() -> String:
	var s = get_node_or_null("/root/Session")
	return String(s.get("wallet")) if s != null else ""


func _block() -> int:
	var c = get_node_or_null("/root/Chain")
	return int(c.get("head_block")) if c != null and c.get("head_block") != null else -1


func _process(delta: float) -> void:
	if _player == null or _core == null:
		return
	if not _ready_done:
		_ready_done = true
		_take(String(_finds.org), "")  # arriving is finding its organism
	_t += delta
	if _t < TICK_S:
		return
	_t = 0.0
	var p := _player.global_position - _core.global_position
	var rel := Vector2(p.x, p.z)
	var side := SpecimenBook.quarter_at(rel)
	if side != "":
		_take(String(_finds.quarters.get(side, "")), side)
	if _guardians:
		for g in _finds.awake:
			if g < _guardians.spots.size() and rel.distance_to(_guardians.spots[g]) < SpecimenBook.GUARDIAN_REACH_M:
				_take("srungma:" + String(RimGuardians.GUARDIANS[g].stroke), RimGuardians.side_of(g))
	if summits:  # standing on a range's top: her trigram's summit
		var tri := Summits.standing_on(summits.tops, rel, _player.global_position.y - _core.global_position.y)
		if tri != "":
			_take("summit:" + tri, "")
	_meteorites(rel)


## The shower's craters that have landed: walking into one picks up its meteorite.
func _meteorites(rel: Vector2) -> void:
	if _weather == null or _weather.forecast.is_empty():
		return
	var fc: Dictionary = _weather.forecast
	var n := WeatherForecast.crater_count(fc, _weather.head)
	if n <= 0:
		return
	var pts := WeatherForecast.strikes(fc, String(territory.get("address", "")))
	var mine := _found()
	for i in mini(n, pts.size()):
		var id := SpecimenBook.meteorite_id(String(territory.get("address", "")), int(fc.get("window", -1)), i)
		if mine.has(id):
			Crater.take_meteorite(_crater(i))
			continue
		if rel.distance_to(pts[i]) < SpecimenBook.METEORITE_REACH_M:
			if _take(id, ""):
				Crater.take_meteorite(_crater(i))


func _crater(i: int) -> Node:
	var cs: Array = _weather.get("_craters") if _weather.get("_craters") is Array else []
	return cs[i] if i < cs.size() and is_instance_valid(cs[i]) else null


## Records `id` if it is new and says so; true when it was new. Being by it at all can complete an expedition.
func _take(id: String, side: String) -> bool:
	if id == "":
		return false
	expedition_event(id)
	var was := _found()
	if was.has(id):
		return false
	if not preview and not SpecimenBook.record(_owner(), id, String(territory.get("address", "")), String(territory.get("name", "")), _block(), side):
		return false
	_mine[id] = {"at": String(territory.get("address", "")), "block": _block()}
	var e := SpecimenBook.entry(id)
	var now := was.duplicate()
	now[id] = {}
	var pr := SpecimenBook.progress(now)
	var page_done := false
	if e.has("page") and SpecimenBook.PAGES.has(e.page):
		var pp := SpecimenBook.page_progress(now, e.page)
		page_done = pp[0] == pp[1]
	var big := bool(e.get("rare", false)) or page_done
	var head := "📖 NEW IN YOUR BOOK" if not page_done else "📖 PAGE COMPLETE · %s" % SpecimenBook.PAGE_TITLES.get(e.page, "")
	var line := "%s · %s — %s  (%d of %d%s · %s)" % [head, String(e.get("name", id)), String(e.get("what", "")), pr[0], pr[1],
		(" · %d meteorites" % pr[2]) if pr[2] > 0 else "", ControlsHelp.key_of("specimen_book")]
	if _hud and _hud.has_method("ticker"):
		_hud.ticker(line, e.get("color", DeepFieldTheme.ICE) if e.get("color") is Color else DeepFieldTheme.ICE, 9.0)
	if _player:
		FairSfx.play(_player, "fanfare" if big else "streak", 1.0, -6.0)
	found.emit(id)
	return true


# --- Daily Expeditions (Expeditions; LEARNINGS §62) ----------------------------------------------------------------------

## Today's tasks, once the day's seed block is read (asked for once; until then none).
func _expedition_tasks() -> Array:
	var day := DailyChallenge.day_of(int(Time.get_unix_time_from_system()))
	if day != _exp_day:
		_exp_day = day
		_exp_tasks = []
		_exp_done = {}
		_exp_asked = false
	if _exp_tasks.is_empty():
		var seed := DailySeed.peek(day)
		if seed.get("state") == "ok":
			_exp_tasks = Expeditions.for_day(day, String(seed.get("hash", "")))
			_exp_done = Expeditions.done(_owner(), day) if not preview else {}
		elif not _exp_asked and not preview:
			_exp_asked = true
			DailySeed.find(day)  # the same read the daily challenge makes; the next event finds it cached
	return _exp_tasks


## Something happened that may be one of today's tasks: an entry stood by (its book id) or "rally" (a finished run).
func expedition_event(id: String) -> void:
	var tasks := _expedition_tasks()
	if tasks.is_empty() or _exp_done.has(id) or Expeditions.matches(tasks, id).is_empty():
		return
	_exp_done[id] = {}
	if preview or not Expeditions.mark(_owner(), _exp_day, tasks, id, String(territory.get("name", "")), _block()):
		return
	var t: Dictionary = Expeditions.matches(tasks, id)[0]
	var n := _exp_done.size()
	var all := n >= tasks.size()
	var line := "◆ EXPEDITION %d OF %d · %s" % [n, tasks.size(), String(t.title)]
	if all:
		var days := Expeditions.complete_days(_owner())
		var st := Expeditions.streak(days, _exp_day)
		line = "◆ TODAY'S EXPEDITIONS DONE · a %d-day streak%s" % [st, _new_title_text(Expeditions.best_streak(days))]
	if _hud and _hud.has_method("ticker"):
		_hud.ticker(line, Color("#ffd36b"), 10.0)
	if _player:
		FairSfx.play(_player, "fanfare" if all else "coin", 1.0, -4.0)
	expedition_done.emit(id)


func _new_title_text(best: int) -> String:
	for st in Expeditions.STREAK_TITLES:
		if best == int(st[0]):
			return " · new title: %s" % st[1]
	return ""
