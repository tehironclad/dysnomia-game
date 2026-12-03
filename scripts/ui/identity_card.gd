class_name IdentityCard
extends PanelContainer
## The connected player's face (WP 4.2/4.3): their Aura drawn as a Deep Field
## picture (Aura = uint160(wallet) % MotzkinPrime, the contract's own formula),
## LAU, Username, Soul, Aura, YUE, and WORLD readiness with per-holding
## verdicts, which are also shown as the four bodies (Fomalhaute, Fornax,
## Tethys, Phobos) lighting up.

const HOLDINGS := [["fomalhaute", "FOMALHAUTE", "on your LAU"], ["fornax", "FORNAX", "on your LAU"],
	["tethys", "TETHYS", "anywhere"], ["qzu", "PHOBOS · qZů", "anywhere"]]
const VERDICT_COLOR := {"ok": Color("#64e3a8"), "thin": Color("#ffd27a"), "round": Color("#ffd27a"),
	"low": Color("#ffb070"), "wrong-place": Color("#ff8fa0"), "missing": Color("#5d6578")}

var emblem: DeepFieldView
var sigil: LauSigilView  ## the LAU's YI sigil (WP 9.3): Shio, Rod, Cone
var _sigil_lau := ""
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
	emblem = DeepFieldView.new()
	emblem.custom_minimum_size = Vector2(96, 96)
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
	info.add_child(_lines)
	_state = Label.new()
	_state.theme_type_variation = "MonoLabel"
	col.add_child(_state)
	_reason = Label.new()
	_reason.theme_type_variation = "MutedLabel"
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_reason)
	var grid := GridContainer.new()
	grid.columns = 2
	col.add_child(grid)
	for h in HOLDINGS:
		var l := Label.new()
		l.theme_type_variation = "MonoLabel"
		l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		l.text = "●  " + h[1]
		grid.add_child(l)
		var d := Label.new()
		d.theme_type_variation = "MutedLabel"
		d.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
		grid.add_child(d)
		_bodies[h[0]] = {"dot": l, "detail": d}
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
	col.add_child(_keep)
	_holdings = HoldingsPanel.new()
	_holdings.visible = false
	col.add_child(_holdings)


func _ready() -> void:
	Session.changed.connect(refresh)
	refresh()


## The first entry follows the LAU's on-chain name/symbol; the rest are a local
## choice for this wallet on this machine.
func _fill_heads(w: String, ps: PlayerState) -> void:
	var rows_on := not holdings_open()  # the holdings take the look rows' place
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
		for k in _bodies:
			_bodies[k]["detail"].text = "—"
		# Hide the whole rows (their labels too) and offer the one thing to do here.
		_head_pick.get_parent().visible = false
		_body_pick.get_parent().visible = false
		_outfit_pick.get_parent().visible = false
		_connect.visible = true
		_keep.visible = false
		_holdings.visible = false
		return
	emblem.visible = true
	_connect.visible = false
	_keep.visible = true
	var p := DeepField.for_identity(w)
	emblem.apply_params(p, "Your Aura, %s = uint160(%s) %% 953,467,954,114,363 (the contract's formula), drawn as a Julia set." % [DeepField.aura(w), w])
	var ps: PlayerState = Session.player
	if ps == null:
		_name.text = "READING…"
		_lines.text = w
		_state.text = ""
		return
	_name.text = (ps.username if ps.username != "" else "(no username)").to_upper()
	_fill_heads(w, ps)
	_load_sigil(ps)
	_lines.text = "wallet %s\nLAU    %s\nYUE    %s\nSoul %s · Aura %s\nblock %d" % [
		w, ps.lau if ps.has_lau() else "— (none registered)", ps.yue if ps.has_yue() else "— (not started)",
		ps.soul if ps.soul != "" else "—", ps.aura if ps.aura != "" else DeepField.aura(w), ps.block]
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
			b["detail"].text = "%s · %s" % [v["verdict"], v["detail"]]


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
