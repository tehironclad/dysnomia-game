class_name ArcadeRoof
extends Node3D
## Galactic Golf on the roof of the arcade (every territory; LEARNINGS §36 "The arcade's roof"): the
## biggest building a QING without a skyline tower has. A roof lift on the arcade's side (Use at the
## pad; free; LandmarkPlan's lift timing) takes you up to a parapeted roof, the tee box stands at the
## roof's back edge and the hologram hole runs out from it, and the same GolfSite plays it:
## the same rules, the same tickets, the same "golf" room board. A QING with a tower has both. The
## hologram fairway runs out over the back edge at the roof's height (the plaza is the Core's plain;
## further out a hill may poke through a hole: it is a projection, the moon does not care).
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

var golf: GolfSite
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
	add_child(golf)
	golf.setup(_qing, _hud, _player)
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
	_panel(glass, Vector3((x1 + drop_half) * 0.5, 0.0, z1), Vector3(x1 - drop_half, PARAPET_H, 0.08))   # the back, right of the drop
	var gap0 := LIFT_Z + LIFT_W * 0.5 + 0.3
	var gap1 := LIFT_Z - LIFT_W * 0.5 - 0.3
	_panel(glass, Vector3(x1, 0.0, (z0 + gap0) * 0.5), Vector3(0.08, PARAPET_H, z0 - gap0))        # the +x side, before the lift
	_panel(glass, Vector3(x1, 0.0, (gap1 + z1) * 0.5), Vector3(0.08, PARAPET_H, gap1 - z1))        # and after it
	for p in [Vector3(x1, 0, z0), Vector3(-x1, 0, z0), Vector3(x1, 0, z1), Vector3(-x1, 0, z1), Vector3(drop_half, 0, z1), Vector3(-drop_half, 0, z1)]:
		FairKit.cyl(self, 0.05, 0.05, PARAPET_H + 0.1, Vector3(p.x, ROOF_Y + (PARAPET_H + 0.1) * 0.5, p.z), post, 8)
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
	var sign := FairKit.label(self, "ROOF LIFT · GALACTIC GOLF ↑", Vector3(LIFT_X + 0.2, 2.4, LIFT_Z), 28, Color(0.6, 1.0, 0.8) * 1.4, PI * 0.5, Color(0.0, 0.05, 0.03), 0.004)
	sign.outline_size = 8
	FairKit.omni(self, Vector3(LIFT_X, 2.6, LIFT_Z), Color(0.6, 1.0, 0.8), 1.2, 5.0, 0.5)
	FairKit.omni(self, Vector3(0.0, ROOF_Y + 3.2, -3.5), Color(0.75, 0.85, 1.0), 1.4, 9.0, 0.4)


func _panel(glass: Material, at: Vector3, size: Vector3) -> void:
	FairKit.box(self, size, Vector3(at.x, ROOF_Y + PARAPET_H * 0.5, at.z), glass)
	Solid.box(self, Vector3(maxf(size.x, 0.3), PARAPET_H + 0.3, maxf(size.z, 0.3)), Vector3(at.x, ROOF_Y + (PARAPET_H + 0.3) * 0.5, at.z))


func tee_global() -> Vector3:
	return golf.tee_global()


func _process(delta: float) -> void:
	if _riding:
		_ride_tick(delta)
		return
	if _player == null or _hud == null or golf == null or golf.is_playing() or not _player.is_physics_processing():
		_set_focus("")
		return
	var pl := to_local(_player.global_position)
	var z := ""
	if Vector2(pl.x - LIFT_X, pl.z - LIFT_Z).length() < PAD_REACH and absf(pl.y) < 2.0:
		z = "up"
	elif Vector2(pl.x - roof_step().x, pl.z - LIFT_Z).length() < PAD_REACH and absf(pl.y - ROOF_Y) < 2.0:
		z = "down"
	_set_focus(z)


func _set_focus(z: String) -> void:
	if z == _focus:
		return
	_focus = z
	if _hud == null:
		return
	match z:
		"":
			_hud.hide_prompt()
		"up":
			_hud.show_prompt("%s  Roof lift · free · Galactic Golf on the arcade's roof" % ControlsHelp.key_of("interact"))
		"down":
			_hud.show_prompt("%s  Roof lift down to the plaza" % ControlsHelp.key_of("interact"))


func _unhandled_input(event: InputEvent) -> void:
	if _focus == "" or _riding or not event.is_action_pressed("interact"):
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
			_hud.ticker("THE ARCADE'S ROOF · Galactic Golf: the tee is ahead · %s at the pad to go down" % ControlsHelp.key_of("interact"), DeepFieldTheme.ICE, 8.0)
