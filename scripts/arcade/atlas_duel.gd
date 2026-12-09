extends "res://scripts/arcade/folklore_duel.gd"
## ATLAS Duel (2026-12-05): the Folklore Duel played with Maria's own deck, her ATLAS of 5,790 Pure Water Basic Steam FET
## cards from The QFNs Book (FetAtlas; every figure on a card is hers, as printed). The three stats are three of her
## figures: EDO (her EDO-22 step, 0–21), YI (her hexagram, #0–63) and REC (her Rec triple, compared figure by figure).
## Her Work is a plain sequence (6,500,000 μJ + 137 a card), so it is shown, not played. The rules are the Folklore
## Duel's (ours): the higher figure takes both cards, a tie goes to the dice, a big loss is a wound. Her figures, our game.

const ATLAS_STATS := ["EDO", "YI", "REC"]
## Lose by this much or more and it is a wound: about a quarter of each figure's range (REC: two in its first figure).
const ATLAS_WOUND := [6, 16, 200]
const VERB_WOUND := {"CAR": 2, "CDR": 20}  ## REC read as one figure (CAR) or two (CDR): the same quarter of its range

## Her suits, verbs and halves (WP 20.9, LEARNINGS §129; her identifier grammar, FetAtlas). What they do here is ours:
##   Suits: a card's duality D1–D7 is one of her seven engines. In a territory the land's engine (EngineSim.engine_for its
##          hexagram) is the HOME suit: equal figures go to the home-suit card before the dice.
##   Verbs: your card's verb acts when you play it. CAR reads her Rec by its first figure only (the stator), CDR by its last
##          two (the rotor), on both cards; CONS pairs (a win takes two more cards and scores double); QUOTE freezes a lost
##          round (no wound). EVAL, APPLY, LAMBDA and DEFUN are shown and do nothing here.
##   Halves: you play her Zorse half (WMQ 30 'a') or your land's hexagram; the ATLAS plays her Turtle half (WMQ 32 'd').
var home := 0          ## the home suit's duality; 0 = none (out of a territory, or the hexagram unread)
var _zorse: Array = []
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
	home = FetAtlas.home_suit(local.get("yi")) if not local.is_empty() else 0
	_local_set = true


func _load_local() -> void:
	if _local_set:
		return
	local = {}
	var gm: Node = Engine.get_main_loop().root.get_node_or_null("GameManager")
	var reg: Node = Engine.get_main_loop().root.get_node_or_null("Registry")
	if gm != null and reg != null and String(gm.territory_address) != "":
		local = FetAtlas.local(reg.get_territory(String(gm.territory_address)))
	home = FetAtlas.home_suit(local.get("yi")) if not local.is_empty() else 0


func _reset() -> void:
	_load_local()
	_local_pile = []
	_zorse = []
	deck.clear()
	wins = 0
	streak = 0
	round_n = 0
	_deal()


## Card numbers → shuffled card indices (from the run's seed).
func _shuffled(ns: Array) -> Array:
	var out: Array = ns.map(func(n): return int(n) - 1)
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## Yours from your Zorse half or this land's hexagram, the ATLAS's from her Turtle half.
func _draw_pair() -> void:
	if deck.is_empty():
		deck = _shuffled(FetAtlas.of_half("d"))
	if local.is_empty():
		if _zorse.is_empty():
			_zorse = _shuffled(FetAtlas.of_half("a"))
		mine = _zorse.pop_back()
	else:
		if _local_pile.is_empty():
			_local_pile = _shuffled(local["cards"])
		mine = _local_pile.pop_back()
	theirs = deck.pop_back()


## Pure: her Rec as the verb reads it (CAR: the stator, its first figure; CDR: the rotor, its last two; else all three).
static func rec_for(rec: Array, verb: String) -> int:
	match verb:
		"CAR":
			return int(rec[0])
		"CDR":
			return int(rec[1]) * 10 + int(rec[2])
	return FetAtlas.rec_key(rec)


## Pure: equal figures between suits: 1 = your card is the home suit, -1 = theirs is, 0 = neither (or both).
static func home_break(my_d: int, their_d: int, home_d: int) -> int:
	if home_d <= 0 or my_d == their_d:
		return 0
	if my_d == home_d:
		return 1
	if their_d == home_d:
		return -1
	return 0


func verb_of(i: int) -> String:
	return String(_c(i).get("verb", "")) if i >= 0 else ""


func duality_of(i: int) -> int:
	var d = _c(i).get("duality") if i >= 0 else null
	return int(d) if d != null else 0


func _with_verb(i: int) -> Array:
	if i < 0:
		return [0, 0, 0]
	var s := stats_at(i)
	var v := verb_of(mine)
	if v == "CAR" or v == "CDR":
		s[2] = rec_for(_c(i)["rec"], v)
	return s


func my_stats() -> Array:
	return _with_verb(mine)


func their_stats() -> Array:
	return _with_verb(theirs)


func tie_break(_k: int) -> int:
	return home_break(duality_of(mine), duality_of(theirs), home)


func tie_text() -> String:
	return " · HOME SUIT D%d %s" % [home, FetAtlas.STEMS[home]] if home > 0 else ""


## CONS pairs: a win with it takes two more cards and scores the round again.
func _play() -> void:
	var before := wins
	super._play()
	if wins > before and verb_of(mine) == "CONS":
		wins += 2
		score += 20 + 10 * mini(streak - 1, 5)
		verdict += " · CONS: A PAIR"


## QUOTE freezes a lost round: no wound.
func _lose(wound: bool = true) -> void:
	if verb_of(mine) == "QUOTE":
		verdict = verdict.replace(" · A WOUND", "").replace(" · A NEAR THING", "") + " · QUOTE: FROZEN"
		wound = false
	super._lose(wound)


func title() -> String:
	return "ATLAS Duel"


func blurb() -> String:
	return "Your Zorse half or this land's hexagram, against her Turtle half."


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
	var v := verb_of(mine)
	if v == "CAR":
		return "%d·–·–" % int(c["rec"][0])
	if v == "CDR":
		return "–·%d·%d" % [int(c["rec"][1]), int(c["rec"][2])]
	return FetAtlas.rec_text(c["rec"])


func wound_gap(k: int) -> int:
	if k == 2 and VERB_WOUND.has(verb_of(mine)):
		return int(VERB_WOUND[verb_of(mine)])
	return ATLAS_WOUND[clampi(k, 0, 2)]


func foe_name() -> String:
	return "THE ATLAS"


func card_title(i: int) -> String:
	var c := _c(i)
	return "%s FET-%04d" % [c.get("glyph", "·"), int(c.get("n", i + 1))]


func card_sub(i: int) -> String:
	return String(_c(i).get("title", "")).left(24)


## Her suit and verb (WP 20.9); "HOME" on a card of the land's engine.
func card_foot(i: int) -> String:
	var c := _c(i)
	return "%s%s · %s" % ["HOME " if home > 0 and duality_of(i) == home else "", FetAtlas.suit_text(c), String(c.get("verb", "—"))]


## The kingdom's ink for the 3-D card (her four kingdoms on the four banks: north plant, east machine, south animal,
## west fungal; the ink colours are the site's bank colours).
func card_ink(i: int) -> Color:
	var side: String = KINGDOM_BANK.get(String(_c(i).get("kingdom", "")), "north")
	return Color(QfnPackage.BANK_INK[side]).darkened(0.55)


func footer_line() -> String:
	if not local.is_empty():
		return "your hand: hexagram #%02d %s · %d cards · home suit %s · the ATLAS: her Turtle half" % [local["yi"], local["name"],
			(local["cards"] as Array).size(), ("D%d %s" % [home, FetAtlas.STEMS[home]]) if home > 0 else "—"]
	return "you: her Zorse half · the ATLAS: her Turtle half · CAR CDR CONS QUOTE act"


func dealer_line() -> String:
	if not local.is_empty():
		return "Your hand: this land's hexagram #%02d %s · %d of her cards · home suit %s · the ATLAS plays her Turtle half (2,895)" % [
			local["yi"], local["name"], (local["cards"] as Array).size(), ("D%d %s" % [home, FetAtlas.STEMS[home]]) if home > 0 else "—"]
	return "Her FET ATLAS · 5,790 cards · you her Zorse half, the ATLAS her Turtle half · her figures, our rules"
