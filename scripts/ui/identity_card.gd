class_name IdentityCard
extends PanelContainer
## The connected player's face (WP 4.2/4.3; Phase 11 plates): their package drawn as her specimen plate
## (Qingdom.player: the LAU's address mod P picks the organism, as the site's /identity draws it; with no LAU, the
## wallet's), LAU, Username, Soul, Aura, YUE, and WORLD readiness with per-holding verdicts, which are also shown as
## the four bodies (Fomalhaute, Fornax, Tethys, Phobos) lighting up. Each body is an artifact drawn as its contract's
## package (Qingdom.contract, as /mirror draws it), named with its organism; the addresses are Contracts' own.

const HOLDINGS := [["fomalhaute", "FOMALHAUTE", "on your LAU"], ["fornax", "FORNAX", "on your LAU"],
	["tethys", "TETHYS", "anywhere"], ["qzu", "PHOBOS · qZů", "anywhere"]]
## The four bodies' contracts (Contracts; LEARNINGS: Tethys is CHO's token, Phobos the Zürich QING's own token qZů).
const ARTIFACTS := {"fomalhaute": Contracts.FOMALHAUTE, "fornax": Contracts.FORNAX, "tethys": Contracts.TETHYS,
	"qzu": Contracts.PHOBOS_QING}
const VERDICT_COLOR := {"ok": Color("#64e3a8"), "thin": Color("#ffd27a"), "round": Color("#ffd27a"),
	"low": Color("#ffb070"), "wrong-place": Color("#ff8fa0"), "missing": Color("#5d6578")}

var emblem: SpecimenPlate  ## your package: Qingdom.player(LAU, wallet)
var _emblem_for := ""
var sigil: LauSigilView  ## the LAU's YI sigil (WP 9.3): Shio, Rod, Cone
var body_view: LauEvolutionTile  ## her YI → LAU → bear timeline on your LAU's registers
var _body_row: HBoxContainer
var _body_title: Label
var _body_text: Label
var _sigil_lau := ""
var brood_view: BroodTile  ## WP 20.8: her brood #28–#35 and her mineral cabinet
var _brood_box: VBoxContainer
var _brood_text: Label
var name_view: NameTurtleTile  ## WP 17.8: your LAU's Username drawn by her S# turtle (NameTurtle)
var _name_box: VBoxContainer
var _name_title: Label
var _name_text: Label
var _name_for := "~"
var package_view: SpecimenPlate  ## WP 10.5: the LAU's reactor pair as her QFN-16 package, read live (her plate since Phase 11)
var _pkg_row: HBoxContainer
var _pkg_title: Label
var _pkg_lanes: Label
var _pkg_lau := ""
var _pkg_wallet := ""  ## the wallet the package was read for (the printed plate reads with it)
var _name: Label
var _lines: Label
var _state: Label
var _reason: Label
var _bodies := {}
var _head_pick: OptionButton
var _body_pick: OptionButton
var _outfit_pick: OptionButton
var _connect: Button
var _keep: Button
var _holdings: HoldingsPanel  ## "Where to keep it": unfolds below (LEARNINGS §35)
var _mints: Button  ## Basilica & DO (LEARNINGS §103): its own overlay
var _journal: Button  ## WP 20.14: your journal (JournalPanel)
var _lamps: Button  ## WP 23.2: your keeping lamps (KeepingPanel)
const BODY_KINDS := ["male", "female"]


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	custom_minimum_size = Vector2(420, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	emblem = SpecimenPlate.new()
	emblem.custom_minimum_size = Vector2(110, 110)
	top.add_child(emblem)
	sigil = LauSigilView.new()
	top.add_child(sigil)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	_name = Label.new()
	_name.theme_type_variation = "DisplayLabel"
	_name.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	info.add_child(_name)
	_lines = Label.new()
	_lines.theme_type_variation = "MonoLabel"
	_lines.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # fits the front door's column; full addresses in the tooltip
	_lines.mouse_filter = Control.MOUSE_FILTER_PASS
	info.add_child(_lines)
	_state = Label.new()
	_state.theme_type_variation = "MonoLabel"
	col.add_child(_state)
	_reason = Label.new()
	_reason.theme_type_variation = "MutedLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_reason)
	var grid := GridContainer.new()  # the four bodies, two by two: each its contract's package, name, organism, verdict
	grid.columns = 2
	_grid = grid
	resized.connect(_fit_grid)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	col.add_child(grid)
	for h in HOLDINGS:
		var art = Qingdom.contract(ARTIFACTS[h[0]])
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var plate := SpecimenPlate.new()
		plate.custom_minimum_size = Vector2(44, 44)
		plate.apply(art)
		plate.tooltip_text = SpecimenPlate.how(art, "%s (the contract %s)" % [h[1], ARTIFACTS[h[0]]], "its address mod P")
		cell.add_child(plate)
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", 0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(names)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		names.add_child(line)
		var l := Label.new()
		l.theme_type_variation = "MonoLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.text = "●  " + h[1]
		line.add_child(l)
		var d := Label.new()
		d.theme_type_variation = "MutedLabel"
		d.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_child(d)  # under the name: beside it, a half-width cell left the verdict a word a line
		var org := Label.new()
		org.theme_type_variation = "MutedLabel"
		org.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		org.text = SpecimenPlate.short_line(art, false)
		org.clip_text = true
		org.tooltip_text = SpecimenPlate.short_line(art)
		org.mouse_filter = Control.MOUSE_FILTER_PASS
		names.add_child(org)
		names.move_child(org, 1)  # name, organism, then the verdict
		_bodies[h[0]] = {"dot": l, "detail": d, "plate": plate}
	_pkg_row = HBoxContainer.new()
	_pkg_row.add_theme_constant_override("separation", 12)
	col.add_child(_pkg_row)
	package_view = SpecimenPlate.new()
	package_view.custom_minimum_size = Vector2(110, 110)
	_pkg_row.add_child(package_view)
	var pcol := VBoxContainer.new()
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pkg_row.add_child(pcol)
	_pkg_title = Label.new()
	_pkg_title.theme_type_variation = "MonoLabel"
	_pkg_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_pkg_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pcol.add_child(_pkg_title)
	_pkg_lanes = Label.new()
	_pkg_lanes.theme_type_variation = "MutedLabel"
	_pkg_lanes.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_pkg_lanes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pcol.add_child(_pkg_lanes)
	# Your printed plate (WP 17.6, LEARNINGS §107): this package as one page to print, read again at one block.
	var print_btn := Button.new()
	print_btn.text = "Print my plate…"
	print_btn.tooltip_text = "Your LAU's specimen plate on one page (PNG, A4 at 300 dpi), with the colophon and a seal anyone can recompute. A keepsake: never money, no key, no claim."
	print_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	print_btn.pressed.connect(func(): PlatePanel.open(get_tree().root, _pkg_lau, _pkg_wallet))
	pcol.add_child(print_btn)
	_pkg_row.visible = false
	# Your body (LEARNINGS §51, §53): her YI → LAU → bear timeline on your LAU's own registers (LauEvolutionTile).
	_body_row = HBoxContainer.new()
	_body_row.add_theme_constant_override("separation", 12)
	col.add_child(_body_row)
	body_view = LauEvolutionTile.new()
	body_view.designed.connect(func(des: Dictionary): show_body(des))
	_body_row.add_child(body_view)
	var bcol := VBoxContainer.new()
	bcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_row.add_child(bcol)
	_body_title = Label.new()
	_body_title.theme_type_variation = "MonoLabel"
	_body_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_body_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_title.text = "YOUR BODY · —"
	bcol.add_child(_body_title)
	_body_text = Label.new()
	_body_text.theme_type_variation = "MutedLabel"
	_body_text.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bcol.add_child(_body_text)
	_body_row.visible = false
	# Your name, drawn (WP 17.8, LEARNINGS §100): your LAU's Username as her S# turtle plate (NameTurtle).
	_name_box = VBoxContainer.new()
	_name_box.add_theme_constant_override("separation", 4)
	col.add_child(_name_box)
	_name_title = Label.new()
	_name_title.theme_type_variation = "MonoLabel"
	_name_title.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_name_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_title.text = "YOUR NAME, DRAWN · —"
	_name_box.add_child(_name_title)
	name_view = NameTurtleTile.new()
	_name_box.add_child(name_view)
	_name_text = Label.new()
	_name_text.theme_type_variation = "MutedLabel"
	_name_text.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_name_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_box.add_child(_name_text)
	_name_box.visible = false
	# Your brood (WP 20.8, LEARNINGS §128): her plates #28–#35 grown by your contracts' reads, and her mineral cabinet.
	_brood_box = VBoxContainer.new()
	_brood_box.add_theme_constant_override("separation", 4)
	col.add_child(_brood_box)
	var btitle := Label.new()
	btitle.theme_type_variation = "MonoLabel"
	btitle.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	btitle.text = "YOUR BROOD · PLATES #28–#35 · MINERAL CABINET"
	_brood_box.add_child(btitle)
	brood_view = BroodTile.new()
	_brood_box.add_child(brood_view)
	_brood_text = Label.new()
	_brood_text.theme_type_variation = "MutedLabel"
	_brood_text.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_brood_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brood_box.add_child(_brood_text)
	_brood_box.visible = false
	var hrow := HBoxContainer.new()
	col.add_child(hrow)
	var hl := Label.new()
	hl.theme_type_variation = "MutedLabel"
	hl.text = "Avatar head"
	hrow.add_child(hl)
	_head_pick = OptionButton.new()
	_head_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head_pick.item_selected.connect(_on_head_picked)
	hrow.add_child(_head_pick)
	var brow := HBoxContainer.new()
	col.add_child(brow)
	var bl := Label.new()
	bl.theme_type_variation = "MutedLabel"
	bl.text = "Avatar body"
	brow.add_child(bl)
	_body_pick = OptionButton.new()
	_body_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in BODY_KINDS:
		_body_pick.add_item("%s (my choice, this machine)" % k)
	_body_pick.item_selected.connect(_on_body_picked)
	brow.add_child(_body_pick)
	var orow := HBoxContainer.new()
	col.add_child(orow)
	var ol := Label.new()
	ol.theme_type_variation = "MutedLabel"
	ol.text = "Avatar outfit"
	orow.add_child(ol)
	_outfit_pick = OptionButton.new()
	_outfit_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outfit_pick.tooltip_text = "Everyone else sees the outfit your wallet draws; a pick here is your own and shows on this machine only."
	_outfit_pick.item_selected.connect(_on_outfit_picked)
	orow.add_child(_outfit_pick)
	_connect = Button.new()
	_connect.text = "Connect wallet"
	_connect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_connect.custom_minimum_size = Vector2(180, 38)
	_connect.visible = false
	_connect.pressed.connect(func(): Wallet.connect_wallet())
	col.add_child(_connect)
	_keep = Button.new()
	_keep.text = "Where to keep it…"
	_keep.tooltip_text = "Your tokens on wallet / LAU / YUE, what each place counts for, and moving them."
	_keep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_keep.custom_minimum_size = Vector2(180, 32)
	_keep.visible = false
	_keep.pressed.connect(toggle_holdings)
	var keep_row := HBoxContainer.new()
	keep_row.add_theme_constant_override("separation", 8)
	col.add_child(keep_row)
	keep_row.add_child(_keep)
	_mints = Button.new()
	_mints.text = "Basilica & DO…"
	_mints.tooltip_text = "ΒΑΣΙΛΙΚΗ and 搞: each pays one token to your LAU, once (LEARNINGS §103). Checked before you sign."
	_mints.custom_minimum_size = Vector2(170, 32)
	_mints.visible = false
	_mints.pressed.connect(func(): LauMintsLayer.open(self))
	keep_row.add_child(_mints)
	_journal = Button.new()
	_journal.text = "Journal…"
	_journal.tooltip_text = "Every line your contracts wrote about you (your SHIO's log), and a line of your own (public). /journal anywhere."
	_journal.custom_minimum_size = Vector2(100, 32)
	_journal.visible = false
	_journal.pressed.connect(func(): JournalPanel.open_for(get_tree()))
	keep_row.add_child(_journal)
	_lamps = Button.new()
	_lamps.text = "Lamps…"
	_lamps.tooltip_text = "Your keeping lamps: eight acts, each lit by the block of your last one, fading over days. Nothing is lost. /lamps anywhere."
	_lamps.custom_minimum_size = Vector2(100, 32)
	_lamps.visible = false
	_lamps.pressed.connect(func(): KeepingPanel.open_for(get_tree()))
	keep_row.add_child(_lamps)
	_holdings = HoldingsPanel.new()
	_holdings.visible = false
	col.add_child(_holdings)


func _ready() -> void:
	Session.changed.connect(refresh)
	refresh()


## The first entry follows the LAU's on-chain name/symbol; the rest are a local
## choice for this wallet on this machine.
func _fill_heads(w: String, ps: PlayerState) -> void:
	# The holdings take the look rows' place; in her forms (her teddy bear, or her QFN mascot) heads and outfits do not apply.
	var rows_on := not holdings_open() and Config.characters == "people"
	_head_pick.get_parent().visible = rows_on
	_head_pick.clear()
	_head_pick.add_item("from my LAU: %s (%s %s)" % [ps.head_kind(), ps.lau_name, ps.lau_symbol])
	for k in AvatarHeads.KINDS:
		_head_pick.add_item("%s (my choice, this machine)" % k)
	var pick := AvatarHeads.local_choice(w)
	_head_pick.select(0 if pick == "" else 1 + AvatarHeads.KINDS.find(pick))
	_body_pick.get_parent().visible = rows_on
	_body_pick.select(maxi(0, BODY_KINDS.find(AvatarHeads.local_body(w))))
	_outfit_pick.get_parent().visible = rows_on
	_outfit_pick.clear()
	var drawn: String = Outfits.for_identity(w)["kind"]
	_outfit_pick.add_item("from my wallet: %s (everyone sees this)" % Outfits.LABELS[drawn])
	for k in Outfits.KINDS:
		_outfit_pick.add_item("%s (my choice, this machine)" % Outfits.LABELS[k])
	var own := Outfits.local_choice(w)
	_outfit_pick.select(0 if own == "" else 1 + Outfits.KINDS.find(own))


signal holdings_toggled(open: bool)

var _lq_asking := ""  ## the LAU whose MAP.New lookup is on its way (WP 20.13)
var _lq_failed: Dictionary = {}  ## the last lookup that did not answer (shown as "—")


## "QING   your LAU's: Name (MAP, block N)" from LauQingRead's cache; the first time, asks MAP and draws again.
func _lau_qing_line(ps: PlayerState) -> String:
	if not ps.has_lau():
		return "QING   — (made over a LAU: none yet)"
	var l := LauQingRead.cached(ps.lau)
	if not l.is_empty():
		return LauQing.card_line(l, String(Registry.get_territory(String(l.get("qing", ""))).get("name", "")))
	if String(_lq_failed.get("lau", "")) == ps.lau.to_lower():
		return LauQing.card_line(_lq_failed)  # "QING   — (why)": asked again from Basilica & DO…
	if _lq_asking != ps.lau:
		_lq_asking = ps.lau
		_ask_lau_qing(ps.wallet, ps.lau)
	return "QING   your LAU's: asking MAP…"


var _jr_asking := ""  ## the LAU whose journal is being read (WP 20.14)
var _jr_failed: Dictionary = {}


## "journal  14 lines · newest: … (block N)" from JournalRead's cache; the first time, reads it and draws again.
func _journal_line(ps: PlayerState) -> String:
	if not ps.has_lau():
		return "journal  — (kept by a LAU's SHIO: none yet)"
	var r := JournalRead.cached(ps.lau)
	if not r.is_empty():
		return Journal.card_line(r)
	if String(_jr_failed.get("lau", "")) == ps.lau.to_lower():
		return Journal.card_line(_jr_failed)
	if _jr_asking != ps.lau:
		_jr_asking = ps.lau
		_ask_journal(ps.wallet, ps.lau)
	return Journal.card_line({})


func _ask_journal(wallet: String, lau: String) -> void:
	var r: Dictionary = await JournalRead.read(wallet, lau)
	_jr_asking = ""
	if not bool(r.get("ok", false)):
		_jr_failed = r.duplicate()
		_jr_failed["lau"] = lau.to_lower()
	if is_inside_tree() and visible and Session.player != null and Session.player.lau == lau:
		refresh()


func _ask_lau_qing(wallet: String, lau: String) -> void:
	var l: Dictionary = await LauQingRead.read(wallet, lau)
	_lq_asking = ""
	_lq_failed = l if String(l["state"]) == "unread" else {}
	if is_inside_tree() and visible and Session.player != null and Session.player.lau == lau:
		refresh()


## Unfolds (or folds) the holdings panel under the card; `on` forces a state (tool shots).
func toggle_holdings(on: int = -1) -> void:
	var want: bool = (not _holdings.visible) if on < 0 else on == 1
	if want == _holdings.visible:
		return
	_holdings.visible = want
	_keep.text = "Fold the holdings" if want else "Where to keep it…"
	# The holdings take the look rows' place (the column is a screen tall at 720p).
	for pick in [_head_pick, _body_pick, _outfit_pick]:
		pick.get_parent().visible = not want and Session.wallet != ""
	if want:
		_holdings.refresh()
	holdings_toggled.emit(want)


func holdings_open() -> bool:
	return _holdings != null and _holdings.visible


func _on_head_picked(i: int) -> void:
	if Session.wallet == "":
		return
	AvatarHeads.set_local_choice(Session.wallet, "" if i == 0 else String(AvatarHeads.KINDS[i - 1]))
	Session.changed.emit()


func _on_outfit_picked(i: int) -> void:
	if Session.wallet == "":
		return
	Outfits.set_local_choice(Session.wallet, "" if i == 0 else String(Outfits.KINDS[i - 1]))
	Session.changed.emit()


func _on_body_picked(i: int) -> void:
	if Session.wallet == "":
		return
	AvatarHeads.set_local_body(Session.wallet, String(BODY_KINDS[i]))
	Session.changed.emit()


func refresh() -> void:
	var w := Session.wallet
	if w == "":
		_name.text = "NOT CONNECTED"
		_lines.text = "Connect a browser wallet to see your identity."
		_state.text = ""
		_reason.text = ""
		emblem.visible = false
		sigil.visible = false
		_pkg_row.visible = false
		_body_row.visible = false
		_name_box.visible = false
		_brood_box.visible = false
		_name_for = "~"
		for k in _bodies:
			_bodies[k]["detail"].text = "—"
			_bodies[k]["plate"].modulate = Color(1, 1, 1, 0.45)
		# Hide the whole rows (their labels too) and offer the one thing to do here.
		_head_pick.get_parent().visible = false
		_body_pick.get_parent().visible = false
		_outfit_pick.get_parent().visible = false
		_connect.visible = true
		_keep.visible = false
		_mints.visible = false
		_journal.visible = false
		_lamps.visible = false
		_holdings.visible = false
		return
	emblem.visible = true
	_connect.visible = false
	_keep.visible = true
	_mints.visible = true
	var ps: PlayerState = Session.player
	_journal.visible = ps != null and ps.has_lau()
	_lamps.visible = true
	_show_emblem(w, ps)
	if ps == null:
		_name.text = "READING…"
		_lines.text = w
		_state.text = ""
		return
	_name.text = (ps.username if ps.username != "" else "(no username)").to_upper()
	_fill_heads(w, ps)
	_load_sigil(ps)
	_load_package(ps)
	_load_body(ps)
	_load_name(ps)
	_load_brood(ps)
	var mo = Moiety.of_bars(Session.bars, Session.bars_block)
	var side_line := "side   —" if mo == null else "side   %s%s\n       Σ Hypobar %s vs Σ Epibar %s, block %d" % [Moiety.label(mo.side),
		(" (" + String(Moiety.WHAT[mo.side]) + ")") if String(mo.side) != "" else "", TokenFormat.group(BigInt.to_decimal(mo.hypo)),
		TokenFormat.group(BigInt.to_decimal(mo.epi)), mo.block]
	side_line += "\n" + "\n".join(FourOrders.lines(FourOrders.facts_of(ps, Session.bars, Session.bars_block)))  # WP 21.9
	if World.is_live():  # WP 28.3: ranks from WORLD play, read from what the chain holds (WorldLoot)
		var wl := WorldLootRead.cached(w)
		side_line += "\nworld  %s" % (WorldLoot.line(WorldLoot.ranks(wl)) if not wl.is_empty() else "reading…")
		if wl.is_empty():
			_reload_world(w)
	var rec: PlayerRecord = Session.record
	var spec := PlayerSpecimen.for_wallet(w)
	var tr := OrganismSignature.trait_of(int(spec.get("k", 0)))
	var trait_line := ("trait  %s (your wallet's organism, on you for everyone)" % tr if tr != "" else "trait  — (ORIGO, the bare die: no part of its own)") \
		+ "\nkinds  %s (of 12: your wallet's pad levels, bank by bank)" % PlayerSpecimen.qualities_line(spec)
	var larva_line := Larva.describe(rec.reactions if rec != null and rec.ok else null, rec.complete if rec != null else true,
		ps.has_yue(), rec.block if rec != null else -1)
	_lines.tooltip_text = "wallet %s\nLAU %s\nYUE %s" % [w, ps.lau if ps.has_lau() else "—", ps.yue if ps.has_yue() else "—"]
	var trail_line := Journey.card_line(JourneyBook.current(w), JourneyBook.past(w), ControlsHelp.key_of("journey"))
	trail_line += "\n" + _season_line(w, ps.block)
	trail_line += "\n" + LauMints.card_line(ps)
	trail_line += "\n" + _lau_qing_line(ps)
	trail_line += "\n" + _journal_line(ps)
	_lines.text = "wallet %s\nLAU    %s\nYUE    %s\nSoul %s · Aura %s\n%s\n%s\n%s\n%s\nblock %d" % [
		AccessGates.short(w), AccessGates.short(ps.lau) if ps.has_lau() else "— (none registered)", AccessGates.short(ps.yue) if ps.has_yue() else "— (not started)",
		ps.soul if ps.soul != "" else "—", ps.aura if ps.aura != "" else DeepField.aura(w), side_line, trait_line, larva_line, trail_line, ps.block]
	var rd: Readiness = Session.readiness
	if rd != null:
		var label: String = {"no-account": "NO ACCOUNT", "not-started": "NOT STARTED", "blocked": "BLOCKED",
			"not-ready": "NOT READY FOR WORLD", "fragile": "READY · FRAGILE", "ready": "READY FOR WORLD"}.get(rd.state, rd.state.to_upper())
		_state.text = "%s%s%s" % [label, "  ·  crow (≥ 25 CROWS: universal bouncer)" if ps.is_bouncer() else "",
			"  ·  WITHOUT held (banned from rooms)" if ps.is_banned() else ""]
		_state.add_theme_color_override("font_color", Color("#64e3a8") if rd.state.begins_with("ready") or rd.state == "fragile" else Color("#ffd27a"))
		_reason.text = rd.reason + (("\n" + rd.fragile_reason) if rd.fragile_reason != "" else "")
		if Session.record != null:
			_reason.text += "\n" + Session.record.describe()
		for h in HOLDINGS:
			var v: Dictionary = rd.holdings.get(h[0], {"verdict": "missing", "detail": "—"})
			var b: Dictionary = _bodies[h[0]]
			b["dot"].add_theme_color_override("font_color", VERDICT_COLOR.get(v["verdict"], DeepFieldTheme.MUTED))
			b["plate"].modulate = Color(1, 1, 1, 1.0 if v["verdict"] in ["ok", "thin", "round"] else 0.45)  # lit when held
			b["detail"].text = "%s · %s" % [v["verdict"], v["detail"]]


## A season's best round (WP 15.8): your best verified round this season in the rooms read this session.
func _season_line(w: String, block: int) -> String:
	var states := FairBoard.states()
	var read := 0
	var to := block
	for q in states:
		if states[q].get("ok", false) or not states[q].get("rows", []).is_empty():
			read += 1
			to = maxi(to, int(states[q].get("scanned_to", 0)))
	var best := SeasonBoard.best_of(states, w, Season.index(to))
	var where := String(Registry.get_territory(String(best["qing"])).get("name", "")) if not best.is_empty() else ""
	return "rounds " + SeasonBoard.card_line(best, Season.label_known(to), read, where)


## Your package (Qingdom.player): the LAU's once it is read, the wallet's when there is no LAU; "—" while reading
## (never the wallet's in place of a LAU not read yet).
func _show_emblem(w: String, ps: PlayerState) -> void:
	var who := ""
	var k = null
	if ps != null and ps.ok:
		who = ("lau:" + ps.lau) if ps.has_lau() else ("wallet:" + w)
		k = Qingdom.player(ps.lau if ps.has_lau() else "", w)
	if who == _emblem_for and who != "":
		return
	_emblem_for = who
	emblem.apply(k)
	var subject := ("Your LAU %s" % ps.lau) if ps != null and ps.ok and ps.has_lau() else ("Your wallet %s (no LAU yet)" % w)
	var why := SpecimenPlate.how(k, subject, "(the address mod 953,467,954,114,363)")
	emblem.tooltip_text = why
	Inspector.register(emblem, "Your package", why)


## Reads the LAU's Shio, Rod and Cone once per LAU and draws its sigil; no LAU, no sigil.
func _load_sigil(ps: PlayerState) -> void:
	sigil.visible = ps.has_lau()
	if not ps.has_lau() or ps.lau == _sigil_lau:
		return
	_sigil_lau = ps.lau
	sigil.apply({})
	var got: Dictionary = await LauSigilReader.read(ps.lau, ps.wallet)
	if is_instance_valid(sigil) and _sigil_lau == ps.lau:
		sigil.apply(got)  # a failed read stays "—" until the LAU changes or the game restarts


## WP 10.5: reads the LAU's reactor pair once per LAU (QfnReader: On → Rho → both View()s and Dynamo()s in one
## Multicall3 call, one block) and lays it on her pin map (QfnReactor.build). A check shows ✓ only after its read.
func _load_package(ps: PlayerState) -> void:
	_pkg_row.visible = ps.has_lau()
	if not ps.has_lau() or ps.lau == _pkg_lau:
		return
	_pkg_lau = ps.lau
	_pkg_wallet = ps.wallet
	show_package({}, "reading your LAU's reactor pair…")
	var r: Dictionary = await QfnReader.read(ps.lau, ps.wallet)
	if is_instance_valid(package_view) and _pkg_lau == ps.lau:
		show_package(QfnReactor.build(r), String(r.get("error", "")))  # a failed read stays "—" until the LAU changes


## Your body: TardigradeBook's design for your wallet (its LAU's Rod SHA registers, one block); "—" until it is read.
func _load_body(ps: PlayerState) -> void:
	_body_row.visible = ps.has_lau()
	if not ps.has_lau():
		return
	body_view.lau_wallet = ps.wallet.to_lower()
	var des := TardigradeBook.request(ps.wallet, body_view)
	show_body(des, TardigradeBook.state_of(ps.wallet))


## Your name, drawn (WP 17.8): the Username your LAU returned at the player read's block, walked by her turtle. A
## LAU with no Username (or none read) draws nothing.
## WP 20.8: her brood and cabinet from what Session has read (no reads here; each row says its source and block).
func _load_brood(ps: PlayerState) -> void:
	var b := Brood.of(Brood.facts_from(ps, Session.record, Session.moves, Session.bars, Session.bars_block))
	var names := {}
	for q in Session.bars:
		var t: Dictionary = Registry.get_territory(String(q))
		if not t.is_empty():
			names[q] = String(t.get("name", ""))
	var d := MineralCabinet.of(ps, Session.bars, Session.bars_block, names)
	brood_view.show_brood(b, d)
	var lines: PackedStringArray = [String(b["line"])]
	for e in b["members"]:
		lines.append(Brood.row_line(e))
	lines.append("Cabinet (Leonhard 1826 Oryktognosie, TSVOS Vol. 9):")
	for e in d:
		lines.append(MineralCabinet.line_of(e))
	lines.append("From Maria's work: the eight specimens and their stages (E0 180‰ … E5 1000‰), the four minerals. Ours: which read grows each, the thresholds, the drawings.")
	_brood_text.text = "\n".join(lines)
	_brood_box.visible = true


func _load_name(ps: PlayerState) -> void:
	_name_box.visible = ps.has_lau()
	if not ps.has_lau():
		return
	var key := "%s|%s|%d" % [ps.lau, ps.username, ps.block]
	if key == _name_for:
		return
	_name_for = key
	show_name(NameTurtle.of(ps.username, "your LAU %s's Username" % AccessGates.short(ps.lau), ps.block) if ps.ok else {},
		"—" if not ps.ok else "Your LAU has no Username yet: there is no name to draw.")


## Shows a NameTurtle model, or {} with why nothing is drawn.
func show_name(m: Dictionary, why: String = "—") -> void:
	name_view.apply(m, why)
	name_view.visible = not m.is_empty()
	if m.is_empty():
		_name_title.text = "YOUR NAME, DRAWN · —"
		_name_text.text = why
		return
	_name_title.text = "YOUR NAME, DRAWN · the S# turtle plate"
	_name_text.text = "“%s”: your LAU's Username, block %s · METAFONT paths, tension 22/10, no shear · 2,352 vertices in 6 stalks × 392, kept as κ/τ + the first frame and drawn from them%s" % [
		String(m["text"]), TokenFormat.group(str(int(m["block"]))),
		(" · %d not in the turtle's font: the die mark ◇" % int(m["missing"])) if int(m["missing"]) > 0 else ""]


## Shows a design (or {} with the book's state: reading / failed / none).
func show_body(des: Dictionary, state: String = "") -> void:
	if des.is_empty():
		var note: String = {"reading": "reading your LAU's curve…", "none": "no LAU yet", "failed": "— (the read failed; tried again soon)"}.get(state, "—")
		body_view.apply({}, note)
		_body_title.text = "YOUR BODY · —"
		_body_text.text = note
		return
	body_view.apply(des)
	_body_title.text = "YOUR BODY · your teddy bear, grown from your LAU's curve"
	_body_text.text = "R %d · r %d · d %d · block %d\nTimeline: a YI from your registers becomes your LAU's curve, then your bear: the plush, the curve stitched on its back, your Shio in its sewn heart." % [
		int(des["R"]), int(des["r"]), int(des["d"]), int(des.get("block", -1))]
	_body_title.add_theme_color_override("font_color", des.get("color", Color.WHITE))


## Shows a built package (or {} before a read) with a note (the read's error, or what is happening).
func show_package(d: Dictionary, note: String = "") -> void:
	package_view.apply(d)
	if d.is_empty() or not bool(d.get("measured", false)):
		_pkg_title.text = "YOUR PACKAGE · —"
		_pkg_lanes.text = note if note != "" else "—"
		package_view.tooltip_text = "Your LAU's reactor pair as the QFN-16 package: — (%s)" % (note if note != "" else "not read yet")
		return
	var lam := {"gold": "gold", "platinum": "platinum", "copper": "copper-rose"}[String(d.material)] as String
	var organism: String = ("%s %s" % [d.id, d.pkg.name]) if int(d.pkg.k) else "ORIGO, the bare die"
	var st := {"bonded": "bonded", "saturated": "before Bond", "mixed": "half bonded"}.get(d.get("state"), "") as String
	_pkg_title.text = "YOUR PACKAGE · %s · %s%s" % [organism, lam, (" · " + st) if st != "" else ""]
	_pkg_title.add_theme_color_override("font_color", QfnPackage.FOIL[String(d.material)][1])
	_pkg_lanes.text = QfnReader.lanes_line(d) + (("\n" + note) if note != "" else "")
	package_view.tooltip_text = ("Your LAU's Shio %s, its Rod and Cone (SHIO.Rho()), both SHA.View()s and Dynamo()s read at block %d, " +
		"laid on the QFN-16 pin map (QFN.md §5.1): north Signal · Channel, east Element · Dynamo, south Chin · Monopole, " +
		"west Secret · Coordinate (Rod in, Rod out, Cone in, Cone out); Pin 0 Base · Identity · Foundation.\n" +
		"Each check is redone here in exact integer maths, P = 953,467,954,114,363. A pad lights by its number's two low bits.\n" +
		"The organism is the first of the 18 primes dividing (LAU address mod P), as the site draws it; the laminate is gold when " +
		"the rotor pads (north + east) outshine the stator (south + west), else copper-rose. Drawn as the specimen plate (lib/qfn.js " +
		"svg(), ported: SpecimenPlate). The pin map and the plate are Maria's; the organism rule, the pad lighting and the laminate rule " +
		"are the site's; the kingdom sigils on the banks are ours.") % [
		String(d.shio), int(d.block)]


var _grid: GridContainer


## The four bodies two by two when there is room, else one under another (the front door's column is narrow).
func _fit_grid() -> void:
	if _grid:
		_grid.columns = 2 if size.x >= 600.0 else 1


## WP 28.3: read the WORLD ranks once, then redraw the card's lines (the cached read fills `world  …`).
var _world_asked := ""
func _reload_world(w: String) -> void:
	if _world_asked == w:
		return
	_world_asked = w
	var f: Dictionary = await WorldLootRead.read(w)
	if is_inside_tree() and not f.is_empty():
		refresh()

