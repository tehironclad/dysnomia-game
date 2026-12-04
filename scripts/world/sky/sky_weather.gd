class_name SkyWeather
extends Node3D
## The weather over a territory, read from the chain (WeatherForecast; 2026-11-29).
## Polls the latest block; once a window (WeatherForecast.WINDOW_BLOCKS) its first
## block's hash is read and, mixed with this territory's address, decides the
## window: clear, a dust storm or a meteor shower. The decision is the same on
## every machine, so everyone here sees the same sky; the HUD ticker says what is
## coming and the Inspector (H) names the deciding block.
##
## Visuals: the sky shader's veil + the sun dimmed (DeepFieldSky.set_storm), the
## environment's fog thickened and tinted, blown dust (DustStorm), streaks and
## strikes (MeteorShower). Intensity ramps locally over RAMP_S so the storm rolls
## in and out; the blocks say when.
##
## Preview (tools only, never from the chain): `--weather=storm|meteors[:strength]`
## holds that weather at full strength, labelled PREVIEW in the Inspector.

const POLL_S := 12.0
const RAMP_S := 10.0
const FOG_DENSITY_MAX := 0.02
const FOG_DUST := Color(0.42, 0.37, 0.31)

signal block_seen(number: int, hash: String)  ## a new head block, with its hash (the score's note)
signal season_changed(text: String)           ## "season 281 · Quiet Lattice" (Season), once its block is read

var season_text := ""
var _season_i := -1

var address := ""
var sky: DeepFieldSky
var env: Environment
var hud: HudV2
var storm: DustStorm
var meteors: MeteorShower
var forecast := {}
var head := -1
var intensity := 0.0        ## the storm's, 0..1, ramped
var preview := ""
var enabled := true

var _window := -1
var _last_hash := ""
var _polling := false
var _announced := {}        ## "<window>:<phase>" → true
var _base_fog_color := Color()
var _base_fog_sky := 0.0
var _base_fog_density := 0.0
var _fog_touched := false
var _wind := Vector3.RIGHT
var _terrain_mat: ShaderMaterial
var _height_at: Callable
var _craters: Array = []      ## Crater nodes of this window's shower, in strike order
var _crater_window := -1
var _dust := -1.0
const CRATER_R := 2.6


func setup(p_sky: DeepFieldSky, p_env: Environment, p_hud: HudV2, height_at: Callable, p_address: String, terrain_mat: ShaderMaterial = null) -> void:
	address = p_address.to_lower()
	_terrain_mat = terrain_mat
	_height_at = height_at
	add_to_group("sky_weather")
	sky = p_sky
	env = p_env
	hud = p_hud
	storm = DustStorm.new()
	storm.name = "DustStorm"
	add_child(storm)
	storm.setup()
	meteors = MeteorShower.new()
	meteors.name = "MeteorShower"
	add_child(meteors)
	meteors.setup(height_at)
	meteors.struck.connect(_on_struck)
	_remember_fog()
	var cfg := get_node_or_null("/root/Config")
	if cfg and "weather_enabled" in cfg:
		enabled = bool(cfg.weather_enabled)
	if cfg and cfg.has_signal("applied"):
		cfg.applied.connect(_on_config_applied)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):
			preview = a.substr(10)
	if preview != "":
		_set_preview(preview)
		return
	_explain()
	var t := Timer.new()
	t.wait_time = POLL_S
	t.timeout.connect(_poll)
	add_child(t)
	t.start()
	_poll()


## Settings: weather off = the sky stays clear (the forecast is still read and shown).
func set_enabled(on: bool) -> void:
	enabled = on
	if preview == "":
		_apply_state()
	_explain()


## The current state in plain words (HUD, tools).
func describe() -> String:
	if preview != "":
		return "PREVIEW: %s held at full strength (a tool's --weather=, not the chain)." % preview
	if forecast.is_empty():
		return "Weather: unknown (the window's block not read yet). Clear meanwhile."
	return WeatherForecast.describe(forecast, head)


func state() -> Dictionary:
	return WeatherForecast.state_at(forecast, head) if not forecast.is_empty() else {"kind": "clear", "phase": "clear"}


func _poll() -> void:
	if _polling:
		return
	_polling = true
	var r: Dictionary = await Chain.rpc.get_block("latest")
	if not is_inside_tree():
		return
	if r.get("ok", false) and r["result"] is Dictionary:
		var res: Dictionary = r["result"]
		head = String(res.get("number", "0x0")).hex_to_int()
		var h := String(res.get("hash", ""))
		if h != _last_hash and _last_hash != "":  # the first read is not an event
			block_seen.emit(head, h)
			var sp := WeatherForecast.sparkle(h)
			if not sp.is_empty() and enabled:
				meteors.sparkle(sp)
		_last_hash = h
		var si := Season.index(head)
		if si != _season_i:
			var rs: Dictionary = await Chain.rpc.get_block(Season.start(head))
			if not is_inside_tree():
				return
			if rs.get("ok", false) and rs["result"] is Dictionary:
				_season_i = si
				season_text = Season.label(head, String(rs["result"].get("hash", "")))
				season_changed.emit(season_text)
		var w := WeatherForecast.window_of(head)
		if w != _window:
			var start := WeatherForecast.window_start(head)
			var rb: Dictionary = await Chain.rpc.get_block(start)
			if not is_inside_tree():
				return
			if rb.get("ok", false) and rb["result"] is Dictionary:
				forecast = WeatherForecast.decide(String(rb["result"].get("hash", "")), address, start)
				_window = w
				_announce_forecast()
	_apply_state()
	_explain()
	_polling = false


func _announce_forecast() -> void:
	if hud == null or String(forecast.get("kind", "clear")) == "clear":
		return
	var st := WeatherForecast.state_at(forecast, head)
	if String(st["phase"]) != "before":
		return
	var key := "%d:before" % int(forecast["window"])
	if _announced.has(key):
		return
	_announced[key] = true
	var what := "DUST STORM" if forecast["kind"] == "storm" else "METEOR SHOWER"
	hud.ticker("FORECAST · %s at block %d (~%s) · from block %d's hash" % [what, int(forecast["start"]),
		WeatherForecast.minutes(int(st["blocks_until"])), int(forecast["window"]) * WeatherForecast.WINDOW_BLOCKS],
		DeepFieldTheme.MUTED, 30.0)


## What the head block says the weather is, now.
func _apply_state() -> void:
	var st := state()
	var kind := String(st.get("kind", "clear"))
	var during: bool = String(st.get("phase", "")) == "during" and enabled
	_wind = MeteorShower.direction(float(forecast.get("azimuth_deg", 0.0)) + 180.0, 0.0)  # the dust blows away from where it comes
	if during and kind == "storm":
		_target = float(forecast.get("strength", 0.0))
	else:
		_target = 0.0
	var shower := during and kind == "meteors"
	if shower != meteors.is_on():
		meteors.set_shower(shower, float(forecast.get("strength", 0.0)), float(forecast.get("azimuth_deg", 0.0)), float(forecast.get("elevation_deg", 40.0)))
	_aftermath(st)
	if during:
		var key := "%d:during" % int(forecast["window"])
		if not _announced.has(key):
			_announced[key] = true
			var decided := int(forecast["window"]) * WeatherForecast.WINDOW_BLOCKS
			if kind == "storm":
				hud.ticker("DUST STORM · from the %s · blocks %d–%d · decided by block %d's hash" % [WeatherForecast.compass(float(forecast["azimuth_deg"])),
					int(forecast["start"]), int(forecast["end"]) - 1, decided], Color("#e0c9a8"), 30.0)
				Cues.play(self, "storm")
				_steward_says("storm")
			else:
				hud.ticker("METEOR SHOWER · radiant %s · blocks %d–%d · decided by block %d's hash" % [WeatherForecast.compass(float(forecast["azimuth_deg"])),
					int(forecast["start"]), int(forecast["end"]) - 1, decided], Color("#ffe9b0"), 30.0)
				Cues.play(self, "shower")
				_steward_says("shower")


var _target := 0.0


## What a window leaves behind (the same for everyone, from the blocks): a shower's craters, a
## storm's settled dust, both gone when the window is.
func _aftermath(st: Dictionary) -> void:
	var w := int(forecast.get("window", -1))
	if w != _crater_window:
		_crater_window = w
		for c in _craters:
			if is_instance_valid(c):
				c.queue_free()
		_craters.clear()
		meteors.targets.clear()
	var kind := String(st.get("kind", "clear"))
	var phase := String(st.get("phase", "clear"))
	if kind == "meteors" and enabled:
		var want := WeatherForecast.crater_count(forecast, head)
		var points := WeatherForecast.strikes(forecast, address)
		while _craters.size() + meteors.targets.size() < want and _craters.size() + meteors.targets.size() < points.size():
			var p: Vector2 = points[_craters.size() + meteors.targets.size()]
			var at := Vector3(p.x, float(_height_at.call(p.x, p.y)) if _height_at.is_valid() else 0.0, p.y)
			if phase == "during" and meteors.is_on():
				meteors.targets.append(at)  # the meteor lands there, then the crater is placed (_on_struck)
			else:
				_craters.append(Crater.make(self, at, CRATER_R, false))
	var dust := WeatherForecast.dust_at(forecast, head) if enabled else 0.0
	if not is_equal_approx(dust, _dust):
		_dust = dust
		if _terrain_mat:
			_terrain_mat.set_shader_parameter("dust_settled", dust)
	if kind == "storm" and phase == "after" and _announced.has("%d:during" % w) and not _announced.has("%d:after" % w):
		_announced["%d:after" % w] = true
		if hud:
			hud.ticker("STORM OVER · the dust settles until block %d" % ((w + 1) * WeatherForecast.WINDOW_BLOCKS), Color("#e0c9a8"), 20.0)
		_steward_says("storm_over")


## The Steward comments on the weather (ActLoop.say_line) when the territory has one.
func _steward_says(id: String) -> void:
	var loop = get_parent().get("act_loop") if get_parent() else null
	if loop and loop.has_method("say_line"):
		loop.say_line(id)


func _on_struck(at: Vector3) -> void:
	_craters.append(Crater.make(self, at, CRATER_R, true))


func _process(delta: float) -> void:
	if is_equal_approx(intensity, _target):
		return
	intensity = move_toward(intensity, _target, delta / RAMP_S)
	storm.set_intensity(intensity, _wind)
	sky.set_storm(intensity, _wind)
	_apply_fog()


func _remember_fog() -> void:
	if env == null:
		return
	_base_fog_color = env.fog_light_color
	_base_fog_sky = env.fog_sky_affect
	_base_fog_density = env.fog_density


## The storm thickens the fog and tints it dust; lit by the sun when it is up.
func _apply_fog() -> void:
	if env == null:
		return
	if intensity <= 0.004:
		if _fog_touched:
			_fog_touched = false
			env.fog_light_color = _base_fog_color
			env.fog_sky_affect = _base_fog_sky
			var cfg := get_node_or_null("/root/Config")
			if cfg:
				cfg.apply()  # the level's own fog (mode, density) comes back
			else:
				env.fog_density = _base_fog_density
		return
	if not _fog_touched:
		_fog_touched = true
		_remember_fog()
	var strength := float(forecast.get("strength", 1.0))
	var lit := 0.12
	if sky:
		lit = 0.12 + 0.88 * sky.sun_fraction()
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = _base_fog_density + intensity * strength * FOG_DENSITY_MAX
	env.fog_light_color = _base_fog_color.lerp(FOG_DUST * lit, intensity)
	env.fog_sky_affect = lerpf(_base_fog_sky, 0.55, intensity)


func _on_config_applied() -> void:
	if _fog_touched:
		_apply_fog()  # Config.apply() put the level's fog back; the storm's goes over it again


func _explain() -> void:
	Inspector.register(self, "Weather",
		"%s\nRule: time is cut into windows of %d blocks (~30 min). The hash of a window's first block, mixed with this territory's address (the Deep Field's FNV-1a + murmur mix), decides the window: clear (%d %%), a dust storm (%d %%) or a meteor shower (%d %%), when it starts, how long, how strong and from where. One hash, every territory its own sky; every player the same. One block in %d also throws a shooting star.%s" % [
			describe(), WeatherForecast.WINDOW_BLOCKS, 100 - WeatherForecast.STORM_PCT - WeatherForecast.METEORS_PCT,
			WeatherForecast.STORM_PCT, WeatherForecast.METEORS_PCT, WeatherForecast.SPARKLE_ONE_IN,
			"" if enabled else "\nWeather is off in Settings: the sky stays clear."])
	if season_text != "":
		Inspector.register(_season_anchor(), "Season",
			"%s: every %s blocks (~11.6 days) is a season, named from its first block's hash (block %s; the Deep Field mix picks two words). A shared name for a stretch of the chain; nothing resets. %s blocks to the next." % [
				season_text, TokenFormat.group(str(Season.SEASON_BLOCKS)), TokenFormat.group(str(Season.start(head))), TokenFormat.group(str(Season.blocks_left(head)))])


var _season_node: Node


func _season_anchor() -> Node:
	if _season_node == null:
		_season_node = Node.new()
		_season_node.name = "SeasonExplanation"
		add_child(_season_node)
	return _season_node


## A tool's preview: the weather held at full strength, never from the chain.
func _set_preview(spec: String) -> void:
	var parts := spec.split(":")
	var kind := parts[0]
	var strength := float(parts[1]) if parts.size() > 1 and parts[1].is_valid_float() else 0.9
	forecast = {"kind": kind, "start": 0, "end": 1 << 40, "strength": strength, "azimuth_deg": 225.0,
		"elevation_deg": 50.0, "window": 0, "hash": ""}
	head = 1
	_announced["0:during"] = true  # no ticker: the picture is the preview
	_apply_state()
	intensity = _target
	storm.set_intensity(intensity, _wind)
	sky.set_storm(intensity, _wind)
	_apply_fog()
	if kind == "meteors":
		meteors.hold_preview()  # streaks held mid-flight and one strike, for the picture
		for p: Vector2 in [Vector2(0.0, 28.0), Vector2(-14.0, 22.0), Vector2(-40.0, -30.0), Vector2(30.0, -60.0), Vector2(60.0, -90.0)]:
			# a few craters, two close to the ground view's camera, as after a shower
			_craters.append(Crater.make(self, Vector3(p.x, float(_height_at.call(p.x, p.y)) if _height_at.is_valid() else 0.0, p.y), CRATER_R, p.x > 0.0))
	elif kind == "dust":  # the ground after a storm
		if _terrain_mat:
			_terrain_mat.set_shader_parameter("dust_settled", strength)
	_explain()
