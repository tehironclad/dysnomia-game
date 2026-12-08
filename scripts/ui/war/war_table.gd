class_name WarTable
extends PanelContainer
## The war table (Phase 14.2, LEARNINGS §81): a siege at this QING, previewed with your real numbers. WORLD and WAR are
## NOT deployed: everything here is PREVIEW, ruled by WorldRules/WarRules (her listing), and nothing is sent.
##   left   YOUR SHEET: reach (Yeo), roll (Su's Charge now, its kind and ceiling: Fomalhaute on your LAU), stake (your
##          Hypobar here after a Su: what a take banks), loot (Dione VITUS), renown (Deimos), the wagon's wheels.
##          Each from a simulation from your wallet at a block; unread is "—".
##   middle the board: the 9 × 9 cells round the centre, your reach; pick a cell.
##   right  THE ROLL at that cell against an empty cell (every cell at launch) or a cell a player here took first with
##          their bars now (a what-if, named as one); then the raid (WAR.Faa) and your keep's name (GWAT).
## Opened from the World plinth (CoreActions.open_world) and `--war` in screenshot.gd.

signal closed

static var _ref: WeakRef = null

const GOLD := Color("#ffd27a")
const ICE := Color("#9be7ff")
const MUTED := Color("#9aa3b5")
const TEXT := Color("#d9dde8")
const GOOD := Color("#64e3a8")
const BAD := Color("#ff8a7a")

var territory: Dictionary = {}
var state: TerritoryState = null
var board: WarBoard
var _sheet: VBoxContainer
var _roll: VBoxContainer
var _head: Label
var _badge: Label
var _foot: Label
var _code_btn: Button
## Read once on open: {beat, su, fomal, asset_name, asset_symbol, block}; absent = unread.
var d := {}
var rivals: Array = []  ## [{label, hypobar}] from the board here, you excluded
var against := 0  ## 0 = an empty cell; i = rivals[i - 1]
var cells: WorldCells = null  ## the board read from WORLD (Phase 14.3), only once World watch verifies a wired WORLD
var _cell := Vector2i(0, 0)  ## the centre: the one cell every reach covers
var _muster: Label
var _mark_btn: Button
var _clear_btn: Button
var _siege_btn: Button


static func open(host: Node, p_territory: Dictionary, p_state: TerritoryState = null) -> WarTable:
	close_open()
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.name = "WarLayer"
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := WarTable.new()
	p.territory = p_territory
	p.state = p_state
	center.add_child(p)
	host.add_child(layer)
	var prev := Input.mouse_mode
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	p.closed.connect(func():
		Input.set_mouse_mode(prev)
		layer.queue_free())
	_ref = weakref(p)
	return p


static func close_open() -> void:
	if is_open():
		(_ref.get_ref() as WarTable).close()
	_ref = null


static func is_open() -> bool:
	return _ref != null and _ref.get_ref() != null and is_instance_valid(_ref.get_ref())


func _init() -> void:
	theme = DeepFieldTheme.get_theme()
	var sb := DeepFieldTheme.accent_style(GOLD, 0.97)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	_head = Label.new()
	_head.theme_type_variation = "DisplayLabel"
	top.add_child(_head)
	_badge = Label.new()
	_badge.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	_badge.add_theme_color_override("font_color", GOLD)
	_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_badge)
	var x := Button.new()
	x.text = "Close"
	x.pressed.connect(close)
	top.add_child(x)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_sheet = _col(row, 350)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 4)
	row.add_child(mid)
	board = WarBoard.new()
	board.custom_minimum_size = Vector2(400, 440)
	board.sel = _cell
	board.picked.connect(func(di, dj):
		_cell = Vector2i(di, dj)
		_fill_roll()
		_fill_muster())
	mid.add_child(board)
	# The muster (WP 14.5): your party's target, shared over the game server. Coordination only, never a claim.
	_muster = Label.new()
	_muster.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	_muster.add_theme_color_override("font_color", WarBoard.MUSTER)
	_muster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_muster.custom_minimum_size = Vector2(400, 0)
	mid.add_child(_muster)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	mid.add_child(mrow)
	_mark_btn = Button.new()
	_mark_btn.text = "Mark for my party"
	_mark_btn.pressed.connect(func(): _send_mark(false))
	mrow.add_child(_mark_btn)
	_clear_btn = Button.new()
	_clear_btn.text = "Clear mark"
	_clear_btn.pressed.connect(func(): _send_mark(true))
	mrow.add_child(_clear_btn)
	_siege_btn = Button.new()
	_siege_btn.text = "Siege…"
	_siege_btn.tooltip_text = "Your party's turn order at the mark: take, then raid; each turn proven by its receipt."
	_siege_btn.pressed.connect(func(): SiegePanel.open(get_tree().root, territory))
	mrow.add_child(_siege_btn)
	_roll = _col(row, 350)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	_code_btn = Button.new()
	_code_btn.text = "Code (disabled)"
	_code_btn.disabled = true
	bottom.add_child(_code_btn)
	_foot = Label.new()
	_foot.theme_type_variation = "MutedLabel"
	_foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.custom_minimum_size = Vector2(980, 0)
	_foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_foot)


func _col(parent: Node, w: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	c.custom_minimum_size = Vector2(w, 420)
	parent.add_child(c)
	return c


func _ready() -> void:
	_head.text = "WAR TABLE"
	_badge.text = "PREVIEW · %s · %s" % [String(territory.get("name", "—")), World.headline()]
	_code_btn.tooltip_text = "WORLD is not deployed: nothing to call." if not World.is_live() \
		else "WORLD is live, but Code waits for the launch kit (WP 6.3)."
	_foot.text = ("Rules: her WORLD and WAR listing, read by us (WorldRules, WarRules). The argument order, the ledger's push "
		+ "rules and the raid's high-water store are confirmed by the launch kit (WP 6.3). Nothing here is sent. %s") % _code_btn.tooltip_text
	_rivals()
	_fill_sheet()
	_fill_roll()
	_fill_muster()
	var net := get_node_or_null("/root/Net")
	if net != null and net.has_signal("party_changed"):
		net.party_changed.connect(func(_pt): _fill_muster())
	load_numbers()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Your party's mark here (Net.party, NetParty): the pennant on the board and the line under it.
func _fill_muster() -> void:
	var net := get_node_or_null("/root/Net")
	var pt: Dictionary = net.get("party") if net != null and net.get("party") is Dictionary else {}
	var here := String(territory.get("address", "")).to_lower()
	var st := WarReady.muster_state(pt, here, String(Session.wallet), net != null and net.client != null and net.client.has_muster(), _cell)
	_muster.text = String(st["line"])
	board.mustered = st["mark"] is Vector2i
	if board.mustered:
		board.muster = st["mark"]
	board.queue_redraw()
	_mark_btn.visible = bool(st["in_party"])
	_clear_btn.visible = bool(st["in_party"]) and board.mustered
	_siege_btn.visible = bool(st["in_party"]) and board.mustered
	_mark_btn.disabled = not bool(st["can_mark"])
	_mark_btn.tooltip_text = String(st["why"])
	_clear_btn.disabled = not bool(st["can_send"])


func _send_mark(clear: bool) -> void:
	var net := get_node_or_null("/root/Net")
	if net == null:
		return
	var why: String = net.mark_for_party(_cell.x, _cell.y, clear)
	if why != "":
		_muster.text = why


func _rivals() -> void:
	rivals.clear()
	if state == null:
		return
	var me := String(Session.wallet).to_lower()
	for r in state.board:
		if String(r["wallet"]).to_lower() == me:
			continue
		rivals.append({"label": NetProto.short_wallet(String(r["wallet"])), "hypobar": r["hypobar"]})
		if rivals.size() >= 3:
			break


## Reads your numbers here: Beat and Su simulated from your wallet, your Fomalhaute on the LAU, the asset's name.
func load_numbers() -> void:
	var w := String(Session.wallet)
	var ps: PlayerState = Session.player
	await _read_asset()
	if not is_instance_valid(self):
		return
	await _read_cells(ps.yue if ps != null and ps.ok else "")
	if not is_instance_valid(self):
		return
	if w == "" or ps == null or not ps.ok:
		d["none"] = "Connect a wallet: the sheet is yours."
		_fill_sheet()
		_fill_roll()
		return
	if ps.has_lau():
		var f := ps.balance("fomalhaute", "lau")
		var read: Dictionary = ps.holdings_read.get("fomalhaute", {})
		if not read.has("lau") or bool(read["lau"]):
			d["fomal"] = f
	if not ps.has_yue():
		d["none"] = "No YUE yet: Su, Beat and Code all wait for SEI.Start (the beginning levels)."
		_fill_sheet()
		_fill_roll()
		return
	var bt: Dictionary = await Moves.beat_preview(w, String(territory.get("waat", "0")))
	var su: Dictionary = await Moves.su_preview(w, ps.yue, String(territory.get("address", "")))
	if not is_instance_valid(self):
		return
	d["beat"] = bt
	d["su"] = su
	_fill_sheet()
	_fill_roll()


## The asset's name() and symbol() (what a keep here would be named after). Territory data, read for guests too.
func _read_asset() -> void:
	if state == null or not state.asset.has_value():
		return
	var a := String(state.asset.value)
	var res: Array = await Chain.multicall.run([Multicall.make_call(a, "name()"), Multicall.make_call(a, "symbol()")], "", "latest")
	var nm = Multicall.value(res[0], ["string"]) if res.size() > 0 else null
	var sy = Multicall.value(res[1], ["string"]) if res.size() > 1 else null
	if nm != null:
		d["asset_name"] = String(nm[0])
	if sy != null:
		d["asset_symbol"] = String(sy[0])


## The board from WORLD itself (only when World watch reads it live and wired).
func _read_cells(yue: String) -> void:
	if not World.is_live():
		return
	var vitus := String(World.found.get("WORLD", {}).get("points", {}).get("vitus", ""))
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	cells = await WorldCells.read(World.address_of("WORLD"), vitus, String(territory.get("address", "")).to_lower(), lat_w, lon_w, yue)
	if not is_instance_valid(self):
		return
	board.live = cells.ok
	board.values = cells.cells
	board.taken = cells.captures
	board.queue_redraw()
	_badge.text = ("LIVE · %s · read at block %d" % [String(territory.get("name", "—")), cells.block]) if cells.ok \
		else ("WORLD live · the board did not read: %s" % cells.why)
	_fill_roll()


func _live() -> bool:
	return cells != null and cells.ok


func _beat_ok() -> bool:
	return d.has("beat") and bool(d["beat"].get("ok", false))


func _su_ok() -> bool:
	return d.has("su") and bool(d["su"].get("ok", false))


func _bv(key: String):
	return BigInt.from_hex(String(d["beat"]["values"][key])) if _beat_ok() else null


func _sv(key: String):
	return d["su"]["values"][key] if _su_ok() else null


static func _n(v) -> String:
	return "—" if v == null else TokenFormat.group(BigInt.to_decimal(BigInt.coerce(v)))


func _fill_sheet() -> void:
	_clear(_sheet)
	_title(_sheet, "YOUR SHEET", "simulated from your wallet")
	if d.has("none") and not d.has("beat"):
		_text(_sheet, String(d["none"]), GOLD)
	var yeo = _bv("yeo")
	var charge = _sv("charge")
	var waiting := "—" if d.has("none") else "reading…"
	var blk := "block %d" % int(d["beat"].get("block", -1)) if _beat_ok() else ("—" if d.has("beat") else waiting)
	_row(_sheet, "Reach (Yeo)", "±" + _n(yeo) + (" · the centre cell only" if yeo != null and BigInt.is_zero(yeo) else ""), "META.Beat · " + blk)
	var kind := WorldRules.charge_kind(charge) if charge != null else ""
	var kind_words: String = {"none": "Code would do nothing", "one": "always 1: none of this QING's token on your LAU",
		"roll": "a roll, new every block"}.get(kind, "")
	_row(_sheet, "Roll (Charge)", _n(charge) + ("  · " + kind_words if kind_words != "" else ""),
		"CHEON.Su · " + ("block %d" % int(d["su"].get("block", -1)) if _su_ok() else ("—" if d.has("su") else waiting)))
	_row(_sheet, "Roll ceiling", _n(d.get("fomal")) + "  (Fomalhaute on your LAU, wei)", "your LAU's balance")
	_row(_sheet, "Stake", _n(_sv("hypo_after")) + " Hypobar here after a Su", "what a take banks into the cell")
	_row(_sheet, "Loot", _n(_bv("dione")) + " VITUS a take", "Dione, META.Beat")
	_row(_sheet, "Renown", _n(_bv("deimos")) + " creator credit a take", "Deimos, META.Beat")
	var wag := Wagon.of(Session.readiness, Session.player, String(Session.wallet))
	_row(_sheet, "Wheels", Wagon.short(wag), "the four holdings (Beat panics without them)")
	if d.has("beat") and not _beat_ok():
		_text(_sheet, String(d["beat"].get("message", "Beat: —")) + " → a Code here would revert.", BAD)
		board.note = "your reach: — (Beat fails here)"
		board.queue_redraw()
	if d.has("su") and not _su_ok():
		_text(_sheet, "Su: " + String(d["su"].get("message", "—")), BAD)
	if _beat_ok():
		var r := WorldRules.reach_on_board(yeo)
		board.set_reach(int(r["cells"]), bool(r["beyond"]))


func _fill_roll() -> void:
	_clear(_roll)
	board.sel = _cell
	board.queue_redraw()
	_title(_roll, "THE ROLL", "cell (%+d, %+d) from the centre" % [_cell.x, _cell.y])
	var choose := Button.new()
	var cell_v := PackedInt64Array()
	var unread_cell := false
	if against == 0 or against > rivals.size():
		against = 0
		if _live():
			var k := WorldCells.key(_cell.x, _cell.y)
			unread_cell = not cells.cells.has(k)
			cell_v = cells.cells.get(k, PackedInt64Array())
			choose.text = "Against: this cell now (%s, block %d)" % ["—" if unread_cell else _n(cell_v), cells.block]
		else:
			choose.text = "Against: an empty cell (every cell at launch)"
	else:
		var rv: Dictionary = rivals[against - 1]
		cell_v = rv["hypobar"]
		choose.text = "Against: %s's cell, if they took it first (%s)" % [rv["label"], _n(cell_v)]
	choose.tooltip_text = ("Cycle: this cell as WORLD holds it" if _live() else "Cycle: an empty cell") + ", then a cell a player here took first with their Hypobar here now (a what-if)."
	choose.disabled = rivals.is_empty()
	choose.pressed.connect(func():
		against = (against + 1) % (rivals.size() + 1)
		_fill_roll())
	_roll.add_child(choose)
	if _live():
		var cap: Dictionary = cells.captures.get(WorldCells.key(_cell.x, _cell.y), {})
		_text(_roll, ("last taken by YUE %s at block %d (tx %s…)" % [NetProto.short_wallet(String(cap["yue"])), int(cap["block"]), String(cap["tx"]).left(10)])
			if not cap.is_empty() else "no take here confirmed by a receipt", MUTED)
	if unread_cell:
		_text(_roll, "This cell's value is unread (—): no outcome without it.", MUTED)
	elif not (_beat_ok() or (d.has("beat"))):
		_text(_roll, "Reading your Beat and Su here…" if not d.has("none") else String(d["none"]), MUTED)
	else:
		var inp := {"qing_ok": true, "beat_ok": _beat_ok(), "di": _cell.x, "dj": _cell.y, "cell": cell_v,
			"charge": _sv("charge") if _su_ok() else PackedInt64Array(), "hypobar": _sv("hypo_after") if _su_ok() else PackedInt64Array(),
			"yeo": _bv("yeo") if _beat_ok() else PackedInt64Array(), "dione": _bv("dione") if _beat_ok() else PackedInt64Array(),
			"deimos": _bv("deimos") if _beat_ok() else PackedInt64Array()}
		if not _su_ok():
			_text(_roll, "Your roll is unread (—): the outcome waits for Su's simulation.", MUTED)
		else:
			var o := WorldRules.code(inp)
			for s in o["steps"]:
				_text(_roll, "· " + s, TEXT)
			var col: Color = {"taken": GOOD, "held": GOLD, "no-op": GOLD, "revert": BAD}.get(o["result"], TEXT)
			_text(_roll, String(o["result"]).to_upper() + ": " + String(o["why"]), col)
			var kind := WorldRules.charge_kind(inp["charge"])
			if kind == "roll" and d.has("fomal") and o["result"] != "revert":
				var share := WorldRules.roll_share(d["fomal"], cell_v)
				if share >= 0.0:
					_text(_roll, "This roll is this block's. If rolls spread evenly below your ceiling (our assumption, not the chain's), about %s of blocks would take it." % _pct(share), MUTED)
	var war_live := World.is_live() and World.address_of("WAR") != ""
	_title(_roll, "THE RAID", "WAR.Faa" if war_live else "WAR.Faa · not deployed")
	if _live():
		var mine := ""
		if cells.credit.has(_cell.x):
			mine = " Your credit at this latitude: %s." % _n(cells.credit[_cell.x])
		_text(_roll, "This QING's ladder: %d of its first %d places hold a creator (block %d).%s A raid on one: H2O to your YUE when your roll beats its mark; CO2 up for everyone." % [
			cells.creators(), cells.ladder.size(), cells.block, mine], TEXT)
	else:
		_text(_roll, "A raid aims at a place on this QING's creator ladder (someone's credit from a take). At launch the ladder is empty: Faa returns 0, nothing minted. Struck: H2O to your YUE, CO2 up for everyone.", TEXT)
	_title(_roll, "YOUR KEEP", "GWAT.Gwat" if World.is_live() and World.address_of("GWAT") != "" else "GWAT.Gwat · not deployed")
	var un := Session.player.username if Session.player != null and Session.player.username != "" else "<your name>"
	var an := String(d.get("asset_name", "—"))
	var sy := String(d.get("asset_symbol", "—"))
	_text(_roll, "%s · %s" % [WarRules.gwat_name(un, an), WarRules.gwat_symbol(sy)], GOLD)
	_text(_roll, "One per QING per YUE, spawned from a raid's roll; drain-locked forever (nothing sent to it comes back).", MUTED)


static func _pct(s: float) -> String:
	if s >= 0.9999:
		return "all but a sliver"
	if s <= 0.0001:
		return "almost none"
	return "%d %%" % int(round(s * 100.0))


func _clear(c: Node) -> void:
	for n in c.get_children():
		c.remove_child(n)
		n.queue_free()


func _title(c: Node, t: String, sub: String) -> void:
	var l := Label.new()
	l.text = t + ("   " + sub if sub != "" else "")
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_BODY)
	l.add_theme_color_override("font_color", ICE)
	c.add_child(l)


func _row(c: Node, k: String, v: String, src: String) -> void:
	var l := Label.new()
	l.text = "%s  %s" % [k, v]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
	l.add_theme_color_override("font_color", TEXT)
	c.add_child(l)
	var s := Label.new()
	s.text = "   " + src
	s.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	s.add_theme_color_override("font_color", MUTED)
	c.add_child(s)


func _text(c: Node, t: String, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	l.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	l.add_theme_color_override("font_color", col)
	c.add_child(l)
