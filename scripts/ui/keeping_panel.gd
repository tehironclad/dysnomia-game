class_name KeepingPanel
extends Control
## Your keeping lamps, open (WP 23.2; rules in KeepingLamps, reads in KeepingRead). `/lamps` in the chat bar, the Esc
## menu's You page, the identity card. Eight lamps, each with the block that lit it, how long ago, what lights it again
## and where that block comes from. A fading lamp costs nothing. Esc closes.

const W := 1100.0
const H := 600.0
const FLAME := Color("#f2b84b")
const EMBER := Color("#b3462c")

var read := {}       ## KeepingRead.read
var preview := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _head: Label
var _sum: Label
var _grid: GridContainer
var _status: Label


class Lamp extends Control:
	var glow := -1.0
	var state := "unread"

	func _init() -> void:
		custom_minimum_size = Vector2(64, 78)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 34)
		var base := Color(0.22, 0.24, 0.3)
		# the lamp's glass and its foot: always drawn
		draw_rect(Rect2(c.x - 14, 62, 28, 6), base)
		draw_line(Vector2(c.x, 56), Vector2(c.x, 62), base, 3.0)
		if state == "unread":
			draw_arc(c, 22, 0, TAU, 40, Color(0.5, 0.53, 0.6, 0.6), 2.0)
			draw_string(ThemeDB.fallback_font, c + Vector2(-7, 8), "—", HORIZONTAL_ALIGNMENT_CENTER, -1, 22, DeepFieldTheme.MUTED)
			return
		var g := maxf(glow, 0.0)
		var col := FLAME.lerp(EMBER, clampf((0.6 - g) / 0.5, 0.0, 1.0))
		for i in 5:  # the halo
			var r := 22.0 + 7.0 * (i + 1) * g
			draw_circle(c, r, Color(col, 0.07 * g))
		draw_circle(c, 22, Color(0.06, 0.06, 0.08))
		draw_arc(c, 22, 0, TAU, 40, Color(col, 0.35 + 0.65 * g) if g > 0 else Color(0.4, 0.42, 0.48), 2.0)
		if g > 0:
			var h := 6.0 + 22.0 * g  # the flame: taller the brighter
			var pts := PackedVector2Array([c + Vector2(0, -h * 0.7), c + Vector2(6 * (0.4 + g), h * 0.25), c + Vector2(0, h * 0.4),
				c + Vector2(-6 * (0.4 + g), h * 0.25)])
			draw_colored_polygon(pts, Color(col, 0.55 + 0.45 * g))
			draw_circle(c + Vector2(0, h * 0.12), 2.5 + 2.5 * g, Color(1, 0.95, 0.8, 0.5 + 0.5 * g))


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DeepFieldTheme.get_theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	var sb := DeepFieldTheme.panel_style(FLAME)
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(W, H)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_LEAD)
	v.add_child(_head)
	_sum = Label.new()
	_sum.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sum.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_sum)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_grid)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(W - 40, 0)
	v.add_child(_status)
	var bar := HBoxContainer.new()
	v.add_child(bar)
	var foot := Label.new()
	foot.theme_type_variation = "MutedLabel"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.text = "From Maria's work: eight care registers, kept by tending. Ours: the eight acts and the days (≈, from blocks). A lamp " \
		+ "fading takes nothing from you: no bar, token or level moves."
	bar.add_child(foot)
	var again := Button.new()
	again.text = "Read again"
	again.custom_minimum_size = Vector2(130, 34)
	again.pressed.connect(func(): _read(true))
	bar.add_child(again)
	var close_b := Button.new()
	close_b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	close_b.custom_minimum_size = Vector2(140, 34)
	close_b.pressed.connect(close)
	bar.add_child(close_b)


static func open_for(tree: SceneTree) -> KeepingPanel:
	var old := tree.root.get_node_or_null("KeepingLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "KeepingLayer"
	var p := KeepingPanel.new()
	layer.add_child(p)
	tree.root.add_child(layer)
	p.begin()
	return p


func begin() -> void:
	_mouse_before = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ChatInputGuard.suspend()
	read = KeepingRead.cached(Session.wallet)
	_refresh()
	_read(false)


## A tool's shot (PREVIEW): drawn from a given read, nothing read.
func show_state(p_read: Dictionary) -> void:
	preview = true
	read = p_read
	_refresh()


func _here() -> String:
	var feed: RoomFeed = ChatFeed.current
	return feed.qing if feed != null and feed.mode != "void" else ""


func _read(force: bool) -> void:
	if preview:
		return
	_status.text = "Reading the last ≈ 30 days of your moves from the chain, and this computer's own records…"
	var r: Dictionary = await KeepingRead.read(_here(), force)
	if not is_inside_tree():
		return
	if bool(r.get("ok", false)):
		read = r
		_status.text = ""
	else:
		_status.text = "Not read: %s" % String(r.get("error", "—"))
	_refresh()


func _refresh() -> void:
	_head.text = "YOUR KEEPING LAMPS%s" % ("  (PREVIEW)" if preview else "")
	var lr: Dictionary = read.get("lamps", {})
	if lr.is_empty():
		_sum.text = "Eight acts, each lamp lit by the block of your last one. They fade over days; tend them by playing." \
			+ ("" if Session.wallet != "" else "  Connect a wallet to read yours.")
	else:
		_sum.text = "%s  ·  read at block %s. A lamp burns a day, stays warm three, fades to embers by seven." % [
			KeepingLamps.line(lr), TokenFormat.group(str(int(lr["head"])))]
	for c in _grid.get_children():
		c.queue_free()
	var rows: Array = lr.get("lamps", []) if not lr.is_empty() else KeepingLamps.of({}, -1)["lamps"]
	for l in rows:
		_grid.add_child(_cell(l))


const WORDS := {"lit": "LIT", "warm": "WARM", "fading": "FADING", "embers": "EMBERS", "cold": "COLD", "unread": "—"}


func _cell(l: Dictionary) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.09, 0.9)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2((W - 40 - 36) / 4.0, 0)
	p.tooltip_text = "Where its block comes from: %s (%s)." % [l["source"], l["where"]] + \
		(("\ntx " + String(l["tx"])) if String(l["tx"]) != "" else "")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var lamp := Lamp.new()
	lamp.glow = float(l["glow"])
	lamp.state = String(l["state"])
	h.add_child(lamp)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := Label.new()
	n.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	n.text = String(l["name"])
	v.add_child(n)
	var s := Label.new()
	s.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	s.add_theme_color_override("font_color", FLAME if l["state"] in ["lit", "warm"] else (EMBER if l["state"] in ["fading", "embers"] else DeepFieldTheme.MUTED))
	s.text = WORDS.get(l["state"], "—")
	v.add_child(s)
	var t := Label.new()
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	t.theme_type_variation = "MutedLabel"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if l["state"] == "unread":
		t.text = "not read here\n" + String(l["verb"])
	else:
		t.text = String(l["text"]) + ("" if l["state"] == "lit" else "\n" + String(l["verb"]))
	v.add_child(t)
	return p


func close() -> void:
	ChatInputGuard.restore()
	Input.set_mouse_mode(_mouse_before)
	var layer := get_parent()
	if layer and layer.name == "KeepingLayer":
		layer.queue_free()
	else:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
