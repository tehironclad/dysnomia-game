class_name ScheuchzerLamps
extends PanelContainer
## Cardinal Scheuchzer's four lamps over the screen while a write is in hand (Ledger; Scheuchzer holds the rules): one
## lamp per guardian in her order (water-level pulsator, steam valve, core regenerator, constitution mirror = simulate,
## sign, receipt, re-read), his small red head, and his line (calm, the step in hand, or her threat's name and meaning).
## Shown wherever the player pays or posts; it fades out a few seconds after the write ends.

const RED := Color("#b3122e")  ## cardinal red
const LIT := Color("#ffd36b")
const DIM := Color(1, 1, 1, 0.16)
const THREAT := Color("#ff4f6d")
const SHOW_AFTER_S := 9.0

var _rec := {}
var _left := 0.0
var _title: Label
var _line: Label
var _lamps: Control
var _strip: Label  ## the turn in seven parts (TurnStrip, WP 13.5): who · where · pays · verb ▸ block · fire · write-back


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color(RED, 0.55))
	sb.bg_color = Color(0.03, 0.01, 0.02, 0.88)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(560, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	_title = Label.new()
	_title.theme_type_variation = "DisplayLabel"
	_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_title.add_theme_color_override("font_color", Color("#ffb3c0"))
	col.add_child(_title)
	_strip = Label.new()
	_strip.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_strip.add_theme_color_override("font_color", Color("#ffe2a8"))
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.text_direction = Control.TEXT_DIRECTION_LTR
	_strip.custom_minimum_size = Vector2(540, 0)
	col.add_child(_strip)
	_lamps = Control.new()
	_lamps.custom_minimum_size = Vector2(540, 58)
	_lamps.draw.connect(_draw_lamps)
	col.add_child(_lamps)
	_line = Label.new()
	_line.theme_type_variation = "MutedLabel"
	_line.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(540, 0)
	col.add_child(_line)
	visible = false


## A record changed (Ledger): show it, and keep it up a while after it ends.
func show_record(rec: Dictionary) -> void:
	_rec = rec
	var done := bool(rec.get("done", false))
	_left = SHOW_AFTER_S if done else 1e9
	visible = true
	modulate.a = 1.0
	_title.text = "CARDINAL SCHEUCHZER · %s%s" % ["PREVIEW · " if bool(rec.get("preview", false)) else "", String(rec.get("label", "a write")).left(60)]  # names as written (LEARNINGS §66)
	var t := String(rec.get("threat", ""))
	_line.text = Scheuchzer.line_of(rec)
	var parts := TurnStrip.parts(rec, _who(), _where(), Scheuchzer.lamps_of(rec), t)
	_strip.text = TurnStrip.line(parts) + ("   DONE" if TurnStrip.done(parts) else "")
	_line.add_theme_color_override("font_color", THREAT if t != "" else Color(1, 1, 1, 0.82))
	tooltip_text = _tooltip()
	_lamps.queue_redraw()


## Part 1, who: your LAU's username as written, else the short wallet.
func _who() -> String:
	var ps = Session.player
	if ps != null and String(ps.username) != "":
		return String(ps.username)
	return AccessGates.short(String(Session.wallet)) if String(Session.wallet) != "" else ""


## Part 2, where: this QING (the territory or the place's room).
func _where() -> String:
	var q := String(GameManager.territory_address)
	return String(Registry.get_territory(q).get("name", "")) if q != "" else ""


func _process(delta: float) -> void:
	if not visible or _left > 1e8:
		return
	_left -= delta
	modulate.a = clampf(_left, 0.0, 1.0)
	if _left <= 0.0:
		visible = false


func _draw_lamps() -> void:
	var w := _lamps.size.x
	var lit := Scheuchzer.lamps_of(_rec)
	var threat := String(_rec.get("threat", "")) != ""
	var font := get_theme_default_font()
	# His head: a broad flat salamander head in cardinal red, two small eyes (calm: open; a threat: wide and bright).
	var hc := Vector2(30, 26)
	_lamps.draw_colored_polygon(PackedVector2Array([hc + Vector2(-24, 4), hc + Vector2(-14, -12), hc + Vector2(14, -12),
		hc + Vector2(24, 4), hc + Vector2(12, 14), hc + Vector2(-12, 14)]), RED)
	for sx in [-1.0, 1.0]:
		_lamps.draw_circle(hc + Vector2(sx * 9.0, -4.0), 3.6 if threat else 2.6, THREAT.lightened(0.4) if threat else Color(1, 0.9, 0.7))
	# The four lamps, her guardians in order.
	var x0 := 70.0
	var step := (w - x0 - 10.0) / 4.0
	for i in 4:
		var c := Vector2(x0 + step * (i + 0.5), 20)
		var on := i < lit
		var col := LIT if on else DIM
		if threat and i == lit:
			col = THREAT
		if on or (threat and i == lit):
			_lamps.draw_circle(c, 15.0, Color(col, 0.18))
		_lamps.draw_circle(c, 9.0, col)
		_lamps.draw_arc(c, 11.0, 0, TAU, 24, Color(col, 0.6), 1.5, true)
		var g: Dictionary = Scheuchzer.GUARDIANS[i]
		var word := String(g["word"])
		var fs := DeepFieldTheme.FS_MIN
		var tw := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_lamps.draw_string(font, Vector2(c.x - tw * 0.5, 54), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, 1.0) if on else Color(1, 1, 1, 0.45))
		if i < 3:
			_lamps.draw_line(c + Vector2(13, 0), c + Vector2(step - 13, 0), Color(LIT, 0.5) if i + 1 < lit else DIM, 2.0)


func _tooltip() -> String:
	var rows := PackedStringArray()
	for g in Scheuchzer.GUARDIANS:
		rows.append("%s %s (%s): %s" % [g["jp"], g["name"], g["gloss"], g["word"]])
	return ("Cardinal Scheuchzer's four guardians, in her order (The QFNs Book, vol III): each lamp is one of the game's steps " +
		"for every write.\n%s\nA failure takes her threat's name (vol I §IV); which threat is which failure is ours.\n%s") % [
		"\n".join(rows), String(_rec.get("message", ""))]
