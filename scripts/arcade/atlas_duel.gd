extends "res://scripts/arcade/folklore_duel.gd"
## ATLAS Duel (2026-12-05): the Folklore Duel played with Maria's own deck, her ATLAS of 5,790 Pure Water Basic Steam FET
## cards from The QFNs Book (FetAtlas; every figure on a card is hers, as printed). The three stats are three of her
## figures: EDO (her EDO-22 step, 0–21), YI (her hexagram, #0–63) and REC (her Rec triple, compared figure by figure).
## Her Work is a plain sequence (6,500,000 μJ + 137 a card), so it is shown, not played. The rules are the Folklore
## Duel's (ours): the higher figure takes both cards, a tie goes to the dice, a big loss is a wound. Her figures, our game.

const ATLAS_STATS := ["EDO", "YI", "REC"]
## Lose by this much or more and it is a wound: about a quarter of each figure's range (REC: two in its first figure).
const ATLAS_WOUND := [6, 16, 200]
const KINGDOM_BANK := {"plant": "north", "machine": "east", "animal": "south", "fungal": "west"}

## Local cards (WP 13.9): in a territory whose hexagram is read, your hand is dealt from her cards of that hexagram
## (FetAtlas.local: 9–174 of them) and the ATLAS plays its whole deck; so your YI is the land's, every hand here. Unread
## (or out of a territory): both sides from the whole ATLAS, as before.
var local := {}
var _local_set := false
var _local_pile: Array = []


## Tests and previews: play this territory record's hand (or {} for the whole ATLAS).
func use_local(record: Dictionary) -> void:
	local = FetAtlas.local(record)
	_local_set = true


func _load_local() -> void:
	if _local_set:
		return
	local = {}
	var gm: Node = Engine.get_main_loop().root.get_node_or_null("GameManager")
	var reg: Node = Engine.get_main_loop().root.get_node_or_null("Registry")
	if gm != null and reg != null and String(gm.territory_address) != "":
		local = FetAtlas.local(reg.get_territory(String(gm.territory_address)))


func _reset() -> void:
	_load_local()
	_local_pile = []
	super._reset()


## Yours from this land's hexagram, the ATLAS's from the whole deck.
func _draw_pair() -> void:
	if local.is_empty():
		super._draw_pair()
		return
	if _local_pile.is_empty():
		_local_pile = (local["cards"] as Array).map(func(n): return int(n) - 1)
		for i in range(_local_pile.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = _local_pile[i]
			_local_pile[i] = _local_pile[j]
			_local_pile[j] = t
	if deck.is_empty():
		_reset_deck_tail()
	mine = _local_pile.pop_back()
	theirs = deck.pop_back()


func title() -> String:
	return "ATLAS Duel"


func blurb() -> String:
	return "Your hand: this land's hexagram. Beat her ATLAS."


func deck_size() -> int:
	return FetAtlas.count()


func _c(i: int) -> Dictionary:
	return FetAtlas.card(i + 1)


func stats_at(i: int) -> Array:
	var c := _c(i)
	if c.is_empty():
		return [0, 0, 0]
	return [int(c["edo"]), int(c["yi"]), FetAtlas.rec_key(c["rec"])]


func stat_names() -> Array:
	return ATLAS_STATS


func stat_text(i: int, k: int) -> String:
	var c := _c(i)
	if c.is_empty():
		return "—"
	match k:
		0:
			return "%d/22" % int(c["edo"])
		1:
			return "#%02d" % int(c["yi"])
	return FetAtlas.rec_text(c["rec"])


func wound_gap(k: int) -> int:
	return ATLAS_WOUND[clampi(k, 0, 2)]


func foe_name() -> String:
	return "THE ATLAS"


func card_title(i: int) -> String:
	var c := _c(i)
	return "%s FET-%04d" % [c.get("glyph", "·"), int(c.get("n", i + 1))]


func card_sub(i: int) -> String:
	return String(_c(i).get("title", "")).left(24)


func card_foot(i: int) -> String:
	var c := _c(i)
	return "%s · %s:%s" % [FetAtlas.organism_name(int(c.get("n", i + 1))), c.get("layer", ""), c.get("pkg", "")]


## The kingdom's ink for the 3-D card (her four kingdoms on the four banks: north plant, east machine, south animal,
## west fungal; the ink colours are the site's bank colours).
func card_ink(i: int) -> Color:
	var side: String = KINGDOM_BANK.get(String(_c(i).get("kingdom", "")), "north")
	return Color(QfnPackage.BANK_INK[side]).darkened(0.55)


func footer_line() -> String:
	if not local.is_empty():
		return "your hand: hexagram #%02d %s · %d of her cards · the ATLAS: all 5,790" % [local["yi"], local["name"], (local["cards"] as Array).size()]
	return "her FET ATLAS · The QFNs Book, vols I–III · her figures, our rules"


func dealer_line() -> String:
	if not local.is_empty():
		return "Your hand: this land's hexagram #%02d %s · %d of her cards · the ATLAS plays all 5,790" % [local["yi"], local["name"], (local["cards"] as Array).size()]
	return "Her FET ATLAS · 5,790 cards · her figures, our rules"
