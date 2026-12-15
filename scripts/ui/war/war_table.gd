class_name WarTable
extends PanelContainer
## The war table (Phase 14.2, LEARNINGS §81): a siege at this QING, previewed with your real numbers. WORLD and WAR are
## NOT deployed: everything here is PREVIEW, ruled by WorldRules/WarRules (her listing), and nothing is sent. At launch the
## launch kit (WP 6.3, WorldMoves) switches the Code and Raid buttons on, once World watch has verified a wired WORLD AND
## the launch-day smoke's answers are in WorldRules.LAUNCH; each is then simulated from the wallet, signed, proven by its
## receipt (VITUS / H2O minted to you: your YUE and/or wallet by the WORLD's flavour, WorldFlavour, WP 14.7) and the board
## and purse re-read.
##   left   YOUR SHEET: reach (Yeo), roll (Su's Charge now, its kind and ceiling: Fomalhaute on your LAU), stake (your
##          Hypobar here after a Su: what a take banks), loot (Dione VITUS), renown (Deimos), the wagon's wheels.
##          Each from a simulation from your wallet at a block; unread is "—".
##   middle the board: the 17 × 17 cells round the centre, your reach; pick a cell.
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
var _claim_btn: Button  ## WP 30.5: Claim ×N empty cells in one signature (ClaimBatch)
var _raid_btn: Button
var _next_btn: Button
var _raid_pos := -1  ## the ladder place a raid aims at (WorldMoves.next_target)
var _busy := false
var purse := {}  ## WorldMoves.purse_take: {block, vitus?, h2o?, co2?}; absent = unread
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
var _orders: Label  ## WP 38: this town's open calls and bounties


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


## WP 29.1: pick the cell named by Code's two arguments (a lost cell's "Win it back", a cell you stand on); a cell off
## this QING's 17 × 17 board leaves the pick as it was. → true when picked.
func focus_args(lat: String, lon: String) -> bool:
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	if lat_w == "" or lon_w == "":
		return false
	var off := WorldCells.offset_of(LaunchSmoke.centre_args(String(WorldRules.LAUNCH.get("order", "")), lat_w, lon_w), lat, lon)
	if off.is_empty():
		return false
	focus_cell(int(off["di"]), int(off["dj"]))
	return true


## WP 29.3: pick a board cell by its offset.
func focus_cell(di: int, dj: int) -> void:
	_cell = Vector2i(clampi(di, -WorldRules.BOARD_HALF, WorldRules.BOARD_HALF), clampi(dj, -WorldRules.BOARD_HALF, WorldRules.BOARD_HALF))
	board.sel = _cell
	if is_inside_tree():
		_fill_roll()
		_fill_muster()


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
		_fill_muster()
		_sim_keep_code())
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
	var ob := Button.new()  # WP 38: calls to arms and bounties at the aimed cell
	ob.text = "Orders…"
	ob.tooltip_text = "Call your side to the aimed cell, or put VITUS or H2O on it as a bounty (one room line each)."
	ob.pressed.connect(func(): WarOrdersPanel.open_for(get_tree(), _cell))
	mrow.add_child(ob)
	_orders = Label.new()
	_orders.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	_orders.add_theme_color_override("font_color", GOLD)
	_orders.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_orders.custom_minimum_size = Vector2(400, 0)
	mid.add_child(_orders)
	_roll = _col(row, 350)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	_code_btn = Button.new()
	_code_btn.text = "Code (disabled)"
	_code_btn.disabled = true
	_code_btn.pressed.connect(_do_code)
	bottom.add_child(_code_btn)
	_claim_btn = Button.new()
	_claim_btn.text = "Claim ×N (disabled)"
	_claim_btn.disabled = true
	_claim_btn.pressed.connect(_do_claim)
	bottom.add_child(_claim_btn)
	_raid_btn = Button.new()
	_raid_btn.text = "Raid (disabled)"
	_raid_btn.disabled = true
	_raid_btn.pressed.connect(_do_raid)
	bottom.add_child(_raid_btn)
	_next_btn = Button.new()
	_next_btn.text = "›"
	_next_btn.tooltip_text = "Aim the raid at the next place on the ladder that holds a creator."
	_next_btn.disabled = true
	_next_btn.pressed.connect(func():
		_raid_pos = WorldMoves.next_target(cells.ladder, _raid_pos + 1) if _live() else -1
		_fill_buttons()
		_read_raid())
	bottom.add_child(_next_btn)
	_foot = Label.new()
	_foot.theme_type_variation = "MutedLabel"
	_foot.add_theme_font_size_override("font_size", DeepFieldTheme.FS_MIN)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_foot.custom_minimum_size = Vector2(760, 0)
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
	_fill_buttons()
	_rules_foot()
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
## WP 38: this town's open calls and bounties under the board (WarOrdersRead; "" when none or unread).
func _read_orders() -> void:
	var r: Dictionary = await WarOrdersRead.read()
	if not is_instance_valid(self) or _orders == null or not bool(r.get("ok", false)):
		return
	var q := String(territory.get("address", "")).to_lower()
	var bits: Array = []
	var head := int(r["block"])
	for c in WarCalls.open(r["calls"]):
		if String(c["qing"]) == q:
			bits.append("⚔ %d,%d for %s · %s left" % [int(c["di"]), int(c["dj"]), SideWar.label(String(c["side"])) if SideWar.is_side(String(c["side"])) else "no side",
				WarCalls.left_text(int(c["until"]) - head)])
	for o in r["bounties"]:
		if String(o["qing"]) == q and String(o["status"]) == "open":
			bits.append("💰 %s on %d,%d" % [Bounties.worth(o["wei"], String(o["token"])), int(o["di"]), int(o["dj"])])
	_orders.text = ("ORDERS HERE · " + " · ".join(bits.slice(0, 4)) + (" · +%d" % (bits.size() - 4) if bits.size() > 4 else "")) if not bits.is_empty() else ""


func load_numbers() -> void:
	_read_orders()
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
	_sim_keep_code()


## The footer's rules line with the Code button's reason (refreshed after a keep's simulation; a message from a move keeps it).
func _rules_foot() -> void:
	_foot.text = ("Rules: the WORLD and WAR listing, read by us (WorldRules, WarRules). The argument order, the ledger's push "
		+ "rules and the raid's high-water store are confirmed by the launch-day smoke. %s") % _code_btn.tooltip_text


## WP 30.3: the aimed place's mark (eWAR.Taan, the launch kit's public view), your roll this block (Faa simulated from your
## wallet: its return value; nothing sent) and who set the mark (RaidLog: the latest strike there). Unread stays null ("—").
func _read_raid() -> void:
	if not _live() or _raid_pos < 0 or World.flavour != WorldFlavour.ENTROPY:
		return  # Taan is the launch kit's (Maria's WAR keeps no readable mark)
	var war := World.address_of("WAR")
	var q := String(territory.get("address", "")).to_lower()
	var pos := _raid_pos + 1
	var head: int = await Chain.refresh_head()
	var at = head if head > 0 else "latest"
	var mk: Dictionary = await Chain.rpc.call_decoded(war, "Taan(address,uint256)", [q, str(pos)], ["uint256"], "", at)
	var roll = null
	if String(Session.wallet) != "":
		var fr: Dictionary = await Chain.rpc.call_decoded(war, "Faa(address,uint256)", [q, str(pos)], ["uint256"], String(Session.wallet), at)
		if bool(fr.get("ok", false)):
			roll = BigInt.from_hex(String(fr["values"][0]))
	var ix: Dictionary = await RaidLog.refresh(war, World.point("WAR", "h2o"), World.deployed_block())
	if not is_instance_valid(self) or pos != _raid_pos + 1:
		return
	var h := RaidLog.holder(RaidLog.rows(), q, pos) if bool(ix.get("ok", false)) else {}
	var hn := ""
	if not h.is_empty():
		hn = _holder_name({"wallet": String(h["wallet"])})
		if hn == "YOU":
			hn = "you"
	d["raid"] = {"pos": pos, "block": head, "mark": BigInt.from_hex(String(mk["values"][0])) if bool(mk.get("ok", false)) else null, "roll": roll,
		"holder": hn, "holder_block": int(h.get("block", 0))}
	_fill_roll()


func _is_keep() -> bool:
	return bool(territory.get("keep", false))


## WP 30.1: at a keep, the Code at the picked cell simulated from your wallet (eth_call, nothing sent); the stake and the
## button follow it. A transport or rpc failure stays unread.
func _sim_keep_code() -> void:
	if not _is_keep() or not _live() or String(Session.wallet) == "":
		return
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var tx := WorldMoves.code_tx(World.address_of("WORLD"), LaunchSmoke.centre_args(String(WorldRules.LAUNCH["order"]), lat_w, lon_w), _cell.x, _cell.y,
		String(territory.get("address", "")))
	var at := _cell
	d.erase("keep_code")
	var r: Dictionary = await Chain.rpc.eth_call(String(tx["to"]), String(tx["data"]), String(Session.wallet))
	if not is_instance_valid(self) or at != _cell:
		return
	var head: int = await Chain.refresh_head()
	if not is_instance_valid(self):
		return
	d["keep_code"] = {"ok": bool(r.get("ok", false)), "kind": String(r.get("kind", "")), "block": head,
		"revert": String(Abi.revert_of(r).get("message", "")) if String(r.get("kind", "")) == "revert" else ""}
	_fill_sheet()
	_fill_buttons()
	if _foot.text.begins_with("Rules:"):
		_rules_foot()


## WP 29.1: who took a cell last, by the chain's name ("you" for yours).
func _holder_name(cap: Dictionary) -> String:
	if not cap.has("wallet"):
		return "YUE " + NetProto.short_wallet(String(cap.get("yue", "")))
	var w := String(cap["wallet"]).to_lower()
	if w == String(Session.wallet).to_lower():
		return "YOU"
	var net := get_node_or_null("/root/Net")
	var n := String(net.names.display(w)) if net and net.names else ""
	var sd := String(SideRead.side_known(w).get("side", ""))  # WP 32.1: their side, as last read
	return (n if n != "" else NetProto.short_wallet(w)) + ((" " + SideWar.glyph_of(sd)) if SideWar.is_side(sd) else "")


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
	# WP 14.7: your land credit is keyed by your YUE (Maria's WORLD) or your wallet (Entropy World)
	var coder := WorldFlavour.coder(World.flavour, String(Session.wallet), yue) if yue != "" else ""
	cells = await WorldCells.read(World.address_of("WORLD"), vitus, String(territory.get("address", "")).to_lower(), lat_w, lon_w, coder)
	if not is_instance_valid(self):
		return
	board.live = cells.ok
	board.values = cells.cells
	board.taken = cells.captures
	board.me = String(Session.wallet).to_lower()
	board.queue_redraw()
	_badge.text = ("LIVE%s · %s · read at block %d" % [" · ENTROPY WORLD, NOT MARIA'S" if World.flavour == WorldFlavour.ENTROPY else "",
		String(territory.get("name", "—")), cells.block]) if cells.ok \
		else ("WORLD live · the board did not read: %s" % cells.why)
	if cells.ok and (_raid_pos < 0 or _raid_pos >= cells.ladder.size() or BigInt.is_zero(BigInt.coerce(cells.ladder[_raid_pos]))):
		_raid_pos = WorldMoves.next_target(cells.ladder, 0)
	await _read_purse(yue)
	if not is_instance_valid(self):
		return
	_fill_sheet()
	_fill_roll()
	_read_raid()


## The purse (WP 6.3): your VITUS and H2O where this WORLD mints them (WP 14.7: wallet and/or YUE), WAR's CO2, at one
## block. Unread stays absent ("—").
func _read_purse(yue: String) -> void:
	var holders := WorldFlavour.holders(World.flavour, String(Session.wallet), yue) if yue != "" else []
	var calls := WorldMoves.purse_calls(World.point("WORLD", "vitus"), World.point("WAR", "h2o"), World.address_of("WAR"), holders)
	if calls.is_empty():
		return
	var head: int = await Chain.refresh_head()
	if head < 0:
		return
	var res: Array = await Chain.multicall.run(calls.map(func(c): return c[1]), "", head)
	purse = WorldMoves.purse_take(calls, res, head)


## Where this WORLD keeps your VITUS and H2O (WP 14.7): "in your wallet" (Entropy World) or "in your wallet + YUE".
func _where() -> String:
	return "in your wallet" if World.flavour == WorldFlavour.ENTROPY else "in your wallet + YUE"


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
	if World.is_live():
		var pb := ("block %d" % int(purse["block"])) if purse.has("block") else "—"
		_row(_sheet, "Purse", "%s VITUS · %s H2O %s" % [_tok(purse.get("vitus")), _tok(purse.get("h2o")), _where()],
			"VITUS / H2O balanceOf(%s) · " % _where().trim_prefix("in ") + pb)
		_row(_sheet, "CO2", _tok(purse.get("co2")) + " (everyone's)", "WAR.CO2() · " + pb)
	_fill_stake()
	if d.has("beat") and not _beat_ok():
		_text(_sheet, String(d["beat"].get("message", "Beat: —")) + (" (a plain Beat; at a keep the Code's own runs: see above)" if _is_keep() else " → a Code here would revert."), BAD)
		board.note = "your reach: — (Beat fails here)"
		board.queue_redraw()
	if d.has("su") and not _su_ok():
		_text(_sheet, "Su: " + String(d["su"].get("message", "—")), BAD)
	if _beat_ok():
		var r := WorldRules.reach_on_board(yeo)
		board.set_reach(int(r["cells"]), bool(r["beyond"]))


## WP 28.2: YOUR STAKE HERE: what your roll can take on this board, and what raises it (WorldStake), before you sign.
func _fill_stake() -> void:
	if _live() and _is_keep():  # WP 30.1: a plain Su and Beat revert at a keep; a Code simulated at the cell is the evidence
		_title(_sheet, "YOUR STAKE HERE", "a keep: block %d" % cells.block)
		_text(_sheet, "A plain Su and Beat from your wallet revert at a keep, so your reach and roll here are unread (—).", TEXT)
		var w := KeepBook.code_sim_words(d.get("keep_code", {}), _cell.x, _cell.y)
		_text(_sheet, String(w["line"]), GOOD if w["state"] == "run" else (BAD if w["state"] == "reverts" else MUTED))
		return
	if not _live() or not (d.has("beat") or d.has("su")):
		return
	var st := WorldStake.summary(cells.cells, _bv("yeo") if _beat_ok() else null, _sv("charge") if _su_ok() else null,
		d.get("fomal"), _beat_ok() or not d.has("beat"))
	_title(_sheet, "YOUR STAKE HERE", "the board's values against your roll, block %d" % cells.block)
	for l in st["lines"]:
		_text(_sheet, String(l), TEXT)
	for f in st["fixes"]:
		_text(_sheet, "→ " + String(f), GOLD)
	var acts := WorldStake.actions(st)  # WP 28.6: each fix one click away ("Where to keep it" preset; nothing is signed here)
	if not acts.is_empty() and String(Session.wallet) != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_sheet.add_child(row)
		for a in acts:
			var b := Button.new()
			b.text = String(a["label"])
			b.add_theme_font_size_override("font_size", DeepFieldTheme.FS_CAPTION)
			b.focus_mode = Control.FOCUS_NONE
			var id := String(a["id"])
			b.pressed.connect(func(): _open_fix(id))
			row.add_child(b)
	var cp := _claim_plan()  # WP 30.5: what Claim ×N would take now
	if not cp.is_empty():
		_text(_sheet, ClaimBatch.offer_line(cp.size()), GOOD)


## WP 28.6: a stake fix, opened preset. Fomalhaute → your LAU; this QING's token → your LAU after token_check (its Eris read:
## with QI 0 the roll would be 0, so the panel is not offered); the wagon shop. The panel signs nothing until you press Move.
func _open_fix(id: String) -> void:
	match id:
		"wagon":
			WagonShopPanel.open_over(self)
		"fomal":
			var l: HoldingsLayer = ReactorMoves.open_holdings(self, "fomalhaute")
			l.panel.preset("fomalhaute", 0, "", "Fomalhaute on your LAU is your roll's ceiling: a real roll falls below it.")
		"qing_token":
			await _open_qing_token()


func _open_qing_token() -> void:
	var q := String(territory.get("address", "")).to_lower()
	var ps: PlayerState = Session.player
	if q == "" or ps == null or not ps.ok or not ps.has_lau():
		return
	var head: int = await Chain.refresh_head()
	if head < 0 or not is_instance_valid(self):
		return
	var res: Array = await Chain.multicall.run([Multicall.make_call(q, "balanceOf(address)", [ps.wallet]),
		Multicall.make_call(q, "balanceOf(address)", [ps.lau]), Multicall.make_call(Contracts.ERIS, "balanceOf(address)", [q]),
		Multicall.make_call(q, "Entropy()"), Multicall.make_call(q, "symbol()")], "", head)
	if not is_instance_valid(self):
		return
	var vals: Array = []
	for i in 4:
		var v = Multicall.value(res[i], ["uint256"]) if i < res.size() and res[i] is Dictionary else null
		vals.append(BigInt.coerce(v[0]) if v != null else null)
	var sy = Multicall.value(res[4], ["string"]) if res.size() > 4 and res[4] is Dictionary else null
	var symbol := String(sy[0]) if sy != null else "this QING's token"
	var chk := WorldStake.token_check(vals[2], vals[3], vals[0], vals[1], symbol)
	if not bool(chk["ok"]):
		_text(_sheet, "→ " + String(chk["note"]), BAD)
		return
	if q == Contracts.PHOBOS_QING:  # Zürich's own token is qZů, one of the panel's five (its advice knows the 3e13 ceiling)
		var lz: HoldingsLayer = ReactorMoves.open_holdings(self, "qzu")
		lz.panel.preset("qzu", 0, "", String(chk["note"]) + " Above 3e13 wei of qZů on your LAU, your reach (Yeo) shrinks everywhere.")
		return
	var l: HoldingsLayer = ReactorMoves.open_holdings(self, "fomalhaute")
	l.panel.set_extra(q, symbol, vals[0], vals[1], head)
	l.panel.preset(HoldingsPanel.EXTRA, 0, "", String(chk["note"]) + " (read at block %d)" % head)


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
		_text(_roll, ("HELD BY %s · the last take, block %d (tx %s…)" % [_holder_name(cap), int(cap["block"]), String(cap["tx"]).left(10)])
			if not cap.is_empty() else "nobody holds this cell: no take here confirmed by a receipt", GOLD if not cap.is_empty() else MUTED)
		var hl := WorldClaims.hill_line(cells.hill)
		if hl != "":
			_text(_roll, hl, GOLD)
		if cells.claims_note.begins_with("takes indexed"):  # WP 28.1: your place in the land rush, every QING (the chain's index only)
			var rush := LandRush.board(WorldClaims.rows(), cells.block)
			_text(_roll, "LAND RUSH · " + (LandRush.standing_line(LandRush.standing(rush, String(Session.wallet))) if String(Session.wallet) != ""
				else LandRush.season_line(rush)), GOLD)
			_text(_roll, _board_key(), MUTED)
			var sw: Dictionary = SideRead.cached()  # WP 32.1: Raven against Eagle, here and across the moon
			if bool(sw.get("ok", false)):
				var tw: Dictionary = sw["tally"]["towns"].get(String(territory.get("address", "")).to_lower(), {})
				_text(_roll, "THE WAR · " + SideWar.call_line(sw["tally"]) + ((" · " + SideWar.town_line(tw)) if not tw.is_empty() else ""),
					SideWar.color_of(String(tw.get("side", sw["tally"].get("leader", ""))))) 
				var mine := SideRead.side_known(String(Session.wallet), Moiety.of_bars(Session.bars, Session.bars_block))
				if String(Session.wallet) != "":
					_text(_roll, SideWar.how_sides_work(String(mine.get("side", ""))), MUTED)
		if cells.claims_note != "":
			_text(_roll, cells.claims_note, MUTED)
	if unread_cell:
		_text(_roll, "This cell's value is unread (—): no outcome without it.", MUTED)
	elif not (_beat_ok() or (d.has("beat"))):
		_text(_roll, "Reading your Beat and Su here…" if not d.has("none") else String(d["none"]), MUTED)
	else:
		var inp := {"qing_ok": true, "beat_ok": _beat_ok(), "di": _cell.x, "dj": _cell.y, "cell": cell_v,
			"charge": _sv("charge") if _su_ok() else PackedInt64Array(), "hypobar": _sv("hypo_after") if _su_ok() else PackedInt64Array(),
			"yeo": _bv("yeo") if _beat_ok() else PackedInt64Array(), "dione": _bv("dione") if _beat_ok() else PackedInt64Array(),
			"deimos": _bv("deimos") if _beat_ok() else PackedInt64Array(),
			"mint_to": "your wallet" if World.flavour == WorldFlavour.ENTROPY else "your YUE (the kit's fixed copy: your wallet)"}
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
		var rr: Dictionary = d.get("raid", {})  # WP 30.3: this place's record and your roll against it
		var shown := not rr.is_empty() and int(rr["pos"]) == _raid_pos + 1
		_text(_roll, "This QING's ladder: %d of its first %d places hold a creator (block %d).%s%s" % [
			cells.creators(), cells.ladder.size(), cells.block, mine,
			"" if shown else " A raid on one: H2O to you when your roll beats its mark; CO2 up for everyone."], TEXT)
		if shown:
			var v := RaidLog.verdict(rr.get("roll"), rr.get("mark"))
			_text(_roll, RaidLog.record_line(int(rr["pos"]), rr.get("roll"), rr.get("mark"), String(rr.get("holder", "")), int(rr.get("holder_block", 0)),
				int(rr["block"])), GOOD if v == "strike" else (GOLD if v == "dry" else MUTED))
	else:
		_text(_roll, "A raid aims at a place on this QING's creator ladder (someone's credit from a take). At launch the ladder is empty: Faa returns 0, nothing minted. Struck: H2O to you, CO2 up for everyone.", TEXT)
	_title(_roll, "YOUR KEEP", "GWAT.Gwat" if World.is_live() and World.address_of("GWAT") != "" else "GWAT.Gwat · not deployed")
	var un := Session.player.username if Session.player != null and Session.player.username != "" else "<your name>"
	var an := String(d.get("asset_name", "—"))
	var sy := String(d.get("asset_symbol", "—"))
	_text(_roll, "%s · %s" % [WarRules.gwat_name(un, an), WarRules.gwat_symbol(sy)], GOLD)
	_text(_roll, "One per QING per %s, spawned from a raid's roll; drain-locked forever (nothing sent to it comes back)." % (
		"wallet" if World.flavour == WorldFlavour.ENTROPY else "YUE"), MUTED)
	_fill_buttons()


static func _tok(v) -> String:
	return "—" if v == null else TokenFormat.wei_to_tokens(BigInt.coerce(v))


# --- The launch kit's writes (WP 6.3) ---------------------------------------------------------------------------------

func _gate() -> Dictionary:
	return WorldMoves.gate(World.is_live(), World.address_of("WORLD"), WorldRules.LAUNCH)


func _raid_gate() -> Dictionary:
	return WorldMoves.raid_gate(World.is_live(), World.address_of("WORLD"), World.address_of("WAR"), World.point("WAR", "h2o"), WorldRules.LAUNCH)


## Pure-ish: what blocks a write from this wallet now ("" = nothing). Wallet must be the session's, with a YUE.
func _signer_blocker() -> String:
	var ps: PlayerState = Session.player
	if Session.wallet == "" or ps == null or not ps.ok or not ps.has_yue():
		return "Connect a wallet that has a YUE (the beginning levels)."
	if Wallet.address == "" or Wallet.address != Session.wallet:
		return "Your wallet window is not on this account: connect it (the wallet chip)."
	return ""


func _fill_buttons() -> void:
	if _code_btn == null:
		return
	var g := _gate()
	var why := String(g["why"])
	var can := bool(g["ok"]) and not _busy
	var keep_runs := _is_keep() and String(KeepBook.code_sim_words(d.get("keep_code", {}), _cell.x, _cell.y)["state"]) == "run"
	if can and _is_keep() and not keep_runs:  # WP 30.1: at a keep only a simulated Code is evidence
		can = false
		why = String(KeepBook.code_sim_words(d.get("keep_code", {}), _cell.x, _cell.y)["line"])
	if can and d.has("beat") and not _beat_ok() and not keep_runs:
		can = false
		why = "Your Beat fails here, so a Code would revert: " + String(d["beat"].get("message", "—"))
	if can and _signer_blocker() != "":
		can = false
		why = _signer_blocker()
	_code_btn.text = ("Code (%+d, %+d)" % [_cell.x, _cell.y]) if bool(g["ok"]) else "Code (disabled)"
	_code_btn.disabled = not can
	_code_btn.tooltip_text = why
	# WP 30.5: Claim ×N: the same gates as Code, not at a keep (its plain Beat reverts, so the reach is unread), a roll that is
	# not 0, and at least one empty cell in reach
	var plan := _claim_plan()
	var ccan := can and not _is_keep() and not plan.is_empty() and _su_ok() and WorldRules.charge_kind(_sv("charge")) != "none"
	_claim_btn.text = ("Claim ×%d" % plan.size()) if not plan.is_empty() else "Claim ×N"
	_claim_btn.disabled = not ccan
	_claim_btn.tooltip_text = ClaimBatch.offer_line(plan.size()) if ccan else (why if not can else (
		"At a keep, claim one cell at a time: its plain Beat reverts, so your reach is unread." if _is_keep()
		else ("Your roll this block is 0: a Code would take nothing." if _su_ok() and WorldRules.charge_kind(_sv("charge")) == "none"
		else ClaimBatch.offer_line(0))))
	var rg := _raid_gate()
	var rwhy := String(rg["why"])
	var rcan := bool(rg["ok"]) and not _busy
	if rcan and (not _live() or _raid_pos < 0):
		rcan = false
		rwhy = "No place on this QING's ladder holds a creator: a raid would return 0."
	if rcan and _signer_blocker() != "":
		rcan = false
		rwhy = _signer_blocker()
	_raid_btn.text = ("Raid place %d" % (_raid_pos + 1)) if bool(rg["ok"]) and _raid_pos >= 0 else "Raid (disabled)"
	_raid_btn.disabled = not rcan
	_raid_btn.tooltip_text = rwhy
	_next_btn.disabled = not (bool(rg["ok"]) and _live() and cells.creators() > 1)


func _say(text: String, col: Color) -> void:
	_foot.text = text
	_foot.add_theme_color_override("font_color", col)


## WP 30.5: the board's key, and the land held here beyond its ±8 (the claims index: the last take per cell). Pure on reads.
func _board_key() -> String:
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var centre := LaunchSmoke.centre_args(String(WorldRules.LAUNCH.get("order", "")), lat_w, lon_w)
	var last := WorldClaims.latest(WorldClaims.rows(), String(territory.get("address", "")))
	var off := 0
	for k in last:
		if WorldCells.offset_of(centre, String(last[k]["lat"]), String(last[k]["lon"])).is_empty():
			off += 1
	return "● ice: yours · ● pink: someone else's · gold: a value banked%s" % (
		(" · %d cell%s held here beyond this board's ±%d" % [off, "" if off == 1 else "s", WorldRules.BOARD_HALF]) if off > 0 else "")


## WP 30.5: the empty cells a claim would take now (ClaimBatch.plan): your reach from Beat, none of yours, the picked cell
## first. [] while anything is unread.
func _claim_plan() -> Array:
	if not _live() or not _beat_ok() or _bv("yeo") == null:
		return []
	var mine := {}
	var me := String(Session.wallet).to_lower()
	for k in cells.captures:
		if String(cells.captures[k].get("wallet", "")) == me:
			mine[k] = true
	return ClaimBatch.plan(cells.cells, int(WorldRules.reach_on_board(_bv("yeo"))["cells"]), mine, ClaimBatch.MAX, _cell)


## WP 30.5: Claim ×N: one Multicall3 batch of Codes at empty cells, checked (ClaimBatch.verify) right before the wallet
## sees it; Wallet.send simulates, signs, checks the mined tx is this one and reads the receipt; the receipt proves each
## take (one VITUS mint a Code); the board is re-read.
func _do_claim() -> void:
	if _busy or not bool(_gate()["ok"]) or _signer_blocker() != "" or _is_keep():
		return
	var plan := _claim_plan()
	if plan.is_empty():
		return
	_busy = true
	_fill_buttons()
	_say("Checking %d Codes from your wallet, then your wallet asks you to sign once…" % plan.size(), GOLD)
	var r: Dictionary = await ClaimRun.send(territory, plan)  # WP 31.2: the same claim as the plaza's painting
	_busy = false
	if not is_instance_valid(self):
		return
	if not bool(r["ok"]):
		_say(String(r["words"]), BAD)
		_fill_buttons()
		return
	_say(String(r["words"]), GOOD if int(r["taken"]) > 0 else GOLD)
	Alerts.land_poll_soon()
	Session.refresh()
	await _read_cells(String(Session.player.yue) if Session.player != null else "")


## A take at the picked cell: Wallet.send simulates from your wallet, signs, waits for the receipt and checks the mined tx
## is this one; the receipt then says taken (VITUS to you) or no take; the board and purse are re-read.
func _do_code() -> void:
	if _busy or not bool(_gate()["ok"]) or _signer_blocker() != "":
		return
	var world := World.address_of("WORLD")
	var vitus := World.point("WORLD", "vitus")
	var lat_w := BigInt.word_to_signed_hex(String(territory.get("lat_word", "")))
	var lon_w := BigInt.word_to_signed_hex(String(territory.get("lon_word", "")))
	var tx := WorldMoves.code_tx(world, LaunchSmoke.centre_args(String(WorldRules.LAUNCH["order"]), lat_w, lon_w), _cell.x, _cell.y,
		String(territory.get("address", "")))
	var label := "Code (%+d, %+d) at %s" % [_cell.x, _cell.y, String(territory.get("name", "a QING"))]
	_busy = true
	_fill_buttons()
	_say("Checking %s from your wallet, then your wallet asks you to sign…" % tx["text"], GOLD)
	var res: Dictionary = await Wallet.send(label, String(tx["to"]), String(tx["data"]))
	_busy = false
	if not is_instance_valid(self):
		return
	if not res.get("ok", false):
		_say(String(res.get("message", "Not sent.")), BAD)
		_fill_buttons()
		return
	var yue := String(Session.player.yue)
	var v := WorldMoves.take_verdict(res["receipt"], world, vitus, WorldFlavour.mint_targets(World.flavour, String(Session.wallet), yue))
	if not v.get("ok", false):
		Wallet.report_failure(label, "verify", "Mined in block %d, but: %s" % [res["block"], v["why"]])
		_say("Mined in block %d, but: %s" % [res["block"], v["why"]], BAD)
	elif v["result"] == "taken":
		_say("TAKEN in block %d: %s VITUS to your %s; the cell banks your Hypobar here. (tx %s)" % [res["block"], _tok(v["vitus"]),
			"wallet" if String(v.get("to", "")) == String(Session.wallet).to_lower() else "YUE", String(res["hash"]).left(12)], GOOD)
		Alerts.land_poll_soon()  # WP 29.2: the town shows your take as soon as the chain's index has it
	else:
		_say("NO TAKE in block %d: no VITUS minted (your roll was below the cell, or 0). Su and Beat still ran. (tx %s)" % [res["block"], String(res["hash"]).left(12)], GOLD)
	Session.refresh()
	await _read_cells(yue)


## A raid on the aimed ladder place: the same pipeline; the receipt says struck (H2O to you) or dry.
func _do_raid() -> void:
	if _busy or not bool(_raid_gate()["ok"]) or _raid_pos < 0 or _signer_blocker() != "":
		return
	var war := World.address_of("WAR")
	var tx := WorldMoves.faa_tx(war, String(territory.get("address", "")), _raid_pos + 1)  # positions count from 1 (WP 14.7)
	var label := "Raid place %d at %s" % [_raid_pos + 1, String(territory.get("name", "a QING"))]
	_busy = true
	_fill_buttons()
	_say("Checking %s from your wallet, then your wallet asks you to sign…" % tx["text"], GOLD)
	var res: Dictionary = await Wallet.send(label, String(tx["to"]), String(tx["data"]))
	_busy = false
	if not is_instance_valid(self):
		return
	if not res.get("ok", false):
		_say(String(res.get("message", "Not sent.")), BAD)
		_fill_buttons()
		return
	var yue := String(Session.player.yue)
	var v := WorldMoves.raid_verdict(res["receipt"], war, World.point("WAR", "h2o"), WorldFlavour.mint_targets(World.flavour, String(Session.wallet), yue))
	if not v.get("ok", false):
		Wallet.report_failure(label, "verify", "Mined in block %d, but: %s" % [res["block"], v["why"]])
		_say("Mined in block %d, but: %s" % [res["block"], v["why"]], BAD)
	elif v["result"] == "struck":
		_say("STRUCK in block %d: %s H2O to you; CO2 rose for everyone. (tx %s)" % [res["block"], _tok(v["h2o"]), String(res["hash"]).left(12)], GOOD)
	else:
		_say("DRY in block %d: no H2O minted (your roll did not beat that place's mark). (tx %s)" % [res["block"], String(res["hash"]).left(12)], GOLD)
	Session.refresh()
	await _read_cells(yue)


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
