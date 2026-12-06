extends TestCase
## Base jumping starts by itself only off something you stood on (BaseJump.ledge_drop), never from the fall of your own
## jumps: three low-gravity jumps from the ground reach ~30 m, and the fall back once opened the jump mode by itself.


func test_own_jumps_are_not_a_base_jump() -> void:
	# Jumped from the ground at 16 m (the Core plain), the ground under you still at 16 m: no drop off a ledge.
	check(BaseJump.ledge_drop(16.0, 16.0) < LandmarkPlan.JUMP_MIN_M, "a jump from the ground")
	check(BaseJump.ledge_drop(16.0, 15.0) < LandmarkPlan.JUMP_MIN_M, "a jump down a slope")
	check(BaseJump.ledge_drop(-1.0e9, 16.0) < LandmarkPlan.JUMP_MIN_M, "never stood anywhere yet")


func test_a_drop_off_a_ledge_is() -> void:
	# Stood on a 48 m tower's roof on the 16 m plain, stepped off: a 48 m drop.
	check(BaseJump.ledge_drop(64.0, 16.0) >= LandmarkPlan.JUMP_MIN_M, "off a tower top")
	check(BaseJump.ledge_drop(16.0 + LandmarkPlan.JUMP_MIN_M, 16.0) >= LandmarkPlan.JUMP_MIN_M, "exactly the least drop")
