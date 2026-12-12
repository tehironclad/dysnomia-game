extends TestCase
## WP 26.3: the engine house you walk into: the run inside is EnginePanel's (EngineSim), drawn by the house.


func test_the_room_draws_a_run() -> void:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)  # global transforms need the tree
	var house := EngineHouse.new()
	root.add_child(house)
	var flat := func(_x, _z): return 0.0
	var core := Node3D.new()
	root.add_child(core)
	house.build({"address": "0x" + "1".repeat(40), "entropy": "123456789"}, core, flat, flat)
	var sim := EngineSim.new(house.engine_i, 7)
	for i in 120:
		EnginePanel.steady_hand(sim)
		sim.step()
	house.show_sim(sim)
	check(house.get("_water").scale.y > 0.0, "the sight glass shows the head")
	check(String(house.get("_work_l").text).contains(TokenFormat.group(str(sim.score()))), "the work board says the run's work")
	check(String(house.get("_stand_l").text).begins_with("THROTTLE %d" % sim.throttle))
	house.show_sim(null)
	var v := house.room_view()
	check(v.origin.z > 2.0, "the camera stands inside the door")
	root.free()
