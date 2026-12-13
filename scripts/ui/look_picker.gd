class_name LookPicker
extends PanelContainer
## Your look (2026-11-30): a front door panel, shown once on the first run and
## from the "Your look" button. The chain gives a player their head (from the
## LAU's name, AvatarHeads); here they pick what they wear on this machine: a
## head, an outfit (Outfits.KINDS) and a body. A wallet's outfit is what everyone
## else sees (Outfits.for_identity); the pick is this screen's own. A visitor
## (no wallet) keeps a look too, under the key VISITOR.

signal done

const VISITOR := "visitor"
const FLAGS_PATH := "user://identity.cfg"  # Outfits.LOCAL_PATH: one file for every local look choice
const SWATCH_SLOTS := ["main", "light", "accent"]

var _heads: Dictionary = {}    # kind → TextureButton
var _outfits: Dictionary = {}  # kind → Button
var _bodies: Dictionary = {}   # kind → Button
var _status: Label
var _form: Label
var _people: CheckButton
var _people_only: Array = []  # the head and outfit sections: shown in the people form only


## Whose look this screen edits: the wallet, or the visitor's.
static func key() -> String:
	return Session.wallet if Session.wallet != "" else VISITOR


## Pure: three swatches an outfit button shows (its first palette's main, light and accent).
static func swatches(kind: String) -> Array:
	var c := Outfits.colors(kind, 0)
	var out: Array = []
	for s in SWATCH_SLOTS:
		out.append(c[s])
	return out


## The first-run flag: the panel opened itself once.
static func seen() -> bool:
	var c := ConfigFile.new()
	c.load(FLAGS_PATH)
	return bool(c.get_value("flags", "look_seen", false))


static func mark_seen() -> void:
	var c := ConfigFile.new()
	c.load(FLAGS_PATH)
	c.set_value("flags", "look_seen", true)
	c.save(FLAGS_PATH)


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.panel_style()
	sb.bg_color.a = 0.94
	add_theme_stylebox_override("panel", sb)
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var title := Label.new()
	title.theme_type_variation = "DisplayLabel"
	title.text = "YOUR LOOK"
	col.add_child(title)
	var lede := Label.new()
	lede.theme_type_variation = "MutedLabel"
	lede.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lede.text = "The chain gives a player their head (from the LAU's name). Pick what you wear on this machine; a wallet's outfit is what everyone else sees."
	col.add_child(lede)
	# The form (WP 12.3): her chip creatures (the default) or people in outfits.
	col.add_child(_heading("FORM"))
	_form = Label.new()
	_form.theme_type_variation = "MutedLabel"
	_form.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_form.custom_minimum_size = Vector2(520, 0)
	col.add_child(_form)
	_people = CheckButton.new()
	_people.text = "People in outfits instead (this machine)"
	_people.toggled.connect(_pick_form)
	col.add_child(_people)
	_people_only.append(lede)
	var hh := _heading("HEAD")
	_people_only.append(hh)
	col.add_child(hh)
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	_people_only.append(grid)
	var from_chain := Button.new()
	from_chain.text = "from my LAU"
	from_chain.tooltip_text = "The head the chain gives you (a visitor: the bear)"
	from_chain.toggle_mode = true
	from_chain.focus_mode = Control.FOCUS_NONE
	from_chain.pressed.connect(_pick_head.bind(""))
	grid.add_child(from_chain)
	_heads[""] = from_chain
	for k in AvatarHeads.KINDS:
		if k == "sunny":
			continue
		var b := TextureButton.new()
		b.texture_normal = HeadIcons.texture(k)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.custom_minimum_size = Vector2(52, 52)
		b.toggle_mode = true
		b.tooltip_text = k
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick_head.bind(k))
		grid.add_child(b)
		_heads[k] = b
	var oh := _heading("OUTFIT")
	_people_only.append(oh)
	col.add_child(oh)
	var orow := HFlowContainer.new()
	orow.add_theme_constant_override("h_separation", 6)
	orow.add_theme_constant_override("v_separation", 6)
	col.add_child(orow)
	_people_only.append(orow)
	var wallet_outfit := Button.new()
	wallet_outfit.text = "from my wallet"
	wallet_outfit.tooltip_text = "What everyone sees: the outfit your wallet address picks"
	wallet_outfit.toggle_mode = true
	wallet_outfit.focus_mode = Control.FOCUS_NONE
	wallet_outfit.pressed.connect(_pick_outfit.bind(""))
	orow.add_child(wallet_outfit)
	_outfits[""] = wallet_outfit
	for k in Outfits.KINDS:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick_outfit.bind(k))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Label.new()
		l.text = String(Outfits.LABELS[k])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		for c in swatches(k):
			var sw := ColorRect.new()
			sw.color = c
			sw.custom_minimum_size = Vector2(16, 16)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(sw)
		b.add_child(row)
		b.custom_minimum_size = Vector2(row.get_combined_minimum_size().x + 24, 36)
		orow.add_child(b)
		_outfits[k] = b
	col.add_child(_heading("BODY"))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	col.add_child(brow)
	for k in ["male", "female"]:
		var b := Button.new()
		b.text = k
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick_body.bind(k))
		brow.add_child(b)
		_bodies[k] = b
	_status = Label.new()
	_status.theme_type_variation = "MutedLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status)
	var ok := Button.new()
	ok.text = "Looks good"
	ok.custom_minimum_size = Vector2(160, 40)
	ok.pressed.connect(func(): done.emit())
	col.add_child(ok)


static func _heading(text: String) -> Label:
	var h := Label.new()
	h.theme_type_variation = "DisplayLabel"
	h.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	h.add_theme_color_override("font_color", DeepFieldTheme.MUTED)
	h.text = text
	return h


## Reads the saved choices for the current key and presses their buttons.
func refresh() -> void:
	var k := key()
	var head := AvatarHeads.local_choice(k)
	for h in _heads:
		(_heads[h] as BaseButton).button_pressed = h == head
	var outfit := Outfits.local_choice(k)
	for o in _outfits:
		(_outfits[o] as BaseButton).button_pressed = o == outfit
	var body := AvatarHeads.local_body(k)
	for b in _bodies:
		(_bodies[b] as BaseButton).button_pressed = b == body
	var people := Config.characters == "people"
	_people.set_pressed_no_signal(people)
	for n in _people_only:
		(n as Control).visible = people
	var spec := PlayerSpecimen.for_wallet(Session.wallet)
	var has_lau: bool = Session.wallet != "" and Session.player != null and Session.player.ok and Session.player.has_lau()
	if people:
		_form.text = "You are a person in an outfit, with your LAU's head. Off, you are %s again." % ("your LAU's teddy bear" if has_lau else "the QFN mascot")
	elif has_lau:
		_form.text = ("You are the plush teddy bear, grown from your LAU's curve: the formula on your LAU's own registers (its Rod SHA) " +
			"shapes it and tints its fur, the curve is stitched down its back, your Shio in its sewn heart, the Rod and Cone on its " +
			"flanks. Everyone sees the same. Until it is read you show as the QFN mascot.")
	elif not spec.is_empty():
		_form.text = ("You are the QFN mascot: your package standing on its pins (%s, %s laminate), the face on its top, the plate on its " +
			"back, every pad lit by its level. Everyone sees the same; it comes from your wallet. With a LAU, you become its teddy bear.") % [
			PlayerSpecimen.title(spec), spec.material]
	else:
		_form.text = ("You are the QFN mascot. Connect a wallet and your own package draws it: its organism, laminate and pads. With a " +
			"LAU, you become its teddy bear.")
	_status.text = ("Saved for wallet %s on this machine." % AccessGates.short(k)) if k != VISITOR \
		else "Saved for visits without a wallet, on this machine. Connect a wallet and its own look applies."


func _pick_form(people: bool) -> void:
	Config.characters = "people" if people else "chip"
	Config.save_settings()
	refresh()
	Session.changed.emit()


func _pick_head(kind: String) -> void:
	AvatarHeads.set_local_choice(key(), kind)
	refresh()
	Session.changed.emit()


func _pick_outfit(kind: String) -> void:
	Outfits.set_local_choice(key(), kind)
	refresh()
	Session.changed.emit()


func _pick_body(kind: String) -> void:
	AvatarHeads.set_local_body(key(), kind)
	refresh()
	Session.changed.emit()
