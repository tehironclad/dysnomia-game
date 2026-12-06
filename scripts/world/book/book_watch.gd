class_name BookWatch
extends Node
## Her Specimen Book in the world (SpecimenBook; LEARNINGS §60): records what you stand by, as you go. The territory's
## organism when you arrive; a quarter's form once you are out on its land (past QUARTER_FROM_M); a Srung-ma when you
## stand by one that is awake; a meteorite when you walk into a crater a shower left (its glint goes out). Each new find
## says so on the HUD with a chime (a fanfare for a rare one or a finished page). Only the territory's own state decides
## what is here; only your record is yours.

signal found(id: String)

const TICK_S := 0.4

var territory: Dictionary = {}
var _finds := {}
var _player: Node3D
var _core: Node3D
var _hud
var _guardians: RimGuardians
var _weather: SkyWeather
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
	var mine := SpecimenBook.found(_owner()) if not preview else {}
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


## Records `id` if it is new and says so; true when it was new.
func _take(id: String, side: String) -> bool:
	if id == "":
		return false
	var was := SpecimenBook.found(_owner())
	if was.has(id):
		return false
	if not preview and not SpecimenBook.record(_owner(), id, String(territory.get("address", "")), String(territory.get("name", "")), _block(), side):
		return false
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
