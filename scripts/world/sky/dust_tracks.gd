class_name DustTracks
extends Node3D
## Tracks in the dust (WP 15.7, LEARNINGS §88; ideas §2 #7). After a dust storm, while its regolith lies settled on the
## ground (SkyWeather.dust_now, WeatherForecast.dust_at: the same for everyone, by block), whoever walks or drives
## prints into it: footprints (left, right, a stride apart) for you and the other players the server shows here (their
## interpolated positions), two treads for a wheeled or tracked vehicle (a hover craft leaves none). The prints fade with
## the dust and are gone when it is; never saved, never sent: scenery, not a record.
## One MultiMesh of flat quads (a ring buffer of MAX_STAMPS), shaded by dust_track.gdshader: one draw call, any renderer.

const MAX_STAMPS := 768
const FOOT_STEP := 0.72      ## m between footprints (alternating feet)
const FOOT_SIDE := 0.11      ## m each foot sits off the line of walking
const TREAD_STEP := 0.55     ## m between tread stamps
const MIN_DUST := 0.06       ## below this the ground is bare: nothing prints, the prints go
const ON_GROUND_M := 0.45    ## a walker this close above the ground is on it (higher: flying, a jump)
const VEHICLE_GROUND_M := 2.2
const TICK_S := 0.05

var height_at: Callable      ## (x, z) → ground height in this node's space
var plaza_r := 0.0           ## the Core's plaza (metal, not regolith): no prints inside it
var core_xz := Vector2.ZERO
var players: Callable        ## () → [Node3D]: the movers to follow (you, the remote players, vehicles)
var dust_fn: Callable        ## () → float: the settled dust now
var count := 0               ## stamps made since the dust last cleared
var _mm: MultiMesh
var _mi: MultiMeshInstance3D
var _mat: ShaderMaterial
var _paths := {}             ## mover id → TrackPath state {last, acc, side}
var _t := 0.0
var _dust := 0.0


func setup(p_height_at: Callable, p_core_xz: Vector2, p_plaza_r: float, p_players: Callable, p_dust: Callable) -> void:
	height_at = p_height_at
	core_xz = p_core_xz
	plaza_r = p_plaza_r
	players = p_players
	dust_fn = p_dust
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.0, 1.0)
	_mm.mesh = pm
	_mm.instance_count = MAX_STAMPS
	_mm.visible_instance_count = 0
	_mi = MultiMeshInstance3D.new()
	_mi.name = "Prints"
	_mi.multimesh = _mm
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/shaders/dust_track.gdshader")
	_mi.material_override = _mat
	_mi.visible = false
	add_child(_mi)


## Pure: advance one mover's path to `pos` (x, z) heading `dir` (radians, 0 = +Z). Returns the stamps due:
## [{at: Vector2, yaw, kind}] (kind "foot_l", "foot_r", "tread"). `state` keeps {last, acc, side} between calls; a jump
## of more than `teleport` metres (a warp, a door) restarts the path without printing the gap.
static func advance(state: Dictionary, pos: Vector2, kind: String, half_track: float = 0.0, teleport: float = 6.0) -> Array:
	var out: Array = []
	if not state.has("last"):
		state["last"] = pos
		state["acc"] = 0.0
		state["side"] = 1.0
		return out
	var last: Vector2 = state["last"]
	var d := pos - last
	var dist := d.length()
	if dist > teleport:
		state["last"] = pos
		state["acc"] = 0.0
		return out
	if dist < 1e-4:
		return out
	var dir := d / dist
	var yaw := atan2(dir.x, dir.y)
	var step := TREAD_STEP if kind == "tread" else FOOT_STEP
	var acc: float = float(state["acc"]) + dist
	var travelled := 0.0
	while acc >= step:
		acc -= step
		travelled = dist - acc  # how far along this move the stamp falls
		var at := last + dir * clampf(travelled, 0.0, dist)
		var side := Vector2(-dir.y, dir.x)  # to the walker's right (Y up: facing +Z, the right hand is −X)
		if kind == "tread":
			out.append({"at": at + side * half_track, "yaw": yaw, "kind": "tread"})
			out.append({"at": at - side * half_track, "yaw": yaw, "kind": "tread"})
		else:
			var s: float = state["side"]
			out.append({"at": at + side * FOOT_SIDE * s, "yaw": yaw, "kind": "foot_r" if s > 0.0 else "foot_l"})
			state["side"] = -s
	state["acc"] = acc
	state["last"] = pos
	return out


func clear() -> void:
	count = 0
	_paths.clear()
	if _mm:
		_mm.visible_instance_count = 0
	if _mi:
		_mi.visible = false


func _process(delta: float) -> void:
	if _mm == null:
		return
	_t += delta
	if _t < TICK_S:
		return
	_t = 0.0
	_dust = float(dust_fn.call()) if dust_fn.is_valid() else 0.0
	if _dust < MIN_DUST:
		if count > 0 or _mi.visible:
			clear()  # the dust is gone (the window ended): so are the prints
		return
	_mi.visible = count > 0
	_mat.set_shader_parameter("dust", _dust)
	if not players.is_valid():
		return
	var seen := {}
	for m in players.call():
		var n := m as Node3D
		if n == null or not is_instance_valid(n) or not n.is_inside_tree():
			continue
		var id := n.get_instance_id()
		seen[id] = true
		var p := to_local(n.global_position)
		var veh := n is MoonVehicle
		var kind := "tread" if veh else "foot"
		var ground: float = float(height_at.call(p.x, p.z)) if height_at.is_valid() else 0.0
		var on := p.y - ground < (VEHICLE_GROUND_M if veh else ON_GROUND_M) and n.visible
		if veh:
			on = on and (n as MoonVehicle).is_driven() and String((n as MoonVehicle).spec.get("mode", "")) in ["wheels", "tracks"]
		var st: Dictionary = _paths.get(id, {})
		_paths[id] = st
		if not on:
			st.erase("last")  # in the air or parked: the path starts again where it lands
			continue
		for s in advance(st, Vector2(p.x, p.z), kind, 0.85 if veh else 0.0):
			stamp(s)
	for id in _paths.keys():
		if not seen.has(id):
			_paths.erase(id)


## One print into the ring buffer (skipped on the plaza's metal).
func stamp(s: Dictionary) -> void:
	var at: Vector2 = s["at"]
	if plaza_r > 0.0 and at.distance_to(core_xz) < plaza_r:
		return
	var y: float = (float(height_at.call(at.x, at.y)) if height_at.is_valid() else 0.0) + 0.16  # over the ground and any road or slab (as Crater)
	var tread := String(s["kind"]) == "tread"
	var size := Vector2(0.34, TREAD_STEP * 1.15) if tread else Vector2(0.13, 0.29)
	var b := Basis(Vector3.UP, float(s["yaw"])) * Basis.from_scale(Vector3(size.x, 1.0, size.y))
	var i := count % MAX_STAMPS
	_mm.set_instance_transform(i, Transform3D(b, Vector3(at.x, y, at.y)))
	var k := 2.0 if tread else (1.0 if String(s["kind"]) == "foot_r" else 0.0)
	_mm.set_instance_custom_data(i, Color(k / 2.0, randf(), 0.0, 1.0))
	count += 1
	_mm.visible_instance_count = mini(count, MAX_STAMPS)
	_mi.visible = true


## Tools: a PREVIEW walk and drive near `at` (x, z in this node's space) printed at once, as if someone had passed.
func preview(at: Vector2) -> void:
	var foot := {}
	var tread := {}
	for i in 90:
		var t := i / 89.0
		var p := at + Vector2(-6.0 + t * 12.0, sin(t * 3.0) * 1.6)
		for s in advance(foot, p, "foot"):
			stamp(s)
	for i in 120:
		var a := lerpf(-0.6, 1.2, i / 119.0)
		var p := at + Vector2(4.0, -5.0) + Vector2(sin(a), cos(a)) * 9.0
		for s in advance(tread, p, "tread", 0.85):
			stamp(s)
