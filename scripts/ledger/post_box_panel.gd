class_name PostBoxPanel
extends VBoxContainer
## Your box opened (WP 20.10, LEARNINGS §126; rules in PostBoxes): its letters, each with its block (or "the bell" for a
## note from the game server or this computer), newest first; a click goes where the letter points (Alerts.go: the room's
## history at the line, the QING, where to keep a gift). Nothing is read again, nothing is sent, nothing is marked read.

const W := 640.0

signal letter_picked(go: Dictionary)

var model: Dictionary = {}
var _head: Label
var _status: Label
var _list: VBoxContainer


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 8)
	custom_minimum_size = Vector2(W, 0)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	_head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	add_child(_head)
	_status = _muted("")
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(W, 300)
	add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)
	add_child(HSeparator.new())
	_muted("From Maria's work: HOUDINI MAIL 0x0770, 704 boxes in 11 strata of 64, 768 registered, 64/704 delivered (the repro proof, "
		+ "Appendix A1). Ours: your box is your wallet mod 704; its letters are the away card's (read from the chain, each "
		+ "with its block) and the unread notes under the bell. Other players' boxes stay dark: their mail is theirs.")


func _muted(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W, 0)
	l.text = t
	add_child(l)
	return l


func show_model(m: Dictionary) -> void:
	model = m
	for c in _list.get_children():
		c.queue_free()
	var box := int(m.get("box", -1))
	_head.text = "YOUR BOX · %s" % PostBoxes.label(box) if box >= 0 else "YOUR BOX · —"
	_status.text = PostBoxes.status_line(m)
	var letters: Array = m.get("letters", [])
	if letters.is_empty():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(W - 20, 0)
		match String(m.get("state", "unread")):
			"quiet": l.text = "No letters: nothing for you since your last visit, and nothing unread under the bell."
			"first": l.text = "No letters yet: this is your first visit on this computer, so there is nothing to compare with."
			"reading": l.text = "Reading what came since your last visit…"
			_: l.text = "—"
		_list.add_child(l)
		return
	for le in letters:
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
		b.custom_minimum_size = Vector2(W - 20, 30)
		b.text = "✉  " + PostBoxes.letter_line(le)
		b.tooltip_text = String(le.get("sub", ""))
		var go: Dictionary = le.get("go", {})
		b.disabled = String(go.get("to", "")) == ""
		b.pressed.connect(func(): letter_picked.emit(go))
		_list.add_child(b)
		var sub := String(le.get("sub", ""))
		if sub != "":
			var sl := Label.new()
			sl.theme_type_variation = "MutedLabel"
			sl.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			sl.clip_text = true
			sl.custom_minimum_size = Vector2(W - 40, 0)
			sl.text = "     " + sub
			_list.add_child(sl)
	if int(m.get("more", 0)) > 0:
		_list.add_child(_line("… and %d more under the bell and on the away card" % int(m["more"])))


func _line(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.text = t
	return l


## The overlay (dim, the panel in a card, Close / Esc), on `host` (a place's panel layer) or the root.
static func open_on(host: Node, m: Dictionary) -> PostBoxPanel:
	var old := host.get_node_or_null("PostBoxLayer")
	if old:
		old.free()
	var layer := Control.new()
	layer.name = "PostBoxLayer"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var card := PanelContainer.new()
	card.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#e7c36b"))
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.97)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var p := PostBoxPanel.new()
	v.add_child(p)
	var b := Button.new()
	b.name = "Close"
	b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func(): layer.queue_free())
	v.add_child(b)
	host.add_child(layer)
	p.show_model(m)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	return p
