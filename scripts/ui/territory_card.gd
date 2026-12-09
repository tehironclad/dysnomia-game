class_name TerritoryCard
extends PanelContainer
## A territory's face: its specimen plate (Phase 11: her QFN-16 package for its numbers, Qingdom.of), name,
## her class for its organism (stock, red foil, bare die), its organism and its four quarters, and the numbers behind them, each with its source. Registers
## "How is this drawn?" with the Inspector.

var emblem: SpecimenPlate
var _name: Label
var _rarity: Label
var _package: Label  # the QFN-16 package: organism · laminate · the honesty note (QfnPackage, LEARNINGS §37)
var _quarters: Label  # Phase 11: the four kingdoms' forms, north to west (Qingdom)
var _edo: EdoStrip  # WP 10.6: her EDO-22 table with this territory's detent (Waat mod 22) framed
var _hex_row: HBoxContainer  # WP 19.1: her six lines, lit to the tier (HexagramLines)
var _hex: HexagramGlyph
var _hex_label: Label
var _yi = null  ## her YI hexagram (Entropy mod 64), null unread
var _founded := -1
var _dev_tier := -1  ## -1: development not read (yet)
var _dev_source := ""
var _entropy: FactLabel
var _coords: FactLabel
var _habitat: Label  ## her organism's habitat and the latitude's climate (Habitat, LEARNINGS §69)
var _address := ""
var _detail_rows: Array = []  # the ENTROPY and MAP rows (hidden when compact)
var compact := false
var exhibits_open := false  ## WP 21.8: her plate's forms shown (folded by default)
var _fold: Label
var _exhibit_box: VBoxContainer
const FOLD_PATH := "user://hud.cfg"


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	custom_minimum_size = Vector2(320, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	emblem = SpecimenPlate.new()
	emblem.custom_minimum_size = Vector2(112, 112)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(emblem)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	_name = Label.new()
	_name.theme_type_variation = "DisplayLabel"
	_name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_SMALL)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_name)
	_rarity = Label.new()
	_rarity.theme_type_variation = "MonoLabel"
	col.add_child(_rarity)
	# WP 21.8: her plate's forms (habitat, package, quarters, EDO-22, six lines) serve no goal on the HUD: folded behind
	# one line, never deleted (the Inspector, the Field and the Specimen Book keep them too). Open or shut is remembered.
	_fold = Label.new()
	_fold.theme_type_variation = "MutedLabel"
	_fold.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_fold.mouse_filter = Control.MOUSE_FILTER_STOP
	_fold.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fold.tooltip_text = "Her plate's forms for this land: its habitat, the QFN package, the four quarters, the EDO-22 detent and her six lines. Click to open or fold."
	_fold.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			set_exhibits_open(not exhibits_open)
			accept_event())
	col.add_child(_fold)
	_exhibit_box = VBoxContainer.new()
	_exhibit_box.add_theme_constant_override("separation", 2)
	col.add_child(_exhibit_box)
	col = _exhibit_box
	_habitat = Label.new()
	_habitat.theme_type_variation = "MutedLabel"
	_habitat.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	col.add_child(_habitat)
	_package = Label.new()
	_package.theme_type_variation = "MonoLabel"
	_package.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_package.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_package)
	_quarters = Label.new()
	_quarters.theme_type_variation = "MutedLabel"
	_quarters.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_quarters.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_quarters)
	_edo = EdoStrip.new()
	_edo.visible = false
	col.add_child(_edo)
	_hex_row = HBoxContainer.new()
	_hex_row.add_theme_constant_override("separation", 8)
	_hex_row.visible = false
	_hex_row.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_hex_row)
	_hex = HexagramGlyph.new()
	_hex_row.add_child(_hex)
	_hex_label = Label.new()
	_hex_label.theme_type_variation = "MutedLabel"
	_hex_label.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_hex_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hex_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hex_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_hex_row.add_child(_hex_label)
	_entropy = _fact_row(col, "ENTROPY")
	_coords = _fact_row(col, "MAP")
	var cfg := ConfigFile.new()
	set_exhibits_open(cfg.load(FOLD_PATH) == OK and bool(cfg.get_value("card", "exhibits_open", false)), false)


## WP 21.8: open or fold her plate's forms on the card (`save`: remember it on this computer).
func set_exhibits_open(on: bool, save: bool = true) -> void:
	exhibits_open = on
	_exhibit_box.visible = on
	_fold.text = ("▾ her plate" if on else "▸ her plate: habitat, package, quarters, EDO, six lines")
	if save:
		var cfg := ConfigFile.new()
		cfg.load(FOLD_PATH)
		cfg.set_value("card", "exhibits_open", on)
		cfg.save(FOLD_PATH)


func _fact_row(parent: Container, label: String) -> FactLabel:
	var l := Label.new()
	l.theme_type_variation = "MutedLabel"
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.text = label
	parent.add_child(l)
	var f := FactLabel.new()
	f.theme_type_variation = "MonoLabel"
	f.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	f.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	parent.add_child(f)
	_detail_rows.append_array([l, f])
	return f


## WP 19.1: the territory's development, so her six lines light to its tier. `source` says where the tier came from
## ("live · block N" or the measured snapshot's block). -1 = not read.
func set_development(tier: int, source: String) -> void:
	_dev_tier = tier
	_dev_source = source
	_refresh_hexagram()


func _refresh_hexagram() -> void:
	var hx := HexagramLines.of(_yi, _dev_tier)
	_hex.set_hexagram(hx)
	_hex_row.visible = not hx.is_empty()
	if hx.is_empty():
		return
	var known := _dev_tier >= 0
	_hex_label.text = HexagramLines.line(hx, known)
	var tip := ("Her YI hexagram #%d = QING.Entropy() mod 64 (her card field; registry, founded block %d): %s over %s, " +
		"lines from the bottom, her trigrams in her FET table's order. Lit: %s. Her Taiji: the six lines are the six " +
		"stages of growth, so tier t lights t + 1 lines (Wild 1 … Capital 6). Her stage here: %s (her names: %s). Which " +
		"bit is which line is ours (the Fu Xi order: Qian all solid, Kun all broken). The Heart's rings carry the same lines.") % [
		int(hx["yi"]), _founded, String(hx["upper"]).replace(":", " "), String(hx["lower"]).replace(":", " "),
		("%d of 6 (%s, tier of Σ YUE.Bar(QING).Hypobar, %s)" % [int(hx["lit"]), Development.tier_name(_dev_tier), _dev_source]) if known else "— (development not read yet)",
		HexagramLines.stage(_dev_tier), " · ".join(HexagramLines.STAGES)]
	_hex_row.tooltip_text = tip
	Inspector.register(_hex_row, "Her six lines", tip)


## The HUD's card: the picture, name and rarity only; the Entropy and map rows
## (still read, still sourced) live in the Inspector (H) and the Field.
func set_compact(c: bool) -> void:
	compact = c
	for n in _detail_rows:
		(n as Control).visible = not c
	emblem.custom_minimum_size = Vector2(88, 88) if c else Vector2(112, 112)


## Shows a territory from the Registry. Returns false if it isn't known yet.
func show_territory(address: String) -> bool:
	_address = address.to_lower()
	var q: Dictionary = Registry.get_territory(_address)
	if q.is_empty() or String(q.get("entropy", "")) == "":
		_name.text = "UNKNOWN TERRITORY"
		_rarity.text = ""
		_habitat.text = ""
		_package.text = ""
		_quarters.text = ""
		_edo.set_detent(null)
		_yi = null
		_refresh_hexagram()
		_entropy.set_fact(Fact.unavailable("QING.Entropy()", "not in the registry yet"))
		_coords.set_fact(Fact.unavailable("HECKE.Compliment(Waat)", "not in the registry yet"))
		emblem.visible = false
		return false
	var kq := Qingdom.of(q)
	emblem.visible = true
	var why := SpecimenPlate.how(kq, "This territory", "QING.Entropy() = %s" % String(q["entropy"]))
	emblem.apply(kq)
	emblem.tooltip_text = why
	Inspector.register(emblem, "Specimen plate", why)
	_name.text = String(q.get("name", "")).to_upper()
	var ok := OrganismClass.k_of(q.get("entropy"))  # her class for its organism: stock, red foil or bare die
	_rarity.text = OrganismClass.label(ok).to_upper()
	_rarity.add_theme_color_override("font_color", OrganismClass.color(ok))
	var hb := Habitat.of(q)
	_habitat.text = Habitat.line(hb)
	_habitat.tooltip_text = Habitat.explain(hb)
	_habitat.mouse_filter = Control.MOUSE_FILTER_PASS
	_quarters.text = SpecimenPlate.quarters_line(kq)
	var pkg: Dictionary = kq.d
	_package.text = QfnPackage.card_line(pkg)
	_package.add_theme_color_override("font_color", QfnPackage.FOIL[pkg.material][1])
	_edo.set_detent(pkg.edo)
	_yi = pkg.get("hexagram")
	_founded = int(q.get("block", -1))
	_refresh_hexagram()
	_entropy.set_fact(Fact.ok(String(q["entropy"]), "QING.Entropy() (fixed at founding; registry, founded block %d)" % int(q["block"])))
	if q.has("lat") and q.has("lon"):
		_coords.set_fact(Fact.ok([float(q["lat"]), float(q["lon"])],
			"HECKE.Compliment(Waat), projected (lon=w0 mod 360e6, lat=w1 mod 180e6); display only"),
			func(v): return "%.4f°, %.4f°" % [v[0], v[1]])
	else:
		_coords.set_fact(Fact.unavailable("HECKE.Compliment(Waat)", "not resolved yet"))
	Inspector.register(self, "Territory card · %s" % q.get("name", _address),
		"Plate: %s\nQuarters: %s\nClass: %s, her class for its organism (14 stock, 4 red foil, or ORIGO the bare die; OrganismClass, the site's lib/organism-class.js). No rank: territories rank by development.\nPackage: %s (organism: the first of her 18 tally-stick primes dividing Entropy; laminate from the pads' rotor/stator balance)\nEDO-22: %s (her folio 193 table; the detent is Waat mod 22)\nEntropy: %s (QING.Entropy(), fixed at founding; registry, founded block %d)\nMap: %s (HECKE.Compliment(Waat), projected; display only)\n%s" % [
			why, _quarters.text, _rarity.text, _package.text, ("detent %d of 22" % int(pkg.edo)) if pkg.edo != null else "—", String(q["entropy"]), int(q["block"]), _coords.text, Habitat.explain(hb)])
	return true
