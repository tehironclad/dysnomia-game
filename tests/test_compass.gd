extends TestCase
## The compass strip's pure maths and the pause menu's rows.


func test_headings() -> void:
	near(CompassStrip.heading_of(Vector2(0, -1)), 0.0, 1e-6, "north is -Z")
	near(CompassStrip.heading_of(Vector2(1, 0)), 90.0, 1e-6, "east is +X")
	near(CompassStrip.heading_of(Vector2(0, 1)), 180.0, 1e-6, "south")
	near(CompassStrip.heading_of(Vector2(-1, 0)), 270.0, 1e-6, "west")
	near(CompassStrip.bearing(Vector2(10, 10), Vector2(10, -40)), 0.0, 1e-6, "due north of me")


func test_strip_x() -> void:
	near(CompassStrip.x_of(0.0, 0.0, 560.0), 280.0, 1e-6, "ahead is the centre")
	near(CompassStrip.x_of(45.0, 0.0, 560.0), 280.0 + 140.0, 1e-6, "45° right is a quarter strip right")
	near(CompassStrip.x_of(350.0, 0.0, 560.0), 280.0 - 560.0 / 18.0, 1e-6, "10° left wraps")
	eq(CompassStrip.x_of(180.0, 0.0, 560.0), -1.0, "behind is off the strip")
	near(CompassStrip.x_of(10.0, 350.0, 560.0), 280.0 + 560.0 / 9.0, 1e-6, "across north")


func test_layout_drops_overlaps_nearest_first() -> void:
	var places := [{"name": "FAR", "at": Vector2(0, -300)}, {"name": "NEAR", "at": Vector2(2, -40)}, {"name": "EAST", "at": Vector2(120, 0)}]
	var rows := CompassStrip.layout(places, Vector2.ZERO, 0.0, 560.0, 150.0)
	eq(rows.size(), 2, "the two on one bearing collapse to the nearest, east stays")
	eq(rows[0]["name"], "NEAR")
	eq(rows[1]["name"], "EAST")
	check(String(rows[0]["text"]).ends_with("40 m"), "distance in metres: %s" % rows[0]["text"])
	eq(CompassStrip.fmt_m(1460.0), "1.5 km")


func test_pause_rows_name_their_keys() -> void:
	for r in PauseMenu.ROWS:
		var action := String(PauseMenu.ROWS[r][1])
		check(action == "" or InputMap.has_action(action), "row %s names a real action" % r)
	eq(PauseMenu._key_for("ui_cancel"), "Esc")
	eq(PauseMenu._key_for("open_field"), ControlsHelp.key_of("open_field"))
	check(HudLayout.slots().has("compass"), "the HUD grid has a compass slot")


func test_click_hits_a_drawn_label() -> void:
	var drawn := [{"name": "CORE", "at": Vector2.ZERO, "x0": 100.0, "x1": 180.0}, {"name": "FAIR", "at": Vector2(0, 112), "x0": 300.0, "x1": 400.0}]
	eq(CompassStrip.hit(drawn, 150.0)["name"], "CORE")
	eq(CompassStrip.hit(drawn, 399.0)["name"], "FAIR")
	eq(CompassStrip.hit(drawn, 250.0), {}, "between labels: nothing")
	eq(CompassStrip.hit([], 10.0), {})
