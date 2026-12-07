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
var _entropy: FactLabel
var _coords: FactLabel
var _habitat: Label  ## her organism's habitat and the latitude's climate (Habitat, LEARNINGS §69)
var _address := ""
var _detail_rows: Array = []  # the ENTROPY and MAP rows (hidden when compact)
var compact := false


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
	_entropy = _fact_row(col, "ENTROPY")
	_coords = _fact_row(col, "MAP")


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
