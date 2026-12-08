class_name MeetingCard
extends PanelContainer
## WP 15.2: the meetings called in your rooms (Alerts.meetings_now: room lines naming a future block), soonest first,
## each with "Go" (warp to that QING). Hidden when there are none. On the front door's right column. The time is an
## estimate ("≈", 10 s a block); the block is the fact.

const EVERY_S := 5.0

var _box: VBoxContainer
var _t := 0.0
var _last := ""


func _ready() -> void:
	name = "MeetingCard"
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	var k := Label.new()
	k.text = "MEETINGS"
	k.theme_type_variation = "MutedLabel"
	k.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	k.add_theme_color_override("font_color", Color("#b8f28a"))
	v.add_child(k)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	v.add_child(_box)
	var foot := Label.new()
	foot.text = "Called in your rooms by a line naming a block. Call one: /meet in 30 … in a room's chat bar."
	foot.theme_type_variation = "MutedLabel"
	foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(foot)
	Alerts.meetings_changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t >= EVERY_S:
		_t = 0.0
		refresh()


func refresh() -> void:
	var ms: Array = Alerts.meetings_now()
	var head := Chain.head_block
	var sig := "%d|%s" % [head / 6, ",".join(ms.map(func(m): return String(m["key"])))]  # redraw about once a minute
	if sig == _last:
		return
	_last = sig
	for c in _box.get_children():
		c.queue_free()
	visible = not ms.is_empty()
	for m in ms:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_box.add_child(row)
		var l := Label.new()
		l.text = Meeting.row_text(m, String(m["place"]), head)
		l.theme_type_variation = "MonoLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.tooltip_text = "Called by %s at block %s (tx %s)" % [m["by"], TokenFormat.group(str(int(m["posted"]))), NetProto.short_wallet(String(m["tx"])) if String(m["tx"]) != "" else "—"]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(l)
		var go := Button.new()
		go.text = "Go"
		go.tooltip_text = "Travel to %s" % m["place"]
		var q := String(m["qing"])
		go.pressed.connect(func(): Alerts.go({"to": "qing", "qing": q}))
		row.add_child(go)
