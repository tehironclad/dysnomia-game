extends ArcadeGame
## Folklore Duel (Phase 9 WP 9.10): one folklore card per NoNukes LP partner, and the simplest card
## game the author asked for (2026-06-15). Each card is a real partner token (its symbol, its pool,
## its token address, from assets/data/nonukes_cards.json), but its three stats, GRIT, LORE and
## LUCK (1–9), are GAME STATS, NOT CHAIN DATA: dealt from the token's address by arithmetic, the same
## on every machine, and labelled so on every card. No prices, no balances, no buy or swap anywhere.
##
## A round: your card and the Folklore's card are dealt. Pick one of your card's stats (left/right)
## and play it (fire); the Folklore shows its card and the higher stat takes both cards. A tie goes
## to the dice: a d6 each, rolled from the run's seed. Lose by one or two and it is a near thing (the
## Folklore takes the cards, nothing more); lose by three or more, or take too long, and it is a
## wound: one of three lives. Score: 5 for every round faced, 20 more for a round won, more again
## for a run of wins.

const DECK_PATH := "res://assets/data/nonukes_cards.json"
const STATS := ["GRIT", "LORE", "LUCK"]
const TURN_TIME := 9.0
const SHOW_TIME := 1.6
const WOUND := 3  ## lose by this much or more and it costs a life

static var _deck: Array = []

var deck: Array = []  ## card indices, shuffled from the seed
var mine := -1
var theirs := -1
var pick := 0
var phase := "pick"  ## pick | show
var phase_t := 0.0
var verdict := ""
var dice := [0, 0]
var wins := 0
var streak := 0
var round_n := 0
var flash := 0.0
var flash_c := ICE
var _ai_t := 0.6


func title() -> String:
	return "Folklore Duel"


func blurb() -> String:
	return "NoNukes partners as folklore cards. Pick a stat, beat the Folklore. Game stats, not chain data."


## The deck, loaded once: [{symbol, name, version, pool, token}].
static func cards() -> Array:
	if _deck.is_empty():
		var f := FileAccess.open(DECK_PATH, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_deck = (j.get("cards", []) as Array).filter(func(c): return not Contracts.NEVER_TRADE.has(String(c.get("token", "")).to_lower()))
	return _deck


## Pure: a card's three game stats (1..9 each) from its token address. Integer arithmetic only.
static func stats_of(token: String) -> Array:
	var a := BigInt.from_hex(token)
	return [1 + BigInt.mod_int(a, 9), 1 + BigInt.mod_int(a, 7919) % 9, 1 + BigInt.mod_int(a, 104729) % 9]


## Pure: who takes the round. 1 = you, -1 = the Folklore, 0 = still tied (never after the dice).
static func judge(mine_v: int, theirs_v: int, d_mine: int, d_theirs: int) -> int:
	if mine_v != theirs_v:
		return 1 if mine_v > theirs_v else -1
	if d_mine != d_theirs:
		return 1 if d_mine > d_theirs else -1
	return -1  # dice tie: the Folklore keeps its card


# ── the deck's hooks (AtlasDuel plays her FET ATLAS through these) ──────────────


func deck_size() -> int:
	return cards().size()


## Card i's three stats, compared as numbers.
func stats_at(i: int) -> Array:
	return stats_of(String(cards()[i]["token"])) if i >= 0 else [0, 0, 0]


func stat_names() -> Array:
	return STATS


## How many stats a card has (BarsDuel plays two).
func stat_count() -> int:
	return stat_names().size()


## Equal stats before the dice: 1 = you, -1 = the house, 0 = truly equal (then the dice). BarsDuel settles equal
## floors by the exact bars.
func tie_break(_k: int) -> int:
	return 0


## The verdict's words when tie_break settled it.
func tie_text() -> String:
	return ""


## False while there is nothing to deal (BarsDuel: an unread or empty deck); the screen then shows empty_lines().
func can_deal() -> bool:
	return deck_size() > 0


func empty_lines() -> Array:
	return []


## How stat k of card i reads on the card.
func stat_text(i: int, k: int) -> String:
	return str(stats_at(i)[k])


## Lose stat k by this much or more and it is a wound.
func wound_gap(_k: int) -> int:
	return WOUND


func foe_name() -> String:
	return "THE FOLKLORE"


func card_title(i: int) -> String:
	return String(cards()[i]["symbol"])


func card_sub(i: int) -> String:
	return String(cards()[i]["name"]).left(20)


func card_foot(i: int) -> String:
	var c: Dictionary = cards()[i]
	return "pool %s…%s" % [String(c["pool"]).left(6), String(c["pool"]).right(4)]


func footer_line() -> String:
	return "game stats, not chain data · NoNukes LP partners"


func dealer_line() -> String:
	return "NoNukes LP partners · game stats, not chain data"


func _reset() -> void:
	deck.clear()
	for i in deck_size():
		deck.append(i)
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = deck[i]
		deck[i] = deck[j]
		deck[j] = t
	wins = 0
	streak = 0
	round_n = 0
	_deal()


func _deal() -> void:
	_draw_pair()
	round_n += 1
	pick = 0
	phase = "pick"
	phase_t = 0.0
	verdict = ""
	dice = [0, 0]
	_ai_t = 0.6


## Sets `mine` and `theirs` for the next round (BarsDuel draws them from two piles).
func _draw_pair() -> void:
	if deck.size() < 2:
		_reset_deck_tail()
	mine = deck.pop_back()
	theirs = deck.pop_back()


func _reset_deck_tail() -> void:
	for i in deck_size():
		deck.append(i)


func my_stats() -> Array:
	return stats_at(mine) if mine >= 0 else [0, 0, 0]


func their_stats() -> Array:
	return stats_at(theirs) if theirs >= 0 else [0, 0, 0]


func _tick(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 2.0)
	phase_t += dt
	if not can_deal():
		if playing:
			end_game()
		return
	if phase == "show":
		if phase_t >= SHOW_TIME:
			_deal()
		return
	if pressed & IN_LEFT:
		pick = posmod(pick - 1, stat_count())
	if pressed & IN_RIGHT:
		pick = (pick + 1) % stat_count()
	if pressed & IN_FIRE:
		_play()
	elif phase_t >= TURN_TIME:
		verdict = "TOO SLOW · THE ROUND IS LOST"
		_lose()


func _play() -> void:
	score += 5  # a round faced
	var a: int = my_stats()[pick]
	var b: int = their_stats()[pick]
	var tb := tie_break(pick) if a == b else 0
	if a == b and tb == 0:
		dice = [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	var w := tb if tb != 0 else judge(a, b, dice[0], dice[1])
	var how := tie_text() if tb != 0 else ((" · DICE %d–%d" % dice) if a == b else "")
	if w > 0:
		wins += 2
		streak += 1
		score += 20 + 10 * mini(streak - 1, 5)
		verdict = "%s %s BEATS %s%s" % [stat_names()[pick], stat_text(mine, pick), stat_text(theirs, pick), how]
		flash = 1.0
		flash_c = GOLD
		phase = "show"
		phase_t = 0.0
	else:
		var wound := b - a >= wound_gap(pick)
		verdict = "%s %s LOSES TO %s%s%s" % [stat_names()[pick], stat_text(mine, pick), stat_text(theirs, pick), how,
			" · A WOUND" if wound else " · A NEAR THING"]
		_lose(wound)


func _lose(wound: bool = true) -> void:
	streak = 0
	flash = 1.0
	flash_c = MAGENTA
	phase = "show"
	phase_t = 0.0
	if wound:
		lose_life()


func _demo_input() -> int:
	if phase != "pick":
		return 0
	_ai_t -= DT
	var best := 0
	var s := my_stats()
	for i in stat_count():
		if s[i] > s[best]:
			best = i
	if pick != best:
		if _ai_t <= 0.0:
			_ai_t = 0.25
			return IN_RIGHT
		return 0
	if _ai_t <= 0.0:
		_ai_t = 0.6
		return IN_FIRE
	return 0


# ── drawing ──────────────────────────────────────────────────────────────────


func _draw_game() -> void:
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), Color(flash_c, 0.08 * flash))
	if not can_deal():
		var lines := empty_lines()
		for i in lines.size():
			text_centered(70 + i * 22, String(lines[i]), 12 if i == 0 else 9, GOLD if i == 0 else INK)
		text_centered(232, footer_line(), 7, DIM)
		return
	text_centered(28, "ROUND %d · CARDS TAKEN %d" % [round_n, wins], 9, MUTED)
	if mine >= 0:
		_card(Vector2(18, 40), mine, true)
	if theirs >= 0:
		_card(Vector2(170, 40), theirs, phase == "show")
	if phase == "pick":
		var left := maxf(0.0, TURN_TIME - phase_t)
		draw_rect(Rect2(18, 196, 284 * left / TURN_TIME, 3), ICE if left > 2.5 else MAGENTA)
		text_centered(212, "← →  pick a stat   ·   FIRE  play it", 9, INK)
	else:
		text_centered(212, verdict, 10, GOLD if flash_c == GOLD else MAGENTA)
	text_centered(232, footer_line(), 7, DIM)


func _card(at: Vector2, i: int, face_up: bool) -> void:
	var r := Rect2(at, Vector2(132, 146))
	draw_rect(r, Color(0.03, 0.03, 0.06))
	draw_rect(r, Color(ICE if face_up else DIM, 0.8), false, 1.0)
	if not face_up:
		text_centered(at.y + 76, foe_name(), 10, DIM, at.x, r.size.x)
		return
	var ct := card_title(i)
	text_centered(at.y + 22, ct, 14 if ct.length() <= 10 else (11 if ct.length() <= 13 else 9), GOLD, at.x, r.size.x)
	text_centered(at.y + 36, card_sub(i), 8, MUTED, at.x, r.size.x)
	for k in stat_count():
		var y := at.y + 60 + k * 24
		var sel: bool = (at.x < 100 and k == pick and phase == "pick")
		var col := ICE if sel else INK
		if sel:
			draw_rect(Rect2(at.x + 8, y - 13, r.size.x - 16, 18), Color(ICE, 0.12))
		text(Vector2(at.x + 14, y), stat_names()[k], 10, col)
		var v := stat_text(i, k)
		text(Vector2(at.x + r.size.x - 14 - 6 * v.length(), y), v, 12, col)
	text_centered(at.y + 138, card_foot(i), 7, DIM, at.x, r.size.x)
