extends TestCase
## The first hour (WP 13.12, spine §4): the extras stay hidden until your first card (a Su), an hour of play, or
## "Show everything"; once over it stays over; F4 and F8 are the first hour and never hidden.


func test_what_ends_it() -> void:
	check(not FirstHour.over_for({"card": null, "played_s": 0.0}), "a new player")
	check(not FirstHour.over_for({"card": false, "played_s": 59 * 60.0}), "no card, 59 minutes")
	check(FirstHour.over_for({"card": true}), "the first card")
	check(FirstHour.over_for({"card": false, "played_s": FirstHour.MINUTES * 60.0}), "an hour")
	check(FirstHour.over_for({"skip": true}), "Show everything")
	check(FirstHour.over_for({"kept": true}), "over once, over for good")
	check(FirstHour.over_for({"tool": true}), "tool runs see everything")


func test_what_it_hides() -> void:
	for a in FirstHour.HIDDEN:
		check(not FirstHour.allows_for(a, false), "%s hidden" % a)
		check(FirstHour.allows_for(a, true), "%s shown after" % a)
		check(InputMap.has_action(a), "%s is a real action" % a)
	for a in ["levels", "journey", "controls_help", "settings", "chat", "interact"]:
		check(FirstHour.allows_for(a, false), "%s is never hidden" % a)
	check(FirstHour.hint("report_card", "F9").contains("one Su"), "says when, in plain words")
	var rows := ControlsHelp.rows(FirstHour.HIDDEN)
	eq(rows.size(), ControlsHelp.rows().size() - FirstHour.HIDDEN.size(), "the F1 list leaves them out")


func test_play_time_is_kept() -> void:
	FirstHour.path = "user://test_first_hour.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FirstHour.path))
	FirstHour.reset_cache()
	eq(FirstHour.played(), 0.0)
	FirstHour.reset_cache()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FirstHour.path))
	FirstHour.path = FirstHour.FILE
