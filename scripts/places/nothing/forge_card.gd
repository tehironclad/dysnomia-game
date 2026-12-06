class_name ForgeCard
extends CanvasLayer
## The forge's card in the Nothing (2026-12-06, the owner: "no symbol selection available when forging"): your LAU's
## name and its symbol, side by side, the symbol suggested from the name (click one, or type your own), and the LAU as
## it will be minted. FORGE hands both to the same path as every identity step (OnboardingPanel.tx_for →
## Wallet.send: simulated, signed, its receipt read, the chain re-read). Nothing is signed from here.

signal forge(nm: String, sym: String)
signal closed

const NAME_MAX := 12   ## OnboardingPanel's form: the same limits
const SYMBOL_MAX := 8

var _name: LineEdit
var _symbol: LineEdit
var _chips: HFlowContainer
var _preview: Label
var _go: Button
var _err: Label
var _sym_touched := false


## Pure: symbols suggested for a name: its initials, its first word, its consonants, its first letters, all upper-case
## letters and digits, 2–8 long, no repeats, the best first.
static func suggest(nm: String) -> Array:
	var words: Array = []
	for w in nm.to_upper().split(" ", false):
		var clean := ""
		for ch in w:
			if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
				clean += ch
		if clean != "":
			words.append(clean)
	var out: Array = []
	var add := func(s: String) -> void:
		s = s.left(SYMBOL_MAX)
		if s.length() >= 2 and not out.has(s):
			out.append(s)
	if words.is_empty():
		return out
	var all := "".join(words)
	if words.size() > 1:
		add.call("".join(words.map(func(w): return String(w)[0])))
	add.call(String(words[0]).left(4))
	var cons := ""
	for i in all.length():
		var ch := all[i]
		if i == 0 or not "AEIOU".contains(ch):
			cons += ch
	add.call(cons.left(4))
	add.call(all.left(6))
	add.call(all.left(3))
	return out.slice(0, 5)


## Pure: what is wrong with a name and symbol, or "" when they can be forged.
static func check(nm: String, sym: String) -> String:
	if nm.strip_edges() == "":
		return "Give your person a name."
	if sym.strip_edges() == "":
		return "Pick a symbol: a short ticker, like MOTE."
	for ch in sym:
		if not ((ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9")):
			return "A symbol is letters and digits only."
	return ""


func _ready() -> void:
	layer = 40
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style(Color("#ffb347"))
	sb.bg_color = Color(0.05, 0.03, 0.02, 0.97)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.text = "THE FORGE · YOUR PERSON"
	title.add_theme_color_override("font_color", Color("#ffcf7a"))
	v.add_child(title)
	var sub := Label.new()
	sub.theme_type_variation = "MutedLabel"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.text = "Forging mints your LAU: a contract that is you, with a name and a symbol (its ticker). Your body grows from its curve. One transaction: simulated first, then your wallet asks."
	v.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var nb := VBoxContainer.new()
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nb)
	nb.add_child(_cap("NAME"))
	_name = LineEdit.new()
	_name.placeholder_text = "your name (≤ %d)" % NAME_MAX
	_name.max_length = NAME_MAX
	_name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY + 4)
	_name.text_changed.connect(_on_name)
	_name.text_submitted.connect(func(_t): _submit())
	nb.add_child(_name)
	var sbx := VBoxContainer.new()
	sbx.custom_minimum_size = Vector2(190, 0)
	row.add_child(sbx)
	sbx.add_child(_cap("SYMBOL"))
	_symbol = LineEdit.new()
	_symbol.placeholder_text = "MOTE"
	_symbol.max_length = SYMBOL_MAX
	_symbol.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY + 4)
	_symbol.text_changed.connect(_on_symbol)
	_symbol.text_submitted.connect(func(_t): _submit())
	sbx.add_child(_symbol)
	v.add_child(_cap("SUGGESTED SYMBOLS · click one"))
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 8)
	v.add_child(_chips)
	_preview = Label.new()
	_preview.theme_type_variation = "DisplayLabel"
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.add_theme_font_size_override("font_size", 34)
	_preview.add_theme_color_override("font_color", Color("#ffd27a"))
	v.add_child(_preview)
	_err = Label.new()
	_err.theme_type_variation = "MutedLabel"
	_err.add_theme_color_override("font_color", Color("#ff9a7a"))
	v.add_child(_err)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 10)
	v.add_child(btns)
	var cancel := Button.new()
	cancel.text = "Not yet"
	cancel.pressed.connect(close)
	btns.add_child(cancel)
	_go = Button.new()
	_go.text = "  FORGE  "
	_go.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY + 4)
	_go.pressed.connect(_submit)
	btns.add_child(_go)
	_on_name("")
	_name.grab_focus.call_deferred()


func _cap(t: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.text = t
	return l


func _on_name(t: String) -> void:
	for c in _chips.get_children():
		c.queue_free()
	var sug := suggest(t)
	for s in sug:
		var b := Button.new()
		b.text = String(s)
		b.toggle_mode = false
		b.pressed.connect(func():
			_sym_touched = true
			_symbol.text = String(s)
			_refresh())
		_chips.add_child(b)
	if not _sym_touched:
		_symbol.text = String(sug[0]) if not sug.is_empty() else ""
	_refresh()


func _on_symbol(t: String) -> void:
	var up := t.to_upper()
	if up != t:
		var cpos := _symbol.caret_column
		_symbol.text = up
		_symbol.caret_column = cpos
	_sym_touched = up != ""
	_refresh()


func _refresh() -> void:
	var nm := _name.text.strip_edges()
	var sym := _symbol.text.strip_edges().to_upper()
	_preview.text = ("%s  ·  $%s" % [nm.to_upper(), sym]) if nm != "" and sym != "" else "—"
	var e := check(nm, sym)
	_err.text = e if nm != "" or sym != "" else ""
	_go.disabled = e != ""


func _submit() -> void:
	var nm := _name.text.strip_edges()
	var sym := _symbol.text.strip_edges().to_upper()
	if check(nm, sym) != "":
		_refresh()
		return
	forge.emit(nm, sym)
	close()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Tools' still: the card filled in (PREVIEW: nothing is forged).
func preview_fill(nm: String) -> void:
	_name.text = nm
	_on_name(nm)
