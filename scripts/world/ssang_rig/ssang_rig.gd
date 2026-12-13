class_name SsangRig
extends Node3D
## The Ssang rig (WP 26.1, LEARNINGS §152): Ssang's steam nozzle at full size, standing on the plaza between the arcade
## and the vehicle pad, facing the Heart. Its stage is SsangWorld (the same staging as the arcade's dive, `in_place`: the
## town's sky and sun light it), driven by whichever Ssang game is live here: the demo when nobody plays, your practice,
## two players at one keyboard, or a match over the game server (yours, or one you watch). Two stations stand in front:
## the keeper's (left) and the pilot's (right). Everyone in town sees the rig; what it shows on another computer is that
## computer's own game (a match is seen only by those who watch it: NetWatch), never a guess.

const AT := Vector2(22.0, 44.0)    ## Core-relative: between the arcade (26, 18) and the vehicle pad (0, 48), off the diagonals
const KEEP_R := 10.0               ## what rocks, visitors and props keep clear of
const STAGE_SCALE := 1.0           ## her 960 × 440 units at 1 cm: a nozzle 9.6 m long
const STAGE_Y := 3.6               ## the channel's middle above the ground (its walls here reach 0.9 m past the channel)
const WALL_OUT := 0.9
const STATION_Z := 4.6             ## the stations, in front of the nozzle
const PLAY_SPOT := Vector3(0.0, 0.0, 6.4)   ## where Use plays (local)
const DUO_SPOT := Vector3(-2.2, 0.0, 5.2)   ## the keeper's station: two players at one keyboard (local)

var stage: ArcadeWorld  ## SsangWorld (scripts/arcade/dive/ssang_world.gd)
var demo: Node2D                   ## the demo, playing when nobody does
var _holder: Node                  ## the games (Node2D, hidden: the rig stages them in 3-D)
var _banner: Label3D
var _lamp: OmniLight3D
var _accent := Color("#67e8f9")
var qing := ""                     ## the town's QING: its live Ssang tables (the game server's) light the banner
var busy := false                  ## someone on this computer is playing or watching here: the banner is theirs
var _ask_t := 0.0
const IDLE_LINE := "the demo is playing · Use: practise, or play your match here"


func build(accent: Color) -> void:
	name = "SsangRig"
	_accent = accent
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.12)
	iron.metallic = 0.75
	iron.roughness = 0.45
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.2, 0.19, 0.21)
	stone.roughness = 0.9
	# The plinth, a dark backboard (the nozzle reads against it by day), two posts, a lintel.
	NothingStations._box(self, Vector3(11.4, 0.6, 3.6), Vector3(0, 0.0, 0), stone)
	NothingStations._box(self, Vector3(10.6, 6.6, 0.3), Vector3(0, STAGE_Y, -1.15), _board_mat())
	for sx in [-1.0, 1.0]:
		NothingStations._box(self, Vector3(0.45, 7.6, 0.7), Vector3(sx * 5.5, 3.8, -0.9), iron)
		NothingStations._box(self, Vector3(0.06, 6.4, 0.06), Vector3(sx * 5.22, STAGE_Y, -0.95), NothingStations.glow(accent, 1.2))
	NothingStations._box(self, Vector3(11.6, 0.5, 0.9), Vector3(0, 7.6, -0.9), iron)
	NothingStations._box(self, Vector3(10.4, 0.06, 0.06), Vector3(0, 7.3, -0.95), NothingStations.glow(accent, 1.2))
	Solid.box(self, Vector3(11.4, 7.9, 3.6), Vector3(0, 3.95, -0.3))
	# The stage.
	_holder = Node.new()
	_holder.name = "Games"
	add_child(_holder)
	demo = load("res://scripts/arcade/ssang.gd").new()
	demo.visible = false
	_holder.add_child(demo)
	demo.attract()
	stage = load("res://scripts/arcade/dive/ssang_world.gd").new()
	stage.name = "Stage"
	stage.in_place = true
	stage.set("wall_out", WALL_OUT)
	stage.position = Vector3(0, STAGE_Y, 0)
	stage.scale = Vector3.ONE * STAGE_SCALE
	add_child(stage)
	stage.bind(demo, {"accent": accent})
	# The two stations and the rail between them.
	for st in [["KEEPER", -2.2, Color("#ff9bd2"), "hold %s: the trap opens"], ["PILOT", 2.2, Color("#7dffb0"), "hold %s: the Turtle jets"]]:
		var x: float = st[1]
		NothingStations._box(self, Vector3(1.1, 1.0, 0.7), Vector3(x, 0.5, STATION_Z), iron)
		NothingStations._box(self, Vector3(1.0, 0.06, 0.6), Vector3(x, 1.03, STATION_Z), NothingStations.glow(st[2], 1.4))
		var lever := NothingStations._box(self, Vector3(0.08, 0.7, 0.08), Vector3(x, 1.4, STATION_Z - 0.1), iron)
		lever.rotation.x = -0.35
		Solid.box(self, Vector3(1.1, 1.1, 0.7), Vector3(x, 0.55, STATION_Z))
		var l := _label(String(st[0]), 64, st[2])
		l.position = Vector3(x, 1.75, STATION_Z)
		var k := _label(String(st[3]) % ControlsHelp.key_of("move_left" if x < 0.0 else "move_right"), 30, DeepFieldTheme.MUTED)
		k.position = Vector3(x, 1.5, STATION_Z)
	var sign := _label("SSANG", 260, accent)
	sign.position = Vector3(0, 8.6, -0.3)
	_banner = _label(IDLE_LINE, 34, DeepFieldTheme.INK)
	_banner.position = Vector3(0, 0.95, 2.05)
	_lamp = OmniLight3D.new()
	_lamp.light_color = accent
	_lamp.light_energy = 1.4
	_lamp.omni_range = 14.0
	_lamp.position = Vector3(0, 5.0, 4.0)
	add_child(_lamp)
	Inspector.register(self, "The Ssang rig", "Ssang's steam nozzle at full size: the Turtle runs the channel, the Zorse keeps the trap. "
		+ "Idle, the demo plays it. Use: your live match here (over the game server), a match to watch, or practice; at the "
		+ "keeper's station, two players at one keyboard. What it shows is this computer's own game.")


static func _board_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.12)
	m.roughness = 0.6
	m.metallic = 0.5
	return m


func _label(text: String, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = c
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.8)
	add_child(l)
	return l


## Every 15 s: ask the game server which tables are live here; a live Ssang match lights the banner ("Use: watch").
## Far from every camera (over 90 m) the stage and the demo rest; close again, they run.
func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var near := cam == null or cam.global_position.distance_to(global_position) < 90.0
	var pm := Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	if stage and stage.process_mode != pm:
		stage.process_mode = pm
		_holder.process_mode = pm
	_ask_t -= delta
	if _ask_t > 0.0 or qing == "" or busy:
		return
	_ask_t = 15.0
	Invites.ask_tables(qing)
	var mine := Invites.ssang_match(qing)
	var rows := SsangLadderPanel.live_rows(Invites.tables.get(qing, []), Invites.me())
	if not mine.is_empty():
		set_banner("your match is live · Use: play it here")
	elif not rows.is_empty():
		var pl: Array = rows[0].get("players", [])
		set_banner("a live match here · %s · Use: watch" % " vs ".join(pl.map(func(w): return Invites.display(String(w)))))
	else:
		set_banner(IDLE_LINE)


## The rig stages `g` (a Ssang game: hers or the match's); null = back to the demo.
func show_game(g: Node2D) -> void:
	if stage == null:
		return
	var to: Node2D = g if g != null and is_instance_valid(g) else demo
	if stage.game == to:
		return
	stage.game = to
	stage.set("_walls_level", -1)  # the throat is rebuilt for this game's level


func set_banner(text: String) -> void:
	if _banner:
		_banner.text = text


## A game of the rig's own (practice, or two at one keyboard): hidden, under the rig, staged by it.
func adopt(g: Node2D) -> void:
	g.visible = false
	_holder.add_child(g)


## Where the camera stands while you play: behind the stations, a little above, the whole nozzle in view.
func view_xf() -> Transform3D:
	var eye := global_transform * Vector3(0.0, 3.2, 15.5)
	var at := global_transform * Vector3(0.0, STAGE_Y - 0.2, 0.0)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)


func spot(local: Vector3) -> Vector2:
	var g := global_transform * local
	return Vector2(g.x, g.z)
