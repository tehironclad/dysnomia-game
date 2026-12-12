extends GamesPlace
## The territory's arcade, off the plaza: a blacklight party (RaveHall, 2026-11-25). UV paint on dark
## walls, a dance floor that changes on every beat, lasers and spot cones through the haze, a DJ on
## the decks and a crowd dancing to a synthesised track (RaveMusic), all in this QING's colours and
## tempo (RaveStyle: from the territory, never the viewer). Every game in the catalog stands in a
## cabinet along the side walls (a play is a mint call, gas only: MintTicket); the pool table and the card table by
## the door (games in this QING's room lines), the room's chat on T, and the door back out.

const HX := 12.0
const HZ := 10.0

var rave: RaveHall
var console: ConsoleKiosk  ## the library as a lectern by the door (WP 18.1)


func _ready() -> void:
	load_territory()
	floor_y = 0.0
	_environment()
	# The cabinets (ArcadeCatalog.hall(), 2026-12-05): similar games share a box (pick one inside its menu), her
	# cartridges, basins, site games and studios each one box; four along each side wall, 3 m apart.
	var hall: Array = _hall()
	var left := hall.slice(0, (hall.size() + 1) / 2)
	var right := hall.slice((hall.size() + 1) / 2)
	for i in left.size():
		add_cabinet(left[i], Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-HX + 0.7, 0, -6.0 + i * 3.0)))
	for i in right.size():
		add_cabinet(right[i], Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(HX - 0.7, 0, -6.0 + i * 3.0)))
	rave = RaveHall.new()
	add_child(rave)
	rave.build(self, territory, HX, HZ)
	_fixtures()
	add_pool_table(Transform3D(Basis(), Vector3(-5.6, 0, 5.4)), Color(0.12, 0.1, 0.45))
	add_card_table(Transform3D(Basis(), Vector3(5.8, 0, 5.4)))
	console = ConsoleKiosk.new()
	add_child(console)
	console.build(Transform3D(Basis(Vector3.UP, PI), Vector3(8.4, 0, HZ - 1.0)), accent)
	add_spot(console.front, ConsoleKiosk.REACH, func(): return "browse every game in town: the console (Go walks you there)",
		func(): ConsoleGo.open(get_tree()))
	exit_at = Vector3(0, 0, HZ - 0.6)
	exit_radius = 1.8
	setup_player(Vector3(0, 0.1, HZ - 2.6), 0.0)
	add_door("slide", 2.4, 3.2, Vector3(0, 0, HZ))
	setup_hud("THE ARCADE · %s" % String(territory.get("name", "")).to_upper())
	info_label.text = "Cabinets: %s (%s), checked on chain before the run. Pool and Twenty-One are played in this room's lines (%s opens the chat). DJ set: %d BPM, synthesised here." % [
		Prices.menu_line(), Prices.mint_note(), ControlsHelp.key_of("chat"), int(rave.style["bpm"])]
	var spots: Array = []
	for i in SpeakerEchoes.MAX:
		# Two rows of three either side of the entrance lane: you walk in between them, not into them.
		var k := i % 3
		var at := Vector3((2.2 + k * 1.4) * (-1.0 if i < 3 else 1.0), 0.0, HZ - 1.5)
		spots.append(Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.UP, true), at))
	setup_games(spots)
	# Nothing in here casts a sun shadow but the player (a dark club: the lights are the point).
	for gi in find_children("*", "GeometryInstance3D", true, false):
		if not player.is_ancestor_of(gi):
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apply_view()
	preview_bars.call_deferred()
	preview_ssang.call_deferred()


# --- Fixed views for tools/screenshot.gd (--view=rave|dj|dancers|cabinets|cabinets_far|boxes|tables|site|studio|basins|top) ---

const VIEWS := {
	"rave": [Vector3(0.0, 3.4, 9.2), Vector3(0.0, 1.4, -6.0)],
	"dj": [Vector3(1.0, 2.1, -4.4), Vector3(0.0, 1.5, -8.4)],
	"dancers": [Vector3(-5.5, 1.7, 2.6), Vector3(1.0, 1.0, -4.0)],
	"cabinets": [Vector3(-4.0, 2.2, 4.5), Vector3(-11.3, 1.6, -2.0)],
	"cabinets_far": [Vector3(10.0, 1.7, 2.0), Vector3(-11.3, 1.9, -2.0)],
	"boxes": [Vector3(4.0, 2.2, 4.5), Vector3(11.3, 1.6, -2.0)],
	"tables": [Vector3(0.0, 3.0, 9.0), Vector3(0.0, 0.6, 4.0)],
	"site": [Vector3(7.5, 1.8, 1.5), Vector3(11.3, 1.5, 0.0)],
	"studio": [Vector3(7.5, 1.8, 4.5), Vector3(11.3, 1.5, 3.0)],
	"basins": [Vector3(7.5, 1.8, -1.5), Vector3(11.3, 1.5, -3.0)],
	"top": [Vector3(0.0, 22.0, 0.5), Vector3(0.0, 0.0, 0.0)],
	"console": [Vector3(7.2, 1.75, 6.3), Vector3(8.4, 1.15, 9.0)],
}


func _apply_view() -> void:
	var view := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			view = a.substr(7)
	if not VIEWS.has(view):
		return
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
	cam.current = true


## What the hall stands (ArcadeCatalog.hall(): boxes and singles).
static func _hall() -> Array:
	var path := "res://scripts/arcade/arcade_catalog.gd"
	return load(path).hall() if ResourceLoader.exists(path) else []


static func _catalog() -> Array:
	var path := "res://scripts/arcade/arcade_catalog.gd"
	if not ResourceLoader.exists(path):
		return []
	return load(path).games()


func _environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.004, 0.002, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = RaveStyle.BLACKLIGHT  # blacklight: everything lit faintly violet
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 1.0
	e.glow_bloom = 0.12
	e.glow_hdr_threshold = 0.9
	# Haze: the lasers and the cones read through it.
	e.fog_enabled = true
	e.fog_light_color = Color(0.12, 0.05, 0.22)
	e.fog_light_energy = 0.6
	e.fog_density = 0.018
	e.fog_sky_affect = 0.0
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-70, 20, 0)
	key.light_energy = 0.08
	key.light_color = RaveStyle.BLACKLIGHT
	add_child(key)
	Config.register_scene(e, key)


## The credits counter by the door and the signs (the QING's name on the way out).
func _fixtures() -> void:
	var c0: Color = rave.uv(0)
	# The counter stands along the left wall's front corner (the front wall is her basins').
	var cz := 6.8
	box(self, Vector3(0.7, 1.05, 3.0), Vector3(-HX + 1.0, 0.525, cz), mat(Color(0.03, 0.025, 0.05), 0.4, 0.4), true)
	box(self, Vector3(0.75, 0.05, 3.0), Vector3(-HX + 1.0, 1.07, cz), glow(accent, 1.6))
	box(self, Vector3(0.02, 0.04, 3.0), Vector3(-HX + 1.36, 0.12, cz), glow(c0, 2.2))
	var sign := Label3D.new()
	sign.text = "Ⓐ PLAYS ARE MINTED\none call a play · gas only\neach mints %s\nstrip of %d: one call" % [Prices.text(Prices.MINTED), Prices.STRIP_PLAYS]
	sign.font = DeepFieldTheme.display_font()
	sign.font_size = 56
	sign.pixel_size = 0.008
	sign.modulate = c0.lerp(Color.WHITE, 0.35)
	sign.outline_size = 10
	sign.outline_modulate = Color(0, 0, 0, 0.8)
	sign.position = Vector3(-HX + 0.25, 3.0, cz)
	sign.rotation_degrees.y = 90.0
	add_child(sign)
	box(self, Vector3(2.6, 0.08, 0.1), Vector3(0, 3.2, HZ - 0.2), glow(DeepFieldTheme.ICE, 2.5))
	var out := Label3D.new()
	out.text = "OUT TO %s" % String(territory.get("name", "")).to_upper()
	out.font = DeepFieldTheme.mono_font()
	out.font_size = 32
	out.pixel_size = 0.008
	out.modulate = DeepFieldTheme.ICE
	out.position = Vector3(0, 3.45, HZ - 0.2)
	out.rotation_degrees.y = 180.0
	add_child(out)



## This room's verbs (RoomVerbs, WP 13.5).
func room_verbs() -> String:
	return "arcade"


## WP 18.4: the things in here (PlaceObjects "arcade"): the lectern, the credits counter, the tables, the DJ booth.
func search_anchors() -> Dictionary:
	var a := super.search_anchors()
	if console:
		a["console"] = console.global_position + Vector3(0, 1.75, 0)
	a["counter"] = Vector3(-HX + 1.0, 1.75, 6.8)
	if rave:
		a["booth"] = Vector3(0, 2.1, -HZ + 2.55)
	return a


func place_act(key: String) -> String:
	if key == "console" and console:
		walk_then(console.front, 0.6, func(): ConsoleGo.open(get_tree()), "the console")
		return ""
	return super.place_act(key)


## The console's walk keeps off the lectern too.
func library_obstacles() -> Array:
	var out: Array = super.library_obstacles()
	if console:
		out.append({"at": Vector2(console.global_position.x, console.global_position.z), "r": 0.9})
	return out


## Typed verbs here: /deck opens the Bars Duel across the table (your live game, else your deck: WP 17.4).
func _do_verb(verb: String, noun: String) -> String:
	if verb == "deck":
		open_bars()
		return ""
	return super._do_verb(verb, noun)
