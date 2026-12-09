class_name TowerInterior
extends Node3D
## The inside of a skyline tower (WP 19.2, LEARNINGS §117): built under the tower's root when you come near its lobby,
## freed when you walk away (BarColumns opens one tower at a time). Everything is set out by FloorPlan:
##
##   the lobby     the podium's real walls, a glass front with sliding doors that open as you come, a stone floor, the
##                 owner's specimen plate (her plate of the wallet, PlayerSpecimen: the same for everyone) and the
##                 tower's directory (the bars read: BarColumns.directory_text), a reception desk and seats;
##   the storeys   slabs at 3k + GROUND_Y (SlabCut, the core cut out), ceilings with light strips, the curtain wall's
##                 inside (tower_glass_in.gdshader) with walls you cannot walk through, every floor furnished;
##   the core      a lift car you walk into (LiftCar: a stop a storey, doors to the front, its overrun on the roof), or
##                 in a tower too narrow for one, a spiral stair up a glass tube to a lookout on the roof.
##
## What a floor holds is ours (an office, a lounge, a gallery of bronze sea creatures for her sea organisms, a library, a
## garden), picked by the wallet and the storey: scenery, never a chain fact. Only the storeys near you are drawn and
## furnished (NEAR levels each way); the rest keep their colliders.

const KINDS := ["office", "lounge", "gallery", "library", "garden"]
const NEAR := 2
const DOOR_W := 1.6
const DOOR_REACH := 2.6

var plan: Dictionary = {}
var wallet := ""
var tint := Color(0.5, 0.8, 1.0)
var directory := ""
var lift: LiftCar = null
var stair: Node3D = null
var night := 1.0

var _hud: Node
var _player: Node3D
var _glass_mat: ShaderMaterial
var _steel: Material
var _levels := {}            ## k → {nodes: [visuals], furnished: bool, kind}
var _shown := -99
var _storey_light: OmniLight3D
var _lobby_light: OmniLight3D
var _leaves: Array = []      ## [[leaf, closed_x, open_x]]
var _door := 0.0
var _focus := ""
var _lift_text := ""
var preview_level := -1      ## views: draw and furnish this storey as if someone stood on it (−1: follow the player)
var hold_door := false       ## views: the lobby doors stand open


## Pure: what a storey is (ours: scenery), from the wallet and the storey; the lobby is the lobby.
static func kind_of(w: String, k: int) -> String:
	if k == 0:
		return "lobby"
	var h := ("%s#%d" % [w.to_lower(), k]).sha256_buffer()
	return KINDS[int(h[0]) % KINDS.size()]


func setup(p: Dictionary, w: String, t: Color, dir_text: String, hud: Node, player: Node3D) -> TowerInterior:
	plan = p
	wallet = w
	tint = t
	directory = dir_text
	_hud = hud
	_player = player
	name = "Interior"
	return self


func _ready() -> void:
	_steel = FairKit.paint(Color(0.2, 0.205, 0.22), 0.3, 0.85)
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = preload("res://assets/shaders/tower_glass_in.gdshader")
	_glass_mat.set_shader_parameter("tint", tint.lerp(Color.WHITE, 0.4))
	_glass_mat.set_shader_parameter("night", night)
	_glass_mat.set_shader_parameter("floor_off", FloorPlan.GROUND_Y)
	_build_lobby()
	_build_curtain()
	if String(plan["core"]) == "lift":
		_build_lift_floors()
	elif String(plan["core"]) == "stair":
		_build_stair()
	_build_lights()
	_refresh_levels(true)


# --- Lobby ---------------------------------------------------------------------------------------------------------

func _level_entry(k: int) -> Dictionary:
	if not _levels.has(k):
		_levels[k] = {"nodes": [], "furnished": false, "kind": kind_of(wallet, k), "root": null}
	return _levels[k]


func _level_root(k: int) -> Node3D:
	var e := _level_entry(k)
	if e["root"] == null:
		var n := Node3D.new()
		n.name = "Level%d" % k
		add_child(n)
		e["root"] = n
	return e["root"]


func _build_lobby() -> void:
	var pw: float = plan["pw"]
	var ph: float = plan["podium_h"]
	var hp := pw * 0.5
	var wt := FloorPlan.PODIUM_WALL
	var gy := FloorPlan.GROUND_Y
	var lobby := _level_root(0)
	# The floor: polished stone, the core cut out where a lift's pit is
	var inner := Rect2(-hp + wt, -hp + wt, pw - 2.0 * wt, pw - 2.0 * wt)
	var floor_polys: Array = [_rect_poly(inner)]
	if String(plan["core"]) == "lift":
		floor_polys = SlabCut.rect_minus_rect(inner, _lift_hole())
	var stone := FairKit.paint(Color(0.36, 0.355, 0.35), 0.42, 0.02, 0.6)  # pale honed stone (her lobbies are marble)
	SlabCut.build(lobby, floor_polys, gy, 0.5, stone, "LobbyFloor")
	# A runner of the territory's tint from the door to the core, its edges lit
	var run_to := -0.2
	if String(plan["core"]) == "lift":
		run_to = float(plan["lift"]["centre"].y) - FloorPlan.SHAFT_HALF - 0.3
	elif String(plan["core"]) == "stair":
		run_to = -float(plan["stair"]["r_out"]) - 0.25
	var run_len := maxf(0.5, run_to - (-hp + wt))
	var runner := FairKit.paint(tint.darkened(0.78), 0.85, 0.0)
	FairKit.box(lobby, Vector3(1.3, 0.006, run_len), Vector3(0.0, gy + 0.003, -hp + wt + run_len * 0.5), runner)
	for sx in [-1.0, 1.0]:
		FairKit.box(lobby, Vector3(0.012, 0.007, run_len), Vector3(sx * 0.66, gy + 0.0035, -hp + wt + run_len * 0.5), FairKit.glow(tint, 1.4, 0.5))
	# The walls: the podium's own skin outside (StorefrontKit's package wall), plaster inside
	var plaster := FairKit.paint(Color(0.52, 0.5, 0.47), 0.85, 0.0)
	var wh := ph
	_wall(lobby, Vector3(pw, wh, wt), Vector3(0.0, wh * 0.5, hp - wt * 0.5), plaster, Vector3(0, 0, 1))
	for sx in [-1.0, 1.0]:
		_wall(lobby, Vector3(wt, wh, pw - 2.0 * wt), Vector3(sx * (hp - wt * 0.5), wh * 0.5, 0.0), plaster, Vector3(sx, 0, 0))
	# The front: a kerb, glass either side of the doors between steel mullions, a fascia over them (the directory's)
	var fz := -hp + wt * 0.5
	var head_y := ph - 0.95
	var seg_w := hp - DOOR_W * 0.5
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (DOOR_W * 0.5 + seg_w * 0.5)
		_wall(lobby, Vector3(seg_w, gy + 0.1, wt), Vector3(cx, (gy + 0.1) * 0.5, fz), plaster, Vector3(0, 0, -1))
		var pane := MeshInstance3D.new()
		pane.mesh = BevelMesh.box(Vector3(seg_w - 0.1, head_y - gy - 0.1, 0.03), 0.01, 1)
		pane.material_override = FairKit.glass(Color(0.75, 0.88, 1.0, 0.12))
		pane.position = Vector3(cx, (head_y + gy + 0.1) * 0.5, fz)
		lobby.add_child(pane)
		Solid.box(lobby, Vector3(seg_w, head_y - gy, 0.12), Vector3(cx, (head_y + gy) * 0.5, fz))
		var n_mul := maxi(1, int(seg_w / 1.2))
		for m in range(n_mul + 1):
			var mx: float = cx - seg_w * 0.5 + seg_w * float(m) / float(n_mul)
			var bar := MeshInstance3D.new()
			bar.mesh = BevelMesh.box(Vector3(0.07, head_y - gy, 0.09), 0.015, 1)
			bar.material_override = _steel
			bar.position = Vector3(clampf(mx, -hp + 0.05, hp - 0.05), (head_y + gy) * 0.5, fz)
			lobby.add_child(bar)
	_wall(lobby, Vector3(pw, ph - head_y, wt), Vector3(0.0, (ph + head_y) * 0.5, fz), plaster, Vector3(0, 0, -1))
	# The doors: two glass leaves that slide behind the panes as you come near (no collider: they are always open to
	# anyone who walks at them), lit hairlines up the frame
	for sx in [-1.0, 1.0]:
		var leaf := Node3D.new()
		lobby.add_child(leaf)
		var face := MeshInstance3D.new()
		face.mesh = BevelMesh.box(Vector3(DOOR_W * 0.5, head_y - gy - 0.04, 0.025), 0.008, 1)
		face.material_override = FairKit.glass(Color(0.78, 0.9, 1.0, 0.16))
		face.position = Vector3(0.0, (head_y - gy) * 0.5 + gy, 0.0)
		leaf.add_child(face)
		FairKit.box(leaf, Vector3(0.04, head_y - gy - 0.04, 0.035), Vector3(-sx * DOOR_W * 0.25 + sx * 0.02, (head_y - gy) * 0.5 + gy, 0.0), _steel)
		FairKit.box(leaf, Vector3(0.012, 1.1, 0.04), Vector3(-sx * DOOR_W * 0.25 + sx * 0.05, 1.55, 0.0), FairKit.glow(tint, 1.6, 0.6))
		var closed_x: float = sx * DOOR_W * 0.25
		leaf.position = Vector3(closed_x, 0.0, fz + 0.09)
		_leaves.append([leaf, closed_x, sx * (DOOR_W * 0.75 - 0.05)])
	for sx in [-1.0, 1.0]:
		FairKit.box(lobby, Vector3(0.015, head_y - gy, 0.02), Vector3(sx * (DOOR_W * 0.5 + 0.01), (head_y + gy) * 0.5, fz - 0.06), FairKit.glow(tint, 1.8, 0.7))
	FairKit.box(lobby, Vector3(DOOR_W + 0.04, 0.015, 0.02), Vector3(0.0, head_y + 0.01, fz - 0.06), FairKit.glow(tint, 1.8, 0.7))
	# The threshold outside, flush with the floor: the plaza's land meets it within a step (StepUp)
	SlabCut.build(lobby, [_rect_poly(Rect2(-DOOR_W * 0.5 - 0.3, -hp - 0.9, DOOR_W + 0.6, 0.9))], gy, 0.6, stone, "Threshold")
	# The ceiling: the first floor's slab (or the podium's roof), the core cut out
	var ceil_polys: Array = [_rect_poly(inner)]
	match String(plan["core"]):
		"lift":
			ceil_polys = SlabCut.rect_minus_rect(inner, _lift_hole())
		"stair":
			if bool(plan["stair"]["storeys"]):  # a walk-up: the first storey's floor, the stairwell round
				ceil_polys = SlabCut.poly_minus_poly(_rect_poly(inner), _circle(float(plan["stair"]["hole_r"])))
			else:  # the glass tube goes on up from here
				var s0: Array = plan["sections"][0]
				ceil_polys = SlabCut.poly_minus_poly(_rect_poly(inner), FloorPlan.outline(float(s0[2]) - 2.0 * FloorPlan.SHELL, float(plan["chamfer"])))
	_slab(0, ceil_polys, ph, 0.3 if int(plan["floors"]) >= 2 else 0.15, _floor_mat(kind_of(wallet, 1)) if int(plan["floors"]) >= 2 else _steel_floor(1))
	_lobby_dressing(lobby, inner)


func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _lift_hole() -> Rect2:
	return plan["lift"]["hole"]


## A wall: plaster on its room side (`out` = the outward direction), the podium's package skin outside.
func _wall(parent: Node3D, size: Vector3, at: Vector3, inside_mat: Material, out: Vector3) -> void:
	var skin_t := 0.12
	var inner_t := 0.08
	var mi := MeshInstance3D.new()
	var s_out := Vector3(size.x if out.x == 0.0 else skin_t, size.y, size.z if out.z == 0.0 else skin_t)
	mi.mesh = BevelMesh.box(s_out, 0.02, 1)
	mi.material_override = StorefrontKit.wall_material(s_out, Color(0.07, 0.075, 0.095), tint.lerp(Color.WHITE, 0.6), float(int(size.length() * 13.0)))
	var thick := size.x if out.x != 0.0 else size.z
	mi.position = at + out * (thick * 0.5 - skin_t * 0.5)
	parent.add_child(mi)
	var lin := MeshInstance3D.new()
	var s_in := Vector3(size.x if out.x == 0.0 else inner_t, size.y, size.z if out.z == 0.0 else inner_t)
	lin.mesh = BevelMesh.box(s_in, 0.01, 1)
	lin.material_override = inside_mat
	lin.position = at - out * (thick * 0.5 - inner_t * 0.5)
	parent.add_child(lin)
	Solid.box(parent, size, at)


func _steel_floor(_k: int) -> Material:
	return FairKit.paint(Color(0.15, 0.155, 0.165), 0.5, 0.2)


## A slab at level k's top (`top_y`), its underside lined with a pale ceiling and light strips over the storey below.
func _slab(k_below: int, polys: Array, top_y: float, thick: float, floor_mat: Material) -> void:
	var holder := _level_root(k_below + 1) if k_below + 1 < int(plan["floors"]) else _level_root(k_below)
	# The slab casts: with the tower's roof open (the shell's caps are cut away while you are inside) it is what keeps
	# the sun off the storeys under it; the levels out of reach are hidden and cast nothing (TowerInterior.NEAR)
	SlabCut.build(holder, polys, top_y, thick, floor_mat, "Slab%d" % (k_below + 1))
	var below := _level_root(k_below)
	var ceil_mat := FairKit.paint(Color(0.74, 0.75, 0.77), 0.9, 0.0)
	for poly in polys:
		var mi := MeshInstance3D.new()
		mi.mesh = FairKit.extrude(poly, 0.02)
		mi.material_override = ceil_mat
		mi.rotation.x = PI * 0.5
		mi.position.y = top_y - thick - 0.012
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		below.add_child(mi)
	_light_strips(below, polys, top_y - thick - 0.025)


## Light strips across a ceiling: lit lines running x, every 1.8 m (1.2 m along), clipped to the slab's pieces (one MultiMesh).
func _light_strips(parent: Node3D, polys: Array, y: float) -> void:
	var xf: Array = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in polys:
		for p in poly:
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var z := lo.y + 0.7
	while z < hi.y - 0.5:
		var x := lo.x + 0.5
		while x < hi.x - 0.5:
			var at := Vector2(x + 0.45, z)
			for poly in polys:
				if Geometry2D.is_point_in_polygon(at + Vector2(-0.42, 0.0), poly) and Geometry2D.is_point_in_polygon(at + Vector2(0.42, 0.0), poly):
					xf.append(Transform3D(Basis(), Vector3(at.x, y, at.y)))
					break
			x += 1.2
		z += 1.8
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = FairKit.box_mesh(Vector3(0.84, 0.015, 0.05))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = FairKit.glow(Color(1.0, 0.96, 0.9), 1.3, 1.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


# --- The curtain wall --------------------------------------------------------------------------------------------

func _build_curtain() -> void:
	var ph: float = plan["podium_h"]
	var cham: float = plan["chamfer"]
	var walls := StaticBody3D.new()
	walls.name = "CurtainWalls"
	add_child(walls)
	for s in plan["sections"]:
		var y0 := maxf(float(s[0]), ph)
		var y1 := float(s[0]) + float(s[1])
		if y1 - y0 < 0.1:
			continue
		var inner := float(s[2]) - 2.0 * FloorPlan.SHELL
		var mi := MeshInstance3D.new()
		mi.name = "Curtain"
		mi.mesh = TowerMesh.tube_in(inner, y1 - y0, cham, y0)
		mi.material_override = _glass_mat
		mi.position.y = y0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var ring := FloorPlan.outline(inner, cham)
		for i in ring.size():
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[(i + 1) % ring.size()]
			var d := (b - a)
			var len := d.length()
			if len < 0.02:
				continue
			d /= len
			var nrm := Vector2(d.y, -d.x)
			if nrm.dot((a + b) * 0.5) < 0.0:
				nrm = -nrm
			var mid := (a + b) * 0.5 + nrm * 0.06
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(len + 0.1, y1 - y0, 0.12)
			cs.shape = sh
			cs.transform = Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(mid.x, (y0 + y1) * 0.5, mid.y))
			walls.add_child(cs)


# --- Storeys and the lift -----------------------------------------------------------------------------------------

func _build_lift_floors() -> void:
	var cham: float = plan["chamfer"]
	var levels: Array = plan["levels"]
	for i in range(2, levels.size()):
		var l: Dictionary = levels[i]
		var polys := SlabCut.poly_minus_rect(FloorPlan.outline(float(l["inner"]), cham), _lift_hole())
		_slab(i - 1, polys, float(l["y"]), FloorPlan.SLAB_T, _floor_mat(kind_of(wallet, i)))
	# The top storey's ceiling: a pale lining under the roof's cornice, the shaft passing through
	var top: Dictionary = levels[levels.size() - 1]
	var roof_polys := SlabCut.poly_minus_rect(FloorPlan.outline(float(top["inner"]), cham), _lift_hole())
	var k_top := int(top["k"])
	var ceil_mat := FairKit.paint(Color(0.74, 0.75, 0.77), 0.9, 0.0)
	for poly in roof_polys:
		var mi := MeshInstance3D.new()
		mi.mesh = FairKit.extrude(poly, 0.02)
		mi.material_override = ceil_mat
		mi.rotation.x = PI * 0.5
		mi.position.y = float(plan["h"]) - 0.02
		_level_root(k_top).add_child(mi)
	_light_strips(_level_root(k_top), roof_polys, float(plan["h"]) - 0.035)
	# The lift: a stop a storey, doors to the front (−Z), its sign on the header (the slab is close above)
	var L: Dictionary = plan["lift"]
	var names := PackedStringArray()
	var sides := PackedInt32Array()
	for l in levels:
		names.append(String(l["name"]))
		sides.append(-1)
	lift = LiftCar.new()
	lift.name = "Lift"
	lift.setup(L["stops"], names, sides, L["car"], {"accent": tint, "managed": true, "lamps": false, "frame_mat": _steel,
		"top_v": clampf(float(plan["h"]) / 9.0, 2.0, 4.5), "sign_y": LiftCar.CAR_H + 0.1})
	lift.position = Vector3(L["centre"].x, 0.0, L["centre"].y)
	add_child(lift)
	lift.bind(_hud, _player)
	lift.arrived.connect(_on_lift_arrived)
	# The overrun on the roof: the shaft's head in a steel housing over the cornice
	var roof_y: float = plan["roof_y"]
	var over := MeshInstance3D.new()
	over.mesh = BevelMesh.box(Vector3(FloorPlan.SHAFT_HALF * 2.0 + 0.3, 0.72, FloorPlan.SHAFT_HALF * 2.0 + 0.3), 0.05, 2)
	over.material_override = _steel
	over.position = Vector3(L["centre"].x, roof_y + 0.36, L["centre"].y)
	add_child(over)
	FairKit.box(self, Vector3(FloorPlan.SHAFT_HALF * 2.0 + 0.32, 0.015, FloorPlan.SHAFT_HALF * 2.0 + 0.32),
		Vector3(L["centre"].x, roof_y + 0.6, L["centre"].y), FairKit.glow(tint, 1.4, 0.5))
	# Floor plaques beside each landing: the storey and what it is (ours)
	for i in range(1, levels.size()):
		var l: Dictionary = levels[i]
		var lab := FairKit.label(_level_root(i), "%s · %s" % [String(l["name"]), kind_of(wallet, i).to_upper()],
			Vector3(L["centre"].x - FloorPlan.SHAFT_HALF - 0.02, float(l["y"]) + 1.55, L["centre"].y - FloorPlan.SHAFT_HALF + 0.35),
			22, tint.lerp(Color.WHITE, 0.6), -PI * 0.5, Color(0.0, 0.02, 0.03), 0.004)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _floor_mat(kind: String) -> Material:
	match kind:
		"lounge", "library":
			return PubKit.pbr("dark_wooden_planks", 1.6, Color(0.9, 0.86, 0.82))
		"garden":
			return PubKit.pbr("brown_planks_05", 1.4)
		"gallery":
			return FairKit.paint(Color(0.82, 0.8, 0.76), 0.3, 0.0, 0.4)
	return FairKit.paint(Color(0.2, 0.205, 0.215), 0.35, 0.1, 0.3)


func _on_lift_arrived(stop: int) -> void:
	if _hud == null or lift == null or not lift.rider_inside():
		return
	var l: Dictionary = plan["levels"][stop]
	var what := "the lobby: the doors to the plaza are straight ahead" if stop == 0 else "%s · %s" % [String(l["name"]), kind_of(wallet, stop)]
	_hud.ticker("%s · %d m" % [what, int(round(float(l["y"]) - FloorPlan.GROUND_Y))], DeepFieldTheme.ICE, 6.0)


# --- The stair tower --------------------------------------------------------------------------------------------

func _build_stair() -> void:
	var S: Dictionary = plan["stair"]
	var r_out: float = S["r_out"]
	stair = StairKit.spiral(self, float(S["rise"]), float(S["sweep"]), Transform3D(Basis(), Vector3(0.0, FloorPlan.GROUND_Y, 0.0)),
		{"r_in": float(S["r_in"]), "r_out": r_out, "a0": float(S["a0"]), "glow": tint,
		"tread_mat": FairKit.paint(Color(0.24, 0.245, 0.26), 0.4, 0.6), "frame_mat": _steel,
		"rail_mat": FairKit.paint(Color(0.76, 0.78, 0.82), 0.22, 0.95)})
	var levels: Array = plan["levels"]
	var top_inner: float = plan["top_inner"]
	var rooms: bool = S["storeys"]
	if rooms:
		_build_stair_storeys()
	# Each storey named where the stair passes it (on the tube's glass, or over a walk-up's way off)
	for i in range(1, levels.size()):
		var y := float(levels[i]["y"])
		var a := float(S["a0"]) + (y - FloorPlan.GROUND_Y) / float(S["rise"]) * float(S["sweep"])
		var rr := minf(r_out + 0.35, top_inner * 0.5 - 0.03)
		var at := Vector3(cos(a) * rr, y + 1.45, -sin(a) * rr)
		if rooms:  # over the way off, beside it, facing the stair
			at = Vector3(cos(a + 0.5) * (float(S["hole_r"]) + 0.02), y + 1.25, -sin(a + 0.5) * (float(S["hole_r"]) + 0.02))
		var text := "%s · %s" % [String(levels[i]["name"]), kind_of(wallet, i).to_upper()] if rooms else String(levels[i]["name"])
		var lab := FairKit.label(_level_root(i), text, at, 26, tint.lerp(Color.WHITE, 0.6), 0.0, Color(0.0, 0.02, 0.03), 0.0045)
		lab.look_at_from_position(at, Vector3(at.x * 2.0, at.y, at.z * 2.0), Vector3.UP)  # its face (+Z) to the stair
		FairKit.cyl(_level_root(i), float(S["r_in"]) + 0.012, float(S["r_in"]) + 0.012, 0.03, Vector3(0.0, y, 0.0), FairKit.glow(tint, 1.6, 0.6), 20)
	_build_roof_lookout()


## A walk-up's storeys: a slab at each with a round stairwell (the stair turns once a storey, so its way off is at a0 on
## every one, toward the door), the top storey's ceiling, and a glass guard round the well but for the way off: a turn
## of treads passes under a storey's edge, 0.75 m below it a quarter turn back and as much above a quarter turn on.
const WAY_OFF := [deg_to_rad(-25.0), deg_to_rad(40.0)]  ## the guard's opening either side of a0 (ours)
func _build_stair_storeys() -> void:
	var S: Dictionary = plan["stair"]
	var cham: float = plan["chamfer"]
	var levels: Array = plan["levels"]
	var hole := _circle(float(S["hole_r"]))
	for i in range(2, levels.size()):
		var l: Dictionary = levels[i]
		_slab(i - 1, SlabCut.poly_minus_poly(FloorPlan.outline(float(l["inner"]), cham), hole), float(l["y"]), FloorPlan.SLAB_T,
			_floor_mat(kind_of(wallet, i)))
	var guard := FairKit.glass(Color(0.75, 0.88, 1.0, 0.1))
	var rail := FairKit.paint(Color(0.76, 0.78, 0.82), 0.22, 0.95)
	var a0: float = S["a0"]
	var r: float = float(S["hole_r"]) + 0.03
	for i in range(1, levels.size()):
		var y := float(levels[i]["y"])
		var from: float = a0 + WAY_OFF[1]
		var to: float = a0 + TAU + WAY_OFF[0]
		var n := 14
		var pts: Array = []
		for j in n + 1:
			var a := from + (to - from) * float(j) / float(n)
			pts.append(Vector2(cos(a), -sin(a)) * r)
		for j in n:
			_glass_panel(pts[j], pts[j + 1], y, 1.05, guard, _level_root(i))
		var tube := MeshInstance3D.new()
		var path := PackedVector3Array()
		for p in pts:
			path.append(Vector3(p.x, y + 1.06, p.y))
		tube.mesh = StairKit.sweep_tube(path, 0.025, 8)
		tube.material_override = rail
		_level_root(i).add_child(tube)
		for p in [pts[0], pts[n]]:  # posts where the guard ends at the way off
			FairKit.cyl(_level_root(i), 0.03, 0.03, 1.06, Vector3(p.x, y + 0.53, p.y), rail, 10)
	# The top storey's ceiling under the lookout's deck
	var top: Dictionary = levels[levels.size() - 1]
	var polys := SlabCut.poly_minus_poly(FloorPlan.outline(float(top["inner"]), cham), hole)
	var ceil_mat := FairKit.paint(Color(0.74, 0.75, 0.77), 0.9, 0.0)
	for poly in polys:
		var mi := MeshInstance3D.new()
		mi.mesh = FairKit.extrude(poly, 0.02)
		mi.material_override = ceil_mat
		mi.rotation.x = PI * 0.5
		mi.position.y = float(plan["h"]) - 0.02
		_level_root(int(top["k"])).add_child(mi)
	_light_strips(_level_root(int(top["k"])), polys, float(plan["h"]) - 0.035)


## A round hole as a convex polygon (24 sides), counter-clockwise from above.
func _circle(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


## The lookout on a stair tower's roof: the deck the stair comes up through (her cornice's width), the hole over the
## last 300° of the turn (a climber's head clears the deck's underside by 0.3 m where the hole ends: 2.5 m below the
## top, less the deck and a capsule of 1.8 m), glass round the hole and the deck's edge.
const HATCH := PI * 5.0 / 3.0
func _build_roof_lookout() -> void:
	var S: Dictionary = plan["stair"]
	var secs: Array = plan["sections"]
	var top_w := float(secs[secs.size() - 1][2])
	var roof_y: float = plan["roof_y"]
	var cham: float = plan["chamfer"]
	var deck_size := top_w + 0.3
	var R := float(S["r_out"]) + 0.06
	var a_end: float = S["a_end"]
	# The hole: the last HATCH of a turn behind the top tread, in two convex sectors (SlabCut cuts convex holes)
	var half := _sector(R, a_end - PI, a_end)
	var rest := _sector(R, a_end - HATCH, a_end - PI)
	var pieces: Array = []
	for p in SlabCut.poly_minus_poly(FloorPlan.outline(deck_size, cham), half):
		for q in SlabCut.poly_minus_poly(p, rest):
			pieces.append(q)
	var deck := SlabCut.build(self, pieces, roof_y, FloorPlan.ROOF_LIP, FairKit.paint(Color(0.2, 0.205, 0.22), 0.55, 0.5), "RoofDeck")
	deck.name = "RoofDeck"
	var glass := FairKit.glass(Color(0.75, 0.9, 1.0, 0.14))
	var rail_mat := FairKit.paint(Color(0.76, 0.78, 0.82), 0.22, 0.95)
	# The parapet round the deck's edge
	var ring := FloorPlan.outline(deck_size - 0.1, cham)
	var top_pts := PackedVector3Array()
	for i in ring.size() + 1:
		var a: Vector2 = ring[i % ring.size()]
		top_pts.append(Vector3(a.x, roof_y + 1.05, a.y))
		if i == ring.size():
			break
		var b: Vector2 = ring[(i + 1) % ring.size()]
		_glass_panel(a, b, roof_y, 1.0, glass)
	var rail := MeshInstance3D.new()
	rail.mesh = StairKit.sweep_tube(top_pts, 0.025, 8)
	rail.material_override = rail_mat
	add_child(rail)
	# The guard round the hole: its arc and its far radial edge (the near edge, at a_end, is where you step off)
	var arc_pts := PackedVector3Array()
	var n := 18
	for i in n + 1:
		var a: float = a_end - HATCH * float(i) / float(n)
		arc_pts.append(Vector3(cos(a) * (R + 0.03), roof_y + 1.0, -sin(a) * (R + 0.03)))
		if i > 0:
			var p0 := Vector2(arc_pts[i - 1].x, arc_pts[i - 1].z)
			var p1 := Vector2(arc_pts[i].x, arc_pts[i].z)
			_glass_panel(p0, p1, roof_y, 0.95, glass)
	var a_far := a_end - HATCH
	_glass_panel(Vector2.ZERO + Vector2(cos(a_far), -sin(a_far)) * (float(S["r_in"]) + 0.05), Vector2(cos(a_far), -sin(a_far)) * (R + 0.03), roof_y, 0.95, glass)
	var guard := MeshInstance3D.new()
	guard.mesh = StairKit.sweep_tube(arc_pts, 0.02, 8)
	guard.material_override = rail_mat
	add_child(guard)
	# A lit hairline round the hole's lip, so the edge reads at night
	var lip := PackedVector3Array()
	for p in arc_pts:
		lip.append(Vector3(p.x, roof_y + 0.01, p.z))
	var lip_mi := MeshInstance3D.new()
	lip_mi.mesh = StairKit.sweep_tube(lip, 0.012, 6)
	lip_mi.material_override = FairKit.glow(tint, 1.8, 0.6)
	add_child(lip_mi)


## Pure-ish: a convex sector of radius r from angle a0 to a1 (≤ π), the helix's convention ((cos a, −sin a) in x, z).
func _sector(r: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2.ZERO])
	var n := 10
	for i in n + 1:
		var a := a0 + (a1 - a0) * float(i) / float(n)
		pts.append(Vector2(cos(a), -sin(a)) * r)
	return pts


func _glass_panel(a: Vector2, b: Vector2, y0: float, h: float, mat: Material, parent: Node3D = null) -> void:
	if parent == null:
		parent = self
	var d := b - a
	var len := d.length()
	if len < 0.02:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = FairKit.box_mesh(Vector3(len, h, 0.02))
	mi.material_override = mat
	var mid := (a + b) * 0.5
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(mid.x, y0 + h * 0.5, mid.y))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var body := StaticBody3D.new()
	body.transform = mi.transform
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(len, h + 0.1, 0.08)
	cs.shape = sh
	body.add_child(cs)


# --- Lights -----------------------------------------------------------------------------------------------------

func _build_lights() -> void:
	var pw: float = plan["pw"]
	# Hung well below the ceilings (a point light close to a slab burns it white) and toward the glass, off the core
	_lobby_light = FairKit.omni(_level_root(0), Vector3(0.0, float(plan["podium_h"]) * 0.62, -pw * 0.22), Color(1.0, 0.95, 0.88), 1.1, pw * 0.95, 0.5)
	_lobby_light.omni_attenuation = 1.0
	if int(plan["floors"]) >= 2:
		_storey_light = FairKit.omni(self, Vector3(0.0, 4.0, 0.0), Color(1.0, 0.95, 0.88), 1.2, 7.0, 0.5)
		_storey_light.visible = false
		_storey_light.light_specular = 0.3
		_storey_light.omni_attenuation = 1.0
	_lobby_light.light_specular = 0.3


# --- Furniture --------------------------------------------------------------------------------------------------

## The lobby: the owner's specimen plate on the west wall, the directory on the east, a desk and seats.
func _lobby_dressing(lobby: Node3D, inner: Rect2) -> void:
	var gy := FloorPlan.GROUND_Y
	var hp := inner.size.x * 0.5
	var spec = Qingdom.player("", wallet.to_lower())
	if spec != null:
		var tex := PlateTextures.texture(spec, {"ground": true}, 512, "plate")
		var frame := MeshInstance3D.new()
		var side := minf(1.5, inner.size.y * 0.42)
		frame.mesh = BevelMesh.box(Vector3(0.06, side + 0.12, side + 0.12), 0.02, 1)
		frame.material_override = FairKit.paint(Color(0.55, 0.42, 0.24), 0.35, 0.85)
		frame.position = Vector3(-hp + 0.03, gy + 1.55, 0.0)
		lobby.add_child(frame)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(side, side)
		q.mesh = qm
		q.material_override = PlateTextures.material(tex, 0.9, false)
		q.position = Vector3(-hp + 0.065, gy + 1.55, 0.0)
		q.rotation.y = PI * 0.5
		lobby.add_child(q)
		FairKit.label(lobby, "HER PLATE OF THIS WALLET", Vector3(-hp + 0.07, gy + 1.55 - side * 0.5 - 0.16, 0.0), 20,
			Color(0.95, 0.85, 0.6), PI * 0.5, Color(0.02, 0.01, 0.0), 0.004)
	if directory != "":
		var lab := FairKit.label(lobby, directory, Vector3(hp - 0.03, gy + 1.7, 0.0), 28, tint.lerp(Color.WHITE, 0.65), -PI * 0.5,
			Color(0.0, 0.02, 0.03), 0.0055)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.width = maxf(200.0, (inner.size.y - 1.4) / 0.0055)
	# Keep the way from the door to the core clear; seats and a desk where they fit
	var keep: Array = [Rect2(-0.9, inner.position.y - 0.5, 1.8, inner.size.y + 1.0)]
	if String(plan["core"]) == "lift":
		keep.append(_lift_hole().grow(0.3))
		keep.append((plan["lift"]["landing"] as Rect2).grow(0.2))
	elif String(plan["core"]) == "stair":
		var r: float = float(plan["stair"]["r_out"]) + 0.5
		keep.append(Rect2(-r, -r, 2.0 * r, 2.0 * r))
	keep.append(Rect2(-hp, -1.0, 0.5, 2.0))  # the plate's wall
	keep.append(Rect2(hp - 0.5, -1.0, 0.5, 2.0))  # the directory's wall
	var poly := _rect_poly(inner)
	_furnish(lobby, poly, gy, ["reception", "sofa", "planters", "plant"], keep, 0)


func _furnish_level(k: int) -> void:
	var e := _level_entry(k)
	if e["furnished"] or k == 0 or (lift == null and not (String(plan["core"]) == "stair" and bool(plan["stair"]["storeys"]))):
		return
	e["furnished"] = true
	var l: Dictionary = plan["levels"][k]
	var poly := FloorPlan.outline(float(l["inner"]), float(plan["chamfer"]))
	var keep: Array = []
	if String(plan["core"]) == "stair":  # the stairwell, and the way off it to the front
		var hr: float = float(plan["stair"]["hole_r"]) + 0.45
		keep.append(Rect2(-hr, -hr, 2.0 * hr, 2.0 * hr))
		keep.append(Rect2(-0.8, -float(l["inner"]) * 0.5 - 0.5, 1.6, float(l["inner"]) * 0.5 + 0.5))
	if lift != null:
		keep.append(_lift_hole().grow(0.25))
		keep.append(plan["lift"]["landing"])
		var land: Rect2 = plan["lift"]["landing"]
		keep.append(Rect2(-0.7, -float(l["inner"]) * 0.5 - 0.5, 1.4, land.position.y + float(l["inner"]) * 0.5 + 0.5))  # the way to the lift
	var groups: Array
	match String(e["kind"]):
		"office":
			groups = ["desk", "desk", "shelf", "planters", "plant"]
		"lounge":
			groups = ["sofa", "lounger", "plant", "planters"]
		"gallery":
			groups = ["statue", "statue", "statue", "bench"]
		"library":
			groups = ["books", "lounger", "books", "plant"]
		_:
			groups = ["planters", "planters", "bench", "planters", "plant", "plant"]
	_furnish(_level_root(k), poly, float(l["y"]), groups, keep, k)


## Groups (ours): each a footprint (w along its wall, d out from it) and its pieces in that frame (x along, z out),
## their model, turn and height. Wall groups stand against a wall facing the room; free ones anywhere they fit.
const GROUPS := {
	"desk": {"wall": true, "size": Vector2(2.1, 2.0), "items": [
		["metal_office_desk", Vector2(0.0, 0.48), 0.0, 0.0, 1.0],
		["classic_laptop", Vector2(0.35, 0.42), 0.0, 0.7875, 0.55],
		["modern_arm_chair_01", Vector2(0.0, 1.45), 180.0, 0.0, 0.95]]},
	"sofa": {"wall": true, "size": Vector2(2.8, 2.0), "items": [
		["sofa_03", Vector2(0.0, 0.47), 0.0, 0.0, 1.0],
		["modern_coffee_table_01", Vector2(0.0, 1.5), 90.0, 0.0, 1.0]]},
	"lounger": {"wall": false, "size": Vector2(1.8, 1.4), "items": [
		["mid_century_lounge_chair", Vector2(-0.35, 0.6), 0.0, 0.0, 1.0],
		["side_table_01", Vector2(0.55, 0.45), 0.0, 0.0, 1.0]]},
	"shelf": {"wall": true, "size": Vector2(1.2, 0.6), "items": [["steel_frame_shelves_01", Vector2(0.0, 0.27), 0.0, 0.0, 0.1]]},
	"books": {"wall": true, "size": Vector2(2.9, 0.65), "items": [
		["wooden_bookshelf_worn", Vector2(-0.7, 0.3), 0.0, 0.0, 1.0],
		["wooden_bookshelf_worn", Vector2(0.7, 0.3), 0.0, 0.0, 1.0]]},
	"planters": {"wall": true, "size": Vector2(1.0, 0.5), "items": [["planter_box_01", Vector2(0.0, 0.22), 0.0, 0.0, 1.0]]},
	"bench": {"wall": false, "size": Vector2(1.3, 0.7), "items": [["painted_wooden_bench", Vector2(0.0, 0.3), 0.0, 0.0, 1.0]]},
	"plant": {"wall": false, "size": Vector2(0.6, 0.6), "items": [["potted_plant_04", Vector2(0.0, 0.3), 0.0, 0.0, 3.0]]},
	"statue": {"wall": false, "size": Vector2(1.2, 1.2), "items": [["@plinth", Vector2(0.0, 0.6), 0.0, 0.0, 1.0]]},
	"reception": {"wall": false, "size": Vector2(2.4, 1.4), "items": [["@desk", Vector2(0.0, 0.55), 0.0, 0.0, 1.0]]},
}
const STATUES := ["bronze_whale_statue", "bronze_ray_statue", "bronze_shark_statue"]


func _furnish(parent: Node3D, poly: PackedVector2Array, y: float, groups: Array, keep: Array, k: int) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var placed: Array = keep.duplicate()
	var seed_buf := ("%s~%d" % [wallet.to_lower(), k]).sha256_buffer()
	var statue_i := int(seed_buf[1])
	for gi in groups.size():
		var g: Dictionary = GROUPS[groups[gi]]
		var size: Vector2 = g["size"]
		var spots: Array = []
		if g["wall"]:
			# Against each wall in turn (back first: the view out the front glass stays), at a few points along it
			for wall in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
				var along := Vector2(-wall.z, wall.x) if wall.x == 0.0 else Vector2(0.0, wall.x)
				var reach := (hi.x - lo.x) * 0.5 if wall.x == 0.0 else (hi.y - lo.y) * 0.5
				var depth_at := (hi.y if wall.z > 0.0 else lo.y) if wall.x == 0.0 else (hi.x if wall.x > 0.0 else lo.x)
				for t in [0.0, -0.33, 0.33, -0.6, 0.6]:
					var c_along := float(t) * reach
					var centre := Vector2(c_along, 0.0) if wall.x == 0.0 else Vector2(0.0, c_along)
					var inward := -Vector2(wall.x, wall.z)
					var base := (Vector2(centre.x, depth_at) if wall.x == 0.0 else Vector2(depth_at, centre.y)) + inward * 0.05
					spots.append({"origin": base, "along": along.normalized(), "out": inward})
		else:
			var step := 0.6
			var z := lo.y + size.y * 0.5 + 0.3
			while z < hi.y - size.y * 0.5 - 0.3:
				var x := lo.x + size.x * 0.5 + 0.3
				while x < hi.x - size.x * 0.5 - 0.3:
					spots.append({"origin": Vector2(x, z) - Vector2(0.0, size.y * 0.5), "along": Vector2(1, 0), "out": Vector2(0, 1)})
					x += step
				z += step
			# A different order a storey, the same for everyone (scenery from the wallet)
			var rot := int(seed_buf[(gi + 2) % 32]) % maxi(1, spots.size())
			spots = spots.slice(rot) + spots.slice(0, rot)
		for sp in spots:
			var o: Vector2 = sp["origin"]
			var al: Vector2 = sp["along"]
			var out: Vector2 = sp["out"]
			var corners := [o - al * size.x * 0.5, o + al * size.x * 0.5, o + al * size.x * 0.5 + out * size.y, o - al * size.x * 0.5 + out * size.y]
			if not _box_fits(poly, corners, placed):
				continue
			var bb := Rect2(corners[0], Vector2.ZERO)
			for c in corners:
				bb = bb.expand(c)
			placed.append(bb.grow(0.3))
			var face := atan2(out.x, out.y)  # +Z of a piece turned to face `out`
			for it in g["items"]:
				var at: Vector2 = o + al * float(it[1].x) + out * float(it[1].y)
				var pos := Vector3(at.x, y + float(it[3]), at.y)
				var id: String = it[0]
				if id == "@plinth":
					_plinth(parent, pos, face, STATUES[statue_i % STATUES.size()])
					statue_i += 1
				elif id == "@desk":
					_reception(parent, pos, face)
				else:
					PubKit.place(parent, id, pos, rad_to_deg(face) + float(it[2]), float(it[4]))
			break


func _box_fits(poly: PackedVector2Array, corners: Array, placed: Array) -> bool:
	for c in corners:
		if not Geometry2D.is_point_in_polygon(c, poly):
			return false
	var bb := Rect2(corners[0], Vector2.ZERO)
	for c in corners:
		bb = bb.expand(c)
	for r in placed:
		if (r as Rect2).intersects(bb):
			return false
	return true


## A bronze sea creature on a stone plinth, lit from its foot (her organisms are sea creatures; the statues are Poly
## Haven's, the gallery ours).
func _plinth(parent: Node3D, pos: Vector3, face: float, statue: String) -> void:
	var pl := MeshInstance3D.new()
	pl.mesh = BevelMesh.box(Vector3(0.7, 0.85, 0.7), 0.03, 2)
	pl.material_override = FairKit.paint(Color(0.78, 0.77, 0.74), 0.5, 0.0)
	pl.position = pos + Vector3(0.0, 0.425, 0.0)
	parent.add_child(pl)
	FairKit.box(parent, Vector3(0.72, 0.012, 0.72), pos + Vector3(0.0, 0.86, 0.0), FairKit.glow(tint, 1.2, 0.4))
	var sc := 0.62 if statue == "bronze_whale_statue" else 0.9
	PubKit.place(parent, statue, pos + Vector3(0.0, 0.87, 0.0), rad_to_deg(face) + 35.0, sc)
	Solid.box(parent, Vector3(0.7, 0.85, 0.7), pos + Vector3(0.0, 0.425, 0.0))


## The lobby's reception desk: a curved front isn't needed: a long bevelled block, a stone top, a lit kick line.
func _reception(parent: Node3D, pos: Vector3, face: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = face
	parent.add_child(root)
	var body := MeshInstance3D.new()
	body.mesh = BevelMesh.box(Vector3(2.1, 1.0, 0.6), 0.05, 2)
	body.material_override = FairKit.paint(Color(0.1, 0.105, 0.12), 0.35, 0.4)
	body.position = Vector3(0.0, 0.5, 0.0)
	root.add_child(body)
	var top := MeshInstance3D.new()
	top.mesh = BevelMesh.box(Vector3(2.2, 0.05, 0.72), 0.02, 2)
	top.material_override = FairKit.paint(Color(0.82, 0.8, 0.76), 0.25, 0.0, 0.5)
	top.position = Vector3(0.0, 1.025, 0.04)
	root.add_child(top)
	FairKit.box(root, Vector3(2.0, 0.012, 0.012), Vector3(0.0, 0.06, 0.305), FairKit.glow(tint, 1.8, 0.6))
	FairKit.box(root, Vector3(2.0, 0.012, 0.012), Vector3(0.0, 0.94, 0.305), FairKit.glow(tint, 1.2, 0.4))
	Solid.box(root, Vector3(2.2, 1.05, 0.72), Vector3(0.0, 0.52, 0.0))


# --- Running ----------------------------------------------------------------------------------------------------

func set_night(n: float) -> void:
	night = n
	if _glass_mat:
		_glass_mat.set_shader_parameter("night", n)


## Is someone (a world point) inside this tower's footprint, above the plaza? (BarColumns keeps the tower open.)
func holds(p: Vector3) -> bool:
	var l := to_local(p)
	var pw: float = plan.get("pw", 4.0)
	return absf(l.x) < pw * 0.5 + 0.2 and absf(l.z) < pw * 0.5 + 0.2 and l.y > FloorPlan.GROUND_Y - 0.6 and l.y < float(plan.get("roof_y", 3.0)) + 3.0


func _refresh_levels(force: bool = false) -> void:
	var y := to_local(_player.global_position).y if _player != null and is_inside_tree() else FloorPlan.GROUND_Y
	var k := FloorPlan.level_at(plan, y) if preview_level < 0 else preview_level
	if k == _shown and not force:
		return
	_shown = k
	for kk in _levels:
		var e: Dictionary = _levels[kk]
		var on := absi(int(kk) - k) <= NEAR or int(kk) == 0 and k <= NEAR
		if on and not e["furnished"] and int(kk) != 0:
			_furnish_level(int(kk))
		if e["root"] != null:
			(e["root"] as Node3D).visible = on
	if lift != null:
		for i in lift.stops.size():
			var ln := lift.get_node_or_null("Landing%d" % i) as Node3D
			if ln:
				ln.visible = absi(i - k) <= NEAR
	if _storey_light:
		_storey_light.visible = k >= 1
		var l: Dictionary = plan["levels"][clampi(k, 0, plan["levels"].size() - 1)]
		_storey_light.position = Vector3(0.0, float(l["y"]) + 1.6, -float(l["inner"]) * 0.22)
		_storey_light.omni_range = float(l["inner"]) * 1.1 + 1.0


var _tick := 0.0


func _process(delta: float) -> void:
	_tick += delta
	if _tick > 0.2:
		_tick = 0.0
		_refresh_levels()
	# The doors: open while anyone in reach of the doorway (inside or out)
	var want := 1.0 if hold_door else 0.0
	if _player != null and not hold_door:
		var l := to_local(_player.global_position)
		var dz := l.z - (-float(plan["pw"]) * 0.5)
		if Vector2(l.x, dz).length() < DOOR_REACH and absf(l.y - FloorPlan.GROUND_Y) < 2.0:
			want = 1.0
	_door = move_toward(_door, want, delta / 0.7)
	var e := _door * _door * (3.0 - 2.0 * _door)
	for lf in _leaves:
		(lf[0] as Node3D).position.x = lerpf(float(lf[1]), float(lf[2]), e)
	_lift_focus()


func _lift_focus() -> void:
	if lift == null or _player == null or _hud == null or not _player.is_physics_processing():
		_set_focus("")
		return
	var f := lift.focus(_player.global_position)
	var z := ""
	if String(f["act"]) != "" and float(f["d"]) < 2.2:
		z = "lift"
		_lift_text = String(f["text"])
	_set_focus(z)


func _set_focus(z: String) -> void:
	if z == _focus:
		if z == "lift" and _hud:
			_hud.show_prompt(_lift_text)
		return
	var was := _focus
	_focus = z
	if _hud == null:
		return
	if z == "":
		if was != "":
			_hud.hide_prompt()
	else:
		_hud.show_prompt(_lift_text)


func _unhandled_input(event: InputEvent) -> void:
	if _focus != "lift" or lift == null or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	lift.use()


func _exit_tree() -> void:
	if _focus != "" and _hud != null and is_instance_valid(_hud):
		_hud.hide_prompt()
