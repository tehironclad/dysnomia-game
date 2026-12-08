extends TestCase
## Light you can feel (WP 15.9): the regolith's micro-detail and the sun's streak are High and Ultra only, and the streak
## is Forward+ only.


func test_the_streak_needs_forward_plus_at_high() -> void:
	check(SunStreak.wanted("forward_plus", 3) and SunStreak.wanted("forward_plus", 4), "High and Ultra on Forward+")
	check(not SunStreak.wanted("forward_plus", 2), "not at Medium")
	check(not SunStreak.wanted("gl_compatibility", 4), "never on Compatibility")
	check(not SunStreak.wanted("mobile", 4), "nor on Mobile")


func test_micro_detail_only_at_high_and_ultra() -> void:
	for i in Config.QUALITY_PRESETS.size():
		eq(float(Config.QUALITY_PRESETS[i].get("micro", 0.0)) > 0.0, i >= 3, "level %d" % i)
