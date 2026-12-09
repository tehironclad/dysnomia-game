extends SceneTree
## Renders the build kit (WP 19.1/19.7) in a studio: a straight StairKit flight, a spiral, a LiftCar with its doors
## open at the ground, and a row of BevelMesh boxes beside plain ones. Needs a GPU or xvfb + lavapipe:
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 \
##     -s res://tools/preview_build.gd -- --out=<abs png> [--view=wide|stair|spiral|lift|lift_in|boxes|walkup|walkup_in|walkup_floor|walkup_up]
## The walkup views (WP 19.2) open a 4-storey walk-up (the leader of a board of 12, BarColumns) far off: from the plaza,
## its lobby, its second storey from the front glass, and up its well.

var _out := ""
var _view := "wide"
var _frames := 0
var _cam: Camera3D
var _lift: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--view="):
			_view = a.substr(7)
	_build.call_deferred()


func _build() -> void:
	var SK = load("res://scripts/world/build/stair_kit.gd")
	var LC = load("res://scripts/world/build/lift_car.gd")
	var BM = load("res://scripts/world/build/bevel_mesh.gd")
	var FK = load("res://scripts/world/funfair/fair_kit.gd")
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.055, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.34, 0.4)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(-35.0), 0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.material_override = FK.paint(Color(0.16, 0.16, 0.18), 0.9, 0.1)
	world.add_child(ground)
	SK.straight(world, 3.0, Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-3.0, 0.0, 0.0)), {"width": 1.3, "glow": Color(0.5, 0.95, 1.0)})
	var slab := MeshInstance3D.new()
	slab.mesh = BM.box(Vector3(3.0, 0.3, 3.0), 0.05, 2)
	slab.material_override = FK.paint(Color(0.3, 0.31, 0.34), 0.6, 0.4)
	var top_x := -3.0 - 4.71 - 1.5
	slab.position = Vector3(top_x, 2.85, 0.0)
	world.add_child(slab)
	SK.spiral(world, 2.8, TAU * 1.2, Transform3D(Basis(), Vector3(4.0, 0.0, -3.0)), {"r_in": 0.16, "r_out": 1.2})
	_lift = LC.new()
	_lift.setup(PackedFloat32Array([0.0, 4.5]), PackedStringArray(["PLAZA", "ROOF"]), PackedInt32Array([1, 1]), Vector2(2.0, 2.0), {"start": 0})
	_lift.position = Vector3(9.0, 0.0, 2.0)
	world.add_child(_lift)
	_lift.call_to(0)  # doors open at the ground
	for i in 5:
		var r := [0.0, 0.01, 0.03, 0.06, 0.12][i] as float
		var mi := MeshInstance3D.new()
		mi.mesh = BM.box(Vector3(0.6, 0.6, 0.6), r, 3)
		mi.material_override = FK.paint(Color(0.55, 0.5, 0.42), 0.35, 0.7)
		mi.position = Vector3(-2.0 + i * 0.9, 0.3, 5.0)
		world.add_child(mi)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	world.add_child(_cam)
	if _view.begins_with("walkup"):
		_walkup(world)
		_cam.current = true
		return
	match _view:
		"stair":
			_cam.look_at_from_position(Vector3(-2.0, 2.2, 4.5), Vector3(-6.0, 1.3, 0.0))
		"spiral":
			_cam.look_at_from_position(Vector3(7.0, 2.6, 1.5), Vector3(4.0, 1.4, -3.0))
		"lift":
			_cam.look_at_from_position(Vector3(10.5, 1.8, 7.5), Vector3(9.0, 1.4, 2.0))
		"lift_in":
			_cam.look_at_from_position(Vector3(9.0, 1.6, 4.6), Vector3(9.0, 1.2, 1.0))
		"boxes":
			_cam.look_at_from_position(Vector3(-0.2, 1.2, 7.2), Vector3(-0.2, 0.3, 5.0))
		_:
			_cam.look_at_from_position(Vector3(2.0, 6.5, 14.0), Vector3(1.0, 1.2, 0.0))
	_cam.current = true


## A 4-storey walk-up opened (pinned) under a night sky: the camera by the view.
func _walkup(world: Node3D) -> void:
	var BC = load("res://scripts/world/core/bar_columns.gd")
	var FK = load("res://scripts/world/funfair/fair_kit.gd")
	var land := MeshInstance3D.new()
	var lm := PlaneMesh.new()
	lm.size = Vector2(400, 400)
	land.mesh = lm
	land.material_override = FK.paint(Color(0.2, 0.2, 0.22), 0.95, 0.0)
	land.position = Vector3(-200.0, 0.0, 0.0)
	world.add_child(land)
	var cols: Node3D = BC.new()
	cols.position = Vector3(-200.0, 0.0, 0.0)
	world.add_child(cols)
	cols.setup(Color("#7fd3ff"), func(_x, _z): return 0.0)
	var rows: Array = [{"wallet": "0x3333333333333333333333333333333333333333", "yue": "", "hypobar": BigInt.from_decimal("300"), "epibar": BigInt.from_decimal("1")}]
	for i in 11:
		rows.append({"wallet": "0x%040x" % (0x4000 + i), "yue": "", "hypobar": BigInt.from_decimal("10"), "epibar": BigInt.from_decimal("1")})
	cols.update_board(rows, 1, "")
	cols.pinned = true
	var it: Node3D = cols.open_tower("0x3333333333333333333333333333333333333333")
	var r: Node3D = it.get_parent()
	var p: Dictionary = it.plan
	var pw: float = p["pw"]
	var inner: float = float(p["levels"][1]["inner"])
	var hole: float = float(p["stair"]["hole_r"])
	_cam.fov = 70.0
	match _view:
		"walkup":
			it.hold_door = true
			_cam.global_position = r.to_global(Vector3(-4.0, 3.2, -pw * 0.5 - 9.0))
			_cam.look_at(r.to_global(Vector3(0.0, 5.0, 0.0)))
			_cam.fov = 60.0
		"walkup_in":
			it.preview_level = 0
			_cam.global_position = r.to_global(Vector3(-pw * 0.5 + 0.55, 1.95, -pw * 0.5 + 0.55))
			_cam.look_at(r.to_global(Vector3(0.6, 1.4, 0.4)))
			_cam.fov = 78.0
		"walkup_floor":
			it.preview_level = 2
			var y := float(p["levels"][2]["y"])
			_cam.global_position = r.to_global(Vector3(inner * 0.36, y + 1.7, -inner * 0.42))
			_cam.look_at(r.to_global(Vector3(-0.3, y + 0.6, 0.3)))
			_cam.fov = 78.0
		_:  # up the well from the first storey's way off
			it.preview_level = 1
			var y1 := float(p["levels"][1]["y"])
			_cam.global_position = r.to_global(Vector3(0.0, y1 + 1.6, -hole - 0.6))
			_cam.look_at(r.to_global(Vector3(0.0, y1 + 4.5, 0.2)))
	var lamp := OmniLight3D.new()  # the studio's sun is far off: a little moonlight round the tower
	lamp.position = r.to_global(Vector3(0.0, 14.0, -10.0)) - world.global_position
	lamp.omni_range = 40.0
	lamp.light_energy = 0.4
	world.add_child(lamp)


func _process(_delta: float) -> bool:
	if _cam == null:
		return false
	_frames += 1
	if _lift:
		_lift.call_to(0)  # hold the doors open (a render is slow; the dwell would close them)
	if _frames == 150:  # the doors are open (1.1 s) and the lights have settled
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(_out)
		print("saved ", _out)
		quit(0)
	return false
