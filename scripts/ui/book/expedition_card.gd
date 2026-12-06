class_name ExpeditionCard
extends PanelContainer
## "Today's expeditions" on the front door (Expeditions, LEARNINGS §62), under the daily challenge: the day's three tasks
## (the same for everyone, from the chain's first block of the UTC day; "—" until it is read), what you have done today,
## your streak, the time left, and a button that opens her Specimen Book on its Today page (where each task's territories
## are, with warps). Reads only the seed block and your own log.

var _kicker: Label
var _tasks: Label
var _t := 0.0


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#c9b6ff"))
	sb.bg_color.a = 0.94  # solid, as the column's other cards: the globe never shows through the words
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)
	tooltip_text = "Three tasks a UTC day from her Specimen Book, the same three for everyone (picked by the first PulseChain block after 00:00 UTC). Done by going there today; days in a row are your streak."
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_kicker = Label.new()
	_kicker.theme_type_variation = "MutedLabel"
	_kicker.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_kicker.add_theme_color_override("font_color", Color("#c9b6ff"))
	_kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_kicker)
	_tasks = Label.new()
	_tasks.theme_type_variation = "MonoLabel"
	_tasks.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_tasks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tasks.custom_minimum_size = Vector2(300, 0)
	v.add_child(_tasks)
	var b := Button.new()
	b.text = "Book  ▸"
	b.tooltip_text = "Her Specimen Book on today's page: where each task is found, with warps (%s in a territory)" % ControlsHelp.key_of("specimen_book")
	b.custom_minimum_size = Vector2(96, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): SpecimenBookPanel.open(get_tree().root))
	h.add_child(b)
	refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t >= 5.0:
		_t = 0.0
		refresh()


func refresh() -> void:
	var s = get_node_or_null("/root/Session") if is_inside_tree() else null
	var ex := Expeditions.today(String(s.get("wallet")) if s != null else "")
	if ex.state != "ok":
		_kicker.text = "◆ TODAY'S EXPEDITIONS"
		_tasks.text = "From the first PulseChain block after 00:00 UTC: %s" % ("not read (—)" if ex.state == "failed" else "reading it…")
		if ex.state == "checking" and is_inside_tree():
			_ask(String(ex.day))
		return
	var done: Dictionary = ex.done
	var lines := PackedStringArray()
	for t in ex.tasks:
		lines.append("%s %s" % ["✓" if done.has(String(t.id)) else "◆", String(t.title)])
	var st := int(ex.streak)
	_kicker.text = "◆ TODAY'S EXPEDITIONS · %d/%d%s · %s" % [done.size(), (ex.tasks as Array).size(),
		(" · a %d-day streak" % st) if st > 0 else "", String(ex.left_text)]
	_tasks.text = "\n".join(lines)


var _asked := false


func _ask(day: String) -> void:
	if _asked:
		return
	_asked = true
	await DailySeed.find(day)
	if is_inside_tree():
		refresh()
