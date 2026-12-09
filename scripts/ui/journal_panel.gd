class_name JournalPanel
extends VBoxContainer
## Your journal (WP 20.14, LEARNINGS §120): every line your contracts wrote about you, newest first, each with its block
## and tx (JournalRead: your SHIO's LogEvent lines), and one move: write a line of your own (SHIO.Log(your Soul, your
## Aura, line)). Two clicks; the first says it is public for good. simulate → sign → receipt (the line in your SHIO's log)
## → read again. Opened by the identity card's "Journal…" and "/journal" (or "> journal") in the chat bar.

const ROWS_H := 330.0

var preview := false  ## a tool's shot: nothing read, nothing sent
var _read: Dictionary = {}
var _head: Label
var _list: VBoxContainer
var _edit: LineEdit
var _write: Button
var _status: Label
var _busy := false
var _armed := ""


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	add_theme_constant_override("separation", 8)
	custom_minimum_size = Vector2(620, 0)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	title.text = "YOUR JOURNAL"
	add_child(title)
	_head = _muted("")
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(620, ROWS_H)
	add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)
	add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = "a line of your own (public, for good)"
	_edit.max_length = Journal.MAX_BYTES
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.text_changed.connect(func(_t): _disarm())
	row.add_child(_edit)
	_write = Button.new()
	_write.text = "Write it"
	_write.custom_minimum_size = Vector2(150, 32)
	_write.pressed.connect(_on_write)
	row.add_child(_write)
	_status = _muted("Your SHIO keeps it: SHIO.Log(your Soul, your Aura, line), gas only (≈ 33k). Anyone can read it, forever.")


func _muted(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	l.text = t
	add_child(l)
	return l


func _ready() -> void:
	if not preview:
		reload()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var layer := get_tree().root.get_node_or_null("JournalLayer")
		if layer and layer.is_ancestor_of(self):
			get_viewport().set_input_as_handled()
			layer.queue_free()


func reload() -> void:
	var ps: PlayerState = Session.player
	if Session.wallet == "" or ps == null or not ps.has_lau():
		_read = {"ok": false, "error": "no LAU: the Void forges one" if Session.wallet != "" else "connect a wallet"}
		_fill()
		return
	_read = {}
	_fill()
	var r: Dictionary = await JournalRead.read(Session.wallet, ps.lau)
	if not is_inside_tree() or preview:
		return
	_read = r
	_fill()


## A tool's shot (PREVIEW): drawn from a given read.
func show_preview(r: Dictionary) -> void:
	preview = true
	_read = r
	_fill()


func _fill() -> void:
	for c in _list.get_children():
		c.queue_free()
	if _read.is_empty():
		_head.text = "Reading your SHIO's lines…"
		_write.disabled = true
		return
	if not bool(_read.get("ok", false)):
		_head.text = "Your journal: — (%s)" % String(_read.get("error", "not read"))
		_write.disabled = true
		return
	var ls: Array = _read.get("lines", [])
	_head.text = "Every line your contracts wrote about you, from your SHIO %s (its LogEvent; read at block %d): %d line%s, newest first." % [
		AccessGates.short(String(_read["shio"])), int(_read["block"]), ls.size(), "" if ls.size() == 1 else "s"]
	if preview:
		_head.text = "PREVIEW (a tool's shot) · " + _head.text
	_write.disabled = _busy or preview
	if ls.is_empty():
		_list.add_child(_muted("No line yet."))
		return
	for i in range(ls.size() - 1, -1, -1):
		_list.add_child(_row(ls[i]))


func _row(l: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var meta := Label.new()
	meta.theme_type_variation = "MutedLabel"
	meta.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	meta.text = "block %d · %s" % [int(l["block"]), String(l["gloss"])]
	if String(l["kind"]) == "own":
		meta.add_theme_color_override("font_color", Color("#ffd27a"))
	v.add_child(meta)
	var t := Label.new()
	t.theme_type_variation = "MonoLabel"
	t.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(600, 0)
	t.text = Journal.shown(String(l["text"]))
	t.tooltip_text = "%s\ntx %s · Soul %s · Aura %s" % [String(l["text"]), String(l["tx"]), String(l["soul"]), String(l["aura"])]
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(t)
	return v


func _disarm() -> void:
	if _armed != "":
		_armed = ""
		_write.text = "Write it"


func _on_write() -> void:
	if _busy or preview:
		return
	var ps: PlayerState = Session.player
	var plan := Journal.write_plan(String(_read.get("shio", "")), ps.soul if ps != null else "", ps.aura if ps != null else "", _edit.text)
	if not plan["ok"]:
		_say(String(plan["error"]), Color("#ffd27a"))
		return
	if Wallet.address == "" or Wallet.address != Session.wallet:
		_say("Connect the session's wallet to sign (the wallet chip).", Color("#ffd27a"))
		return
	var text := String(plan["args"][2])
	if _armed != text:
		_armed = text
		_write.text = "Yes, write it (sign)"
		_say("\"%s\" goes on chain for good: anyone can read it, under your Soul and Aura. Click again to sign SHIO.Log." % text, Color("#ffd27a"))
		return
	_armed = ""
	_write.text = "Write it"
	_busy = true
	_write.disabled = true
	var res: Dictionary = await Wallet.send(String(plan["label"]), String(plan["to"]), Abi.encode_call(String(plan["sig"]), plan["args"]))
	_busy = false
	if not res["ok"]:
		_write.disabled = false
		_say("%s: %s" % [String(res.get("stage", "failed")), String(res.get("message", ""))], Color("#ff8fa0"))
		return
	var v := Journal.verify_write(res["receipt"], String(plan["to"]), text)
	if v["ok"]:
		_edit.text = ""
		_say("Confirmed in block %d: your SHIO logged the line (checked in the receipt). Reading again…" % int(res["block"]), Color("#64e3a8"))
	else:
		_say("Mined in block %d, but: %s. Reading again…" % [int(res["block"]), v["message"]], Color("#ff8fa0"))
	await reload()
	var found := false
	for l in _read.get("lines", []):
		if String(l["tx"]).to_lower() == String(res.get("hash", "")).to_lower():
			found = true
	if bool(_read.get("ok", false)):
		_say(("Read again at block %d: the line is in your journal." if found else "Read again at block %d: the line is not in the logs yet; read again in a moment.") % int(_read["block"]),
			Color("#64e3a8") if found else DeepFieldTheme.MUTED)


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


## The overlay: dim, the panel in a card, Close (Esc).
static func open_for(tree: SceneTree) -> JournalPanel:
	var old := tree.root.get_node_or_null("JournalLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 96
	layer.name = "JournalLayer"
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
	var sb := DeepFieldTheme.panel_style(Color("#c4b5fd"))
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
	var p := JournalPanel.new()
	v.add_child(p)
	var b := Button.new()
	b.text = "Close (%s)" % ControlsHelp.key_of("ui_cancel")
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func(): layer.queue_free())
	v.add_child(b)
	tree.root.add_child(layer)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	return p
