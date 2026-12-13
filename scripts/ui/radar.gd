class_name Radar
extends Control
## The radar (WP 12.2, 2026-12-05): a toggle (the `radar` key cycles off → here → Dysnomia → off).
##   HERE      this QING from above, turning with your view: its border (724 m), the Core, you at the centre, and every
##             other player the game server says is in this territory (RemotePlayer), clamped to the rim past range.
##   DYSNOMIA  the moon centred on this QING (its lat/lon, an orthographic view): a dot for every QING with players
##             online now, sized by how many, the busiest named underneath.
## Presence is the game server's (off chain): "online now". With no server, HERE says so and shows only you, and DYSNOMIA
## shows the QINGs whose rooms spoke on chain in ≈ 7 days instead (The Wire, WP 20.2; ice dots sized by lines; "—" unread).

const SIZE := 208.0
const RANGE_M := 380.0          ## HERE: the rim's distance from you
const HALF_M := 362.0           ## half a territory (JuliaHeightfield.SIZE_M / 2)
const INFO_EVERY_S := 10.0
const MODES := ["off", "here", "dysnomia"]
const CFG := "user://radar.cfg"

var mode := "here"  ## on by default (the player's ask): the radar is seen before anyone knows its key
var qing := ""
var _info_t := 0.0
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIZE, SIZE + 44)
	size = custom_minimum_size
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -SIZE - 24
	offset_right = -24
	offset_top = -SIZE - 44 - 64
	offset_bottom = -64
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		mode = String(c.get_value("radar", "mode", "here"))
	if not FirstHour.radar_modes(MODES).has(mode):
		mode = "here"  # the whole-moon mode comes after the first hour (FirstHour)
	visible = mode != "off"


func cycle() -> void:
	var modes := FirstHour.radar_modes(MODES)  # no whole-moon mode in the first hour
	mode = modes[(modes.find(mode) + 1) % modes.size()]
	visible = mode != "off"
	var c := ConfigFile.new()
	c.set_value("radar", "mode", mode)
	c.save(CFG)
	if mode == "dysnomia":
		Net.ask_info()
		if not Net.is_online():
			WireRead.read()  # no server: the QINGs that spoke on chain (The Wire, WP 20.2)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	if mode == "dysnomia":
		if not Net.is_online() and WireRead.cached().is_empty():
			WireRead.read()  # the first look offline (it reads once; a running read is not started again)
		_info_t += delta
		if _info_t > INFO_EVERY_S:
			_info_t = 0.0
			Net.ask_info()
			if not Net.is_online() and not WireRead.fresh():
				WireRead.read()
	queue_redraw()


func _draw() -> void:
	if _font == null:
		_font = DeepFieldTheme.get_theme().default_font
	var c := Vector2(SIZE, SIZE) * 0.5
	var r := SIZE * 0.5 - 4.0
	draw_circle(c, r + 3.0, Color(0.03, 0.02, 0.07, 0.82))
	draw_arc(c, r, 0.0, TAU, 72, Color("#c9b8ea", 0.55), 1.5, true)
	draw_arc(c, r * 0.5, 0.0, TAU, 48, Color("#c9b8ea", 0.15), 1.0, true)
	if mode == "here":
		_draw_here(c, r)
	elif mode == "dysnomia":
		_draw_dysnomia(c, r)


func _me() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


## The view's heading: the camera's forward on the ground (north = −Z), so "up" on the radar is where you look.
func _yaw() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var f := -cam.global_transform.basis.z
	return atan2(f.x, -f.z)


func _to_radar(c: Vector2, r: float, rel: Vector2, yaw: float, range_m: float) -> Vector2:
	var p := rel.rotated(-yaw) / range_m * r
	return c + p


func _draw_here(c: Vector2, r: float) -> void:
	var me := _me()
	var yaw := _yaw()
	var at := Vector2(me.global_position.x, me.global_position.z) if me else Vector2.ZERO
	# the territory's border and the Core
	var corners := [Vector2(-HALF_M, -HALF_M), Vector2(HALF_M, -HALF_M), Vector2(HALF_M, HALF_M), Vector2(-HALF_M, HALF_M)]
	var pts := PackedVector2Array()
	for k in corners:
		pts.append(_clamp_r(c, r, _to_radar(c, r, (k as Vector2) - at, yaw, RANGE_M)))
	pts.append(pts[0])
	draw_polyline(pts, Color("#f472b6", 0.45), 1.2, true)
	var core := _to_radar(c, r, -at, yaw, RANGE_M)
	if core.distance_to(c) <= r:
		draw_circle(core, 4.0, Color("#0adbfa", 0.85))
	# north
	var n := _clamp_r(c, r - 9.0, _to_radar(c, r, Vector2(0, -RANGE_M * 4.0), yaw, RANGE_M))
	_text("N", n + Vector2(-4, 5), Color("#c9b8ea"), DeepFieldTheme.FS_CAPTION)
	# others in this territory (the game server's room)
	var others := get_tree().get_nodes_in_group("remote_player")
	for o in others:
		var p3 := (o as Node3D).global_position
		var q := _to_radar(c, r, Vector2(p3.x, p3.z) - at, yaw, RANGE_M)
		var edge := q.distance_to(c) > r - 3.0
		q = _clamp_r(c, r - 3.0, q)
		draw_circle(q, 3.5 if edge else 4.5, Color("#64e3a8", 0.65 if edge else 1.0))
	# you
	var tri := PackedVector2Array([c + Vector2(0, -8), c + Vector2(5.5, 6), c + Vector2(-5.5, 6)])
	draw_colored_polygon(tri, Color("#f9a8d4"))
	var online := Net.is_online()
	_caption("HERE · %s" % (("%d other%s online" % [others.size(), "" if others.size() == 1 else "s"]) if online else "offline: only you"),
		"%s radar · %d m" % [ControlsHelp.key_of("radar"), int(RANGE_M)])


func _draw_dysnomia(c: Vector2, r: float) -> void:
	var here: Dictionary = Registry.get_territory(qing) if qing != "" else {}
	var lat0 := deg_to_rad(float(here.get("lat", 0.0)))
	var lon0 := deg_to_rad(float(here.get("lon", 0.0)))
	draw_circle(c, r, Color("#2e1065", 0.25))
	var counts := {}
	var wire := {} if Net.is_online() else WireRead.cached()  # offline: room lines in ≈ 7 days stand in for players
	for row in wire.get("rows", []) if bool(wire.get("ok", false)) else []:
		counts[String(row["qing"])] = int(row["lines"])
	for row in Net.room_counts():
		var room := String(row.get("room", "")).to_lower()
		var addr := room.split("/")[0]
		if Registry.get_territory(addr).is_empty():
			continue
		counts[addr] = int(counts.get(addr, 0)) + int(row.get("players", 0))
	var busiest: Array = counts.keys()
	busiest.sort_custom(func(a, b): return int(counts[a]) > int(counts[b]))
	for addr in busiest:
		var t: Dictionary = Registry.get_territory(addr)
		if not t.has("lat"):
			continue
		var lat := deg_to_rad(float(t["lat"]))
		var lon := deg_to_rad(float(t["lon"]))
		# orthographic projection centred on this QING: the near side of the moon
		var cosc := sin(lat0) * sin(lat) + cos(lat0) * cos(lat) * cos(lon - lon0)
		var x := cos(lat) * sin(lon - lon0)
		var y := cos(lat0) * sin(lat) - sin(lat0) * cos(lat) * cos(lon - lon0)
		var p := c + Vector2(x, -y) * r
		var far := cosc < 0.0
		if far:
			p = _clamp_r(c, r - 3.0, c + Vector2(x, -y).normalized() * r)
		var n := int(counts[addr])
		var dot := Color("#9ad8ff") if not wire.is_empty() else Color("#64e3a8")  # ice: room lines (chain); green: players (server)
		draw_circle(p, clampf(3.0 + n * 1.2, 3.0, 9.0), Color(dot, 0.45 if far else 0.95))
		if addr == qing:
			draw_arc(p, 10.0, 0.0, TAU, 24, Color("#f9a8d4"), 1.5, true)
	draw_arc(c, 6.0, 0.0, TAU, 24, Color("#f9a8d4", 0.9), 1.5, true)
	var total := 0
	for k in counts:
		total += int(counts[k])
	var top: PackedStringArray = []
	for addr in busiest.slice(0, 3):
		top.append("%s %d" % [String(Registry.get_territory(addr).get("name", "")).trim_suffix(" QING"), int(counts[addr])])
	if not Net.is_online():
		if wire.is_empty():
			_caption("DYSNOMIA · offline", "%s · room lines…" % ControlsHelp.key_of("radar"))
		elif not bool(wire.get("ok", false)):
			_caption("DYSNOMIA · offline", "%s · room lines —" % ControlsHelp.key_of("radar"))
		else:
			_caption("DYSNOMIA · %d spoke · 7 d" % counts.size(),
				("lines: " + " · ".join(top)) if not top.is_empty() else "no room line on chain in ≈ 7 days")
	else:
		_caption("DYSNOMIA · %d in %d QING%s" % [total, counts.size(), "" if counts.size() == 1 else "s"],
			(" · ".join(top)) if not top.is_empty() else "nobody else online right now")


func _clamp_r(c: Vector2, r: float, p: Vector2) -> Vector2:
	var d := p - c
	return c + d.limit_length(r)


func _caption(a: String, b: String) -> void:
	_text(a, Vector2(0, SIZE + 16), Color("#f5f1fe"), DeepFieldTheme.FS_CAPTION, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(b, Vector2(0, SIZE + 34), Color("#b9b5cb"), DeepFieldTheme.FS_CAPTION, HORIZONTAL_ALIGNMENT_RIGHT)


## Captions sit right-aligned inside the radar's width (it stands at the screen's right edge); longer text is cut with "…".
func _text(s: String, at: Vector2, col: Color, fs: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if _font == null:
		return
	var t := s
	while t.length() > 4 and _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > SIZE:
		t = t.left(t.length() - 2) + "…"
		t = t.replace("……", "…")
	draw_string_outline(_font, at, t, align, SIZE, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(_font, at, t, align, SIZE, fs, col)
