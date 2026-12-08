class_name BarsMatch
extends RefCounted
## Cards across the table (WP 17.4, LEARNINGS §105): the Bars Duel between two players. Pure: no reads, no scene; the game
## server orders the moves (NetMatch), both machines replay them, the chain deals.
##
## Each player's deck is their bars: one BarDeck card per QING where their YUE.Bar(QING) is non-zero, both decks read at
## the deal block (BarsRead, one Multicall over the territories founded by then). The two stats are the Bars Duel's,
## RAVEN (Hypobar) and EAGLE (Epibar) as tower floors, settled by the exact bars when the floors are equal.
##
## A round: the picker sees their own card and picks a stat. The other player's card is not drawn yet: it comes from the
## first block at or after two seconds past the pick (NetMatch.hash_anchor), so nobody, the picker or the server, knows it
## when the pick is made. The higher stat takes the round; bars exactly equal take nothing. Losing by WOUND floors or more
## is a wound; three wounds end it. After ROUNDS rounds the most rounds taken wins, then the fewer wounds, else a push.
## The pick passes to the other player each round, and the same block draws the next picker's card.
## Every draw is SHA-256("<block hash>|<round>:<p|o>") into the player's own pile; a pile that runs out is reshuffled.
## The rules (rounds, wounds, alternation) are ours, the Bars Duel's two-player form.

const LIVES := 3
const ROUNDS := 12
const WOUND := 4  ## floors: the Bars Duel's BAR_WOUND

var decks: Array = [[], []]  ## BarDeck cards per player, as read at deck_block
var piles: Array = [[], []]  ## indexes into the deck still to draw
var cards: Array = [-1, -1]  ## each player's card this round (-1: not drawn)
var turn := 0                ## the picker
var round_n := 0             ## rounds played
var wounds: Array = [0, 0]
var won: Array = [0, 0]
var dealt := false
var winner := -1             ## 0 / 1, 2 a push or no contest, -1 still playing
var why := ""                ## how it ended
var deck_block := -1
var history: Array = []      ## {n, picker, k, qings: [a, b], floors: [a, b], result: 0/1/-1, wound: loser or -1, block}


## SHA-256 of "<hash>|<tag>" into 0..n-1 (56 bits, like Duel21's cards).
static func draw_index(block_hash: String, tag: String, n: int) -> int:
	if n <= 0:
		return -1
	var h := ("%s|%s" % [block_hash.to_lower(), tag]).sha256_text()
	return h.substr(0, 14).hex_to_int() % n


## The deal: both decks (read at `block`) and the block's hash, which draws the first picker's card. A player with no
## cards means no contest (winner 2): nobody owes anything on a game that could not be played.
func deal(block_hash: String, block: int, deck0: Array, deck1: Array) -> Dictionary:
	if dealt:
		return {"ok": false, "why": "already dealt"}
	dealt = true
	deck_block = block
	decks = [deck0.duplicate(), deck1.duplicate()]
	for i in 2:
		if (decks[i] as Array).is_empty():
			winner = 2
			why = "no contest: player %d has no bars at block %d" % [i + 1, block]
			return {"ok": true, "no_contest": i}
	turn = 0
	cards[0] = _draw(0, block_hash, "1:p")
	return {"ok": true}


func _draw(who: int, block_hash: String, tag: String) -> int:
	var pile: Array = piles[who]
	if pile.is_empty():
		pile.append_array(range((decks[who] as Array).size()))
	var j := draw_index(block_hash, tag, pile.size())
	return int(pile.pop_at(j))


func over() -> bool:
	return winner >= 0


func card_of(who: int) -> Dictionary:
	var i := int(cards[who])
	return decks[who][i] if i >= 0 and i < (decks[who] as Array).size() else {}


## The picker's move: stat `k` (0 RAVEN, 1 EAGLE). `block_hash`/`block` is the block that draws the other card.
## {ok, why?, result (0/1 who took it, -1 nobody), wound (the loser, or -1), gap}
func pick(who: int, k: int, block_hash: String, block: int = -1) -> Dictionary:
	if not dealt or over():
		return {"ok": false, "why": "not playing"}
	if who != turn:
		return {"ok": false, "why": "not your pick"}
	if k < 0 or k > 1:
		return {"ok": false, "why": "no such stat"}
	if not (block_hash.begins_with("0x") and block_hash.length() == 66):
		return {"ok": false, "why": "no card block"}
	var other := 1 - who
	var n := round_n + 1
	cards[other] = _draw(other, block_hash, "%d:o" % n)
	var a := card_of(who)
	var b := card_of(other)
	var c := BarDeck.compare(a, b, k)
	var fa := int(a["floors"][k])
	var fb := int(b["floors"][k])
	var result := -1
	var wound := -1
	if c != 0:
		result = who if c > 0 else other
		var loser := 1 - result
		won[result] += 1
		if absi(fa - fb) >= WOUND:
			wound = loser
			wounds[loser] += 1
	round_n = n
	history.append({"n": n, "picker": who, "k": k, "qings": [String(a["qing"]), String(b["qing"])], "floors": [fa, fb],
		"names": [_short_name(a), _short_name(b)],
		"result": result, "wound": wound, "block": block})
	if wound >= 0 and int(wounds[wound]) >= LIVES:
		winner = 1 - wound
		why = "three wounds"
	elif round_n >= ROUNDS:
		_by_count()
	if not over():
		turn = other
		cards = [-1, -1]
		cards[turn] = _draw(turn, block_hash, "%d:p" % (n + 1))
	return {"ok": true, "result": result, "wound": wound, "gap": absi(fa - fb)}


func _by_count() -> void:
	if won[0] != won[1]:
		winner = 0 if won[0] > won[1] else 1
		why = "%d rounds to %d" % [maxi(won[0], won[1]), mini(won[0], won[1])]
	elif wounds[0] != wounds[1]:
		winner = 0 if wounds[0] < wounds[1] else 1
		why = "%d rounds each, fewer wounds" % won[0]
	else:
		winner = 2
		why = "%d rounds each, %d wounds each" % [won[0], wounds[0]]


## Everything both machines must agree on, for NetMatch.digest: the decks as read, every round, the end.
func state() -> Array:
	var ds: Array = []
	for d in decks:
		ds.append((d as Array).map(func(c): return "%s:%d.%d" % [String(c["qing"]).substr(2, 8), c["floors"][0], c["floors"][1]]))
	return [deck_block, ds, history.map(func(h): return [h["picker"], h["k"], h["qings"], h["result"], h["wound"]]),
		wounds, won, winner]


static func _short_name(c: Dictionary) -> String:
	var n := String(c.get("name", "")).trim_suffix(" QING")
	if n.begins_with("0x") and n.length() == 42:  # a QING with no name of its own
		n = BarDeck.short(n)
	return n if n != "" else BarDeck.short(String(c.get("qing", "")))


## One round in words: "Ana picks RAVEN: Foo 9 fl vs Bar 7 fl · Ana takes it · a wound" (the picker's card first).
static func round_text(h: Dictionary, names: Array) -> String:
	var p := int(h["picker"])
	var k := int(h["k"])
	var qn: Array = h.get("names", [BarDeck.short(String(h["qings"][0])), BarDeck.short(String(h["qings"][1]))])
	var qa := String(qn[0])
	var qb := String(qn[1])
	var r := int(h["result"])
	var tail := "exactly equal bars: nobody" if r < 0 else "%s takes it%s" % [names[r], " · a wound" if int(h["wound"]) >= 0 else ""]
	return "%s picks %s: %s %d fl vs %s %d fl · %s" % [names[p], BarDeck.STATS[k], qa, int(h["floors"][0]), qb,
		int(h["floors"][1]), tail]
