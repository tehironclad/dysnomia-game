extends TestCase
## Her embryo at the Core (CoreEmbryo): the kingdom her rule picks from the pins, the stage from the tier (her 16/64/144/256
## balls), the plate, "—" when nothing was read. No network.


func test_her_kingdoms() -> void:
	eq(CoreEmbryo.kingdom_of({"rotor": 60, "stator": 12}), "animal", "the rotor leads (her ~75%)")
	eq(CoreEmbryo.kingdom_of({"rotor": 10, "stator": 60}), "plant", "the stator leads (her ~80%)")
	eq(CoreEmbryo.kingdom_of({"rotor": 36, "stator": 36}), "fungus", "the bridge, 50/50")
	eq(CoreEmbryo.kingdom_of({"rotor": 0, "stator": 0}), "", "nothing lit: no organism, never a guess")
	eq(CoreEmbryo.kingdom_of({}), "")


func test_stages_follow_her_balls() -> void:
	eq(CoreEmbryo.stage_of(0), -1, "no balls before Outpost")
	eq(CoreEmbryo.stage_of(1), 0)
	eq(CoreEmbryo.stage_of(4), 3)
	eq(CoreEmbryo.stage_of(5), 3, "Capital stays her adult")
	for t in range(1, 5):
		eq(DevelopmentSite.BALLS[t] * DevelopmentSite.BALLS[t], CoreEmbryo.BALLS[CoreEmbryo.stage_of(t)], "her %d balls are the plaza's grid" % CoreEmbryo.BALLS[CoreEmbryo.stage_of(t)])


func test_plate() -> void:
	var t := CoreEmbryo.plate_text("animal", 1, {"rotor": 60, "stator": 12})
	check(t.contains("ANIMAL (rotor 60 : stator 12)") and t.contains("stage 2 of 4 · 64 balls") and t.contains("Andrias"), t)
	check(t.contains("Jōki Chōatsu-ben + Rlangs-shugs"), "her guides for stage 1")
	check(CoreEmbryo.plate_text("", 2, {}).contains("kingdom: —"), "unread")
	check(CoreEmbryo.plate_text("plant", -1, {"rotor": 1, "stator": 9}).contains("begins at Outpost"), "before the balls")


func test_clear_of_the_plaza() -> void:
	var a := CoreEmbryo.AT
	check(a.length() < 23.4 and a.length() > 11.5, "on the die paddle, outside the room and pylons")
	for w in [210.0, 270.0, 330.0]:
		check(a.distance_to(Vector2(cos(deg_to_rad(w)), sin(deg_to_rad(w))) * 17.0) > 6.0, "clear of the well at %d°" % int(w))
	check(a.distance_to(Vector2(0, -11.5)) > 12.0, "clear of the World plinth")
