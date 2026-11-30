extends TestCase
## The Steward's lines (every one named in its README), day and night, the Settings pages.


func test_steward_lines_are_in_the_readme() -> void:
	var f := FileAccess.open("res://assets/audio/voices/steward/README.md", FileAccess.READ)
	check(f != null, "the Steward's README exists")
	if f == null:
		return
	var text := f.get_as_text()
	for id in VoiceLines.STEWARD:
		check(text.contains("`%s.ogg`" % id), "README names %s" % id)
		check(text.contains(String(VoiceLines.STEWARD[id])), "README has the words of %s" % id)
	for id in VoiceLines.IDLE_STEWARD:
		check(VoiceLines.STEWARD.has(id), "idle line %s exists" % id)
	eq(VoiceLines.text("steward", "greeting"), VoiceLines.STEWARD["greeting"])
	eq(VoiceLines.NAMES["steward"], "The Steward")


func test_night_follows_the_sun() -> void:
	near(DeepFieldSky.night_of(-0.2), 1.0, 1e-9, "the sun down: night")
	near(DeepFieldSky.night_of(0.0), 1.0, 1e-9, "on the horizon: still night")
	near(DeepFieldSky.night_of(0.165), 0.5, 1e-6, "half way up to a third: dusk")
	near(DeepFieldSky.night_of(0.5), 0.0, 1e-9, "high: day")


func test_settings_pages() -> void:
	var pages: Array = load("res://scripts/ui/settings_menu.gd").PAGES
	check(pages.has("Graphics") and pages.has("About") and pages.has("Controls"), "the pages")
	eq(pages.size(), 6)
