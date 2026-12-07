extends "res://scripts/arcade/folklore_duel.gd"
## Bars Duel (2026-12-07; docs/DESIGN_SPINE_2026-12-07.md §3.4): the Folklore Duel played with YOUR bars. Your deck is
## one card per QING where your YUE.Bar(QING) is non-zero (Session.bars, read at bars_block); Dysnomia's deck is every
## territory measured with bars (DevelopmentSnapshot: the known players' totals, at its block). Both are chain data and
## each card shows its block (BarDeck). The two stats are her moieties' bars, RAVEN (Hypobar) and EAGLE (Epibar), played
## as tower floors; the same floors go to the exact bars, and only bars that are exactly equal go to the dice. A Su at a
## new QING deals you a new card; more Su at one QING raise that card. The rules (pick a stat, the higher takes both,
## a big loss is a wound) are the Folklore Duel's, ours.

const BAR_WOUND := 4  ## lose by this many floors or more and it is a wound
const RECHECK_S := 2.0

var mine_cards: Array = []   ## BarDeck cards: yours (index 0..m-1)
var house_cards: Array = []  ## BarDeck cards: Dysnomia's (index m..m+h-1)
var _injected := false
var _mine_pile: Array = []
var _house_pile: Array = []
var _recheck := 0.0


func title() -> String:
	return "Bars Duel"


func blurb() -> String:
	return "Your bars are your deck. RAVEN or EAGLE, beat Dysnomia."


## Tests and previews: play these BarDeck cards instead of Session's bars and the snapshot.
func use_decks(mine: Array, house: Array) -> void:
	mine_cards = mine
	house_cards = house
	_injected = true


func _session() -> Node:
	return get_node_or_null("/root/Session") if is_inside_tree() else Engine.get_main_loop().root.get_node_or_null("Session")


func _names(addrs: Array) -> Dictionary:
	var reg: Node = Engine.get_main_loop().root.get_node_or_null("Registry")
	var out := {}
	if reg == null:
		return out
	for a in addrs:
		var t: Dictionary = reg.get_territory(String(a))
		if not t.is_empty():
			out[String(a).to_lower()] = String(t.get("name", ""))
	return out


## Your deck from Session's last read ([] while unread or with no wallet); Dysnomia's from the snapshot.
func _load_decks() -> void:
	if _injected:
		return
	var s := _session()
	mine_cards = []
	if s != null and String(s.wallet) != "" and int(s.bars_block) >= 0:
		mine_cards = BarDeck.of_bars(s.bars, int(s.bars_block), _names(s.bars.keys()))
	var recs := {}
	for a in DevelopmentSnapshot.addresses():
		recs[a] = DevelopmentSnapshot.lookup(a)
	house_cards = BarDeck.of_snapshot(recs, _names(recs.keys()))


func start_blocker() -> String:
	if not _injected:
		_load_decks()
	if _injected:
		return "" if can_deal() else "Both decks need a card."
	var s := _session()
	var why := BarDeck.blocker(String(s.wallet) if s else "", int(s.bars_block) if s else -1, mine_cards.size())
	if why == "" and house_cards.is_empty():
		why = "Dysnomia's deck could not be read: —"
	return why


func can_deal() -> bool:
	return not mine_cards.is_empty() and not house_cards.is_empty()


func empty_lines() -> Array:
	var s := _session()
	var why := BarDeck.blocker(String(s.wallet) if s else "", int(s.bars_block) if s else -1, mine_cards.size())
	return ["YOUR DECK IS YOUR BARS", why if why != "" else "Dysnomia's deck could not be read: —",
		"Dysnomia's deck: %d QINGs with bars" % house_cards.size() if not house_cards.is_empty() else "Dysnomia's deck: —"]


# ── the deck's hooks ─────────────────────────────────────────────────────────


func deck_size() -> int:
	return mine_cards.size() + house_cards.size()


func _c(i: int) -> Dictionary:
	if i < 0:
		return {}
	if i < mine_cards.size():
		return mine_cards[i]
	var j := i - mine_cards.size()
	return house_cards[j] if j < house_cards.size() else {}


func stats_at(i: int) -> Array:
	var c := _c(i)
	return c["floors"] if not c.is_empty() else [0, 0]


func stat_names() -> Array:
	return BarDeck.STATS


func stat_text(i: int, k: int) -> String:
	var c := _c(i)
	return "%d fl" % int(c["floors"][k]) if not c.is_empty() else "—"


func wound_gap(_k: int) -> int:
	return BAR_WOUND


func tie_break(k: int) -> int:
	var a := _c(mine)
	var b := _c(theirs)
	if a.is_empty() or b.is_empty():
		return 0
	return BarDeck.compare(a, b, k)


func tie_text() -> String:
	return " · EXACT BARS"


func foe_name() -> String:
	return "DYSNOMIA"


func card_title(i: int) -> String:
	var n := String(_c(i).get("name", "?")).trim_suffix(" QING")
	return n if n.length() <= 16 else n.left(15) + "…"


func card_sub(i: int) -> String:
	var c := _c(i)
	if c.is_empty():
		return ""
	if c["owner"] == BarDeck.YOU:
		return "your bars here"
	var n := int(c.get("reactors", 0))
	return "%d player%s' bars" % [n, "" if n == 1 else "s"] if n > 0 else "its players' bars"


func card_foot(i: int) -> String:
	var c := _c(i)
	return "block %s" % ArcadeScores.grouped(int(c["block"])) if not c.is_empty() and int(c["block"]) > 0 else "block —"


## The card's moiety: Raven's ink when its Hypobar leads, Eagle's when its Epibar does (Moiety, her two sides).
func card_ink(i: int) -> Color:
	var c := _c(i)
	if c.is_empty():
		return Color(0.05, 0.05, 0.05)
	return Moiety.color(Moiety.side(c["hypo"], c["epi"])).darkened(0.55)


func footer_line() -> String:
	return "your bars vs Dysnomia's · chain data, each card at its block"


func dealer_line() -> String:
	return "Your bars vs Dysnomia's QINGs · chain data, each card at its block"


# ── dealing: your card from your pile, Dysnomia's from its own ─────────────────


func _reset() -> void:
	_load_decks()
	wins = 0
	streak = 0
	round_n = 0
	_mine_pile = []
	_house_pile = []
	mine = -1
	theirs = -1
	phase = "pick"
	verdict = ""
	_recheck = RECHECK_S
	if can_deal():
		_deal()


func _shuffled(n: int) -> Array:
	var out: Array = range(n)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out


func _draw_pair() -> void:
	if _mine_pile.is_empty():
		_mine_pile = _shuffled(mine_cards.size())
	if _house_pile.is_empty():
		_house_pile = _shuffled(house_cards.size())
	mine = _mine_pile.pop_back()
	theirs = mine_cards.size() + int(_house_pile.pop_back())


func _tick(dt: float) -> void:
	# The cabinet's demo waits for Session's read: once your bars are in, it deals.
	if not can_deal() and not _injected and attract_mode:
		_recheck -= dt
		if _recheck <= 0.0:
			_recheck = RECHECK_S
			_load_decks()
			if can_deal():
				_deal()
	super._tick(dt)
