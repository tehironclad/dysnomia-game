class_name FirstHour
extends RefCounted
## The first hour (docs/DESIGN_SPINE_2026-12-07.md §4; WP 13.12, LEARNINGS §78): "hide from the first hour the Field's
## colour modes, seasons, radar modes, F-key panels beyond F2. The first hour is: the Nothing → a town → one Su → your first
## card → a first journey." Ours: what ends it and what is hidden.
## - It is over at your first card (a Su made: Session.bars has a QING), after MINUTES of play on this machine, or with
##   Settings › "Show everything" (Config.show_everything). Once over, it stays over on this machine (user://first_hour.cfg).
##   Unread bars end nothing (and lock nothing: every hidden thing is extra, never a move). Tool runs see everything.
## - Hidden until then: the keys in HIDDEN (they say when they come instead), the radar's DYSNOMIA mode, the Field's colour
##   modes but Organism. Seasons were already off unless chosen (Config.season_on_clock). F4 (the beginning levels) and F8
##   (the journey) stay: they are the first hour.

const MINUTES := 60
const FILE := "user://first_hour.cfg"
const HIDDEN := {"toggle_debug": "The performance overlay", "specimen_book": "Her Specimen Book", "report_card": "Your report card",
	"pack": "Your pack", "photo_mode": "Photo mode"}
const STEPS := ["the Nothing", "a town", "one Su", "your first card", "a first journey"]

static var path := FILE  ## tests point it elsewhere
static var _over := false   ## cached once true
static var _played := -1.0  ## seconds played (loaded lazily)
static var _since_save := 0.0


## Pure: is the first hour over? facts: {card: true|false|null, played_s, skip, kept, tool}.
static func over_for(facts: Dictionary) -> bool:
	return bool(facts.get("tool", false)) or bool(facts.get("kept", false)) or bool(facts.get("skip", false)) \
		or facts.get("card") == true or float(facts.get("played_s", 0.0)) >= MINUTES * 60.0


## Pure: may `action` be used? Everything is, once the first hour is over.
static func allows_for(action: String, is_over: bool) -> bool:
	return is_over or not HIDDEN.has(action)


## Pure: what a hidden key says instead.
static func hint(action: String, key: String) -> String:
	return "%s (%s) comes after your first hour: one Su at a pylon gives you your first card. Settings › Show everything opens it now." % [
		String(HIDDEN.get(action, "That")), key]


# --- Live (Session, Config, this machine) ----------------------------------------------------------------------------------

static func facts() -> Dictionary:
	var s = Engine.get_main_loop().root.get_node_or_null("/root/Session") if Engine.get_main_loop() else null
	var card = null
	if s != null and String(s.wallet) != "" and int(s.bars_block) >= 0:
		card = not (s.bars as Dictionary).is_empty()
	var cfg = Engine.get_main_loop().root.get_node_or_null("/root/Config") if Engine.get_main_loop() else null
	return {"card": card, "played_s": played(), "skip": cfg != null and bool(cfg.get("show_everything")), "kept": _kept(),
		"tool": Levels.tool_run() and not OS.get_cmdline_user_args().has("--first-hour")}  # tools: --first-hour previews it


static func over() -> bool:
	if _over:
		return true
	if over_for(facts()):
		_over = true
		if not Levels.tool_run():
			_keep()
	return _over


static func allows(action: String) -> bool:
	return allows_for(action, over())


## The radar's modes now (Radar.MODES without "dysnomia" in the first hour).
static func radar_modes(all: Array) -> Array:
	return all if over() else all.filter(func(m): return m != "dysnomia")


## Seconds of play on this machine (counted in a territory or a place by `tick`).
static func played() -> float:
	if _played < 0.0:
		var c := ConfigFile.new()
		_played = float(c.get_value("first_hour", "played_s", 0.0)) if c.load(path) == OK else 0.0
	return _played


## Counts play time; saves once a minute. Called from the HUD's _process while the first hour lasts.
static func tick(dt: float) -> void:
	if _over or Levels.tool_run():
		return
	_played = played() + dt
	_since_save += dt
	if _since_save >= 60.0:
		_since_save = 0.0
		var c := ConfigFile.new()
		c.load(path)
		c.set_value("first_hour", "played_s", _played)
		c.save(path)


static func _kept() -> bool:
	var c := ConfigFile.new()
	return c.load(path) == OK and bool(c.get_value("first_hour", "over", false))


static func _keep() -> void:
	var c := ConfigFile.new()
	c.load(path)
	c.set_value("first_hour", "over", true)
	c.save(path)


## Tests: forget the cache.
static func reset_cache() -> void:
	_over = false
	_played = -1.0
	_since_save = 0.0
