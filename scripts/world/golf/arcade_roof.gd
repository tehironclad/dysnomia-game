class_name ArcadeRoof
extends Node3D
## Galactic Golf on the roof of the arcade (every territory; LEARNINGS §36 "The arcade's roof"): the
## biggest building a QING without a skyline tower has. A roof lift on the arcade's side (Use at the
## pad; free; LandmarkPlan's lift timing) takes you up to a parapeted roof, the tee box stands at the
## roof's back edge and the hologram hole runs out from it, and the same GolfSite plays it:
## the same rules, the same tickets, the same "golf" room board. A QING with a tower has both. The
## hologram fairway runs out over the back edge at the roof's height (the plaza is the Core's plain;
## further out a hill may poke through a hole: it is a projection, the moon does not care).
## Two lanes (WP 16.4, LEARNINGS §97): the first plays straight out over the back edge (game "golf"); the second,
## THE DARK SIDE, stands in the back-right corner, turned LANE2_YAW toward the open land, with its own holes (GolfSim
## lane DARK), its own ticket (TicketCode.GOLF_DARK) and its own boards (game "dark"). This node decides which
## prompt shows (the lift's two ends and both tees: the nearest in reach wins), and the parapet opens where each
## lane's ball leaves (an unseen guard keeps walkers on the roof). Onlookers (RoofCrowd) stand along the front only
## while the game server says other players went up here: riding up announces "roof" (NetEvents).
## Local frame = the ArcadeFront's: +Z faces the Core (the door front at z = 0), the block spans
## x ±5.5, z −7…0, y 0…6; the roof lip tops out at ROOF_Y.

const ROOF_Y := 6.4
const BLOCK_HALF_W := 5.5
const BLOCK_DEPTH := 7.0
const LIP := 0.3
const LANE_AT := Vector3(0.0, ROOF_Y + 0.02, -5.6)   ## the tee box: the hologram runs out over the roof's back edge
const LIFT_X := 6.6                                  ## the platform's centre, just off the +x side
const LIFT_Z := -3.5
const LIFT_W := 1.6
const PAD_REACH := 1.9
const STEP_IN := 1.3                                 ## at the top you step this far in, onto the roof
const PARAPET_H := 1.05
const LANE2_AT := Vector3(4.2, ROOF_Y + 0.02, -6.1)  ## THE DARK SIDE's tee, the back-right corner
const LANE2_YAW := -40.0                              ## degrees: its hologram heads out past the corner, away from lane 1's
const CORNER_X := 3.6                                 ## the back parapet stops here (lane 2's ball leaves over the corner) …
const CORNER_Z := -5.9                                ## … and the +x side here

var golf: GolfSite
var golf2: GolfSite          ## THE DARK SIDE (lane 2)
var onlookers: RoofCrowd
var _qing := ""
var _hud: Node
var _player: CharacterBody3D
var _platform: Node3D
var _riding := false
var _ride_t := 0.0
var _ride_up := true
var _focus := ""   ## "up" | "down" | ""


func setup(qing: String, hud: Node, player: CharacterBody3D, accent: Color) -> void:
	_qing = qing.to_lower()
	_hud = hud
	_player = player
	_build(accent)
	golf = GolfSite.new()
	golf.name = "GalacticGolf"
	golf.position = LANE_AT
	golf.place = "the arcade's roof"
	golf.managed = true
	add_child(golf)
	golf.setup(_qing, _hud, _player)
	golf2 = GolfSite.new()
	golf2.name = "TheDarkSide"
	golf2.position = LANE2_AT
	golf2.rotation.y = deg_to_rad(LANE2_YAW)
	golf2.place = "the arcade's roof"
	golf2.lane = GolfSim.DARK
	golf2.compact = true
	golf2.managed = true
	add_child(golf2)
	golf2.setup(_qing, _hud, _player)
	onlookers = RoofCrowd.new()
	onlookers.name = "RoofCrowd"
	onlookers.position = Vector3(0.0, ROOF_Y, 0.0)
	add_child(onlookers)
	onlookers.setup(_qing, roof_step() - Vector3(0.0, ROOF_Y, 0.0), Vector3(2.0, 1.4, -10.0))
	golf.crowd = onlookers.crowd
	golf2.crowd = onlookers.crowd
	set_process(true)


## The lift's foot and top (local).
static func pad_bottom() -> Vector3:
	return Vector3(LIFT_X, 0.0, LIFT_Z)


static func pad_top() -> Vector3:
	return Vector3(LIFT_X, ROOF_Y, LIFT_Z)


## Where you stand on the roof after the ride (and where "down" is offered).
static func roof_step() -> Vector3:
	return Vector3(BLOCK_HALF_W - STEP_IN + 0.6, ROOF_Y, LIFT_Z)


## Does the tee box (1.6 m square) with its sign (1.2 m behind) and the caddie and kiosk (±1.4 m) fit on
## the roof, the hologram leaving over the back edge? Pure.
static func lane_fits() -> bool:
	return LANE_AT.z - 0.8 >= -(BLOCK_DEPTH + LIP) and LANE_AT.z + 1.3 < 0.0 and 1.9 + 0.3 < BLOCK_HALF_W


## Where a point local to lane 2's tee stands on the roof (pure).
static func lane2_point(local: Vector2) -> Vector2:
	var a := deg_to_rad(LANE2_YAW)
	return Vector2(LANE2_AT.x + local.x * cos(a) + local.y * sin(a), LANE2_AT.z - local.x * sin(a) + local.y * cos(a))


## Does THE DARK SIDE fit (pure)? Its tee box (1.6 m square, turned) and its pylon on the roof, clear of lane 1's
## kiosk and sign posts and of the lift's landing; the tees' reaches don't overlap; and its line out (the tee's −Z)
## crosses the roof's edge inside the corner's opening.
static func lane2_fits() -> bool:
	var pts: Array = [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8), Vector2(-1.35, 0.55)]
	for q in pts:
		var w := lane2_point(q)
		if absf(w.x) > BLOCK_HALF_W or w.y > 0.0 or w.y < -(BLOCK_DEPTH + LIP):
			return false
	var pylon := lane2_point(Vector2(-1.35, 0.55))
	for other in [Vector2(1.4, LANE_AT.z + 0.2), Vector2(1.9, LANE_AT.z + 1.2), Vector2(roof_step().x, roof_step().z)]:
		if pylon.distance_to(other) < 1.2:
			return false
	var tee2 := Vector2(LANE2_AT.x, LANE2_AT.z)
	if tee2.distance_to(Vector2(LANE_AT.x, LANE_AT.z)) < GolfSite.REACH * 1.6:
		return false
	var out := lane2_point(Vector2(0.0, -40.0)) - tee2
	var back := -(BLOCK_DEPTH + LIP)
	var x_at_back := tee2.x + out.x * (back - tee2.y) / out.y           # where it crosses the back edge's line
	var z_at_side := tee2.y + out.y * ((BLOCK_HALF_W + LIP) - tee2.x) / out.x  # and the +x side's
	return x_at_back > CORNER_X or z_at_side < CORNER_Z


func _build(accent: Color) -> void:
	# A floor you can stand on at the lip's top (the storefront's collider stops at y 6)
	Solid.box(self, Vector3(BLOCK_HALF_W * 2.0 + LIP * 2.0, 0.4, BLOCK_DEPTH + LIP * 2.0), Vector3(0.0, ROOF_Y - 0.2, -BLOCK_DEPTH * 0.5))
	# The parapet: glass panels, a gap at the lift and a gap where the lane drops off the back
	var glass := FairKit.glass(Color(0.75, 0.88, 1.0, 0.2))
	var post := FairKit.paint(Color(0.2, 0.21, 0.24), 0.5, 0.8)
	var x1 := BLOCK_HALF_W + LIP - 0.08
	var z0 := LIP - 0.08
	var z1 := -(BLOCK_DEPTH + LIP) + 0.08
	var drop_half := 2.2  # the parapet opens behind the tee box: the ball leaves over the edge
	_panel(glass, Vector3(0.0, 0.0, z0), Vector3(x1 * 2.0, PARAPET_H, 0.08))                       # front (toward the Core)
	_panel(glass, Vector3(-x1, 0.0, (z0 + z1) * 0.5), Vector3(0.08, PARAPET_H, z0 - z1))          # the −x side
	_panel(glass, Vector3(-(x1 + drop_half) * 0.5, 0.0, z1), Vector3(x1 - drop_half, PARAPET_H, 0.08))  # the back, left of the drop
	_panel(glass, Vector3((CORNER_X + drop_half) * 0.5, 0.0, z1), Vector3(CORNER_X - drop_half, PARAPET_H, 0.08))  # the back, right of the drop, to the corner's opening
	var gap0 := LIFT_Z + LIFT_W * 0.5 + 0.3
	var gap1 := LIFT_Z - LIFT_W * 0.5 - 0.3
	_panel(glass, Vector3(x1, 0.0, (z0 + gap0) * 0.5), Vector3(0.08, PARAPET_H, z0 - gap0))        # the +x side, before the lift
	_panel(glass, Vector3(x1, 0.0, (gap1 + CORNER_Z) * 0.5), Vector3(0.08, PARAPET_H, gap1 - CORNER_Z))  # and after it, to the corner's opening
	for p in [Vector3(x1, 0, z0), Vector3(-x1, 0, z0), Vector3(-x1, 0, z1), Vector3(drop_half, 0, z1), Vector3(-drop_half, 0, z1),
			Vector3(CORNER_X, 0, z1), Vector3(x1, 0, CORNER_Z)]:
		FairKit.cyl(self, 0.05, 0.05, PARAPET_H + 0.1, Vector3(p.x, ROOF_Y + (PARAPET_H + 0.1) * 0.5, p.z), post, 8)
	# The openings: a lit hairline at the lip (the ball's way out) and an unseen guard, so a walker stays on the roof
	var edge := FairKit.glow(accent.lerp(Color(0.6, 1.0, 0.85), 0.6), 1.6, 0.8)
	FairKit.box(self, Vector3(drop_half * 2.0, 0.02, 0.05), Vector3(0.0, ROOF_Y + 0.02, z1), edge)
	Solid.box(self, Vector3(drop_half * 2.0, PARAPET_H + 0.3, 0.3), Vector3(0.0, ROOF_Y + (PARAPET_H + 0.3) * 0.5, z1))
	var c0 := Vector3(CORNER_X, 0.0, z1)
	var c1 := Vector3(x1, 0.0, CORNER_Z)
	var mid := (c0 + c1) * 0.5
	var span := c0.distance_to(c1)
	var yaw := atan2(-(c1.z - c0.z), c1.x - c0.x)
	FairKit.box(self, Vector3(span, 0.02, 0.05), Vector3(mid.x, ROOF_Y + 0.02, mid.z), edge, Vector3(0.0, yaw, 0.0))
	Solid.box(self, Vector3(span, PARAPET_H + 0.3, 0.3), Vector3(mid.x, ROOF_Y + (PARAPET_H + 0.3) * 0.5, mid.z), yaw)
	# The lift: two rails up the side, the platform (with its own floor), a pad glow at each end
	var rail := FairKit.glow(accent.lerp(Color(0.5, 0.95, 1.0), 0.5), 2.0, 1.0)
	for sz in [-1.0, 1.0]:
		FairKit.box(self, Vector3(0.12, ROOF_Y + PARAPET_H + 0.6, 0.12), Vector3(LIFT_X + LIFT_W * 0.5, (ROOF_Y + PARAPET_H + 0.6) * 0.5, LIFT_Z + sz * (LIFT_W * 0.5 + 0.2)), post)
		FairKit.box(self, Vector3(0.04, ROOF_Y + PARAPET_H + 0.6, 0.04), Vector3(LIFT_X + LIFT_W * 0.5 + 0.1, (ROOF_Y + PARAPET_H + 0.6) * 0.5, LIFT_Z + sz * (LIFT_W * 0.5 + 0.2)), rail)
	FairKit.box(self, Vector3(LIFT_W + 0.6, 0.3, LIFT_W + 0.8), Vector3(LIFT_X, ROOF_Y + PARAPET_H + 0.75, LIFT_Z), FairKit.paint(Color(0.22, 0.23, 0.27), 0.6, 0.7))  # the head
	_platform = Node3D.new()
	_platform.name = "Platform"
	_platform.position = pad_bottom()
	add_child(_platform)
	FairKit.box(_platform, Vector3(LIFT_W, 0.12, LIFT_W + 0.2), Vector3(0, 0.06, 0), FairKit.paint(Color(0.32, 0.33, 0.36), 0.5, 0.8))
	FairKit.box(_platform, Vector3(0.06, 1.0, LIFT_W + 0.2), Vector3(LIFT_W * 0.5 - 0.03, 0.6, 0), rail)  # the outer handrail
	Solid.box(_platform, Vector3(LIFT_W, 0.12, LIFT_W + 0.2), Vector3(0, 0.06, 0))
	for p in [pad_bottom(), pad_top()]:
		FairKit.mesh(self, FairKit.torus_mesh(LIFT_W * 0.5 + 0.25, LIFT_W * 0.5 + 0.32, 32, 4), p + Vector3(0, 0.03, 0), FairKit.glow(Color(0.5, 1.0, 0.6), 2.0, 1.0), Vector3.ZERO, false).scale = Vector3(1, 0.2, 1)
	var sign := FairKit.label(self, "ROOF LIFT · GALACTIC GOLF · 2 LANES ↑", Vector3(LIFT_X + 0.2, 2.4, LIFT_Z), 28, Color(0.6, 1.0, 0.8) * 1.4, PI * 0.5, Color(0.0, 0.05, 0.03), 0.004)
	sign.outline_size = 8
	FairKit.omni(self, Vector3(LIFT_X, 2.6, LIFT_Z), Color(0.6, 1.0, 0.8), 1.2, 5.0, 0.5)
	FairKit.omni(self, Vector3(0.0, ROOF_Y + 3.2, -3.5), Color(0.75, 0.85, 1.0), 1.4, 9.0, 0.4)


func _panel(glass: Material, at: Vector3, size: Vector3) -> void:
	FairKit.box(self, size, Vector3(at.x, ROOF_Y + PARAPET_H * 0.5, at.z), glass)
	Solid.box(self, Vector3(maxf(size.x, 0.3), PARAPET_H + 0.3, maxf(size.z, 0.3)), Vector3(at.x, ROOF_Y + (PARAPET_H + 0.3) * 0.5, at.z))


func tee_global() -> Vector3:
	return golf.tee_global()


## The roof lift's foot on the ground (world): the console walks you here (WP 17.5).
func lift_foot() -> Vector3:
	return to_global(pad_bottom())


## The tee of `lane` (0 or GolfSim.DARK).
func site(lane: int) -> GolfSite:
	return golf2 if lane == GolfSim.DARK else golf


## Pure: which prompt the roof shows: the nearest in reach of the lift's foot ("up"), its top ("down") and the two
## tees ("tee0", "tee1"); distances are INF out of reach. "" for none.
static func pick_focus(d_up: float, d_down: float, d_tee0: float, d_tee1: float) -> String:
	var best := ""
	var bd := INF
	for pair in [["up", d_up], ["down", d_down], ["tee0", d_tee0], ["tee1", d_tee1]]:
		if float(pair[1]) < bd:
			bd = float(pair[1])
			best = String(pair[0])
	return best


func _process(delta: float) -> void:
	if _riding:
		_ride_tick(delta)
		return
	if golf2:
		golf.hide_dressing = golf2.is_playing()
		golf2.hide_dressing = golf.is_playing()
	if _player == null or _hud == null or golf == null or golf.is_playing() or golf2.is_playing() or not _player.is_physics_processing():
		_set_focus("")
		return
	var pl := to_local(_player.global_position)
	var d_up := INF
	var d_down := INF
	var at_foot := Vector2(pl.x - LIFT_X, pl.z - LIFT_Z).length()
	if at_foot < PAD_REACH and absf(pl.y) < 2.0:
		d_up = at_foot
	var at_top := Vector2(pl.x - roof_step().x, pl.z - LIFT_Z).length()
	if at_top < PAD_REACH and absf(pl.y - ROOF_Y) < 2.0:
		d_down = at_top
	_set_focus(pick_focus(d_up, d_down, golf.near_distance(_player.global_position), golf2.near_distance(_player.global_position)))


func _set_focus(z: String) -> void:
	if z == _focus:
		return
	var was := _focus
	_focus = z
	if _hud == null:
		return
	# A tee's prompt is the tee's own (its text knows the wallet and the lane): hand it over, or take it back
	if was == "tee0" and not golf.is_playing():
		golf.set_near(false)
	elif was == "tee1" and not golf2.is_playing():
		golf2.set_near(false)
	match z:
		"":
			if not was.begins_with("tee"):
				_hud.hide_prompt()
		"tee0":
			golf.set_near(true)
		"tee1":
			golf2.set_near(true)
		"up":
			_hud.show_prompt("%s  Roof lift · free · Galactic Golf on the arcade's roof" % ControlsHelp.key_of("interact"))
		"down":
			_hud.show_prompt("%s  Roof lift down to the plaza" % ControlsHelp.key_of("interact"))


func _unhandled_input(event: InputEvent) -> void:
	if _focus == "" or _focus.begins_with("tee") or _riding or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_start_ride(_focus == "up")


func _start_ride(up: bool) -> void:
	_riding = true
	_ride_t = 0.0
	_ride_up = up
	_set_focus("")
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_hud.ticker("ROOF LIFT · %d m · free" % int(ROOF_Y), DeepFieldTheme.ICE, 4.0)


func _ride_tick(delta: float) -> void:
	_ride_t += delta
	var T := LandmarkPlan.lift_duration(ROOF_Y) + 0.6  # the ride, then the step on or off
	var ride_T := T - 0.6
	var d := LandmarkPlan.lift_travel(minf(_ride_t, ride_T), ROOF_Y)
	var y := d if _ride_up else ROOF_Y - d
	_platform.position = Vector3(LIFT_X, y, LIFT_Z)
	var on_platform := Vector3(LIFT_X, y + 0.15, LIFT_Z)
	var pos := on_platform
	if _ride_up and _ride_t > ride_T:
		pos = on_platform.lerp(roof_step() + Vector3(0, 0.15, 0), clampf((_ride_t - ride_T) / 0.6, 0.0, 1.0))
	elif not _ride_up and _ride_t < 0.6:
		pos = (roof_step() + Vector3(0, 0.15, 0)).lerp(Vector3(LIFT_X, ROOF_Y + 0.15, LIFT_Z), clampf(_ride_t / 0.6, 0.0, 1.0))
		_platform.position = pad_top()
	elif not _ride_up:
		d = LandmarkPlan.lift_travel(minf(_ride_t - 0.6, ride_T), ROOF_Y)
		_platform.position = Vector3(LIFT_X, ROOF_Y - d, LIFT_Z)
		pos = Vector3(LIFT_X, ROOF_Y - d + 0.15, LIFT_Z)
	if is_instance_valid(_player):
		_player.global_position = to_global(pos)
	if _ride_t >= T:
		_riding = false
		_player.velocity = Vector3.ZERO
		_player.set_physics_process(true)
		_focus = "?"
		if _ride_up:
			var net := get_node_or_null("/root/Net")
			if net and net.has_method("announce_place"):
				net.announce_place("roof", _qing)  # others in this QING see onlookers gather (RoofCrowd); sent only to a server that lists "place_roof"
			_hud.ticker("THE ARCADE'S ROOF · Galactic Golf: lane 1 ahead, THE DARK SIDE in the far corner · %s at the pad to go down" % ControlsHelp.key_of("interact"), DeepFieldTheme.ICE, 8.0)
