extends TestCase
## WP 26.9: the Bars Duel seated at the card table: what each card shows, the house's pick, the cards' easels.

const H1 := "0x1111111111111111111111111111111111111111111111111111111111111111"
const H2 := "0x2222222222222222222222222222222222222222222222222222222222222222"


func _deck(owner: String, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(BarDeck.card("0x%040x" % (i + 1 + (100 if owner == "b" else 0)), "Q%d" % i, BigInt.from_decimal(str((i + 1) * 9000)),
			BigInt.from_decimal(str((n - i) * 7000)), 1000, owner))
	return out


func test_what_each_card_shows() -> void:
	eq(BarsSeat.face_for(null, 0, 0, false)["note"], "the decks are read at the deal block", "before the deal")
	var g := BarsMatch.new()
	g.deal(H1, 1000, _deck("a", 5), _deck("b", 5))
	var mine := BarsSeat.face_for(g, 0, 0, false)
	check(mine["up"] and not (mine["card"] as Dictionary).is_empty(), "the picker's card is drawn and up")
	var theirs := BarsSeat.face_for(g, 1, 0, false)
	check(not theirs["up"] and String(theirs["note"]).contains("block after the pick"), "theirs waits for the block after the pick")
	g.pick(0, 0, H2, 1001)
	var rev := BarsSeat.face_for(g, 1, 0, true)
	check(rev["up"] and int(rev["stat"]) == 0, "the reveal: both cards up, the stat played lit")
	var h: Dictionary = g.history[-1]
	eq(String((rev["card"] as Dictionary)["qing"]), String(h["qings"][1]), "the other card is the one the block drew")
	check(String(rev["mark"]) in ["win", "lose", ""], "a mark")


func test_the_house_and_the_lives() -> void:
	eq(BarsSeat.house_pick({"floors": [3, 7]}), 1, "the longer tower")
	eq(BarsSeat.house_pick({"floors": [5, 5]}), 0, "RAVEN on a tie")
	eq(BarsSeat.house_pick({}), 0)
	var g := BarsMatch.new()
	g.wounds = [1, 0]
	g.won = [2, 1]
	eq(BarsSeat.lives_line(g, 0), "♥♥♡ · 2 rounds")
	eq(BarsSeat.lives_line(g, 1), "♥♥♥ · 1 round")
	eq(BarsSeat.lives_line(null, 0), "—")


func test_the_cards_face_the_viewer() -> void:
	for view in 2:
		var eye := CardTable3D.seat_eye(view).origin
		var a := BarsSeat.card_xf(view, view)
		var b := BarsSeat.card_xf(1 - view, view)
		check(a.origin.distance_to(b.origin) > 0.3, "side by side")
		var right := CardTable3D.seat_basis(view).x
		check((a.origin - b.origin).dot(right) < 0.0, "yours on the left, theirs on the right")
		for xf in [a, b]:
			check(xf.basis.z.dot((eye - xf.origin).normalized()) > 0.5, "each card's face turned to the viewer")


func test_the_plates_say_raven_and_eagle() -> void:
	var t := CardTable3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(t)
	t.build()
	t.set_button_words({"hit": "RAVEN", "stand": "EAGLE"})
	eq((t.get("_buttons")["hit"]["label"] as Label3D).text, "RAVEN")
	t.set_button_words({})
	eq((t.get("_buttons")["stand"]["label"] as Label3D).text, "STAND", "back to Twenty-One's words")
	t.free()
