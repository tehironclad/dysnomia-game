class_name FurnaceDesk
extends HerDesk
## Her furnace (LEARNINGS §65): the engine house's desk, where her engine meets the real moves that grow the bars.
## - Stoke her furnace = CHEON.Su here (CoreActions.open_su: simulated from your wallet, you sign, the receipt read, the
##   bars re-read): +Ω Hypobar (Fornax held by this QING ÷ its Entropy: the same for everyone), Epibar from your flywheel
##   (Fornax on your LAU ÷ your entropy), +1 YUE. The house fires when the bars it measured moved (EngineHouse.fire).
## - Feed her furnace = Fuel (VenueActions.open_fuel: Fornax → this QING, the exact +1 / +5 Ω amounts): every stoke here
##   pays more, for everyone. The owners can withdraw it (the flow says so).
## - Your flywheel: buy Fornax at the Swap Hall's panel (PulseX), put it on your LAU (HoldingsPanel, wallet → LAU).
## - Run her engine: the free practice (EnginePanel).
## Facts come from TerritoryState (Ω, with its block) and Session (your bars here, your Fornax), "—" when unread.

var territory: Dictionary
var state: TerritoryState
var actions: CoreActions
var venue: VenueActions
var exchanges: Exchanges
var spots: HerGameSpots
var house: EngineHouse
var _buying := false
var _board_asked := false


func _init() -> void:
	title = "HER FURNACE"
	accent = Color("#ff9a3c")


func _ready() -> void:
	super._ready()
	Session.changed.connect(_on_change)  # the reads land after the desk opens: draw them as they do
	if state:
		state.changed.connect(_on_change)


func _exit_tree() -> void:
	if Session.changed.is_connected(_on_change):
		Session.changed.disconnect(_on_change)
	if state and state.changed.is_connected(_on_change):
		state.changed.disconnect(_on_change)


func _on_change() -> void:
	if not _buying and is_inside_tree():
		refill()


func _fill() -> void:
	var e: Dictionary = EngineSim.ENGINES[house.engine_i] if house else EngineSim.ENGINES[0]
	fact("Her %s (%s) · %s" % [e.name, e.material, e.formula], true, accent)
	fact(omega_line(state))
	var ps: PlayerState = Session.player
	var qa := String(territory.get("address", "")).to_lower()
	if Session.wallet != "" and Session.bars_block >= 0:
		var b: Array = Session.bars.get(qa, [])
		fact("Your bars here: %s Hypobar · %s Epibar · block %d." % [
			TokenFormat.group(BigInt.to_decimal(b[0])) if b.size() > 1 else "0",
			TokenFormat.group(BigInt.to_decimal(b[1])) if b.size() > 1 else "0", Session.bars_block])
	elif Session.wallet != "":
		fact("Your bars here: — (reading).")
	for l in ReactorMoves.flywheel_lines(ps):
		fact(l)
	if ps and ps.wallet != "":
		var ar: Dictionary = ps.holdings_read.get("affection", {})
		fact("Your AFFECTION: %s Ⓐ in your wallet · block %d (a paid run is %s: it spends none)." % [
			HerDesk.tokens_or_dash(ps.balance("affection", "wallet"), bool(ar.get("wallet", false))), ps.block, Prices.play_text()])
	for l in board_lines(qa):
		fact(l, false, accent if l.begins_with(" 1") else Color(0, 0, 0, 0))
	if not _board_asked and FairBoard.state_of(qa).is_empty():
		_board_asked = true
		_read_board(qa)
	move("STOKE HER FURNACE  ·  Su here",
		"+Ω Hypobar, Epibar from your flywheel, +1 YUE. Simulated first; you sign; the bars re-read.",
		_stoke)
	move("FEED HER FURNACE  ·  Fuel",
		"Fornax to this QING: +1 or +5 Ω on every stoke here, for everyone. Its owners can withdraw it.",
		_feed, venue != null)
	move("BUY FORNAX  ·  the Swap Hall's panel",
		"PLS → Fornax on PulseX: quoted, simulated from your wallet, signed by you.",
		_buy)
	var w_fx := ps.balance("fornax", "wallet") if ps else PackedInt64Array()
	var can_place := ps != null and ps.has_lau() and not BigInt.is_zero(w_fx)
	move("PUT FORNAX ON YOUR LAU  ·  your flywheel",
		("%s Fornax wallet → LAU: only Fornax on your LAU feeds your Epibar." % TokenFormat.wei_to_tokens(w_fx)) if can_place
			else ("No Fornax in your wallet to move: buy some first." if ps and ps.has_lau() else "Needs a LAU of your own (the beginning levels)."),
		_place, can_place)
	var held := ArcadePay.credits(Wallet.address, String(territory.get("address", "")).to_lower(), [TicketCode.ENGINE]) if Wallet.address != "" else 0
	if held > 0:  # a run's ticket already minted and checked (or claimed from the chain later): no new call
		move("RUN HER ENGINE ON YOUR TICKET  ·  %d held" % held, "Minted already and checked in its receipt: the ticket seeds your run.",
			_paid_held, not _buying)
	move("RUN HER ENGINE FOR THE ROOM'S BOARD  ·  %s" % Prices.play_text(),
		"The ticket seeds your run; her ledger keeps your controls; post it, the room replays it, and the line feeds your bars.",
		_paid, not _buying)
	move("BUY AFFECTION  ·  the Swap Hall's panel", "PLS → AFFECTION on PulseX: for tips, gifts, rounds and wagers (plays are minted).", _buy_affection)
	move("RUN HER ENGINE  ·  practice (free)",
		"60 s against her interlocks. Nothing signed or posted; your best stays on this machine.",
		_practice)


## Pure-ish: the furnace's Ω line from TerritoryState (its block), "—" when unread.
static func omega_line(st: TerritoryState) -> String:
	if st == null or not st.omega.has_value():
		return "Her furnace here: Ω — Hypobar a stoke (Fornax held by this QING ÷ its Entropy, the same for everyone)."
	return "Her furnace here: Ω %s Hypobar a stoke (Fornax held by this QING ÷ its Entropy, the same for everyone) · block %d." % [
		TokenFormat.group(BigInt.to_decimal(BigInt.coerce(st.omega.value))), st.omega.block]


## Her engine house's board here, as text: the top three verified runs (room lines replayed from their tickets).
static func board_lines(qa: String) -> PackedStringArray:
	var st := FairBoard.state_of(qa)
	if st.is_empty():
		return PackedStringArray(["Her engine house's board here: reading the room's lines…"])
	if not st.get("ok", false) and st.get("rows", []).is_empty():
		return PackedStringArray(["Her engine house's board here: — (the room's lines could not be read)."])
	var b := FairBoard.compile(st.get("rows", []), "engine")
	if (b["top"] as Array).is_empty():
		return PackedStringArray(["Her engine house's board here: no verified runs yet. The first paid run posted leads it."])
	var out := PackedStringArray(["Her engine house's board here (mJ, each run replayed from its ticket):"])
	for l in FairBoard.lines(b["top"], 3):
		out.append(l)
	return out


func _read_board(qa: String) -> void:
	await FairBoard.read(qa)
	if is_inside_tree():
		refill()


func _paid() -> void:
	if _buying:
		return
	_buying = true
	refill()
	var qa := String(territory.get("address", "")).to_lower()
	var price := Prices.play_text()
	say("Confirm the mint call in your wallet window… (AFFECTION.Upsilon, %s; simulated first; the receipt and the call are checked)" % Prices.mint_note())
	var res: Dictionary = await ArcadePay.buy(qa, "Her engine house · one run (%s)" % price, TicketCode.ENGINE, 1)
	_buying = false
	if not is_inside_tree():
		return
	if not res.get("ok", false):
		say("Ticket not minted (%s): %s" % [res.get("stage", "?"), res.get("message", "cancelled")], Color("#ffb070"))
		refill()
		if AccessSteps.goal_for_failure(res, "fair_ticket") != "":
			AccessSteps.popup(self, "fair_ticket", {"qing": qa, "title": "Mint a run's ticket (%s)" % price})
		return
	ArcadePay.use_credit(Wallet.address, qa, [], String(res["hash"]))  # this run spends the ticket it bought
	_run_paid(qa, String(res["hash"]), int(res["block"]))


## A run on a ticket already held here (the oldest ENGINE ticket): no new call.
func _paid_held() -> void:
	if _buying:
		return
	var qa := String(territory.get("address", "")).to_lower()
	var c := ArcadePay.use_credit(Wallet.address, qa, [TicketCode.ENGINE])
	if c.is_empty():
		say("No run's ticket held here.", Color("#ffb070"))
		refill()
		return
	_run_paid(qa, String(c["tx"]), int(c.get("block", 0)))


func _run_paid(qa: String, tx: String, block: int) -> void:
	var p := EnginePanel.new()
	p.title = "HER ENGINE HOUSE · PAID RUN"
	p.accent = Color("#ffb347")
	p.engine_i = house.engine_i if house else 0
	p.seed = MidwayGame.seed_from_tx(tx)
	p.best_key = qa
	p.paid = true
	p.qing = qa
	p.ticket = {"hash": tx, "block": block}
	close()
	if spots:
		spots.show_panel(p)


func _buy_affection() -> void:
	var host := get_tree().root
	close()
	ReactorMoves.open_swap(host, "affection", exchanges)


func _stoke() -> void:
	if house:
		house.armed = true  # the house fires on the bars this Su measured (territory_v2: actions.su_measured)
	close()
	actions.open_su()


func _feed() -> void:
	if house:
		house.armed = true
	close()
	venue.open_fuel()


func _buy() -> void:
	var host := get_tree().root
	close()
	ReactorMoves.open_swap(host, "fornax", exchanges)


func _place() -> void:
	var host := get_tree().root
	close()
	var l := ReactorMoves.open_holdings(host, "fornax")
	if spots:
		spots.hold_player(l)


func _practice() -> void:
	close()
	if spots:
		spots.open_spot("engine_practice")
