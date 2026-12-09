class_name PlatePanel
extends PanelContainer
## Your printed plate (WP 17.6, LEARNINGS §107): reads your LAU's reactor pair and Username at one block (PlateRead),
## draws the page (PlatePage via PlatePrint) and shows it; "Save the page" keeps it in user://plates/ as PNG with the
## read beside it as text. A keepsake: never money, no key, no claim. Nothing is signed or sent. Opened from the identity
## card ("Print my plate…") and "/plate" in the chat bar.

signal closed

static var _ref: WeakRef = null

const W := 1120
const PREVIEW_H := 600
const GOLD := Color("#ffd27a")

var lau := ""
var wallet := ""
var got: Dictionary = {}
var page: Image = null

var _pic: TextureRect
var _status: Label
var _what: Label
var _seal: Label
var _save: Button
var _open: Button
var _again: Button
var _reading := false


## Opens over the tree for the session's LAU (or says why there is none).
static func open_for(tree: SceneTree) -> PlatePanel:
	var ps = Session.player
	var l := String(ps.lau) if ps != null and ps.has_lau() else ""
	var w := String(Session.wallet) if Session.wallet != "" else (String(ps.wallet) if ps != null else "")
	return open(tree.root, l, w)


static func open(host: Node, p_lau: String, p_wallet: String) -> PlatePanel:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "PlateLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := PlatePanel.new()
	p.lau = p_lau.to_lower()
	p.wallet = p_wallet
	center.add_child(p)
	host.add_child(layer)
	var prev := Input.mouse_mode
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	p.closed.connect(func():
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(prev)
		layer.queue_free())
	_ref = weakref(p)
	return p


static func close_open() -> void:
	if is_open():
		(_ref.get_ref() as PlatePanel).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


static func current() -> PlatePanel:
	return _ref.get_ref() as PlatePanel if is_open() else null


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(GOLD, 0.97)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(W, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.06, 0.07, 0.1)
	frame.add_theme_stylebox_override("panel", fsb)
	row.add_child(frame)
	_pic = TextureRect.new()
	_pic.custom_minimum_size = Vector2(round(PREVIEW_H * float(PrintedPlate.PAGE.x) / PrintedPlate.PAGE.y), PREVIEW_H)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var head := Label.new()
	head.theme_type_variation = "DisplayLabel"
	head.text = "YOUR PRINTED PLATE"
	head.add_theme_font_size_override("font_size", DeepFieldTheme.FS_TITLE)
	head.add_theme_color_override("font_color", GOLD)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var x := Button.new()
	x.text = "Close  %s" % ControlsHelp.key_of("ui_cancel")
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	top.add_child(x)
	_label(col, "Your LAU's specimen plate on one page to print (A4, 300 dpi): her plate of your reactor pair, your name drawn by her turtle, her eight checks, every value read, and her colophon with a seal. It is unique because your QFNs are.", DeepFieldTheme.INK, DeepFieldTheme.FS_BODY)
	_status = _label(col, "—", GOLD, DeepFieldTheme.FS_SMALL)
	_what = _label(col, "", DeepFieldTheme.INK, DeepFieldTheme.FS_SMALL)
	_seal = _label(col, "", DeepFieldTheme.ICE, DeepFieldTheme.FS_SMALL)
	_seal.theme_type_variation = "MonoLabel"
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	col.add_child(btns)
	_save = _button(btns, "Save the page (PNG)", _save_pressed)
	_open = _button(btns, "Open the folder", func(): OS.shell_open(ProjectSettings.globalize_path(PlatePrint.DIR)))
	_again = _button(btns, "Read again", func(): _read())
	_label(col, PrintedPlate.KEEPSAKE + " Nothing is signed or sent: the page is drawn and kept on this computer.", DeepFieldTheme.MUTED, DeepFieldTheme.FS_CAPTION)
	_label(col, "Anyone can check it: the .txt saved beside the page is the read itself; its SHA-256 is the seal, and the same reads at the printed block give the same text.", DeepFieldTheme.MUTED, DeepFieldTheme.FS_CAPTION)


func _ready() -> void:
	_read()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Reads at the head block, then draws the page (only from a whole read).
func _read() -> void:
	if _reading:
		return
	page = null
	got = {}
	_pic.texture = null
	_save.disabled = true
	_open.visible = DirAccess.dir_exists_absolute(PlatePrint.DIR)
	_what.text = ""
	_seal.text = ""
	if not QfnReader.is_addr(lau):
		_status.text = "— Your plate is your LAU's: connect a wallet with a LAU (the beginning levels make one)."
		_again.disabled = true
		return
	_reading = true
	_again.disabled = true
	_status.text = "Reading your LAU's reactor pair and Username at one block…"
	var g: Dictionary = await PlateRead.read(lau, wallet)
	if not is_inside_tree():
		return
	got = g
	var f: Dictionary = got["facts"]
	if not bool(f["ok"]):
		_status.text = "— No plate: %s. A plate is drawn only from a whole read; nothing is filled in." % String(f["why"])
		_done()
		return
	_show_facts()
	_status.text = "Drawing the page…"
	var img: Image = await PlatePrint.render(self, got)
	if not is_inside_tree():
		return
	page = img
	if img == null:
		_status.text = "— This computer drew no page (no renderer). The read and its seal are above."
	else:
		_pic.texture = PlatePrint.preview(img, PREVIEW_H)
		_status.text = "Drawn from block %s. Save it to print it." % TokenFormat.group(str(int(f["block"])))
		_save.disabled = false
	_done()


func _done() -> void:
	_reading = false
	_again.disabled = false


func _show_facts() -> void:
	var f: Dictionary = got["facts"]
	var d: Dictionary = got["build"]
	var lam := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}.get(String(d.get("material", "")), "—") as String
	var org := ("%s %s" % [d.get("id", ""), d["pkg"].get("name", "")]) if int(d["pkg"].get("k", 0)) else "ORIGO, the bare die"
	var u := String(f["username"])
	_what.text = "%s · %s · %s laminate · %s\nChecks passed: %d of %d · block %s" % [("“%s”" % u) if u != "" else "no Username", org, lam,
		OrganismClass.word(int(d["pkg"].get("k", 0))), int(d.get("passed", 0)), QfnReactor.LANES.size(), TokenFormat.group(str(int(f["block"])))]
	_seal.text = "Seal (ours), sha256:\n" + "  ".join(PrintedPlate.seal_lines(String(f["seal"])))


func _save_pressed() -> void:
	var r := PlatePrint.save(page, got.get("facts", {}))
	if not bool(r["ok"]):
		_status.text = "— Not saved: %s." % String(r["why"])
		return
	_status.text = "Saved: %s\nand the read beside it: %s" % [ProjectSettings.globalize_path(String(r["png"])), String(r["txt"]).get_file()]
	_open.visible = true


func _label(parent: Node, t: String, color: Color, fs: int) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 40 - 424 - 22, 0)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fs)
	parent.add_child(l)
	return l


func _button(parent: Node, t: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(fn)
	parent.add_child(b)
	return b
